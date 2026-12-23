class_name BotBrain
extends RefCounted

# A sparring partner that plays by the player's rules. think() returns
# ordinary InputBits, so a bot can do nothing a human could not. It sees
# the opponent as they were `reaction` ticks ago and never reads their
# inputs. Difficulty is reaction time, defence rate and how often it
# commits, not bonus stats.

const Bits := preload("res://src/core/input_bits.gd")
const Rng := preload("res://src/core/seeded_rng.gd")
const Fsm := preload("res://src/combat/state_machine.gd")
const Stats := preload("res://src/characters/fighter_stats.gd")
const Fighter := preload("res://src/characters/character_base.gd")

enum Level { DUMMY, EASY, MEDIUM, HARD }
const LEVEL_NAMES: PackedStringArray = ["Dummy", "Easy", "Medium", "Hard"]

# Indexed by Level.
const REACTION: PackedInt32Array = [0, 24, 14, 7]        # ticks
const BLOCK_PCT: PackedInt32Array = [0, 10, 40, 70]      # per attack seen
const COMMIT_PCT: PackedInt32Array = [0, 7, 22, 55]      # per tick in range
const REST: PackedInt32Array = [0, 48, 20, 6]            # after attacking
const PASSIVE_PCT: PackedInt32Array = [0, 55, 25, 8]     # per plan

# Solid platforms as (left, right, top) px. tests/ checks these against
# test_stage.tscn.
const PLATFORMS: Array[Vector3i] = [
	Vector3i(100, 160, 154), Vector3i(320, 380, 154), Vector3i(200, 280, 126)]
const FLOOR_TOP: int = 212
const STAGE_CENTRE: int = 240
const SAFE_HALF: int = 235           # never walk further out than this

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(1, -1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(-1, 1)]

enum Plan { APPROACH, HOLD, RETREAT }

# Observation ring: one row of FIELDS ints per tick.
enum { X, Y, VX, GROUNDED, HURT, ATTACK_ID, FACING, PERCENT, FIELDS }
const MEMORY: int = 32

var level: int = Level.MEDIUM
var _rng: Rng = Rng.new()
var _seen: PackedInt32Array = PackedInt32Array()
var _tick: int = 0
var _plan: int = Plan.APPROACH
var _plan_until: int = 0
var _rest_until: int = 0
var _guard_until: int = 0
var _judged_attack: int = 0


func _init(p_level: int, seed: int) -> void:
	level = p_level
	_seen.resize(MEMORY * FIELDS)
	reset(seed)


func reset(seed: int) -> void:
	_rng.reset(seed)
	_seen.fill(0)
	_tick = 0
	_plan = Plan.APPROACH
	_plan_until = 0
	_rest_until = 0
	_guard_until = 0
	_judged_attack = 0


func think(me: Fighter, foe: Fighter) -> int:
	if level == Level.DUMMY:
		return 0
	_tick += 1
	_observe(foe)
	# Nothing useful to press while launched or mid-move.
	if me.hitstun > 0 or me.fsm.state == Fsm.State.ATTACK:
		return 0

	var lag: int = REACTION[level]
	var row: int = (maxi(1, _tick - lag) % MEMORY) * FIELDS
	# Lead the target by the time the information is stale.
	var foe_x: int = _seen[row + X] + _seen[row + VX] * mini(lag, 10) / 16
	var foe_y: int = _seen[row + Y]
	var dx: int = foe_x - me.px()
	var dy: int = foe_y - me.py()

	if _should_guard(me, row, dx, dy):
		return Bits.BLOCK
	if _tick >= _plan_until:
		_pick_plan()
	if me.grounded:
		return _on_ground(me, foe, row, dx, dy, foe_x, foe_y)
	return _in_air(me, foe, dx, dy, foe_x, foe_y)


func _observe(foe: Fighter) -> void:
	var row: int = (_tick % MEMORY) * FIELDS
	_seen[row + X] = foe.px()
	_seen[row + Y] = foe.py()
	_seen[row + VX] = foe.velocity.x * 16 / Fighter.FX_ONE
	_seen[row + GROUNDED] = int(foe.grounded)
	_seen[row + HURT] = int(foe.hitstun > 0)
	_seen[row + ATTACK_ID] = foe.attacks_started if foe.move_index >= 0 else 0
	_seen[row + FACING] = foe.facing
	_seen[row + PERCENT] = foe.damage_percent


func _roll(pct: int) -> bool:
	return _rng.next_int(1, 100) <= pct


# One decision per attack seen, so the block rate is what it says it is.
func _should_guard(me: Fighter, row: int, dx: int, dy: int) -> bool:
	var attack: int = _seen[row + ATTACK_ID]
	if attack != 0 and attack != _judged_attack:
		_judged_attack = attack
		var facing_me: bool = _seen[row + FACING] * dx <= 0
		if absi(dx) < 80 and absi(dy) < 50 and facing_me and _roll(BLOCK_PCT[level]):
			_guard_until = _tick + 16
	return (_tick < _guard_until and me.grounded and me.block_lockout == 0
		and me.stamina > 40)


func _pick_plan() -> void:
	_plan = Plan.APPROACH
	if _roll(PASSIVE_PCT[level]):
		_plan = Plan.HOLD if _roll(60) else Plan.RETREAT
	_plan_until = _tick + _rng.next_int(18, 45)


func _on_ground(me: Fighter, foe: Fighter, row: int, dx: int, dy: int, foe_x: int, foe_y: int) -> int:
	var side: int = me.px() - STAGE_CENTRE
	# Chasing someone off the edge is how you lose to a dummy.
	if absi(side) > SAFE_HALF:
		return _dir_bit(-side)
	var toward: int = _dir_bit(dx)
	var ready: bool = _tick >= _rest_until

	if ready and _roll(COMMIT_PCT[level]):
		var facing_dir: int = 1 if dx >= 0 else -1
		var light: bool = _reaches(me, foe, Stats.LIGHT, dx, dy, facing_dir)
		var heavy: bool = _reaches(me, foe, Stats.HEAVY, dx, dy, facing_dir)
		if light or heavy:
			# Swing big at damaged or helpless targets, else poke.
			var want_heavy: int = 65 if _seen[row + PERCENT] > 60 or _seen[row + HURT] else 25
			var button: int = Bits.LIGHT
			if heavy and (not light or _roll(want_heavy)):
				button = Bits.HEAVY
			return _commit(toward | button)
		var gap: int = absi(dx)
		if absi(dy) < 24 and gap > 45 and gap < 95 and absi(foe_x - STAGE_CENTRE) < SAFE_HALF - 40 and _roll(12):
			return _commit(toward | Bits.SPECIAL)

	# Foe is on a platform: route round the edge, since they are solid.
	var foe_feet: int = foe_y + foe.stats.half_h
	var my_feet: int = me.py() + me.stats.half_h
	if _seen[row + GROUNDED] and my_feet - foe_feet > 16:
		return _climb(me, _platform_under(foe_x, foe_feet), my_feet)

	# Foe overhead: go up and meet them.
	if dy < -34 and dy > -110 and absi(dx) < 46 and ready and _roll(COMMIT_PCT[level] / 3):
		return toward | Bits.JUMP

	match _plan:
		Plan.HOLD:
			return 0
		Plan.RETREAT:
			# Never back into the ledge.
			if absi(me.px() - STAGE_CENTRE) < 170:
				return _dir_bit(-dx)
			return 0
	# Stop just inside poke range instead of walking through them.
	if absi(dx) <= me.stats.half_w + foe.stats.half_w - 2:
		return 0
	return toward


func _in_air(me: Fighter, foe: Fighter, dx: int, dy: int, foe_x: int, foe_y: int) -> int:
	# Off the side: getting back beats everything.
	if absi(me.px() - STAGE_CENTRE) > 250:
		var home: int = _dir_bit(STAGE_CENTRE - me.px())
		if me.velocity.y > 0 and me.jumps_used < Fighter.MAX_JUMPS:
			return home | (Bits.JUMP if _tick % 2 == 0 else 0)
		return home

	if _tick >= _rest_until and _roll(COMMIT_PCT[level]):
		var index: int = Stats.HEAVY if _roll(40) else Stats.LIGHT
		var reach: int = me.stats.moves[index].reach_px
		var size: Vector2i = me.stats.moves[index].size_px
		for d in DIRS:
			var o: Vector2i = Fighter.aim_offset(d.x, d.y, reach)
			if (absi(dx - o.x) * 2 < size.x + foe.stats.half_w * 2
					and absi(dy - o.y) * 2 < size.y + foe.stats.half_h * 2):
				var button: int = Bits.HEAVY if index == Stats.HEAVY else Bits.LIGHT
				return _commit(_aim_bits(d) | button)

	var foe_feet: int = foe_y + foe.stats.half_h
	var my_feet: int = me.py() + me.stats.half_h
	var plat: int = _platform_under(foe_x, foe_feet)
	if plat >= 0 and my_feet > foe_feet:
		return _climb(me, plat, my_feet)
	if absi(dx) < 6:
		return 0
	return _dir_bit(dx)


# Steers up to PLATFORMS[target], via a side platform when the top one is
# out of jumping range from here.
func _climb(me: Fighter, target: int, my_feet: int) -> int:
	if target < 0:
		return _dir_bit(STAGE_CENTRE - me.px())
	var p: Vector3i = PLATFORMS[target]
	if target == 2 and my_feet - p.z > 62 and me.stats.jump < 440:
		target = 0 if me.px() < STAGE_CENTRE else 1
		p = PLATFORMS[target]
	if my_feet <= p.z:
		return _dir_bit((p.x + p.y) / 2 - me.px())

	# Stand clear of the edge, then jump and double jump beside it.
	var clear: int = me.stats.half_w + 5
	var from_left: bool = me.px() < (p.x + p.y) / 2
	# Coming off a side platform, the inner edge is the only one in reach.
	var stand_x: int = p.x - clear if from_left else p.y + clear
	var off: int = stand_x - me.px()
	var bits: int = 0
	if absi(off) > 3:
		bits = _dir_bit(off)
	if me.grounded:
		if absi(off) <= 8 or (my_feet < FLOOR_TOP - 4 and absi(off) < 60):
			bits |= Bits.JUMP if _tick % 2 == 0 else 0
	elif me.velocity.y > -Fighter.FX_ONE / 2 and me.jumps_used < Fighter.MAX_JUMPS:
		bits |= Bits.JUMP if _tick % 2 == 0 else 0
	return bits


func _commit(bits: int) -> int:
	var rest: int = REST[level]
	_rest_until = _tick + rest + _rng.next_int(0, rest)
	return bits


# Would this grounded move, thrown now, overlap the foe?
static func _reaches(me: Fighter, foe: Fighter, index: int, dx: int, dy: int, dir: int) -> bool:
	var move: Resource = me.stats.moves[index]
	return (absi(dx - move.offset_px.x * dir) * 2 < move.size_px.x + foe.stats.half_w * 2
		and absi(dy - move.offset_px.y) * 2 < move.size_px.y + foe.stats.half_h * 2)


# Index of the platform whose surface these feet are on or just above.
static func _platform_under(x: int, feet: int) -> int:
	for i in PLATFORMS.size():
		var p: Vector3i = PLATFORMS[i]
		if x > p.x - 14 and x < p.y + 14 and absi(feet - p.z) < 14:
			return i
	return -1


static func _dir_bit(dx: int) -> int:
	if dx == 0:
		return 0
	return Bits.RIGHT if dx > 0 else Bits.LEFT


static func _aim_bits(d: Vector2i) -> int:
	var b: int = _dir_bit(d.x)
	if d.y != 0:
		b |= Bits.DOWN if d.y > 0 else Bits.UP
	return b

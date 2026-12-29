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

const STAGE_CENTRE: int = 240
const WALL_HALF: int = 225           # as far out as fighters can stand

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(1, -1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(-1, 1)]

# Stamina at which a bot backs off, and at which it comes back for more.
const PUFFED: int = Fighter.ATTACK_COST * 2
const RESTED: int = Fighter.ATTACK_COST * 6

enum Plan { APPROACH, HOLD, RETREAT }

# Observation ring: one row of FIELDS ints per tick.
enum { X, Y, VX, GROUNDED, HURT, ATTACK_ID, FACING, PERCENT, IN_SKY,
	RANG_ID, RANG_X, RANG_Y, FIELDS }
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
var _judged_drop: int = 0
var _dodging: bool = false
var _judged_rang: int = 0
var _puffed: bool = false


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
	_judged_drop = 0
	_dodging = false
	_judged_rang = 0
	_puffed = false


func think(me: Fighter, foe: Fighter) -> int:
	if level == Level.DUMMY:
		return 0
	_tick += 1
	_observe(foe)
	if foe.is_ko():
		return 0
	if me.sky_phase == Fighter.SkyPhase.HANG:
		return _steer_drop(me)
	# Nothing useful to press while launched or mid-move.
	var recovering: bool = me.in_recovery()
	if me.hitstun > 0 or (me.fsm.state == Fsm.State.ATTACK and not recovering):
		return 0

	var lag: int = REACTION[level]
	var row: int = (maxi(1, _tick - lag) % MEMORY) * FIELDS
	# Lead the target by the time the information is stale.
	var foe_x: int = _seen[row + X] + _seen[row + VX] * mini(lag, 10) / 16
	var foe_y: int = _seen[row + Y]
	var dx: int = foe_x - me.px()
	var dy: int = foe_y - me.py()

	if _seen[row + IN_SKY] and _dodges(row) and absi(dx) < 60 and me.grounded:
		# Get out from under it, and never into the wall.
		var out: int = -1 if dx > 0 else 1
		if absi(me.px() + out * 60 - STAGE_CENTRE) > WALL_HALF:
			out = -out
		return _dir_bit(out)
	if _should_guard(me, row, dx, dy):
		return Bits.BLOCK
	if recovering:
		return 0
	if _tick >= _plan_until:
		_pick_plan()
	if me.stamina < PUFFED:
		_puffed = true
	elif me.stamina >= RESTED:
		_puffed = false
	if _puffed:
		return _catch_breath(me, dx)
	if me.grounded:
		return _on_ground(me, foe, row, dx, dy)
	return _in_air(me, foe, dx, dy)


func _observe(foe: Fighter) -> void:
	var row: int = (_tick % MEMORY) * FIELDS
	_seen[row + X] = foe.px()
	_seen[row + Y] = foe.py()
	_seen[row + VX] = foe.velocity.x * 16 / Fighter.FX_ONE
	_seen[row + GROUNDED] = int(foe.grounded)
	_seen[row + HURT] = int(foe.hitstun > 0)
	_seen[row + ATTACK_ID] = foe.attacks_started if foe.move_index >= 0 else 0
	_seen[row + FACING] = foe.facing
	_seen[row + PERCENT] = foe.hurt_pct()
	# Which throw, and which way it is going, so each pass is judged once.
	_seen[row + RANG_ID] = foe.boomerang.attack_id * 2 + int(foe.boomerang.returning_for > 0) if foe.boomerang.live and foe.boomerang.can_hit else 0
	_seen[row + RANG_X] = foe.boomerang.x >> 16
	_seen[row + RANG_Y] = foe.boomerang.y >> 16
	_seen[row + IN_SKY] = int(foe.sky_phase == Fighter.SkyPhase.RISE or foe.sky_phase == Fighter.SkyPhase.HANG)


func _roll(pct: int) -> bool:
	return _rng.next_int(1, 100) <= pct


# Chase the foe's last known position; let go once above it.
func _steer_drop(me: Fighter) -> int:
	var row: int = (maxi(1, _tick - REACTION[level]) % MEMORY) * FIELDS
	var dx: int = _seen[row + X] - me.px()
	if absi(dx) < 10:
		# Alternate so the press registers as a new one.
		return Bits.SPECIAL if _tick % 2 == 0 else 0
	return _dir_bit(dx)


# Same odds as blocking, also decided once per attack.
func _dodges(row: int) -> bool:
	if _seen[row + ATTACK_ID] != _judged_drop:
		_judged_drop = _seen[row + ATTACK_ID]
		_dodging = _roll(BLOCK_PCT[level])
	return _dodging


# One decision per attack seen, so the block rate is what it says it is.
func _should_guard(me: Fighter, row: int, dx: int, dy: int) -> bool:
	var attack: int = _seen[row + ATTACK_ID]
	if attack != 0 and attack != _judged_attack:
		_judged_attack = attack
		var facing_me: bool = _seen[row + FACING] * dx <= 0
		if absi(dx) < 80 and absi(dy) < 50 and facing_me and _roll(BLOCK_PCT[level]):
			_guard_until = _tick + 16
	var rang: int = _seen[row + RANG_ID]
	if rang != 0 and rang != _judged_rang:
		if absi(_seen[row + RANG_X] - me.px()) < 90 and absi(_seen[row + RANG_Y] - me.py()) < 40:
			_judged_rang = rang
			if _roll(BLOCK_PCT[level]):
				_guard_until = _tick + 20
	return (_tick < _guard_until and me.grounded and me.block_lockout == 0
		and me.stamina > 40)


# Out of puff: keep away without backing into the corner.
func _catch_breath(me: Fighter, dx: int) -> int:
	if absi(dx) > 110 or absi(me.px() - STAGE_CENTRE) >= 180:
		return 0
	return _dir_bit(-dx)


func _pick_plan() -> void:
	_plan = Plan.APPROACH
	if _roll(PASSIVE_PCT[level]):
		_plan = Plan.HOLD if _roll(60) else Plan.RETREAT
	_plan_until = _tick + _rng.next_int(18, 45)


func _on_ground(me: Fighter, foe: Fighter, row: int, dx: int, dy: int) -> int:
	var toward: int = _dir_bit(dx)
	var ready: bool = _tick >= _rest_until

	if ready and _roll(COMMIT_PCT[level]):
		var facing_dir: int = 1 if dx >= 0 else -1
		var light: bool = _reaches(me, foe, Stats.LIGHT, dx, dy, facing_dir)
		var heavy: bool = _reaches(me, foe, Stats.HEAVY, dx, dy, facing_dir)
		if light or heavy:
			# Swing big at damaged or helpless targets, else poke.
			var want_heavy: int = 65 if _seen[row + PERCENT] > 55 or _seen[row + HURT] else 25
			var button: int = Bits.LIGHT
			if heavy and (not light or _roll(want_heavy)):
				button = Bits.HEAVY
			return _commit(toward | button)
		# Overhead: swing up at them from the ground.
		if dy < -20 and _roll(60):
			for d in [Vector2i(0, -1), Vector2i(facing_dir, -1)]:
				if _aim_reaches(me, foe, Stats.LIGHT, dx, dy, d):
					return _commit(_aim_bits(d) | Bits.LIGHT)
		var gap: int = absi(dx)
		var special: Resource = me.stats.moves[Stats.SPECIAL]
		if (absi(dy) < 24 or special.sky_drop) and gap > special.ai_range.x and gap < special.ai_range.y and not me.boomerang.live and _roll(12):
			return _commit(toward | Bits.SPECIAL)

	# Foe overhead: go up and meet them.
	if dy < -34 and dy > -110 and absi(dx) < 46 and ready and _roll(COMMIT_PCT[level] / 3):
		return toward | Bits.JUMP

	match _plan:
		Plan.HOLD:
			return 0
		Plan.RETREAT:
			# Never back into the corner.
			if absi(me.px() - STAGE_CENTRE) < 180:
				return _dir_bit(-dx)
			return 0
	# Stop just inside poke range instead of walking through them.
	if absi(dx) <= me.stats.half_w + foe.stats.half_w - 2:
		return 0
	return toward


func _in_air(me: Fighter, foe: Fighter, dx: int, dy: int) -> int:
	if _tick >= _rest_until and _roll(COMMIT_PCT[level]):
		var index: int = Stats.HEAVY if _roll(40) else Stats.LIGHT
		for d in DIRS:
			if _aim_reaches(me, foe, index, dx, dy, d):
				var button: int = Bits.HEAVY if index == Stats.HEAVY else Bits.LIGHT
				return _commit(_aim_bits(d) | button)

	if absi(dx) < 6:
		return 0
	return _dir_bit(dx)


func _commit(bits: int) -> int:
	var rest: int = REST[level]
	_rest_until = _tick + rest + _rng.next_int(0, rest)
	return bits


# Would this grounded move, thrown now, overlap the foe?
static func _reaches(me: Fighter, foe: Fighter, index: int, dx: int, dy: int, dir: int) -> bool:
	var move: Resource = me.stats.moves[index]
	return (absi(dx - move.offset_px.x * dir) * 2 < move.size_px.x + foe.stats.half_w * 2
		and absi(dy - move.offset_px.y) * 2 < move.size_px.y + foe.stats.half_h * 2)


static func _aim_reaches(me: Fighter, foe: Fighter, index: int, dx: int, dy: int, d: Vector2i) -> bool:
	var move: Resource = me.stats.moves[index]
	var o: Vector2i = Fighter.aim_offset(d.x, d.y, move.reach_px)
	return (absi(dx - o.x) * 2 < move.size_px.x + foe.stats.half_w * 2
		and absi(dy - o.y) * 2 < move.size_px.y + foe.stats.half_h * 2)


static func _dir_bit(dx: int) -> int:
	if dx == 0:
		return 0
	return Bits.RIGHT if dx > 0 else Bits.LEFT


static func _aim_bits(d: Vector2i) -> int:
	var b: int = _dir_bit(d.x)
	if d.y != 0:
		b |= Bits.DOWN if d.y > 0 else Bits.UP
	return b

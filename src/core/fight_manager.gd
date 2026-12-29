class_name FightManager
extends Node

# Owns the match. step() is the whole simulation: gather input, tick
# fighters, separate them, resolve hits. It is called once per
# 60 Hz physics tick and takes no delta.

const Buffer := preload("res://src/core/input_buffer.gd")
const Clock := preload("res://src/core/tick_clock.gd")
const Rng := preload("res://src/core/seeded_rng.gd")
const Fighter := preload("res://src/characters/character_base.gd")
const FighterScene := preload("res://scenes/characters/fighter.tscn")
const Roster := preload("res://src/characters/roster.gd")
const Bot := preload("res://src/ai/bot_brain.gd")

const HUMAN: int = -1               # controller value; >= 0 is a Bot.Level

const CRIT_DENOM: int = 20
const CRIT_MULTIPLIER: int = 2

const SPAWNS: Array[Vector2i] = [Vector2i(180, 170), Vector2i(300, 170)]

@export var rng_seed: int = 0xC0FFEE

var clock: Clock = Clock.new()
var inputs: Buffer = Buffer.new()
var rng: Rng = Rng.new()
var fighters: Array[Fighter] = []
var bots: Array[Bot] = [null, null]
var sources: Array[int] = [Buffer.ANY, Buffer.ANY]  # who drives each human slot

# Presentation only: HUD/overlay read these, the sim never does.
var last_event: String = ""
var last_event_frame: int = -1000


# Replaces the current match. Controllers are HUMAN or a Bot.Level. The same
# seed and inputs always give the same match.
func start_match(picks: Array[int], controllers: Array[int], seed: int = 0xC0FFEE,
		p_sources: Array[int] = [Buffer.ANY, Buffer.ANY]) -> void:
	rng_seed = seed
	sources = p_sources.duplicate()
	# A container that is already ready, so menus can start a match from
	# their own _ready() while Main is still being set up.
	var arena: Node = $Fighters
	for old in fighters:
		arena.remove_child(old)
		old.queue_free()
	fighters.clear()
	for slot in 2:
		var f: Fighter = FighterScene.instantiate()
		f.name = "Fighter%d" % (slot + 1)
		f.alt_colours = slot == 1 and picks[0] == picks[1]
		f.setup(slot, Roster.all()[picks[slot]], SPAWNS[slot])
		arena.add_child(f)
		fighters.append(f)
		bots[slot] = null
		if controllers[slot] != HUMAN:
			bots[slot] = Bot.new(controllers[slot], rng_seed + 7919 * (slot + 1))
	reset_round()


# Two people playing. The restart button pauses instead (see GameMenu), so
# nobody can wipe the other player's fight by accident.
func is_versus() -> bool:
	return bots[0] == null and bots[1] == null


func reset_round() -> void:
	clock.reset()
	inputs.reset(Buffer.sample(sources[0]), Buffer.sample(sources[1]))
	rng.reset(rng_seed)
	for slot in 2:
		fighters[slot].reset_match()
		if bots[slot] != null:
			bots[slot].reset(rng_seed + 7919 * (slot + 1))
	last_event = ""


func _physics_process(_delta: float) -> void:
	if fighters.is_empty():
		return
	if not is_versus() and bots[0] == null and Input.is_action_just_pressed(&"reset"):
		reset_round()
		return
	step()


func step() -> void:
	clock.advance()
	var now: int = clock.frame
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]

	# Both inputs are read before either fighter moves, so neither side
	# reacts to the other's current tick.
	inputs.push(0, now, _read(0, a, b))
	inputs.push(1, now, _read(1, b, a))
	a.tick(inputs.held(0, now), inputs.pressed(0, now), now)
	b.tick(inputs.held(1, now), inputs.pressed(1, now), now)

	_separate(a, b)
	a.boomerang.tick(a.fixed_position_x, a.fixed_position_y)
	b.boomerang.tick(b.fixed_position_x, b.fixed_position_y)

	# Decide both hits before applying either, so trades really trade.
	var a_hits: bool = _connects(a, b)
	var b_hits: bool = _connects(b, a)
	var a_throw: bool = _boomerang_connects(a, b)
	var b_throw: bool = _boomerang_connects(b, a)
	var a_move: Resource = a.current_move()
	var b_move: Resource = b.current_move()
	if a_hits:
		_land(a, a_move, b)
	if b_hits:
		_land(b, b_move, a)
	if a_throw:
		_land_boomerang(a, b)
	if b_throw:
		_land_boomerang(b, a)


func _read(slot: int, me: Fighter, foe: Fighter) -> int:
	if bots[slot] != null:
		return bots[slot].think(me, foe)
	return Buffer.sample(sources[slot])


# Overlapping grounded fighters slide apart at 1 px/tick each. Moves that
# drive the body (rolls, leaps) are allowed to pass through.
func _separate(a: Fighter, b: Fighter) -> void:
	a.push_x = 0
	b.push_x = 0
	if not (a.grounded and b.grounded):
		return
	if _is_driving(a) or _is_driving(b):
		return
	var dx: int = b.fixed_position_x - a.fixed_position_x
	var dy: int = b.fixed_position_y - a.fixed_position_y
	if (absi(dx) < (a.stats.half_w + b.stats.half_w) * Fighter.FX_ONE
			and absi(dy) < (a.stats.half_h + b.stats.half_h) * Fighter.FX_ONE):
		a.push_x = -1 if dx >= 0 else 1
		b.push_x = -a.push_x


static func _is_driving(f: Fighter) -> bool:
	return f.move_index >= 0 and f.current_move().drive_x != 0


static func _connects(attacker: Fighter, victim: Fighter) -> bool:
	return (attacker.hitbox_live() and victim.hittable()
		and attacker.hitbox_overlaps(victim))


func _land(attacker: Fighter, move: Resource, victim: Fighter) -> void:
	attacker.last_hit_frame = clock.frame
	var angle: int = attacker.move_angle
	if move.sky_drop:
		# Bursts outward from the landing point, whichever way they faced.
		var away: bool = victim.fixed_position_x >= attacker.fixed_position_x
		angle = move.angle_degrees if away else 180 - move.angle_degrees
	_hurt(attacker, victim, move, attacker.move_damage, angle, attacker.attacks_started)


static func _boomerang_connects(thrower: Fighter, victim: Fighter) -> bool:
	return (thrower.boomerang.live and thrower.boomerang.can_hit and victim.hittable()
		and thrower.boomerang.overlaps(victim.fixed_position_x, victim.fixed_position_y,
			victim.stats.half_w, victim.stats.half_h))


# Knocks them the way it is flying. Blocking it sends it home early.
func _land_boomerang(thrower: Fighter, victim: Fighter) -> void:
	# The thrower's own fist may have finished them, or the combo, this tick.
	if not victim.hittable():
		return
	var it: Fighter.Boomerang = thrower.boomerang
	it.can_hit = false
	var rightward: bool = it.vx > 0 or (it.vx == 0 and victim.fixed_position_x >= thrower.fixed_position_x)
	var angle: int = it.move.angle_degrees if rightward else 180 - it.move.angle_degrees
	var stopped: bool = _hurt(thrower, victim, it.move, it.damage, angle, it.attack_id)
	if stopped and it.returning_for == 0:
		it.returning_for = 1


# Returns true if it was blocked or parried.
func _hurt(attacker: Fighter, victim: Fighter, move: Resource, damage: int, angle: int, attack_id: int) -> bool:
	if victim.can_parry():
		victim.parries += 1
		_announce("PARRY!")
		if not move.throws:
			attacker.be_parried(1 if attacker.fixed_position_x >= victim.fixed_position_x else -1)
		return true
	var crit: bool = rng.next_int(1, CRIT_DENOM) == 1
	if crit:
		damage *= CRIT_MULTIPLIER
	if crit and victim.fsm.state != Fighter.Fsm.State.BLOCK:
		_announce("CRIT x%d" % CRIT_MULTIPLIER)
	victim.apply_hit(move, damage, angle, attack_id)
	victim.last_hit_crit = crit
	if victim.is_ko():
		_announce("KO!")
	elif victim.combo_attacks >= Fighter.COMBO_MAX:
		_announce("COMBO BREAK")
	return victim.last_hit_blocked


func _announce(text: String) -> void:
	last_event = text
	last_event_frame = clock.frame


func state_hash() -> int:
	return hash([clock.frame, fighters[0].state_hash(), fighters[1].state_hash()])

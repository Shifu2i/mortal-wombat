class_name CharacterBase
extends SGCharacterBody2D

# A fighter's entire simulation state and per-tick logic, and nothing
# else: no nodes are spawned, drawn or animated from here. The rig
# (src/visual/) watches this state and does all of that.
#
# FightManager calls tick() once per sim tick. All state is int/bool.

const Bits := preload("res://src/core/input_bits.gd")
const Kb := preload("res://src/combat/knockback.gd")
const Fsm := preload("res://src/combat/state_machine.gd")
const Stats := preload("res://src/characters/fighter_stats.gd")

const FX_ONE: int = 65536
const LAYER_STAGE: int = 1
const LAYER_FIGHTER: int = 2

const MAX_JUMPS: int = 2
const AERIAL_BONUS_DAMAGE: int = 5
const RESPAWN_INVULN: int = 60

# Block: rooted, absorbs most of a hit, paid for in stamina. Emptying the
# meter breaks the shield and locks it out.
const BLOCK_DAMAGE_DIVISOR: int = 4
const BLOCK_KB_DIVISOR: int = 5
const BLOCK_HITSTUN_DIVISOR: int = 2
const STAMINA_MAX: int = 180
const STAMINA_DRAIN: int = 2
const STAMINA_REGEN: int = 1
const STAMINA_COST_PER_DAMAGE: int = 4
const STAMINA_MIN_TO_BLOCK: int = 20
const SHIELD_BREAK_LOCKOUT: int = 90

# --- identity, fixed for the match ---
var stats: Stats = null
var slot: int = 0
var _spawn_fx: Vector2i = Vector2i.ZERO
var _walk_fx: int = 0
var _jump_fx: int = 0
var _double_jump_fx: int = 0
var _gravity_fx: int = 0
var _max_fall_fx: int = 0

# --- simulation state ---
var fsm: Fsm = Fsm.new()
var frame: int = 0
var damage_percent: int = 0
var falls: int = 0                  # times KO'd
var facing: int = 1
var grounded: bool = false
var jumps_used: int = 0
var hitstun: int = 0
var invuln: int = 0
var stamina: int = STAMINA_MAX
var block_lockout: int = 0
var push_x: int = 0                 # set by FightManager, px this tick

var move_index: int = -1            # into stats.moves, -1 = none
var move_offset: Vector2i = Vector2i.ZERO
var move_angle: int = 0
var move_damage: int = 0
var last_hit_frame: int = -1        # when this move last connected
var air_special_used: bool = false

# --- counters the rig diffs to notice events; the sim never reads them ---
var hits_taken: int = 0
var last_hit_damage: int = 0
var last_hit_blocked: bool = false
var alt_colours: bool = false
var attacks_started: int = 0


func setup(p_slot: int, p_stats: Stats, spawn_px: Vector2i) -> void:
	slot = p_slot
	stats = p_stats
	facing = 1 if slot == 0 else -1
	_spawn_fx = spawn_px * FX_ONE
	_walk_fx = Stats.to_fx(stats.walk)
	_jump_fx = Stats.to_fx(stats.jump)
	_double_jump_fx = Stats.to_fx(stats.double_jump)
	_gravity_fx = Stats.to_fx(stats.gravity)
	_max_fall_fx = Stats.to_fx(stats.max_fall)

	# Fighters collide with the stage only. FightManager separates
	# overlapping fighters gently so nobody gets wedged or stood on.
	collision_layer = LAYER_FIGHTER
	collision_mask = LAYER_STAGE
	var box: SGRectangleShape2D = SGRectangleShape2D.new()
	box.extents_x = stats.half_w * FX_ONE
	box.extents_y = stats.half_h * FX_ONE
	var shape: SGCollisionShape2D = SGCollisionShape2D.new()
	shape.shape = box
	add_child(shape)


func reset_match() -> void:
	falls = 0
	frame = 0
	_respawn()
	invuln = 0


func ko() -> void:
	falls += 1
	_respawn()


func _respawn() -> void:
	fixed_position_x = _spawn_fx.x
	fixed_position_y = _spawn_fx.y
	# Without this the physics server keeps the old position and drags the
	# fighter straight back into the blast zone. See CLAUDE.md.
	sync_to_physics_engine()
	velocity.x = 0
	velocity.y = 0
	facing = 1 if slot == 0 else -1
	damage_percent = 0
	grounded = false
	jumps_used = 0
	hitstun = 0
	invuln = RESPAWN_INVULN
	stamina = STAMINA_MAX
	block_lockout = 0
	push_x = 0
	air_special_used = false
	_end_move()
	fsm.restart(Fsm.State.FALL, frame)


func px() -> int:
	return fixed_position_x >> 16


func py() -> int:
	return fixed_position_y >> 16


func current_move() -> Resource:
	return stats.moves[move_index] if move_index >= 0 else null


func state_frame() -> int:
	return frame - fsm.entered_on_frame


func tick(bits: int, pressed: int, now: int) -> void:
	frame = now
	var vel: SGFixedVector2 = velocity
	var vx: int = vel.x
	# Gravity always applies: pressing into the floor is what keeps
	# is_on_floor() true.
	var vy: int = mini(vel.y + _gravity_fx, _max_fall_fx)

	grounded = is_on_floor()
	if grounded:
		jumps_used = 0
		air_special_used = false
	if invuln > 0:
		invuln -= 1

	var move_x: int = Bits.axis_x(bits)

	if hitstun > 0:
		# No control: launch momentum carries.
		hitstun -= 1
		if hitstun == 0 and fsm.state != Fsm.State.BLOCK:
			_settle()
	elif fsm.state == Fsm.State.ATTACK:
		var move: Resource = current_move()
		var f: int = state_frame()
		if f >= move.total:
			_settle()
		elif move.drive_x != 0:
			if f >= move.startup:
				vx = Stats.to_fx(move.drive_x) * facing
			else:
				vx = 0
			if f == move.startup and move.launch_y != 0:
				vy = Stats.to_fx(move.launch_y)
		else:
			vx = _walk_fx * move_x
	elif fsm.state == Fsm.State.BLOCK:
		vx = 0
		stamina -= STAMINA_DRAIN
		if stamina <= 0:
			_break_shield()
		elif bits & Bits.BLOCK == 0:
			_settle()
	else:
		stamina = mini(stamina + STAMINA_REGEN, STAMINA_MAX)
		if block_lockout > 0:
			block_lockout -= 1
		vx = _walk_fx * move_x
		if move_x != 0:
			facing = move_x
		if pressed & Bits.JUMP and jumps_used < MAX_JUMPS:
			vy = -(_jump_fx if jumps_used == 0 else _double_jump_fx)
			jumps_used += 1
			grounded = false
		_choose_action(bits, pressed)
		if fsm.state == Fsm.State.BLOCK:
			vx = 0
		elif fsm.state != Fsm.State.ATTACK:
			_locomotion(move_x, vy)

	if push_x != 0 and hitstun == 0:
		vx += push_x * FX_ONE
	vel.x = vx
	vel.y = vy
	move_and_slide()


# Priority: block > special > heavy > light.
func _choose_action(bits: int, pressed: int) -> void:
	if (bits & Bits.BLOCK and grounded and block_lockout == 0
			and stamina >= STAMINA_MIN_TO_BLOCK):
		fsm.transition_to(Fsm.State.BLOCK, frame)
	elif pressed & Bits.SPECIAL and _can_use(Stats.SPECIAL):
		_begin_move(Stats.SPECIAL, bits)
	elif pressed & Bits.HEAVY and _can_use(Stats.HEAVY):
		_begin_move(Stats.HEAVY, bits)
	elif pressed & Bits.LIGHT and _can_use(Stats.LIGHT):
		_begin_move(Stats.LIGHT, bits)


func _can_use(index: int) -> bool:
	var move: Resource = stats.moves[index]
	if move.ground_only and not grounded:
		return false
	return not (move.once_per_air and air_special_used)


func _begin_move(index: int, bits: int) -> void:
	var move: Resource = stats.moves[index]
	move_index = index
	last_hit_frame = -1
	attacks_started += 1
	if move.once_per_air:
		air_special_used = true
	fsm.restart(Fsm.State.ATTACK, frame)

	# Aim is baked in at the press, so facing is locked for the swing.
	move_damage = move.damage
	move_offset = Vector2i(move.offset_px.x * facing, move.offset_px.y)
	move_angle = move.angle_degrees if facing > 0 else 180 - move.angle_degrees
	if move.aimable and not grounded:
		move_damage += AERIAL_BONUS_DAMAGE
		var ax: int = Bits.axis_x(bits)
		var ay: int = Bits.axis_y(bits)
		if ax != 0 or ay != 0:
			move_angle = aim_angle(ax, ay)
			move_offset = aim_offset(ax, ay, move.reach_px)


func _end_move() -> void:
	move_index = -1
	last_hit_frame = -1


# Degrees for an 8-way direction (screen space, +y down). 0 = right, 90 = up.
static func aim_angle(ax: int, ay: int) -> int:
	if ax == 0:
		return 90 if ay < 0 else 270
	if ax > 0:
		return -45 * ay
	return 180 + 45 * ay


static func aim_offset(ax: int, ay: int, reach: int) -> Vector2i:
	if ax != 0 and ay != 0:
		reach = reach * 181 / 256  # 1/sqrt(2)
	return Vector2i(ax * reach, ay * reach)


func _settle() -> void:
	_end_move()
	fsm.restart(Fsm.State.IDLE if grounded else Fsm.State.FALL, frame)


func _break_shield() -> void:
	stamina = 0
	block_lockout = SHIELD_BREAK_LOCKOUT
	fsm.restart(Fsm.State.IDLE, frame)


func _locomotion(move_x: int, vy: int) -> void:
	if not grounded:
		fsm.transition_to(Fsm.State.JUMP_RISE if vy < 0 else Fsm.State.FALL, frame)
	else:
		fsm.transition_to(Fsm.State.RUN if move_x != 0 else Fsm.State.IDLE, frame)


# --- hit resolution, driven by FightManager ---

func hitbox_live() -> bool:
	if fsm.state != Fsm.State.ATTACK:
		return false
	var move: Resource = stats.moves[move_index]
	var f: int = state_frame()
	if f < move.startup or f >= move.active_end:
		return false
	if last_hit_frame < 0:
		return true
	return move.rehit_every > 0 and frame - last_hit_frame >= move.rehit_every


func hitbox_overlaps(victim: CharacterBase) -> bool:
	var size: Vector2i = stats.moves[move_index].size_px
	var dx: int = absi(victim.fixed_position_x - fixed_position_x - move_offset.x * FX_ONE)
	var dy: int = absi(victim.fixed_position_y - fixed_position_y - move_offset.y * FX_ONE)
	return (dx * 2 < (size.x + victim.stats.half_w * 2) * FX_ONE
		and dy * 2 < (size.y + victim.stats.half_h * 2) * FX_ONE)


func apply_hit(move: Resource, damage: int, angle: int) -> void:
	var blocked: bool = fsm.state == Fsm.State.BLOCK
	if blocked:
		damage = maxi(1, damage / BLOCK_DAMAGE_DIVISOR)
	damage_percent += damage

	var milli: int = Kb.launch_milli(damage_percent, move.damage,
		move.knockback_scale_pct, move.base_knockback)
	var speed: int = Kb.speed_fx(milli, stats.weight_pct)
	hitstun = Kb.hitstun(milli)
	if blocked:
		speed /= BLOCK_KB_DIVISOR
		hitstun = maxi(1, hitstun / BLOCK_HITSTUN_DIVISOR)
		stamina -= damage * STAMINA_COST_PER_DAMAGE
		if stamina <= 0:
			_break_shield()
			fsm.restart(Fsm.State.HITSTUN, frame)
	else:
		_end_move()
		fsm.restart(Fsm.State.HITSTUN, frame)

	var radians: int = SGFixed.deg_to_rad(angle * FX_ONE)
	velocity.x = SGFixed.mul(SGFixed.cos(radians), speed)
	velocity.y = -SGFixed.mul(SGFixed.sin(radians), speed)

	hits_taken += 1
	last_hit_damage = damage
	last_hit_blocked = blocked


# Fingerprint of everything the sim depends on. Equal hashes on two runs
# mean they have not diverged.
func state_hash() -> int:
	return hash([fixed_position_x, fixed_position_y, velocity.x, velocity.y,
		fsm.state, fsm.entered_on_frame, damage_percent, falls, facing, jumps_used,
		hitstun, invuln, stamina, block_lockout, move_index, last_hit_frame])

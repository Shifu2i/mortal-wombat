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
const Boomerang := preload("res://src/combat/boomerang.gd")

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
const STAMINA_REGEN: int = 2
# Attacks draw on the same meter as blocking: ten in a row empties it. It
# refills once the attack buttons have been left alone for REGEN_DELAY.
const ATTACK_COST: int = STAMINA_MAX / 10
const REGEN_DELAY: int = 20
const ATTACK_BITS: int = Bits.LIGHT | Bits.HEAVY | Bits.SPECIAL
# Presses made while busy wait their turn instead of being lost. Capped, or
# a burst of mashing would play itself out long after the player stopped.
const ACTION_BITS: int = ATTACK_BITS | Bits.JUMP | Bits.BLOCK
const QUEUE_MAX: int = 3
const QUEUE_LIFE: int = 60          # ticks before a waiting press goes stale
const LANDING_GRACE: int = 10       # ticks a ground-only press waits for the ground
const TAP_BLOCK: int = 8            # shortest a block from the queue lasts
const HIGH_REACH: int = 10          # px extra height when aiming up from the ground
const LOW_ANGLE: int = 15           # launch of a low attack from the ground
const STAMINA_COST_PER_DAMAGE: int = 4
const STAMINA_MIN_TO_BLOCK: int = 20
# Parry: a hit landing this soon after the block goes up does nothing, and
# the attacker is shoved off instead. Only a block raised after a pause
# counts, so tapping block over and over is no substitute for timing.
const PARRY_WINDOW: int = 4
const PARRY_REST: int = 20
const PARRY_STUN: int = 3
const PARRY_PUSH: int = 900         # 1/100 px per tick, for the stun
const SHIELD_BREAK_LOCKOUT: int = 90

# Poison: 1 health every POISON_EVERY ticks. Refreshes, never stacks, and
# stops at 1 health, so someone still has to land the last hit.
const POISON_EVERY: int = 24

# A combo is a run of attacks with no COMBO_GAP of breathing room between
# them. The COMBO_MAX-th one ends it: the victim cannot be touched until
# they have recovered and had COMBO_ESCAPE ticks to get away. An attack that
# hits several times counts once.
const COMBO_MAX: int = 4
const COMBO_GAP: int = 24
const COMBO_ESCAPE: int = 40

# Each further hit on an already stunned fighter stuns for less. Without
# this, the walls allow endless corner combos.
const COMBO_STUN_LOSS_PCT: int = 30
const COMBO_STUN_MIN_PCT: int = 15
# Launched fighters rebound off the side walls.
const BOUNCE_PCT: int = 45          # of the speed they hit it at
const BOUNCE_HOP: int = 130         # 1/100 px per tick, upward
const BOUNCE_MIN: int = 100         # slower than this just stops
const KO_TICKS: int = 80            # knockdown before respawning

# Sky drop phases. RISE and HANG are out of reach; LAND is the long recovery that makes a miss punishable.
enum SkyPhase { NONE, WINDUP, RISE, HANG, DROP, LAND }
const SKY_Y: int = -50              # px, above the view, on screen only as a marker
const SKY_RISE: int = 1000          # 1/100 px per tick
const SKY_FALL: int = 1100
const SKY_STEER: int = 320
const SKY_HANG_MAX: int = 50
const SKY_LAND_LAG: int = 18
const SKY_EDGE: int = 20            # keeps the drop over the stage
const VIEW_WIDTH: int = 480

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
var health: int = 0
var falls: int = 0                  # times KO'd
var combo_attacks: int = 0          # attacks landed on us in this combo
var combo_hits: int = 0             # same, counting every hit
var combo_quiet: int = 0            # ticks since we last recovered
var combo_last_attack: int = -1     # the attacker's attacks_started
var facing: int = 1
var grounded: bool = false
var jumps_used: int = 0
var hitstun: int = 0
var invuln: int = 0
var stamina: int = STAMINA_MAX
var block_lockout: int = 0
var queued: PackedInt32Array = PackedInt32Array()     # waiting presses, with the direction held
var queued_at: PackedInt32Array = PackedInt32Array()  # frame of each
var block_until: int = 0            # a tapped block holds until this frame
var regen_wait: int = 0             # ticks until stamina refills
var push_x: int = 0                 # set by FightManager, px this tick

var move_index: int = -1            # into stats.moves, -1 = none
var move_aim: Vector2i = Vector2i.ZERO  # direction held, zero = plain
var move_offset: Vector2i = Vector2i.ZERO
var boomerang: Boomerang = Boomerang.new()
var move_angle: int = 0
var move_damage: int = 0
var last_hit_frame: int = -1        # when this move last connected
var air_special_used: bool = false
var poison: int = 0
var dizzy: int = 0                  # ticks with left and right swapped
var parry_until: int = 0            # frame the parry window shuts
var shoved: bool = false            # stunned by a parry, not by a hit
var blocked_at: int = -1000         # last frame spent blocking
var sky_phase: int = SkyPhase.NONE
var sky_since: int = 0             # frame this phase began

# --- counters the rig diffs to notice events; the sim never reads them ---
var hits_taken: int = 0
var last_hit_damage: int = 0
var last_hit_blocked: bool = false
var last_hit_crit: bool = false
var last_hit_move: Resource = null
var parries: int = 0
var tired_presses: int = 0          # attacks refused for lack of stamina
var wall_hits: int = 0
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


# Health lost, as a percentage: the damage_percent of the knockback formula.
func hurt_pct() -> int:
	return (stats.max_health - health) * 100 / stats.max_health


func is_ko() -> bool:
	return fsm.state == Fsm.State.KO


func _respawn() -> void:
	fixed_position_x = _spawn_fx.x
	fixed_position_y = _spawn_fx.y
	# Without this the physics server keeps the old position and drags the
	# fighter straight back to it. See CLAUDE.md.
	sync_to_physics_engine()
	velocity.x = 0
	velocity.y = 0
	facing = 1 if slot == 0 else -1
	health = stats.max_health
	_end_combo()
	grounded = false
	jumps_used = 0
	hitstun = 0
	invuln = RESPAWN_INVULN
	stamina = STAMINA_MAX
	block_lockout = 0
	queued.clear()
	queued_at.clear()
	block_until = 0
	regen_wait = 0
	boomerang.drop()
	push_x = 0
	air_special_used = false
	poison = 0
	dizzy = 0
	parry_until = 0
	shoved = false
	blocked_at = -1000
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
	if dizzy > 0:
		dizzy -= 1
		bits = Bits.swap_sides(bits)
		pressed = Bits.swap_sides(pressed)
	if poison > 0:
		poison -= 1
		if poison % POISON_EVERY == 0:
			health = maxi(1, health - 1)

	# Sky drop reads its own presses, to let go.
	if pressed & ACTION_BITS and sky_phase == SkyPhase.NONE and not is_ko():
		_queue_press((pressed & ACTION_BITS) | (bits & ~ACTION_BITS))
	if pressed & ATTACK_BITS or fsm.state == Fsm.State.ATTACK:
		regen_wait = REGEN_DELAY
	elif regen_wait > 0:
		regen_wait -= 1

	var move_x: int = Bits.axis_x(bits)
	var launched: bool = is_ko() or (hitstun > 0 and fsm.state == Fsm.State.HITSTUN)

	# A parry is not part of anyone's combo, so it must not keep one going.
	if fsm.state == Fsm.State.HITSTUN and not shoved:
		combo_quiet = 0
	else:
		combo_quiet += 1
		if combo_quiet >= COMBO_GAP:
			_end_combo()

	if fsm.state == Fsm.State.KO:
		# Not on the first tick, when it is still standing where it was hit.
		if grounded and state_frame() > 1:
			vx = 0
		if state_frame() >= KO_TICKS:
			_respawn()
			return
	elif hitstun > 0:
		# No control: launch momentum carries.
		hitstun -= 1
		if hitstun == 0 and fsm.state != Fsm.State.BLOCK:
			_settle()
	elif in_recovery() and bits & Bits.BLOCK and _can_block():
		# Blocking never waits for a swing to finish.
		_raise_block()
		vx = 0
	elif fsm.state == Fsm.State.ATTACK:
		var move: Resource = current_move()
		var f: int = state_frame()
		if sky_phase != SkyPhase.NONE:
			var fly: Vector2i = _tick_sky_drop(move, move_x, pressed)
			vx = fly.x
			vy = fly.y
		elif f >= move.total:
			_settle()
		elif move.throws and f == move.startup:
			_throw(move)
			vx = _walk_fx * move_x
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
		blocked_at = frame
		stamina -= STAMINA_DRAIN
		if stamina <= 0:
			_break_shield()
		elif bits & Bits.BLOCK == 0 and frame >= block_until:
			_settle()
	else:
		if regen_wait == 0:
			stamina = mini(stamina + STAMINA_REGEN, STAMINA_MAX)
		if block_lockout > 0:
			block_lockout -= 1
		vx = _walk_fx * move_x
		if move_x != 0:
			facing = move_x
		# Held block comes first; whatever is queued waits behind it.
		var act: int = 0 if bits & Bits.BLOCK and _can_block() else _next_press()
		if act & ATTACK_BITS and Bits.axis_x(act) != 0:
			facing = Bits.axis_x(act)
		if act & Bits.JUMP and jumps_used < MAX_JUMPS:
			vy = -(_jump_fx if jumps_used == 0 else _double_jump_fx)
			jumps_used += 1
			grounded = false
		_choose_action(bits, act)
		if fsm.state == Fsm.State.BLOCK:
			vx = 0
		elif fsm.state != Fsm.State.ATTACK:
			_locomotion(move_x, vy)

	if push_x != 0 and hitstun == 0:
		vx += push_x * FX_ONE
	vel.x = vx
	vel.y = vy
	move_and_slide()
	if launched and is_on_wall() and absi(vx) >= Stats.to_fx(BOUNCE_MIN):
		velocity.x = -vx * BOUNCE_PCT / 100
		velocity.y = mini(velocity.y, -Stats.to_fx(BOUNCE_HOP))
		wall_hits += 1


func _queue_press(press: int) -> void:
	if queued.size() == QUEUE_MAX:
		queued.remove_at(0)
		queued_at.remove_at(0)
	queued.append(press)
	queued_at.append(frame)


# The oldest press still worth acting on, or 0. When nothing was waiting
# this is simply whatever was pressed this tick.
func _next_press() -> int:
	while not queued.is_empty():
		var press: int = queued[0]
		var age: int = frame - queued_at[0]
		if age <= LANDING_GRACE and _needs_ground(press):
			return 0
		queued.remove_at(0)
		queued_at.remove_at(0)
		if age <= QUEUE_LIFE:
			return press
	return 0


# Pressed just before touching down: hold on to it until we have.
func _needs_ground(press: int) -> bool:
	if grounded:
		return false
	if press & Bits.JUMP:
		return jumps_used >= MAX_JUMPS
	return press & Bits.BLOCK != 0 or (press & Bits.SPECIAL != 0 and stats.moves[Stats.SPECIAL].ground_only)


# Priority: block > special > heavy > light. bits is what is held now,
# pressed the press being acted on, which may have been queued.
func _choose_action(bits: int, pressed: int) -> void:
	if (bits | pressed) & Bits.BLOCK and _can_block():
		if bits & Bits.BLOCK == 0:
			block_until = frame + TAP_BLOCK
		_raise_block()
	elif pressed & ATTACK_BITS and stamina < ATTACK_COST:
		tired_presses += 1
	elif pressed & Bits.SPECIAL and _can_use(Stats.SPECIAL):
		_begin_move(Stats.SPECIAL, pressed)
	elif pressed & Bits.HEAVY and _can_use(Stats.HEAVY):
		_begin_move(Stats.HEAVY, pressed)
	elif pressed & Bits.LIGHT and _can_use(Stats.LIGHT):
		_begin_move(Stats.LIGHT, pressed)


func _can_block() -> bool:
	return grounded and block_lockout == 0 and stamina >= STAMINA_MIN_TO_BLOCK


func _raise_block() -> void:
	# The press that asked for this is dealt with.
	for i in range(queued.size() - 1, -1, -1):
		if queued[i] & Bits.BLOCK:
			queued.remove_at(i)
			queued_at.remove_at(i)
	_end_move()
	fsm.transition_to(Fsm.State.BLOCK, frame)
	if frame - blocked_at > PARRY_REST:
		parry_until = frame + PARRY_WINDOW
	blocked_at = frame


# The tail end of an attack, once it can no longer hit.
func in_recovery() -> bool:
	return (fsm.state == Fsm.State.ATTACK and sky_phase == SkyPhase.NONE
		and state_frame() >= current_move().active_end)


func can_parry() -> bool:
	return fsm.state == Fsm.State.BLOCK and frame < parry_until


# Our attack was parried: shoved away (way is -1 or 1) and briefly stunned.
func be_parried(way: int) -> void:
	_end_move()
	hitstun = PARRY_STUN
	shoved = true
	fsm.restart(Fsm.State.HITSTUN, frame)
	velocity.x = Stats.to_fx(PARRY_PUSH) * way
	velocity.y = mini(velocity.y, 0)


func _can_use(index: int) -> bool:
	var move: Resource = stats.moves[index]
	if move.ground_only and not grounded:
		return false
	if move.throws and boomerang.live:
		return false
	return not (move.once_per_air and air_special_used)


func _begin_move(index: int, bits: int) -> void:
	var move: Resource = stats.moves[index]
	move_index = index
	last_hit_frame = -1
	attacks_started += 1
	stamina -= ATTACK_COST
	if move.once_per_air:
		air_special_used = true
	fsm.restart(Fsm.State.ATTACK, frame)
	if move.sky_drop:
		_enter_sky(SkyPhase.WINDUP)

	# Aim is baked in at the press, so facing is locked for the swing.
	move_damage = move.damage
	move_offset = Vector2i(move.offset_px.x * facing, move.offset_px.y)
	move_angle = move.angle_degrees if facing > 0 else 180 - move.angle_degrees
	move_aim = Vector2i.ZERO
	if not move.aimable:
		return
	var ax: int = Bits.axis_x(bits)
	var ay: int = Bits.axis_y(bits)
	if not grounded:
		move_damage += AERIAL_BONUS_DAMAGE
	elif ay == 0:
		return                              # straight ahead, as designed
	elif ay > 0:
		ax = facing                         # the floor is in the way of straight down
	if ax == 0 and ay == 0:
		return
	move_aim = Vector2i(ax, ay)
	move_offset = aim_offset(ax, ay, move.reach_px)
	move_angle = aim_angle(ax, ay)
	if grounded and ay < 0:
		move_offset.y -= HIGH_REACH
	elif grounded:
		# Skims along the ground instead of launching into it.
		move_angle = LOW_ANGLE if facing > 0 else 180 - LOW_ANGLE


func _throw(move: Resource) -> void:
	var way: Vector2i = move_aim if move_aim != Vector2i.ZERO else Vector2i(facing, 0)
	boomerang.throw(move, fixed_position_x + way.x * 10 * FX_ONE,
		fixed_position_y - 6 * FX_ONE, way, move_damage, attacks_started)

func _end_move() -> void:
	move_index = -1
	last_hit_frame = -1
	_enter_sky(SkyPhase.NONE)


func _enter_sky(phase: int) -> void:
	sky_phase = phase
	sky_since = frame


# Returns this tick's velocity.
func _tick_sky_drop(move: Resource, move_x: int, pressed: int) -> Vector2i:
	var held: int = frame - sky_since
	if sky_phase == SkyPhase.WINDUP and held >= move.startup:
		_enter_sky(SkyPhase.RISE)
	elif sky_phase == SkyPhase.RISE and py() <= SKY_Y:
		_enter_sky(SkyPhase.HANG)
	elif sky_phase == SkyPhase.HANG and (held >= SKY_HANG_MAX or pressed & Bits.SPECIAL):
		_enter_sky(SkyPhase.DROP)
	elif sky_phase == SkyPhase.DROP and grounded:
		_enter_sky(SkyPhase.LAND)
	elif sky_phase == SkyPhase.LAND and held >= SKY_LAND_LAG:
		_settle()

	match sky_phase:
		SkyPhase.RISE:
			return Vector2i(0, -Stats.to_fx(SKY_RISE))
		SkyPhase.HANG:
			var next: int = px() + move_x * SKY_STEER / 100
			if next < SKY_EDGE or next > VIEW_WIDTH - SKY_EDGE:
				move_x = 0
			return Vector2i(Stats.to_fx(SKY_STEER) * move_x, 0)
		SkyPhase.DROP:
			return Vector2i(0, Stats.to_fx(SKY_FALL))
	return Vector2i(0, _gravity_fx)


# False while nothing can touch this fighter.
func hittable() -> bool:
	return invuln == 0 and not is_ko() and sky_phase != SkyPhase.RISE and sky_phase != SkyPhase.HANG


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
	if sky_phase != SkyPhase.NONE:
		return sky_phase == SkyPhase.DROP and last_hit_frame < 0
	var move: Resource = stats.moves[move_index]
	if move.throws:
		return false                        # the boomerang does the hitting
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


func _end_combo() -> void:
	combo_attacks = 0
	combo_hits = 0
	combo_quiet = 0
	combo_last_attack = -1


# attack_id tells repeated hits of one attack from separate attacks.
func apply_hit(move: Resource, damage: int, angle: int, attack_id: int = 0) -> void:
	var blocked: bool = fsm.state == Fsm.State.BLOCK
	if blocked:
		damage = 0 if move.throws else maxi(1, damage / BLOCK_DAMAGE_DIVISOR)
	health = maxi(0, health - damage)

	var milli: int = Kb.launch_milli(hurt_pct(), move.damage,
		move.knockback_scale_pct, move.base_knockback)
	var speed: int = Kb.speed_fx(milli, stats.weight_pct)
	hitstun = Kb.hitstun(milli)
	if not blocked:
		hitstun = maxi(1, hitstun * maxi(COMBO_STUN_MIN_PCT, 100 - combo_hits * COMBO_STUN_LOSS_PCT) / 100)
		combo_hits += 1
		combo_quiet = 0
		if attack_id != combo_last_attack:
			combo_last_attack = attack_id
			combo_attacks += 1
		if combo_attacks >= COMBO_MAX:
			invuln = hitstun + COMBO_ESCAPE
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
		if move.poison > 0:
			poison = move.poison
		if move.dizzy > 0:
			dizzy = move.dizzy

	if health == 0:
		_end_move()
		hitstun = 0
		poison = 0
		dizzy = 0
		queued.clear()
		queued_at.clear()
		falls += 1
		fsm.restart(Fsm.State.KO, frame)

	var radians: int = SGFixed.deg_to_rad(angle * FX_ONE)
	velocity.x = SGFixed.mul(SGFixed.cos(radians), speed)
	velocity.y = -SGFixed.mul(SGFixed.sin(radians), speed)

	shoved = false
	hits_taken += 1
	last_hit_damage = damage
	last_hit_blocked = blocked
	last_hit_move = move
	last_hit_crit = false               # FightManager says otherwise


# Fingerprint of everything the sim depends on. Equal hashes on two runs
# mean they have not diverged.
func state_hash() -> int:
	return hash([fixed_position_x, fixed_position_y, velocity.x, velocity.y,
		fsm.state, fsm.entered_on_frame, health, falls, combo_attacks, combo_hits, combo_quiet, combo_last_attack, facing, jumps_used,
		hitstun, invuln, stamina, block_lockout, move_index, last_hit_frame,
		poison, sky_phase, sky_since, regen_wait, queued, queued_at, block_until, dizzy, parry_until, shoved, blocked_at, boomerang.state()])

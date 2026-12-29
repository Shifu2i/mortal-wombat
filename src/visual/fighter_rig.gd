class_name FighterRig
extends Node2D

# Draws and animates one fighter by watching its simulation state. The
# dependency is one-way: the sim does not know rigs exist, so nothing
# here can affect a match, and floats and delta are fine.
#
# Subclasses build the parts in _build() and may override the _pose_*
# hooks. The origin is the point between the feet and +x is forward.

const Fsm := preload("res://src/combat/state_machine.gd")
const Part := preload("res://src/visual/rig_part.gd")
const Fighter := preload("res://src/characters/character_base.gd")
const Settings := preload("res://src/ui/settings.gd")
const Fx := preload("res://src/fx/fx_layer.gd")

var fighter: Fighter = null
var height: float = 40.0
var stride: float = 0.16            # leg phase per px travelled
var tint: Color = Color.WHITE

var body: Part = null
var head: Part = null
var leg_back: Part = null
var leg_front: Part = null
var arm: Part = null                # optional
var tail: Part = null               # optional
var jaw: Part = null                # optional, child of head

var _parts: Array[Part] = []
var _t: float = 0.0
var _phase: float = 0.0
var _face: float = 1.0              # eased facing of the body as a whole
var _seen_facing: int = 1
var _spin_way: float = 1.0
var _spin: float = 0.0
var _lean: float = 0.0              # target set by the pose
var _lean_now: float = 0.0          # eased, like the parts
var _squash: float = 0.0            # + squashed, - stretched; springs to 0
var _squash_v: float = 0.0
var _flash: float = 0.0
var _was_grounded: bool = true
var _seen_hits: int = 0
var _seen_attack: int = 0
var _seen_walls: int = 0
var _seen_parries: int = 0
var _swung_attack: int = 0
var _was_ko: bool = false
var _dust_t: float = 0.0
var _bubble_t: float = 0.0
var _bubbles: int = 0
var _seen_sky: int = 0


func attach(p_fighter: Fighter) -> void:
	fighter = p_fighter
	height = fighter.stats.half_h * 2.0
	position = Vector2(0, fighter.stats.half_h)
	_seen_facing = fighter.facing
	_seen_hits = fighter.hits_taken
	_seen_attack = fighter.attacks_started
	_seen_parries = fighter.parries
	_swung_attack = _seen_attack
	_build()
	# The head looks first, the body follows and the tail swings in last.
	head.yaw_speed = 19.0
	head.min_width = 0.5
	if tail != null:
		tail.yaw_speed = 11.0
		tail.min_width = 0.4
	_face_now(fighter.facing)


func _face_now(way: float) -> void:
	_face = way
	for p in _parts:
		if p.get_parent() == self:
			p.yaw = way


func part(at: Vector2, parent: Node2D = null) -> Part:
	var p: Part = Part.new()
	p.start_at(at)
	(parent if parent != null else self).add_child(p)
	_parts.append(p)
	return p


func _build() -> void:
	pass


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_react(delta)

	for p in _parts:
		p.clear_pose()
	_lean = 0.0
	var spinning: bool = false
	var snap: float = 1.0 - exp(-22.0 * delta)
	var blocking: bool = false

	match fighter.fsm.state:
		Fsm.State.IDLE:
			_pose_idle()
		Fsm.State.RUN:
			_phase += absf(fighter.velocity.x / 65536.0) * stride * delta * 60.0
			_pose_run(sin(_phase * TAU * 0.5), _phase)
		Fsm.State.JUMP_RISE:
			_pose_air(-1.0)
		Fsm.State.FALL:
			_pose_air(1.0)
		Fsm.State.BLOCK:
			blocking = true
			snap = 1.0                      # the block is instant, so look it
			_pose_block()
		Fsm.State.HITSTUN:
			_pose_hurt()
		Fsm.State.KO:
			_pose_hurt()
			# Topple onto the back and stay there.
			_lean = -1.45 * minf(1.0, fighter.state_frame() / 14.0)
		Fsm.State.ATTACK:
			var move: Resource = fighter.current_move()
			if move != null:
				var f: float = fighter.state_frame()
				# windup 0..1, strike 1 while live then easing out.
				var windup: float = clampf(f / maxf(move.startup, 1.0), 0.0, 1.0)
				var strike: float = 0.0
				if f >= move.startup:
					strike = 1.0 - clampf((f - move.active_end) / maxf(move.total - move.active_end, 1.0), 0.0, 1.0)
				snap = 1.0 - exp(-55.0 * delta)
				if move.anim == &"spin":
					spinning = f >= move.startup and f < move.active_end + 2
				_pose_attack(move.anim, windup, strike)
				if fighter.grounded:
					# Rear back to reach up, crouch into a low one.
					_lean += fighter.move_aim.y * 0.16 * strike

	_lean_now = lerpf(_lean_now, _lean, snap)
	_turn_round(delta, blocking)
	for p in _parts:
		p.settle(snap)
	_place(delta, spinning, blocking)


func _turn_round(delta: float, blocking: bool) -> void:
	# Blocking turns the armoured end toward trouble.
	var want: float = -fighter.facing if blocking and _turns_to_block() else fighter.facing
	# The sim has already turned, so hurry when a hit or a block is coming.
	var hurry: float = 10.0 if blocking else 2.0 if fighter.fsm.state == Fsm.State.ATTACK else 1.0
	_face = move_toward(_face, want, delta * 14.0 * hurry)
	for p in _parts:
		if p.get_parent() == self:
			p.yaw = move_toward(p.yaw, want, delta * p.yaw_speed * hurry)


# Whole-body transform: squash about the feet, spin about
# the middle.
func _place(delta: float, spinning: bool, blocking: bool) -> void:
	if spinning:
		_spin_way = fighter.facing
		_spin += delta * 22.0
	else:
		# Finish the current turn the short way rather than unwinding.
		_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-25.0 * delta))
	_squash_v += (-_squash * 420.0 - _squash_v * 24.0) * delta
	_squash += _squash_v * delta

	scale = Vector2(1.0 + _squash, 1.0 - _squash)
	# The lean swings through upright as the body comes round.
	var lean: float = _lean_now * sin(_face * PI * 0.5)
	var angle: float = _spin * _spin_way + lean
	if _spins_lengthwise():
		# Turning about the nose-to-tail axis looks like a vertical flip.
		scale.y *= cos(_spin)
		angle = lean
		var mid: float = height * 0.42
		position = Vector2(0, fighter.stats.half_h - mid * (1.0 - cos(_spin)))
		rotation = angle
		_tint_body(blocking)
		return
	rotation = angle
	var middle: Vector2 = Vector2(0, -height * 0.5) if spinning or absf(_spin) > 0.05 else Vector2.ZERO
	position = Vector2(0, fighter.stats.half_h) + middle - middle.rotated(angle)
	_tint_body(blocking)


func _tint_body(blocking: bool) -> void:
	var c: Color = tint
	if _flash > 0.0:
		c = Color(2.6, 2.4, 2.2)
	elif blocking:
		c = tint * Color(0.72, 0.88, 1.15)
	elif fighter.poison > 0:
		c = tint * Color(0.78, 1.12, 0.66).lerp(Color.WHITE, 0.35 + 0.35 * sin(_t * 7.0))
	if _flash <= 0.0 and (fighter.invuln > 0 or (fighter.is_ko() and fighter.state_frame() > 50)) and fmod(_t, 0.16) < 0.08:
		c.a = 0.35
	modulate = c


# Turn state changes into effects.
func _react(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	var feet: Vector2 = fighter.position + Vector2(0, fighter.stats.half_h)
	var fx: Fx = Fx.current

	if _was_ko and not fighter.is_ko():
		_spin = 0.0
		_squash = 0.0
		_seen_facing = fighter.facing
		_lean_now = 0.0
		_face_now(fighter.facing)
	_was_ko = fighter.is_ko()
	if fighter.grounded != _was_grounded:
		_was_grounded = fighter.grounded
		_squash = 0.0
		_squash_v = 5.5 if fighter.grounded else -5.0
		if fx != null:
			fx.dust(feet, 0.0, 6 if fighter.grounded else 3)
	if fighter.facing != _seen_facing:
		_seen_facing = fighter.facing
		if fighter.grounded:
			# Dip into the turn and scuff the ground.
			_squash_v += 2.2
			if fx != null:
				fx.dust(feet, -fighter.facing, 2)
	if fighter.wall_hits != _seen_walls:
		_seen_walls = fighter.wall_hits
		_squash_v = -7.0
		if fx != null:
			fx.wall_hit(fighter.position)
	if fighter.parries != _seen_parries:
		_seen_parries = fighter.parries
		_squash_v = -4.0
		if fx != null:
			fx.parry(fighter.position + Vector2(fighter.facing * 12.0, -6))
	if fighter.hits_taken != _seen_hits:
		_seen_hits = fighter.hits_taken
		_flash = 0.07 if Settings.flashes else 0.0
		_squash_v = -6.0
		var heft: float = clampf(fighter.last_hit_damage / 10.0, 0.5, 2.0)
		if fx != null:
			fx.impact(fighter.position + Vector2(0, -4), heft, fighter.last_hit_blocked)
	if fighter.sky_phase != _seen_sky:
		_seen_sky = fighter.sky_phase
		if _seen_sky == Fighter.SkyPhase.RISE:
			_squash_v = -7.0
		elif _seen_sky == Fighter.SkyPhase.LAND:
			_squash_v = 11.0
			if fx != null:
				fx.slam(feet)
	if fighter.poison > 0 and fx != null:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble_t = 0.13
			_bubbles += 1
			fx.bubble(fighter.position + Vector2(0, -fighter.stats.half_h * 0.6), _bubbles)
	if fighter.move_index >= 0:
		var move: Resource = fighter.current_move()
		if fighter.attacks_started != _seen_attack:
			_seen_attack = fighter.attacks_started
			_squash_v = 2.5
		if fighter.state_frame() >= move.startup and _swung_attack != _seen_attack:
			_swung_attack = _seen_attack
			_squash_v = -3.0
			if fx != null and move.drive_x == 0 and not move.sky_drop:
				fx.swoosh(fighter.position, Vector2(fighter.move_offset), move.size_px.y)
		if move.drive_x != 0 and fighter.grounded:
			_dust_t -= delta
			if _dust_t <= 0.0 and fx != null:
				_dust_t = 0.07
				fx.dust(feet, -fighter.facing, 2)


func _turns_to_block() -> bool:
	return false


func _spins_lengthwise() -> bool:
	return false


# --- default poses, shared by anything with two legs, a body and a head ---

func _pose_idle() -> void:
	var breath: float = sin(_t * 3.2)
	body.stretch = Vector2(1.0 - breath * 0.015, 1.0 + breath * 0.03)
	head.offset.y = -breath * 0.8
	head.turn = sin(_t * 1.6) * 0.04
	if tail != null:
		tail.turn = sin(_t * 2.1) * 0.10
	if arm != null:
		arm.turn = breath * 0.08


func _pose_run(swing: float, _p: float) -> void:
	leg_front.turn = -swing * 0.75
	leg_back.turn = swing * 0.75
	leg_front.offset.y = -maxf(0.0, swing) * 2.5
	leg_back.offset.y = -maxf(0.0, -swing) * 2.5
	var bob: float = absf(swing)
	body.offset.y = -bob * 1.6
	head.offset.y = -bob * 2.2
	head.turn = 0.06 + swing * 0.05
	_lean = 0.09
	if tail != null:
		tail.turn = swing * 0.18
	if arm != null:
		arm.turn = swing * 0.6


# way: -1 rising, +1 falling.
func _pose_air(way: float) -> void:
	leg_front.turn = -0.5 if way < 0.0 else -0.2
	leg_back.turn = 0.7 if way < 0.0 else 0.25
	leg_front.offset.y = -2.0
	head.turn = -0.16 * -way
	_lean = 0.06 * -way
	if tail != null:
		tail.turn = 0.3 * way
	if arm != null:
		arm.turn = -0.9 * way


func _pose_block() -> void:
	body.stretch = Vector2(1.08, 0.92)
	head.offset = Vector2(-3, 5)
	head.turn = 0.35
	leg_front.turn = -0.15
	leg_back.turn = 0.15
	if arm != null:
		arm.turn = -1.1


func _pose_hurt() -> void:
	var shake: float = sin(_t * 60.0) * minf(fighter.hitstun, 12.0) * 0.012
	_lean = -0.32 + shake
	head.turn = -0.4
	leg_front.turn = -0.7
	leg_back.turn = 0.5
	if tail != null:
		tail.turn = -0.5
	if arm != null:
		arm.turn = -1.6
	if jaw != null:
		jaw.turn = 0.4


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	match anim:
		&"bite":
			var aim: float = _aim_tilt()
			head.offset = Vector2(-3.0 * windup, 0).lerp(Vector2(7.0, 1.0), strike)
			head.turn = lerpf(-0.3 * windup, 0.12 + aim, strike)
			if jaw != null:
				# Open on the windup, shut on the strike.
				jaw.turn = 0.75 * windup * (1.0 - strike)
			_lean = lerpf(-0.10 * windup, 0.16, strike)
		&"kick":
			leg_front.offset = Vector2(0, -3).lerp(Vector2(6, -7), strike)
			leg_front.turn = lerpf(0.7 * windup, -1.45 + _aim_tilt(), strike)
			_lean = lerpf(0.08 * windup, -0.24, strike)
			head.turn = 0.18 * strike
		&"spin":
			# Curl up.
			head.offset = Vector2(-5, 6) * windup
			head.turn = 0.7 * windup
			leg_front.offset.y = -5.0 * windup
			leg_back.offset.y = -5.0 * windup


# Extra rotation for strikes aimed up or down.
func _aim_tilt() -> float:
	return fighter.move_aim.y * (0.8 if fighter.move_aim.x != 0 else 1.1)

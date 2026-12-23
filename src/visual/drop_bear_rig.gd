class_name DropBearRig
extends "res://src/visual/fighter_rig.gd"

# A koala gone wrong: huge ragged ears, fangs, red eyes, climbing arms.

const FUR_HI: Color = Color(0.66, 0.69, 0.76)
const FUR: Color = Color(0.45, 0.48, 0.57)
const FUR_LO: Color = Color(0.25, 0.27, 0.36)
const WHITE_FUR: Color = Color(0.93, 0.93, 0.92)
const PINK: Color = Color(0.80, 0.50, 0.56)
const FANG: Color = Color(0.99, 0.97, 0.88)
const DARK: Color = Color(0.10, 0.09, 0.12)
const EYE: Color = Color(1.0, 0.22, 0.14)
const GORE: Color = Color(0.45, 0.10, 0.14)

var arm_back: Part = null


func _build() -> void:
	stride = 0.14
	arm_back = part(Vector2(5, -20))
	_arm(arm_back, FUR, FUR_LO)
	leg_back = part(Vector2(-4, -7))
	_leg(leg_back, FUR, FUR_LO)

	body = part(Vector2(-1, -4))
	body.shape([Vector2(-7, 1), Vector2(-11, -4), Vector2(-11.5, -11), Vector2(-9, -18), Vector2(-3, -22),
		Vector2(4, -21), Vector2(8, -15), Vector2(9, -7), Vector2(7, 0), Vector2(1, 2)], FUR_HI, FUR_LO)
	body.shape([Vector2(3, -19), Vector2(7, -15), Vector2(8, -7), Vector2(5.6, -1), Vector2(1.6, -3),
		Vector2(2.6, -7), Vector2(0, -10), Vector2(2.4, -13)], WHITE_FUR, FUR_HI, false)
	body.shape([Vector2(-10, -11), Vector2(-6, -10), Vector2(-9.6, -8)], FUR_LO, FUR_LO, false)
	body.shape([Vector2(-9.6, -6), Vector2(-5.4, -5.4), Vector2(-8.8, -3.2)], FUR_LO, FUR_LO, false)

	leg_front = part(Vector2(4, -7))
	_leg(leg_front, FUR_HI, FUR)

	head = part(Vector2(3, -24))
	_ear(-10.5, -10.0, FUR, FUR_LO)
	_ear(-1.5, -14.5, FUR_HI, FUR)
	jaw = part(Vector2(4, 2), head)
	jaw.shape([Vector2(-5, -2), Vector2(6.6, -2), Vector2(6, 2.6), Vector2(2, 4.6), Vector2(-3, 3.4)], WHITE_FUR, FUR)
	jaw.shape([Vector2(-2, -1.8), Vector2(5.6, -1.8), Vector2(4.6, 1.2), Vector2(-1, 1.2)], GORE, GORE, false)
	jaw.shape([Vector2(3.4, 1), Vector2(4.4, -2.4), Vector2(5.4, 1)], FANG, FANG, false)
	jaw.show_behind_parent = true
	head.shape([Vector2(-9, 1), Vector2(-10, -4), Vector2(-7.4, -9.6), Vector2(-1, -12), Vector2(6, -10.6),
		Vector2(10, -6), Vector2(11, -1), Vector2(8.6, 3), Vector2(0, 4.4), Vector2(-6, 4)], FUR_HI, FUR)
	# Pale muzzle, slab of a nose.
	head.shape([Vector2(2, -1), Vector2(6, -3), Vector2(10.6, -1), Vector2(8.6, 2.8), Vector2(2, 3.6)], WHITE_FUR, WHITE_FUR.darkened(0.12), false)
	head.shape([Vector2(6.8, -7.4), Vector2(11, -6.4), Vector2(12.4, -2.4), Vector2(11, 0.4), Vector2(7.4, 0), Vector2(6, -3.6)], DARK.lightened(0.16), DARK)
	head.blob(9, -5.4, 1.0, 0.9, Color(0.5, 0.5, 0.58), Color(0.4, 0.4, 0.48), false)
	head.shape([Vector2(3, 2.4), Vector2(5.4, 2.4), Vector2(4.2, 7.4)], FANG, FANG)
	head.shape([Vector2(7, 1.8), Vector2(9.4, 1.4), Vector2(8.6, 6.4)], FANG, FANG)
	head.blob(2.6, -5, 2.6, 2.2, DARK, DARK, false)
	head.blob(3, -4.8, 1.6, 1.4, EYE, EYE.lightened(0.25), false)
	head.shape([Vector2(-1.4, -9.4), Vector2(6, -7), Vector2(5.6, -5.6), Vector2(-1.4, -7.4)], FUR_LO, FUR_LO, false)

	arm = part(Vector2(2, -19))
	_arm(arm, FUR_HI, FUR)


# Round, tufted, and the biggest thing on its head.
func _ear(x: float, y: float, top: Color, low: Color) -> void:
	var rim: PackedVector2Array = PackedVector2Array()
	for i in 16:
		var a: float = TAU * i / 16.0
		var r: float = 7.0 if i % 2 == 0 else 5.8
		rim.append(Vector2(x + cos(a) * r, y + sin(a) * r))
	head.shape(rim, top, low)
	head.blob(x + 0.8, y + 0.6, 3.6, 3.8, PINK, PINK.darkened(0.3), false)


func _leg(p: Part, top: Color, low: Color) -> void:
	p.blob(0, 0, 5.2, 5, top, low)
	p.shape([Vector2(-3.4, 2), Vector2(4, 2), Vector2(7.6, 5), Vector2(7.6, 7), Vector2(-3.4, 7)], low, low.darkened(0.25))
	for i in 2:
		p.shape([Vector2(5 + i * 2, 5), Vector2(8.6 + i * 1.6, 7), Vector2(5 + i * 2, 7)], FANG, FANG, false)


func _arm(p: Part, top: Color, low: Color) -> void:
	for i in 3:
		var y: float = 7.4 + i * 2.0
		p.shape([Vector2(9.4 - i * 1.6, y), Vector2(16.4 - i * 2.4, y + 3.4), Vector2(8.4 - i * 1.6, y + 2.4)], DARK.lightened(0.25), DARK)
	p.shape([Vector2(-3, -2.4), Vector2(2.4, -3.2), Vector2(8, 2.4), Vector2(11.4, 7), Vector2(10, 11),
		Vector2(5.4, 11.4), Vector2(1, 6.6), Vector2(-3, 2.6)], top, low)


func _pose_idle() -> void:
	super()
	# Twitchy: the head snaps round every so often.
	var twitch: float = maxf(0.0, sin(_t * 2.3) - 0.93) * 14.0
	head.turn += twitch * 0.16
	arm.turn = sin(_t * 3.2) * 0.10
	arm_back.turn = -sin(_t * 3.2 + 0.6) * 0.12
	jaw.turn = 0.08 + twitch * 0.3


func _pose_run(swing: float, p: float) -> void:
	super(swing, p)
	# Knuckles nearly on the ground.
	_lean = 0.26
	head.turn = -0.16
	arm.turn = swing * 0.8 + 0.1
	arm_back.turn = -swing * 0.8 + 0.1


func _pose_air(way: float) -> void:
	super(way)
	arm.turn = -1.7
	arm_back.turn = -2.0
	jaw.turn = 0.3


func _pose_block() -> void:
	super()
	arm.offset = Vector2(2, -3)
	arm.turn = -1.5
	arm_back.offset = Vector2(4, -1)
	arm_back.turn = -1.1
	head.offset = Vector2(-3, 4)


func _pose_hurt() -> void:
	super()
	arm.turn = -1.8
	arm_back.turn = -2.2


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	match anim:
		&"claw":
			arm.offset = Vector2(-3.0 * windup, -2.0 * windup).lerp(Vector2(7, 0), strike)
			arm.turn = lerpf(-2.4 * windup, -0.35 + _aim_tilt(), strike)
			arm.stretch.x = 1.0 + 0.25 * strike
			arm_back.turn = 0.5 * strike
			_lean = lerpf(-0.14 * windup, 0.2, strike)
			jaw.turn = 0.3 * strike
		&"sky":
			_pose_sky()
		_:
			super(anim, windup, strike)
			arm.turn = lerpf(-0.6 * windup, 0.8, strike)
			arm_back.turn = lerpf(-0.8 * windup, 0.6, strike)
			jaw.turn = 1.0 * windup * (1.0 - strike)


func _pose_sky() -> void:
	match fighter.sky_phase:
		Fighter.SkyPhase.WINDUP:
			body.offset.y = 3.0
			head.offset.y = 5.0
			head.turn = -0.4
			arm.turn = 0.7
			arm_back.turn = 0.7
		Fighter.SkyPhase.RISE, Fighter.SkyPhase.HANG:
			# Hand over hand up a tree that is not there.
			var climb: float = sin(_t * 26.0)
			arm.turn = -2.0 + climb * 0.5
			arm_back.turn = -2.0 - climb * 0.5
			leg_front.turn = 0.5
			leg_back.turn = 0.8
		Fighter.SkyPhase.DROP:
			# Spreadeagled, claws and fangs first.
			_lean = 0.55
			arm.turn = -0.9 + sin(_t * 40.0) * 0.06
			arm_back.turn = -1.7
			leg_front.turn = 0.9
			leg_back.turn = 1.3
			head.turn = 0.2
			jaw.turn = 0.8
		Fighter.SkyPhase.LAND:
			body.offset.y = 3.0
			head.offset = Vector2(2, 6)
			head.turn = 0.3
			arm.turn = 0.5
			arm_back.turn = 0.2

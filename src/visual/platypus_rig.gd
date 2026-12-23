class_name PlatypusRig
extends "res://src/visual/fighter_rig.gd"

# Low and sleek: broad bill, paddle tail, and a venom spur on each ankle.

const FUR_HI: Color = Color(0.45, 0.33, 0.42)
const FUR: Color = Color(0.31, 0.21, 0.30)
const FUR_LO: Color = Color(0.18, 0.12, 0.20)
const BELLY: Color = Color(0.80, 0.66, 0.60)
const BILL_HI: Color = Color(0.42, 0.55, 0.66)
const BILL: Color = Color(0.24, 0.33, 0.46)
const WEB: Color = Color(0.95, 0.62, 0.24)
const WEB_LO: Color = Color(0.70, 0.38, 0.14)
const VENOM: Color = Color(0.72, 1.0, 0.28)
const DARK: Color = Color(0.09, 0.07, 0.10)

var arm_back: Part = null


func _build() -> void:
	stride = 0.15
	tail = part(Vector2(-10, -9))
	tail.shape([Vector2(3, -4), Vector2(-5, -5.4), Vector2(-14, -4.6), Vector2(-19, -1), Vector2(-18.4, 3),
		Vector2(-12, 5.4), Vector2(-4, 5), Vector2(3, 4)], FUR_HI, FUR_LO)
	for i in 3:
		var x: float = -4.0 - i * 4.4
		tail.shape([Vector2(x, -3.4), Vector2(x + 1, -3.4), Vector2(x - 1.6, 3.4), Vector2(x - 2.6, 3.4)], FUR_LO, FUR_LO, false)

	arm_back = part(Vector2(8, -11))
	_web(arm_back, WEB_LO)
	leg_back = part(Vector2(-7, -7))
	_leg(leg_back, FUR, FUR_LO)

	body = part(Vector2(-1, -5))
	body.shape([Vector2(-10, 1), Vector2(-13, -4), Vector2(-12, -10), Vector2(-6, -14.6), Vector2(2, -17),
		Vector2(9, -16), Vector2(12, -10), Vector2(11, -3), Vector2(6, 2), Vector2(-3, 3)], FUR_HI, FUR_LO)
	body.shape([Vector2(9, -12), Vector2(11.4, -8), Vector2(10, -2.6), Vector2(5, 1.4), Vector2(-3, 1.8), Vector2(2, -4)], BELLY, BELLY.darkened(0.25), false)
	body.shape([Vector2(-8, -11), Vector2(-1, -14.6), Vector2(5, -15), Vector2(-2, -11.6)], FUR_HI.lightened(0.2), FUR_HI, false)

	leg_front = part(Vector2(1, -7))
	_leg(leg_front, FUR_HI, FUR)

	head = part(Vector2(8, -18))
	jaw = part(Vector2(5, 0), head)
	jaw.shape([Vector2(-3, -1), Vector2(12, -0.4), Vector2(14, 1), Vector2(10, 3), Vector2(-1, 2.6)], WEB, WEB_LO)
	jaw.show_behind_parent = true
	head.shape([Vector2(-7, 2), Vector2(-8, -3), Vector2(-5, -8), Vector2(0, -9.6), Vector2(5, -7.6),
		Vector2(8, -3), Vector2(7, 2), Vector2(0, 4)], FUR_HI, FUR)
	# The bill, with a shield where it meets the face.
	head.shape([Vector2(4, -4.6), Vector2(9, -4), Vector2(16, -3), Vector2(20.4, -1.6), Vector2(20.6, 0.4),
		Vector2(16, 1.6), Vector2(8, 1.8), Vector2(4, 2)], BILL_HI, BILL)
	head.shape([Vector2(3.4, -6.2), Vector2(6.8, -5), Vector2(7, 2.4), Vector2(4, 3)], BILL_HI, BILL)
	head.blob(16, -1.8, 0.8, 0.6, DARK, DARK, false)
	head.blob(0.6, -4.4, 2.6, 2.4, BELLY, BELLY, false)
	head.blob(1.2, -4.2, 1.6, 1.8, DARK, DARK, false)
	head.blob(1.8, -5, 0.6, 0.6, Color.WHITE, Color.WHITE, false)
	head.shape([Vector2(-2, -7.6), Vector2(4, -6.4), Vector2(3.8, -5.2), Vector2(-2, -6.2)], FUR_LO, FUR_LO, false)

	arm = part(Vector2(5, -11))
	_web(arm, WEB)


# Hind leg, with the spur glowing at the ankle.
func _leg(p: Part, top: Color, low: Color) -> void:
	p.shape([Vector2(-3, 4), Vector2(3, 4), Vector2(11, 5.4), Vector2(9.4, 6.2), Vector2(10.4, 7), Vector2(-4, 7)], WEB, WEB_LO)
	p.shape([Vector2(-3, 3), Vector2(-9, 0.6), Vector2(-4, 5.4)], VENOM, VENOM.darkened(0.3))
	p.blob(0, 0, 5.4, 4.8, top, low)


func _web(p: Part, c: Color) -> void:
	p.shape([Vector2(-2, -2), Vector2(3, -1.6), Vector2(5, 3), Vector2(1, 4)], FUR, FUR_LO)
	p.shape([Vector2(2, 1), Vector2(7, 1), Vector2(12, 3.4), Vector2(9.8, 5), Vector2(11, 7.6), Vector2(7.4, 7), Vector2(5.6, 9), Vector2(1.6, 4.6)], c, c.darkened(0.3))


func _pose_idle() -> void:
	super()
	tail.turn = 0.12 + sin(_t * 2.6) * 0.12
	arm.turn = sin(_t * 3.2) * 0.1
	arm_back.turn = -sin(_t * 3.2) * 0.1
	# Clacks its bill now and then.
	jaw.turn = maxf(0.0, sin(_t * 1.7) - 0.8) * absf(sin(_t * 22.0)) * 1.2


# Slides along on its belly side to side, tail as a rudder.
func _pose_run(swing: float, p: float) -> void:
	super(swing, p)
	_lean = 0.10 + swing * 0.07
	tail.turn = -swing * 0.4
	arm.turn = swing * 0.8
	arm_back.turn = -swing * 0.8


func _pose_air(way: float) -> void:
	super(way)
	arm.turn = -0.8 - 0.5 * way
	arm_back.turn = -1.1 - 0.5 * way
	tail.turn = -0.35 * way


# Swings the paddle round in front.
func _pose_block() -> void:
	super()
	tail.offset = Vector2(24, -4)
	tail.turn = 1.45
	tail.stretch = Vector2(1.1, 1.3)
	head.offset = Vector2(-5, 3)
	head.turn = 0.1
	arm.turn = -0.9


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	match anim:
		&"tail":
			_lean = lerpf(0.14 * windup, -0.2, strike)
			tail.offset = Vector2(-2, 0).lerp(Vector2(20, -4), strike)
			tail.turn = lerpf(0.7 * windup, PI + 0.2 + _aim_tilt(), strike)
			tail.stretch = Vector2(1.0 + 0.35 * strike, 1.15)
			head.offset = Vector2(-6, 2) * strike
			head.turn = 0.25 * strike
		&"spur":
			# Rears back and rakes with both ankles, spurs leading.
			_lean = lerpf(0.12 * windup, -0.5, strike)
			body.offset.y = -4.0 * strike
			for leg: Part in [leg_front, leg_back]:
				leg.offset = Vector2(-3.0 * windup, 0).lerp(Vector2(9, -3), strike)
				leg.turn = lerpf(0.5 * windup, -2.5, strike)
				leg.stretch = Vector2.ONE * (1.0 + 0.35 * strike)
			head.turn = 0.35 * strike
			arm.turn = -1.4 * strike
			arm_back.turn = -1.6 * strike
			tail.turn = 0.75 * strike
		_:
			super(anim, windup, strike)
			head.offset.x += 3.0 * strike
			arm.turn = 0.8 * strike

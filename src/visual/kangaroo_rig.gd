class_name KangarooRig
extends "res://src/visual/fighter_rig.gd"

const FUR_HI: Color = Color(0.86, 0.55, 0.34)
const FUR: Color = Color(0.72, 0.41, 0.24)
const FUR_LO: Color = Color(0.48, 0.25, 0.16)
const CREAM: Color = Color(0.95, 0.80, 0.62)
const DARK: Color = Color(0.13, 0.08, 0.08)
const GLOVE: Color = Color(0.88, 0.20, 0.20)
const GLOVE_LO: Color = Color(0.58, 0.10, 0.14)

var arm_back: Part = null


func _build() -> void:
	stride = 0.05
	tail = part(Vector2(-5, -11))
	tail.shape([Vector2(2, -4), Vector2(-8, 1), Vector2(-17, 7), Vector2(-22, 7.5),
		Vector2(-22, 9.5), Vector2(-15, 11), Vector2(-5, 7), Vector2(2, 4)], FUR_HI, FUR_LO)

	arm_back = part(Vector2(4, -27))
	_glove(arm_back, FUR_LO)
	leg_back = part(Vector2(-3, -12))
	_leg(leg_back, FUR, FUR_LO)

	body = part(Vector2(-1, -8))
	body.shape([Vector2(-7, 0), Vector2(-9, -7), Vector2(-6, -15), Vector2(0, -23),
		Vector2(5, -24), Vector2(8, -18), Vector2(7, -8), Vector2(5, 0), Vector2(-1, 3)], FUR_HI, FUR_LO)
	body.shape([Vector2(4, -20), Vector2(7, -17), Vector2(6, -8), Vector2(3.5, -1), Vector2(0, -3),
		Vector2(1, -12)], CREAM, CREAM.darkened(0.2), false)
	body.shape([Vector2(0, -6), Vector2(6, -7), Vector2(5.5, -5.6), Vector2(0.5, -4.8)], FUR_LO, FUR_LO, false)

	leg_front = part(Vector2(1, -12))
	_leg(leg_front, FUR_HI, FUR)

	head = part(Vector2(4, -31))
	head.shape([Vector2(-3, -7), Vector2(-7, -17), Vector2(-2, -15), Vector2(1, -8)], FUR, FUR_LO)
	head.shape([Vector2(0, -8), Vector2(-1, -19), Vector2(4, -15), Vector2(4, -7)], FUR_HI, FUR)
	head.shape([Vector2(1, -9), Vector2(0.4, -16), Vector2(3, -14), Vector2(3, -8)], Color(0.92, 0.62, 0.55), Color(0.8, 0.5, 0.45), false)
	head.shape([Vector2(-4, 0), Vector2(-4, -6), Vector2(1, -9), Vector2(6, -7), Vector2(12, -3.4),
		Vector2(12, -0.4), Vector2(6, 1.6), Vector2(0, 3)], FUR_HI, FUR)
	head.shape([Vector2(6, -1), Vector2(12, -1.8), Vector2(12, -0.4), Vector2(6, 1.4)], CREAM, CREAM, false)
	head.blob(11.6, -3, 1.7, 1.4, DARK, DARK, false)
	head.blob(3.6, -4.6, 1.5, 1.8, DARK, DARK, false)
	head.blob(4.1, -5.3, 0.6, 0.6, Color.WHITE, Color.WHITE, false)

	arm = part(Vector2(4, -26))
	_glove(arm, FUR)


func _leg(p: Part, top: Color, low: Color) -> void:
	p.shape([Vector2(-2, 5), Vector2(3, 5), Vector2(3, 9), Vector2(13, 9.5), Vector2(13, 12), Vector2(-3, 12)], low, low.darkened(0.25))
	p.blob(0, 1, 6, 7, top, low)


func _glove(p: Part, sleeve: Color) -> void:
	p.shape([Vector2(-2, -1.5), Vector2(7, 1), Vector2(7, 4), Vector2(-2, 2)], sleeve, sleeve.darkened(0.2))
	p.blob(9.5, 2, 4, 3.8, GLOVE, GLOVE_LO)
	p.blob(8.6, 0.6, 1.4, 1.0, GLOVE.lightened(0.45), GLOVE.lightened(0.3), false)


func _pose_idle() -> void:
	super()
	# Boxer's shuffle.
	var b: float = sin(_t * 6.4)
	body.offset.y = -absf(b) * 1.2
	head.offset.y = -absf(b) * 1.5
	arm.offset = Vector2(b * 1.2, -absf(b))
	arm_back.offset = Vector2(-b * 1.2, -absf(b))


# Roos hop: both legs together, one arc per stride.
func _pose_run(_swing: float, p: float) -> void:
	var hop: float = absf(sin(p * PI))
	var drive: float = cos(p * TAU)
	var lift: float = -hop * 9.0
	for q: Part in [body, head, arm, arm_back, leg_front, leg_back, tail]:
		q.offset.y = lift
	leg_front.turn = drive * 0.55
	leg_back.turn = drive * 0.55 + 0.12
	tail.turn = -drive * 0.35
	head.turn = drive * 0.06
	arm.turn = -0.35 + drive * 0.2
	arm_back.turn = -0.35 - drive * 0.2
	_lean = 0.20


func _pose_block() -> void:
	super()
	arm.offset = Vector2(1, -5)
	arm_back.offset = Vector2(3, -2)
	arm_back.turn = -0.9


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	match anim:
		&"punch":
			# Alternate hands on consecutive jabs.
			var lead: Part = arm if fighter.attacks_started % 2 == 0 else arm_back
			lead.offset = Vector2(-4.0 * windup, 0).lerp(Vector2(9, -1), strike)
			lead.turn = lerpf(-0.4 * windup, _aim_tilt(), strike)
			lead.stretch.x = 1.0 + 0.35 * strike
			_lean = 0.14 * strike
			head.turn = 0.08 * strike
		&"kick":
			# Rear back on the tail and boot with both feet.
			for leg: Part in [leg_front, leg_back]:
				leg.offset = Vector2(-2.0 * windup, 0).lerp(Vector2(8, -6), strike)
				leg.turn = lerpf(0.4 * windup, -0.95 + _aim_tilt() * 0.6, strike)
			tail.turn = 0.15 * strike
			_lean = lerpf(-0.10 * windup, -0.22, strike)
			arm.turn = -0.8 * strike
		&"leap":
			_lean = lerpf(0.15 * windup, -0.15, strike)
			body.offset.y = 4.0 * windup * (1.0 - strike)
			head.offset.y = 5.0 * windup * (1.0 - strike)
			leg_front.offset = Vector2(5, 1) * strike
			leg_front.turn = lerpf(0.3 * windup, -0.35, strike)
			leg_back.turn = lerpf(0.3 * windup, 0.3, strike)
			tail.turn = 0.6 * strike
			arm.turn = -1.6 * strike
			arm_back.turn = -1.9 * strike

class_name DougRig
extends "res://src/visual/fighter_rig.gd"

# Big grin, bigger hair. Plum pocket tee, dark cords, gold hoop.

const SKIN_HI: Color = Color(0.85, 0.60, 0.44)
const SKIN: Color = Color(0.71, 0.46, 0.33)
const SKIN_LO: Color = Color(0.50, 0.30, 0.22)
const HAIR_HI: Color = Color(0.27, 0.19, 0.18)
const HAIR: Color = Color(0.14, 0.10, 0.11)
const HAIR_LO: Color = Color(0.08, 0.05, 0.07)
const TEE_HI: Color = Color(0.45, 0.33, 0.40)
const TEE: Color = Color(0.32, 0.23, 0.29)
const TEE_LO: Color = Color(0.21, 0.14, 0.19)
const CORD_HI: Color = Color(0.36, 0.37, 0.31)
const CORD: Color = Color(0.23, 0.24, 0.21)
const SLIPPER_HI: Color = Color(0.44, 0.48, 0.56)
const SLIPPER: Color = Color(0.29, 0.32, 0.39)
const TEETH: Color = Color(1.0, 0.98, 0.93)
const GOLD: Color = Color(1.0, 0.80, 0.30)
const LIP: Color = Color(0.72, 0.38, 0.36)
const DARK: Color = Color(0.09, 0.06, 0.07)

var arm_back: Part = null
var hair: Part = null                       # the long part, behind the head


func _build() -> void:
	stride = 0.11
	arm_back = part(Vector2(3, -25))
	_arm(arm_back, SKIN, SKIN_LO, TEE)
	leg_back = part(Vector2(-3, -13))
	_leg(leg_back, CORD)

	body = part(Vector2(0, -12))
	body.shape([Vector2(-7.6, 2), Vector2(-9.4, -5), Vector2(-8.6, -13), Vector2(-4, -17), Vector2(4, -17),
		Vector2(8.6, -12.6), Vector2(9.6, -5), Vector2(8, 2)], TEE_HI, TEE_LO)
	# Neckline and the chest pocket.
	body.shape([Vector2(-1.6, -17.4), Vector2(5, -17.2), Vector2(4, -14.4), Vector2(0, -14.2)], SKIN, SKIN_LO, false)
	body.shape([Vector2(2.6, -10.6), Vector2(7.4, -10.6), Vector2(7.2, -5.6), Vector2(5, -4.6), Vector2(2.8, -5.6)], TEE_LO, TEE_LO, false)
	body.shape([Vector2(3.4, -9.6), Vector2(6.8, -9.6), Vector2(6.6, -6), Vector2(5, -5.4), Vector2(3.6, -6)], TEE, TEE, false)

	leg_front = part(Vector2(3, -13))
	_leg(leg_front, CORD_HI)

	head = part(Vector2(1, -28))
	hair = part(Vector2(-3, -12), head)
	hair.shape([Vector2(4, -5), Vector2(-3, -5.6), Vector2(-8, -2), Vector2(-10.6, 5), Vector2(-10, 10), Vector2(-13, 14),
		Vector2(-9.4, 14.4), Vector2(-11, 19), Vector2(-6.6, 17), Vector2(-5.4, 20.6), Vector2(-2, 16.6), Vector2(1, 18), Vector2(3, 12)], HAIR_HI, HAIR_LO)
	hair.shape([Vector2(-6, 0), Vector2(-4.6, 0), Vector2(-6.4, 8), Vector2(-6, 14), Vector2(-7.6, 9)], HAIR_HI.lightened(0.12), HAIR_HI, false)
	hair.shape([Vector2(-2, 1), Vector2(-0.8, 1), Vector2(-2.4, 9), Vector2(-1.6, 14), Vector2(-3.4, 9)], HAIR_HI.lightened(0.08), HAIR_HI, false)
	hair.show_behind_parent = true

	jaw = part(Vector2(4, -1), head)
	jaw.shape([Vector2(-9, -4), Vector2(6, -4), Vector2(6, 1), Vector2(3, 4), Vector2(-3, 4.2), Vector2(-7.6, 1)], SKIN, SKIN_LO)
	jaw.shape([Vector2(-1, -4), Vector2(6.4, -4), Vector2(5.6, 1.2), Vector2(0.6, 1.8)], LIP, LIP, false)
	jaw.shape([Vector2(-0.4, -4), Vector2(6, -4), Vector2(5.4, 0), Vector2(0.8, 0.6)], TEETH.darkened(0.10), TEETH.darkened(0.14), false)
	jaw.show_behind_parent = true
	head.shape([Vector2(-7, -3), Vector2(-8, -10), Vector2(-6, -16), Vector2(1, -18.4), Vector2(8, -16),
		Vector2(10.4, -10), Vector2(10.2, -4), Vector2(3, -3.2)], SKIN_HI, SKIN)
	# Top row of that grin: one clean band, or it reads as fangs this small.
	head.shape([Vector2(1.4, -6.6), Vector2(10.6, -7), Vector2(10.4, -3), Vector2(2.6, -2.8)], LIP, LIP, false)
	head.shape([Vector2(2.4, -6), Vector2(10.4, -6.2), Vector2(10.2, -3), Vector2(3.4, -2.8)], TEETH, TEETH, false)
	# Nose, with its little gold ring.
	head.shape([Vector2(9, -11), Vector2(11.8, -9.2), Vector2(12.2, -7.8), Vector2(11, -7), Vector2(8.6, -7.4)], SKIN_HI, SKIN)
	head.blob(9.8, -7.5, 0.8, 0.8, GOLD, GOLD, false)
	# Eye, and a brow that means business.
	head.blob(6.2, -10.4, 2.1, 1.7, Color.WHITE, Color(0.9, 0.9, 0.9), false)
	head.blob(7.0, -10.4, 1.2, 1.4, DARK, DARK, false)
	head.blob(7.4, -10.9, 0.5, 0.5, Color.WHITE, Color.WHITE, false)
	head.shape([Vector2(2.4, -13.0), Vector2(5, -14.8), Vector2(10, -13.4), Vector2(10, -11.9), Vector2(5.4, -12.8), Vector2(2.8, -11.8)], HAIR, HAIR_LO, false)
	# Swept back off the forehead, over the ear.
	head.shape([Vector2(5.6, -16.4), Vector2(3, -20.6), Vector2(-3, -21.4), Vector2(-8.6, -18), Vector2(-10.6, -11), Vector2(-9.8, -3),
		Vector2(-6.6, 1), Vector2(-3.4, -3), Vector2(-3, -10), Vector2(-0.4, -14.4)], HAIR_HI, HAIR)
	head.shape([Vector2(1.6, -18.8), Vector2(-3, -19.4), Vector2(-7, -15.4), Vector2(-7.6, -9), Vector2(-5.8, -14), Vector2(-2.6, -17.2)], HAIR_HI.lightened(0.14), HAIR_HI, false)
	head.blob(-1.8, -7.4, 1.7, 2.2, SKIN_HI, SKIN_LO)
	# Gold hoop.
	head.shape([Vector2(-2.8, -5), Vector2(-0.6, -5), Vector2(0.2, -2.8), Vector2(-0.8, -1), Vector2(-2.6, -1), Vector2(-3.6, -2.8)], GOLD, GOLD.darkened(0.25))
	head.blob(-1.7, -2.9, 0.9, 1.0, HAIR, HAIR, false)

	arm = part(Vector2(-1, -25))
	_arm(arm, SKIN_HI, SKIN, TEE_HI)


func _leg(p: Part, top: Color) -> void:
	p.shape([Vector2(-4.4, -3), Vector2(4.2, -3), Vector2(4.4, 4), Vector2(3.4, 10), Vector2(-3.2, 10), Vector2(-4.4, 4)], top, CORD.darkened(0.2))
	p.shape([Vector2(-0.6, -1), Vector2(0.2, -1), Vector2(0.2, 9), Vector2(-0.6, 9)], CORD.darkened(0.25), CORD.darkened(0.3), false)
	p.shape([Vector2(-3.6, 9), Vector2(3, 9), Vector2(8, 10.4), Vector2(8.6, 13), Vector2(-3.8, 13)], SLIPPER_HI, SLIPPER)


# Short sleeve, bent elbow, big open hand.
func _arm(p: Part, top: Color, low: Color, sleeve: Color) -> void:
	p.shape([Vector2(-2.6, 1), Vector2(2.6, 1), Vector2(2.8, 5.6), Vector2(9, 5), Vector2(9.4, 8.8), Vector2(0, 9.8), Vector2(-2.8, 7)], top, low)
	p.shape([Vector2(8.4, 3.6), Vector2(12.6, 2.6), Vector2(14.6, 4.6), Vector2(14.6, 8.6), Vector2(12, 10), Vector2(8.4, 9.4)], top, low)
	p.shape([Vector2(-4, -2.8), Vector2(3.4, -3), Vector2(4.2, 4), Vector2(-3.8, 4.2)], sleeve, TEE_LO)


func _sway(amount: float) -> void:
	hair.turn = sin(_t * 3.4) * 0.05 * amount
	hair.stretch.x = 1.0 + sin(_t * 4.6) * 0.03 * amount


func _pose_idle() -> void:
	super()
	var breath: float = sin(_t * 3.2)
	arm.offset.y = breath * 0.6
	arm_back.offset.y = breath * 0.5
	arm_back.turn = -breath * 0.08
	_sway(1.0)


func _pose_run(swing: float, p: float) -> void:
	super(swing, p)
	_lean = 0.13
	arm.turn = swing * 0.7
	arm_back.turn = -swing * 0.7
	for q: Part in [arm, arm_back]:
		q.offset.y = -absf(swing) * 1.8
	# Streams out behind.
	hair.turn = 0.38 + swing * 0.10
	hair.stretch = Vector2(1.05, 1.0 + 0.06 * absf(swing))


func _pose_air(way: float) -> void:
	super(way)
	arm.turn = -0.6 - 0.5 * way
	arm_back.turn = -1.0 - 0.5 * way
	hair.turn = 0.1 + 0.55 * maxf(0.0, way)
	hair.stretch.y = 1.0 + 0.12 * way


func _pose_block() -> void:
	super()
	arm.offset = Vector2(4, -3)
	arm.turn = -1.25
	arm_back.offset = Vector2(4, -1)
	arm_back.turn = -1.0
	head.offset = Vector2(-1, 3)
	head.turn = 0.15


func _pose_hurt() -> void:
	super()
	arm.turn = -1.5
	arm_back.turn = -2.0
	hair.turn = -0.5
	hair.stretch.y = 1.15


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	match anim:
		&"whip":
			# Head back, then the whole mane comes over the top.
			head.turn = lerpf(-0.45 * windup, 0.5 + _aim_tilt() * 0.4, strike)
			head.offset = Vector2(-3.0 * windup, 0).lerp(Vector2(5, 3), strike)
			hair.turn = lerpf(-0.3 * windup, 3.75 + _aim_tilt() * 0.6, strike)
			hair.stretch = Vector2(1.0 + 0.25 * strike, 1.0 + 0.75 * strike)
			_lean = lerpf(-0.18 * windup, 0.26, strike)
			arm.turn = 1.0 * strike
			arm_back.turn = 1.3 * strike
			leg_back.turn = 0.35 * strike
		&"clap":
			# Arms flung wide, then both palms meet around the ears.
			arm.offset = Vector2(-5.0 * windup, -3.0 * windup).lerp(Vector2(8, -4), strike)
			arm.turn = lerpf(-2.7 * windup, -0.55, strike)
			arm.stretch.x = 1.0 + 0.35 * strike
			arm_back.offset = Vector2(3.0 * windup, 2.0 * windup).lerp(Vector2(9, -3), strike)
			arm_back.turn = lerpf(0.9 * windup, -0.75, strike)
			arm_back.stretch.x = 1.0 + 0.35 * strike
			head.turn = lerpf(-0.12 * windup, 0.1, strike)
			jaw.turn = 0.3 * strike
			_lean = lerpf(-0.16 * windup, 0.18, strike)
			hair.turn = lerpf(0.3 * windup, 0.6, strike)
		_:
			super(anim, windup, strike)
			arm.turn = lerpf(0.5 * windup, 0.9, strike)
			arm_back.turn = lerpf(0.5 * windup, 1.1, strike)
			hair.turn = 0.5 * strike

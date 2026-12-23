class_name WombatRig
extends "res://src/visual/fighter_rig.gd"

# A barrel with claws: hunched back, no neck, blunt square muzzle, and
# digging arms that hang low.

const FUR_HI: Color = Color(0.70, 0.50, 0.33)
const FUR: Color = Color(0.53, 0.35, 0.22)
const FUR_LO: Color = Color(0.32, 0.20, 0.13)
const CREAM: Color = Color(0.88, 0.72, 0.52)
const PLATE: Color = Color(0.62, 0.52, 0.46)
const PLATE_LO: Color = Color(0.38, 0.30, 0.28)
const CLAW: Color = Color(0.95, 0.91, 0.80)
const DARK: Color = Color(0.12, 0.08, 0.08)
const SCARF: Color = Color(0.20, 0.68, 0.66)
const SCARF_LO: Color = Color(0.10, 0.42, 0.46)

var arm_back: Part = null
var scarf: Part = null


func _build() -> void:
	stride = 0.13
	arm_back = part(Vector2(5, -20))
	_arm(arm_back, FUR, FUR_LO)
	leg_back = part(Vector2(-5, -8))
	_leg(leg_back, FUR, FUR_LO)

	body = part(Vector2(-1, -5))
	# Tufts break up the line of the back.
	body.blob(-11.5, -18, 2.6, 2.6, FUR, FUR_LO)
	body.blob(-7, -23.5, 2.8, 2.6, FUR_HI, FUR)
	body.shape([Vector2(-8, 1), Vector2(-13, -4), Vector2(-14.5, -11), Vector2(-13, -19),
		Vector2(-8, -25), Vector2(-1, -27.5), Vector2(6, -25), Vector2(10, -18),
		Vector2(11, -9), Vector2(8.5, -1), Vector2(3, 2)], FUR_HI, FUR_LO)
	# Rump plate: the shield, scuffed from use.
	body.shape([Vector2(-9, 0), Vector2(-13.4, -4.4), Vector2(-14.8, -11), Vector2(-13.4, -17),
		Vector2(-9, -15), Vector2(-7.5, -8), Vector2(-7.4, -2)], PLATE, PLATE_LO)
	body.shape([Vector2(-12.6, -12), Vector2(-9.4, -11), Vector2(-9.4, -10), Vector2(-12.6, -11)], PLATE_LO, PLATE_LO, false)
	body.shape([Vector2(-12, -7), Vector2(-9, -8), Vector2(-9, -7), Vector2(-12, -6)], PLATE_LO, PLATE_LO, false)
	body.blob(4, -8, 6.2, 8.5, CREAM, CREAM.darkened(0.22), false)
	body.shape([Vector2(-6, -23), Vector2(0, -25.6), Vector2(3, -24.6), Vector2(-3, -21.6)], FUR_HI.lightened(0.18), FUR_HI, false)

	leg_front = part(Vector2(4, -8))
	_leg(leg_front, FUR_HI, FUR)

	head = part(Vector2(5, -27))
	head.blob(-5.4, -8.2, 2.7, 2.9, FUR, FUR_LO)
	jaw = part(Vector2(4, 1), head)
	jaw.shape([Vector2(-4, -2), Vector2(9.5, -1.5), Vector2(9, 2.4), Vector2(5, 4), Vector2(-2, 3.6)], CREAM, CREAM.darkened(0.28))
	jaw.shape([Vector2(5.4, -3.6), Vector2(8.4, -3.6), Vector2(8.4, -0.6), Vector2(5.4, -0.6)], CLAW, CLAW, false)
	jaw.show_behind_parent = true
	head.shape([Vector2(-8, 3), Vector2(-9.6, -2), Vector2(-7.6, -7), Vector2(-2, -9.4), Vector2(5, -8.8),
		Vector2(10, -6.8), Vector2(14.4, -6), Vector2(15.6, -1.4), Vector2(13.4, 2.4), Vector2(5, 3.6), Vector2(-3, 4.6)], FUR_HI, FUR)
	# Muzzle, big leathery nose, two front teeth.
	head.shape([Vector2(7, -4), Vector2(12, -4.4), Vector2(14.4, -1.4), Vector2(12.8, 1.2), Vector2(6, 2)], CREAM, CREAM.darkened(0.15), false)
	head.shape([Vector2(10.6, -7), Vector2(14.4, -6.6), Vector2(15.8, -4), Vector2(13.8, -2.2), Vector2(10.8, -3.2)], DARK.lightened(0.14), DARK, false)
	head.blob(12.6, -5.8, 0.9, 0.6, Color(0.62, 0.55, 0.55), Color(0.5, 0.44, 0.44), false)
	head.shape([Vector2(9.6, 1.2), Vector2(12.4, 1.0), Vector2(12.2, 3.8), Vector2(9.8, 3.8)], CLAW, CLAW, false)
	head.blob(0, 0.6, 4.6, 2.8, FUR_HI.lightened(0.08), FUR, false)
	# Ear with a nick in it.
	head.shape([Vector2(-1.4, -7.6), Vector2(-2, -11.4), Vector2(0, -12.8), Vector2(1, -11.4),
		Vector2(2.4, -12), Vector2(3.6, -10), Vector2(3.4, -7.4)], FUR_HI, FUR)
	head.blob(0.9, -9.2, 1.3, 1.5, Color(0.88, 0.58, 0.54), Color(0.7, 0.42, 0.4), false)
	head.blob(5, -4.8, 1.8, 2.0, DARK, DARK, false)
	head.blob(5.7, -5.6, 0.7, 0.7, Color.WHITE, Color.WHITE, false)
	head.shape([Vector2(2, -8.4), Vector2(8, -6.8), Vector2(7.8, -5.6), Vector2(2, -6.8)], FUR_LO, FUR_LO, false)
	head.shape([Vector2(-6.6, -1), Vector2(-3, 0.4), Vector2(-5.6, 2)], FUR_LO, FUR_LO, false)

	# Neckerchief: knotted behind, with a point down the chest.
	scarf = part(Vector2(2, -24))
	scarf.shape([Vector2(-7, -2.5), Vector2(-12, -3.4), Vector2(-14, -0.6), Vector2(-10.6, -0.4), Vector2(-11.4, 2.4), Vector2(-6.4, 0.6)], SCARF, SCARF_LO)
	scarf.shape([Vector2(-8, -3), Vector2(0, 0), Vector2(8.6, -1), Vector2(9, 1.4), Vector2(6, 6.4), Vector2(1.4, 3), Vector2(-7.6, 0.4)], SCARF, SCARF_LO)

	arm = part(Vector2(3, -19))
	_arm(arm, FUR_HI, FUR)


func _leg(p: Part, top: Color, low: Color) -> void:
	p.blob(0, 0, 5.6, 5.4, top, low)
	p.shape([Vector2(-4, 2), Vector2(4, 2), Vector2(8, 5.4), Vector2(8, 8), Vector2(-4, 8)], low, low.darkened(0.25))
	for i in 2:
		p.shape([Vector2(4.6 + i * 2.2, 6), Vector2(7.6 + i * 2.0, 8), Vector2(4.6 + i * 2.2, 8)], CLAW, CLAW, false)


# Rest pose hangs forward and down.
func _arm(p: Part, top: Color, low: Color) -> void:
	for i in 3:
		var y: float = 7.0 + i * 1.7
		p.shape([Vector2(8.6 - i * 1.4, y), Vector2(14.0 - i * 2.2, y + 2.6), Vector2(7.6 - i * 1.4, y + 2.2)], CLAW, CLAW.darkened(0.2))
	p.shape([Vector2(-3.6, -2), Vector2(2, -3.6), Vector2(7.4, 2), Vector2(10.6, 6.4), Vector2(9.4, 10),
		Vector2(5, 10.6), Vector2(1, 7), Vector2(-3.4, 3)], top, low)


# Real wombats block burrows with a rump of cartilage.
func _turns_to_block() -> bool:
	return true


func _flutter(amount: float) -> void:
	scarf.turn = sin(_t * 9.0) * 0.05 * amount


func _pose_idle() -> void:
	super()
	var breath: float = sin(_t * 3.2)
	arm.offset.y = breath * 0.6
	arm_back.turn = -breath * 0.08
	scarf.offset.y = -breath * 0.5
	_flutter(1.0)


# A waddle: weight rolls from foot to foot, arms pumping opposite.
func _pose_run(swing: float, p: float) -> void:
	super(swing, p)
	_lean = 0.16 + swing * 0.05
	arm.turn = swing * 0.75 - 0.2
	arm_back.turn = -swing * 0.75 - 0.2
	for q: Part in [arm, arm_back, scarf]:
		q.offset.y = -absf(swing) * 1.8
	_flutter(4.0)


func _pose_air(way: float) -> void:
	super(way)
	arm.turn = -0.7 if way < 0.0 else -1.5
	arm_back.turn = -1.0 if way < 0.0 else -1.9
	scarf.turn = 0.12 * way
	_flutter(3.0)


# Rump out, head down, arms braced.
func _pose_block() -> void:
	super()
	body.offset = Vector2(-2, 1)
	body.stretch = Vector2(1.12, 0.95)
	head.offset = Vector2(1, 6)
	scarf.offset = Vector2(1, 4)
	arm.turn = 0.25
	arm_back.turn = 0.35


func _pose_hurt() -> void:
	super()
	arm.turn = -1.7
	arm_back.turn = -2.1
	scarf.turn = -0.3


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	super(anim, windup, strike)
	match anim:
		&"bite":
			# Throws the arms back and leads with the teeth.
			arm.turn = lerpf(-0.5 * windup, 0.9, strike)
			arm_back.turn = lerpf(-0.4 * windup, 0.7, strike)
			body.stretch = Vector2(1.0 + 0.08 * strike, 1.0)
			scarf.offset.x = 2.5 * strike
			leg_back.turn = 0.35 * strike
		&"kick":
			arm.turn = 1.1 * strike
			arm_back.turn = -0.9 * strike
			head.offset.x = -2.0 * strike
			leg_front.offset.x += 4.0 * strike
			leg_front.stretch.y = 1.0 + 0.35 * strike
		&"spin":
			for q: Part in [arm, arm_back]:
				q.offset = Vector2(-4, 3) * windup
				q.turn = 0.8 * windup
			scarf.offset = Vector2(0, 5) * windup

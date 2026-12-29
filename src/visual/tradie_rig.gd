class_name TradieRig
extends "res://src/visual/fighter_rig.gd"

# Straight off the site: floppy hat, hi-vis vest, stubbies, steel caps, and
# zinc on the nose.

const Rang := preload("res://src/visual/boomerang_view.gd")

const SKIN_HI: Color = Color(0.93, 0.66, 0.48)
const SKIN: Color = Color(0.80, 0.50, 0.35)
const SKIN_LO: Color = Color(0.58, 0.33, 0.24)
const VEST_HI: Color = Color(1.0, 0.62, 0.10)
const VEST: Color = Color(0.98, 0.42, 0.06)
const LIME: Color = Color(0.86, 0.98, 0.20)
const TAPE: Color = Color(0.94, 0.96, 0.98)
const TAPE_LO: Color = Color(0.66, 0.71, 0.78)
const SHORTS_HI: Color = Color(0.25, 0.32, 0.50)
const SHORTS: Color = Color(0.13, 0.17, 0.30)
const BOOT_HI: Color = Color(0.80, 0.58, 0.32)
const BOOT: Color = Color(0.55, 0.36, 0.19)
const HAT_HI: Color = Color(0.86, 0.78, 0.56)
const HAT: Color = Color(0.70, 0.60, 0.39)
const HAT_LO: Color = Color(0.47, 0.38, 0.24)
const HAIR: Color = Color(0.36, 0.20, 0.11)
const DARK: Color = Color(0.12, 0.08, 0.08)

var arm_back: Part = null
var brim: Part = null
var rang: Part = null                       # in his hand, mid throw
var tucked: Part = null                     # slung across his back


func _build() -> void:
	stride = 0.11
	arm_back = part(Vector2(2, -29))
	_arm(arm_back, SKIN, SKIN_LO)
	leg_back = part(Vector2(-3, -15))
	_leg(leg_back, SHORTS, SKIN, SKIN_LO)

	body = part(Vector2(0, -14))
	# Shirt collar and gut, then the vest over the top.
	body.shape([Vector2(-7, 1), Vector2(-8.6, -6), Vector2(-7.4, -15), Vector2(-3, -19), Vector2(4, -19),
		Vector2(7.6, -14), Vector2(9.4, -6), Vector2(7.6, 1)], VEST_HI, VEST)
	body.shape([Vector2(5.2, -18), Vector2(7.6, -14), Vector2(9.4, -6), Vector2(7.6, 1), Vector2(4.4, 1), Vector2(5.8, -7), Vector2(3.6, -14)], LIME, LIME.darkened(0.2), false)
	body.shape([Vector2(-8.4, -7.6), Vector2(9.0, -7.6), Vector2(9.3, -4.4), Vector2(-8.2, -4.4)], TAPE, TAPE_LO, false)
	body.shape([Vector2(-4.4, -18.4), Vector2(-1.6, -18.8), Vector2(-1.4, -7.6), Vector2(-4.4, -7.6)], TAPE, TAPE_LO, false)
	body.shape([Vector2(-7.4, -1), Vector2(8, -1), Vector2(7.6, 2.2), Vector2(-7, 2.2)], SHORTS_HI, SHORTS)
	# Tool belt pouch and a pencil.
	body.shape([Vector2(-6.4, 0), Vector2(-1.4, 0), Vector2(-2, 5.4), Vector2(-6, 5.4)], BOOT_HI, BOOT)
	body.shape([Vector2(-4.6, -3), Vector2(-3.4, -3), Vector2(-3.4, 1), Vector2(-4.6, 1)], LIME, LIME, false)

	tucked = part(Vector2(-6.5, -12), body)
	tucked.draw.connect(func() -> void: tucked.draw_set_transform(Vector2.ZERO, -1.9); Rang.paint(tucked))
	tucked.show_behind_parent = true
	leg_front = part(Vector2(3, -15))
	_leg(leg_front, SHORTS_HI, SKIN_HI, SKIN)

	head = part(Vector2(1, -33))
	jaw = part(Vector2(3, 0), head)
	jaw.shape([Vector2(-5, -2.6), Vector2(5.4, -2.6), Vector2(5, 1.6), Vector2(1, 3.4), Vector2(-4, 2)], SKIN, SKIN_LO)
	jaw.show_behind_parent = true
	head.shape([Vector2(-6, 0), Vector2(-6.6, -6), Vector2(-5, -11), Vector2(1, -12.4), Vector2(7, -10.4),
		Vector2(8.4, -6), Vector2(7.8, -1), Vector2(2, 0.6)], SKIN_HI, SKIN)
	head.shape([Vector2(-6.4, -8), Vector2(-3.4, -8.4), Vector2(-2.8, -3), Vector2(-4.4, 0.4), Vector2(-7.4, 0.6)], HAIR, HAIR.darkened(0.2), false)
	head.blob(-1.4, -4.6, 1.9, 2.4, SKIN, SKIN_LO, false)
	# Nose with a stripe of zinc, and a moustache to be proud of.
	head.shape([Vector2(7, -7), Vector2(11.4, -3.8), Vector2(10.4, -2.2), Vector2(6.8, -2.6)], SKIN_HI, SKIN)
	head.shape([Vector2(6.6, -6.2), Vector2(10.6, -4.2), Vector2(10.2, -3.0), Vector2(6.0, -4.4)], TAPE, TAPE, false)
	head.shape([Vector2(3, -2.6), Vector2(9.6, -2.4), Vector2(9.8, 0.4), Vector2(8, 0), Vector2(5, 0.4), Vector2(3, 1.8)], HAIR, HAIR.darkened(0.25), false)
	# Wraparound sunnies.
	head.shape([Vector2(-1, -8.2), Vector2(8.6, -8), Vector2(8.4, -5), Vector2(3.6, -4.8), Vector2(2.4, -6.6), Vector2(-1, -7)], DARK, DARK, false)
	head.shape([Vector2(5, -7.4), Vector2(7.6, -7.2), Vector2(6.8, -6.2), Vector2(5, -6.4)], Color(0.45, 0.75, 0.95), Color(0.3, 0.5, 0.8), false)
	# Hat: a soft crown, and a wide brim that flops about on its own.
	head.shape([Vector2(-6.6, -10), Vector2(-6, -16), Vector2(-2, -19), Vector2(3.4, -18.6), Vector2(7, -15.4), Vector2(7.6, -10)], HAT_HI, HAT)
	head.shape([Vector2(-6.6, -12.4), Vector2(7.4, -12.4), Vector2(7.6, -10), Vector2(-6.6, -10)], HAT_LO, HAT_LO, false)
	brim = part(Vector2(0.4, -10), head)
	brim.shape([Vector2(-15, 4.6), Vector2(-12, 0.6), Vector2(-6, -1.4), Vector2(1, -1.8), Vector2(8, -1.4), Vector2(13.4, 0.4),
		Vector2(16, 4), Vector2(12, 3), Vector2(6, 1.2), Vector2(-5, 1.4), Vector2(-11, 3.4)], HAT_HI, HAT)

	arm = part(Vector2(-1, -29))
	_arm(arm, SKIN_HI, SKIN)
	rang = part(Vector2(10, 9.4), arm)
	rang.draw.connect(func() -> void: Rang.paint(rang))


# Shorts, bare knees, long socks, big boots.
func _leg(p: Part, shorts: Color, top: Color, low: Color) -> void:
	p.shape([Vector2(-3, 3), Vector2(3, 3), Vector2(2.8, 9), Vector2(-2.6, 9)], top, low)
	p.shape([Vector2(-2.8, 7.4), Vector2(3, 7.4), Vector2(3, 11), Vector2(-2.8, 11)], TAPE, TAPE_LO, false)
	p.shape([Vector2(-3.6, 9.6), Vector2(3.4, 9.6), Vector2(4.4, 11.4), Vector2(8.6, 12.4), Vector2(9, 15), Vector2(-3.8, 15)], BOOT_HI, BOOT)
	p.shape([Vector2(5.4, 11.8), Vector2(8.6, 12.4), Vector2(9, 14), Vector2(5.4, 14)], TAPE_LO, TAPE_LO.darkened(0.3), false)
	p.shape([Vector2(-4.4, -3), Vector2(4, -3), Vector2(4.6, 5), Vector2(-4.2, 5)], shorts, SHORTS.darkened(0.15))


# Bent at the elbow, fist forward.
func _arm(p: Part, top: Color, low: Color) -> void:
	p.shape([Vector2(-2.6, 1), Vector2(2.4, 1), Vector2(2.6, 7), Vector2(9, 6.4), Vector2(9.4, 10), Vector2(0, 11), Vector2(-2.8, 8)], top, low)
	p.blob(10, 8.2, 2.9, 2.8, top, low)
	p.shape([Vector2(-3.8, -2.6), Vector2(3, -2.8), Vector2(3.6, 4), Vector2(-3.6, 4)], VEST_HI, VEST)
	p.shape([Vector2(-3.6, 1.6), Vector2(3.4, 1.6), Vector2(3.6, 3.4), Vector2(-3.6, 3.4)], TAPE, TAPE_LO, false)


func _process(delta: float) -> void:
	var throwing: bool = fighter.move_index >= 0 and fighter.current_move().throws
	rang.visible = throwing and not fighter.boomerang.live
	tucked.visible = not throwing and not fighter.boomerang.live
	super(delta)


func _flop(amount: float) -> void:
	brim.turn = sin(_t * 7.0) * 0.05 * amount
	brim.stretch.y = 1.0 + sin(_t * 9.0) * 0.12 * amount


func _pose_idle() -> void:
	super()
	var breath: float = sin(_t * 3.2)
	arm.offset.y = breath * 0.6
	arm_back.turn = -breath * 0.08
	arm_back.offset.y = breath * 0.5
	_flop(0.6)


func _pose_run(swing: float, p: float) -> void:
	super(swing, p)
	_lean = 0.13
	arm.turn = swing * 0.7
	arm_back.turn = -swing * 0.7
	for q: Part in [arm, arm_back]:
		q.offset.y = -absf(swing) * 1.8
	_flop(2.6)


func _pose_air(way: float) -> void:
	super(way)
	arm.turn = -0.5 - 0.5 * way
	arm_back.turn = -0.9 - 0.5 * way
	brim.turn = -0.05 * way
	brim.stretch.y = 1.0 - 0.7 * way


# Forearms up, hat down.
func _pose_block() -> void:
	super()
	arm.offset = Vector2(4, -2)
	arm.turn = -1.25
	arm_back.offset = Vector2(4, 0)
	arm_back.turn = -1.0
	head.offset = Vector2(-1, 4)
	head.turn = 0.25


func _pose_hurt() -> void:
	super()
	arm.turn = -1.5
	arm_back.turn = -2.0
	brim.stretch.y = 1.9
	brim.turn = 0.15


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	match anim:
		&"elbow":
			# Steps in and drives the point of the elbow through.
			arm.offset = Vector2(-4.0 * windup, 0).lerp(Vector2(12, 2), strike)
			arm.turn = lerpf(0.5 * windup, -1.75 + _aim_tilt(), strike)
			arm.stretch = Vector2.ONE * (1.0 + 0.2 * strike)
			arm_back.turn = 0.7 * strike
			leg_front.turn = -0.35 * strike
			leg_back.turn = 0.3 * strike
			_lean = lerpf(-0.10 * windup, 0.20, strike)
			head.turn = 0.10 * strike
		&"boomerang":
			# Winds right back, then a full-arm throw.
			arm.offset = Vector2(-3.0 * windup, -1.0 * windup).lerp(Vector2(5, -1), strike)
			arm.turn = lerpf(-3.6 * windup, 0.1 + _aim_tilt(), strike)
			arm.stretch.x = 1.0 + 0.25 * strike
			arm_back.turn = lerpf(-0.9 * windup, 0.8, strike)
			leg_front.turn = -0.3 * windup
			_lean = lerpf(-0.24 * windup, 0.22, strike)
			brim.stretch.y = 1.0 + 0.8 * strike
		_:
			super(anim, windup, strike)
			arm.turn = 0.8 * strike
			arm_back.turn = -0.9 * strike
			leg_front.stretch.y = 1.0 + 0.3 * strike
			brim.stretch.y = 1.0 + 0.6 * strike

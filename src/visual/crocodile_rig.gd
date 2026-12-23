class_name CrocodileRig
extends "res://src/visual/fighter_rig.gd"

const HIDE_HI: Color = Color(0.50, 0.66, 0.32)
const HIDE: Color = Color(0.33, 0.49, 0.25)
const HIDE_LO: Color = Color(0.18, 0.30, 0.19)
const BELLY: Color = Color(0.86, 0.83, 0.58)
const TOOTH: Color = Color(0.98, 0.96, 0.88)
const DARK: Color = Color(0.10, 0.09, 0.08)

const TAIL_OUTLINE: PackedVector2Array = [
	Vector2(3, -8), Vector2(-7, -6), Vector2(-16, -1), Vector2(-25, 1),
	Vector2(-25, 3), Vector2(-15, 6), Vector2(-5, 7), Vector2(3, 7)]


func _build() -> void:
	stride = 0.17
	tail = part(Vector2(-10, -10))
	for i in 4:
		var x: float = -3.0 - i * 5.0
		var y: float = -6.5 + i * 2.2
		tail.shape([Vector2(x - 2.4, y + 2), Vector2(x - 0.6, y - 3), Vector2(x + 2.4, y + 1)], HIDE, HIDE_LO)
	tail.shape(TAIL_OUTLINE, HIDE_HI, HIDE_LO)

	leg_back = part(Vector2(-9, -8))
	_leg(leg_back, HIDE_LO)

	body = part(Vector2(0, -8))
	for i in 4:
		var x: float = -9.0 + i * 5.5
		body.shape([Vector2(x - 3, -11), Vector2(x - 0.5, -17.5), Vector2(x + 3, -11)], HIDE, HIDE_LO)
	body.blob(-1, -5, 16, 9.5, HIDE_HI, HIDE_LO)
	body.blob(1, -0.5, 12, 4.5, BELLY, BELLY.darkened(0.25), false)
	body.blob(-5, -8, 2.4, 1.6, HIDE_LO, HIDE, false)
	body.blob(2, -9, 2.0, 1.3, HIDE_LO, HIDE, false)

	leg_front = part(Vector2(8, -8))
	_leg(leg_front, HIDE)

	head = part(Vector2(11, -15))
	jaw = part(Vector2(1, 2), head)
	jaw.shape([Vector2(-4, -2), Vector2(17, -1), Vector2(17, 1.6), Vector2(4, 4), Vector2(-4, 3)], BELLY, BELLY.darkened(0.3))
	for i in 4:
		var x: float = 5.0 + i * 3.4
		jaw.shape([Vector2(x - 1.2, -1), Vector2(x, -4), Vector2(x + 1.2, -1)], TOOTH, TOOTH, false)
	jaw.show_behind_parent = true
	head.shape([Vector2(-6, 2), Vector2(-6, -5), Vector2(-1, -9), Vector2(4, -8), Vector2(7, -4.5),
		Vector2(16, -4), Vector2(19, -2), Vector2(18, 1.4), Vector2(4, 2.4)], HIDE_HI, HIDE)
	for i in 4:
		var x: float = 6.5 + i * 3.2
		head.shape([Vector2(x - 1.2, 1.4), Vector2(x, 4.4), Vector2(x + 1.2, 1.4)], TOOTH, TOOTH, false)
	head.blob(1.6, -7.2, 2.5, 2.5, Color(0.98, 0.86, 0.32), Color(0.92, 0.66, 0.18))
	head.shape([Vector2(1.5, -9.2), Vector2(2.7, -9.2), Vector2(2.7, -5.4), Vector2(1.5, -5.4)], DARK, DARK, false)
	head.blob(16.8, -3.2, 1.0, 0.8, DARK, DARK, false)


func _leg(p: Part, c: Color) -> void:
	p.shape([Vector2(-4, -3), Vector2(4, -3), Vector2(4, 5), Vector2(8, 6), Vector2(8, 8), Vector2(-4, 8)], c, c.darkened(0.35))
	for i in 2:
		p.shape([Vector2(5 + i * 2, 6.4), Vector2(7.6 + i * 2, 8), Vector2(5 + i * 2, 8)], TOOTH, TOOTH, false)


func _spins_lengthwise() -> bool:
	return true


func _pose_idle() -> void:
	super()
	jaw.turn = 0.05 + maxf(0.0, sin(_t * 1.3)) * 0.12


func _pose_attack(anim: StringName, windup: float, strike: float) -> void:
	if anim == &"tail":
		# Whip the whole body round so the tail comes over the front.
		_lean = lerpf(0.12 * windup, -0.18, strike)
		tail.offset = Vector2(-3, 0).lerp(Vector2(20, -2), strike)
		tail.turn = lerpf(0.55 * windup, PI + 0.25 + _aim_tilt(), strike)
		tail.stretch = Vector2(1.0 + 0.25 * strike, 1.0)
		head.offset = Vector2(-7, 3) * strike
		head.turn = 0.3 * strike
		leg_front.turn = 0.35 * strike
		return
	super(anim, windup, strike)
	if anim == &"spin":
		jaw.turn = 0.5
		head.offset = Vector2(2, 3) * windup
		head.turn = 0.1

class_name RigPart
extends Node2D

# One rigid piece of a fighter (a leg, the head). Its shapes are drawn
# once and cached by the renderer; animation only moves the node, so
# posing a fighter re-uploads nothing.

const OUTLINE: Color = Color(0.11, 0.07, 0.07)

var rest: Vector2 = Vector2.ZERO
# Pose target for this frame, relative to rest. FighterRig writes these.
var offset: Vector2 = Vector2.ZERO
var turn: float = 0.0
var stretch: Vector2 = Vector2.ONE

# Which way this part points: 1 right, -1 left, between while turning round.
# Parts of parts (a jaw) stay at 1 and turn with what they hang from.
var yaw: float = 1.0
var yaw_speed: float = 14.0         # yaw per second
var min_width: float = 0.65         # how narrow it looks seen end on

var _at: Vector2 = Vector2.ZERO     # eased pose, before turning
var _angle: float = 0.0
var _size: Vector2 = Vector2.ONE
var _polys: Array[PackedVector2Array] = []
var _colors: Array[PackedColorArray] = []
var _outlined: Array[bool] = []


# Vertical gradient from `top` to `bottom` across the shape.
func shape(points: PackedVector2Array, top: Color, bottom: Color, outlined: bool = true) -> RigPart:
	var lo: float = INF
	var hi: float = -INF
	for p in points:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var cols: PackedColorArray = PackedColorArray()
	for p in points:
		cols.append(top.lerp(bottom, (p.y - lo) / maxf(hi - lo, 0.01)))
	_polys.append(points)
	_colors.append(cols)
	_outlined.append(outlined)
	return self


func blob(cx: float, cy: float, rx: float, ry: float, top: Color, bottom: Color, outlined: bool = true) -> RigPart:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 14:
		var a: float = TAU * i / 14.0
		pts.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	return shape(pts, top, bottom, outlined)


func clear_pose() -> void:
	offset = Vector2.ZERO
	turn = 0.0
	stretch = Vector2.ONE


# Eases toward the target pose. weight 1 snaps.
func settle(weight: float) -> void:
	_at = _at.lerp(rest + offset, weight)
	_angle = lerpf(_angle, turn, weight)
	_size = _size.lerp(stretch, weight)
	# Swing round the body's middle line. Depth is faked: position follows
	# the turn all the way through, but width never drops below min_width.
	var across: float = sin(yaw * PI * 0.5)
	var wide: float = maxf(absf(across), min_width) * (1.0 if yaw >= 0.0 else -1.0)
	transform = Transform2D(
		Vector2(wide * cos(_angle), sin(_angle)) * _size.x,
		Vector2(-wide * sin(_angle), cos(_angle)) * _size.y,
		Vector2(_at.x * across, _at.y))


func start_at(at: Vector2) -> void:
	rest = at
	_at = at
	position = at


func _draw() -> void:
	# Outlines first, so they frame the part without cutting across it.
	for i in _polys.size():
		if _outlined[i]:
			var loop: PackedVector2Array = _polys[i].duplicate()
			loop.append(loop[0])
			loop.append(loop[1])
			draw_polyline(loop, OUTLINE, 2.2)
	for i in _polys.size():
		draw_polygon(_polys[i], _colors[i])

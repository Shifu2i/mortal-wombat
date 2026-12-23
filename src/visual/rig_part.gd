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
	position = position.lerp(rest + offset, weight)
	rotation = lerpf(rotation, turn, weight)
	scale = scale.lerp(stretch, weight)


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

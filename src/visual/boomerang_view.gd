class_name BoomerangView
extends Node2D

# Draws a fighter's boomerang while it is in the air. Sits in the fighter's
# view but in front of everyone.

const Fighter := preload("res://src/characters/character_base.gd")
const INK: Color = Color(0.11, 0.07, 0.07)
const WOOD_HI: Color = Color(0.86, 0.52, 0.24)
const WOOD: Color = Color(0.62, 0.32, 0.15)
const PAINT: Color = Color(0.98, 0.93, 0.80)
# A bent stick about its own middle, arms forward and down.
const SHAPE: PackedVector2Array = [
	Vector2(-10, 5), Vector2(-8.4, 0), Vector2(-4, -5), Vector2(0, -6.6), Vector2(4, -5), Vector2(8.4, 0),
	Vector2(10, 5), Vector2(7, 6), Vector2(5, 2), Vector2(2.4, -1), Vector2(0, -2), Vector2(-2.4, -1),
	Vector2(-5, 2), Vector2(-7, 6)]
const TRAIL: int = 5

var fighter: Fighter = null

var _angle: float = 0.0
var _trail: PackedVector2Array = PackedVector2Array()


func _process(delta: float) -> void:
	if not fighter.boomerang.live:
		if not _trail.is_empty():
			_trail.clear()
			queue_redraw()
		return
	_angle += delta * 26.0
	_trail.append(Vector2(fighter.boomerang.x, fighter.boomerang.y) / 65536.0)
	if _trail.size() > TRAIL:
		_trail.remove_at(0)
	queue_redraw()


func _draw() -> void:
	if _trail.is_empty():
		return
	for i in _trail.size():
		var newest: bool = i == _trail.size() - 1
		draw_set_transform(_trail[i] - fighter.position, _angle - (_trail.size() - 1 - i) * 0.5)
		if newest:
			paint(self)
		else:
			draw_colored_polygon(SHAPE, Color(1.0, 0.86, 0.6, 0.07 * (i + 1)))
	draw_set_transform(Vector2.ZERO)


static func paint(on: CanvasItem) -> void:
	var ring: PackedVector2Array = SHAPE.duplicate()
	ring.append(SHAPE[0])
	on.draw_polyline(ring, INK, 2.6)
	on.draw_colored_polygon(SHAPE, WOOD)
	on.draw_polyline(SHAPE.slice(1, 6), WOOD_HI, 1.6)
	for side in [-1.0, 1.0]:
		on.draw_line(Vector2(side * 8.6, 3), Vector2(side * 6.0, 4), PAINT, 1.2)
		on.draw_line(Vector2(side * 7.4, 0.4), Vector2(side * 5.0, 1.8), PAINT, 1.2)

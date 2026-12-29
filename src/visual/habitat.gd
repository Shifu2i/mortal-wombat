class_name Habitat
extends Sprite2D

# The backdrop: one painted picture plus something drifting through the
# air. Scenery only; collision is the same in every place.

const Settings := preload("res://src/ui/settings.gd")

enum Place { HIGH_COUNTRY, OUTBACK, BILLABONG, GUM_FOREST, FERN_CREEK, WORKSITE, LOUNGE_ROOM }
const NAMES: PackedStringArray = [
	"High Country", "Outback", "Billabong", "Gum Forest", "Fern Creek", "Worksite", "Lounge Room"]

const PICTURES: Array[Texture2D] = [
	preload("res://assets/stage/high_country.png"),
	preload("res://assets/stage/outback.png"),
	preload("res://assets/stage/billabong.png"),
	preload("res://assets/stage/gum_forest.png"),
	preload("res://assets/stage/fern_creek.png"),
	preload("res://assets/stage/worksite.png"),
	preload("res://assets/stage/lounge_room.png")]

# Air effects wrap inside this box, in picture coordinates.
const AIR: Vector2 = Vector2(520, 232)

var place: int = Place.HIGH_COUNTRY
var _t: float = 0.0


func show_place(p: int) -> void:
	if p != place:
		place = p
		texture = PICTURES[p]
		queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


# Evenly scattered, repeatable start points.
static func _spot(i: int) -> Vector2:
	return Vector2(fposmod(i * 0.61803, 1.0), fposmod(i * 0.75488, 1.0)) * AIR


static func _wrap(p: Vector2) -> Vector2:
	return Vector2(fposmod(p.x, AIR.x), fposmod(p.y, AIR.y))


func _draw() -> void:
	if not Settings.weather:
		return
	match place:
		Place.HIGH_COUNTRY:
			for i in 16:
				var p: Vector2 = _wrap(_spot(i) + Vector2(_t * -7.0 + sin(_t + i) * 6.0, _t * (6.0 + i % 4)))
				draw_rect(Rect2(p, Vector2.ONE * (1 + i % 2)), Color(1.0, 0.9, 0.85, 0.35))
		Place.OUTBACK:
			# Dust on a hot wind, low to the ground.
			for i in 14:
				var p: Vector2 = _wrap(_spot(i) + Vector2(_t * (38.0 + 9.0 * (i % 4)), 0))
				p.y = 150.0 + p.y * 0.36 + sin(_t * 1.5 + i) * 3.0
				draw_line(p, p + Vector2(7 + i % 5, -1), Color(1.0, 0.82, 0.6, 0.35), 1.0)
		Place.BILLABONG:
			for i in 46:
				var p: Vector2 = _wrap(_spot(i) + Vector2(_t * -60.0, _t * 260.0))
				draw_line(p, p + Vector2(-2, 8), Color(0.78, 0.88, 0.95, 0.28), 1.0)
			# Rings where drops land on the water.
			for i in 7:
				var k: float = fposmod(_t * 0.8 + i * 0.37, 1.0)
				var c: Vector2 = Vector2(110 + fposmod(i * 73.0 + floorf(_t * 0.8 + i * 0.37) * 41.0, 300.0), 192 + (i * 11) % 34)
				draw_set_transform(c, 0.0, Vector2(1.0, 0.3))
				draw_arc(Vector2.ZERO, 1.0 + 7.0 * k, 0.0, TAU, 14, Color(0.85, 0.95, 0.9, 0.5 * (1.0 - k)), 1.5)
			draw_set_transform(Vector2.ZERO)
		Place.GUM_FOREST:
			for i in 9:
				var p: Vector2 = _wrap(_spot(i) + Vector2(sin(_t * 1.3 + i) * 12.0 - _t * 4.0, _t * (13.0 + i % 3 * 4.0)))
				draw_line(p, p + Vector2(4, 0).rotated(_t * 1.7 + i), Color(0.45, 0.62, 0.56, 0.8), 1.5)
			for i in 10:
				var p: Vector2 = _wrap(_spot(i + 40) + Vector2(sin(_t * 0.7 + i * 2.0), cos(_t * 0.9 + i)) * 14.0)
				p.y = 90.0 + p.y * 0.55
				var glow: float = maxf(0.0, sin(_t * 1.8 + i * 1.9))
				draw_circle(p, 3.0, Color(0.8, 1.0, 0.45, 0.16 * glow))
				draw_rect(Rect2(p, Vector2.ONE), Color(0.9, 1.0, 0.6, glow))
		Place.FERN_CREEK:
			# Spray off the falls, then motes in the sunbeams.
			for i in 12:
				var k: float = fposmod(_t * 0.35 + i * 0.29, 1.0)
				var p: Vector2 = Vector2(395 + sin(i * 2.4) * (14.0 + 30.0 * k), 208.0 - 26.0 * k)
				draw_circle(p, 2.0 + 5.0 * k, Color(1, 1, 1, 0.16 * (1.0 - k)))
			for i in 9:
				# Water streaks sliding down the face.
				var y: float = 60.0 + fposmod(_t * 130.0 + i * 47.0, 140.0)
				draw_line(Vector2(379 + i * 4, y), Vector2(379 + i * 4, y + 9), Color(1, 1, 1, 0.45), 1.0)
			for i in 18:
				var p: Vector2 = _wrap(_spot(i) + Vector2(sin(_t * 0.8 + i) * 9.0 + _t * 3.0, _t * -5.0))
				draw_rect(Rect2(p, Vector2.ONE), Color(1.0, 1.0, 0.8, 0.45 + 0.3 * sin(_t * 2.0 + i)))
		Place.WORKSITE:
			# Sawdust, and sparks from someone grinding up on the scaffold.
			for i in 16:
				var p: Vector2 = _wrap(_spot(i) + Vector2(_t * (14.0 + i % 5 * 3.0), _t * 5.0 + sin(_t + i) * 4.0))
				draw_rect(Rect2(p, Vector2.ONE), Color(1.0, 0.88, 0.62, 0.5))
			if fposmod(_t, 5.0) < 1.7:
				for i in 9:
					var k: float = fposmod(_t * 2.6 + i * 0.37, 1.0)
					var p: Vector2 = Vector2(322, 158) + Vector2(k * (10.0 + i * 2.6), k * k * 34.0 - k * (i % 4) * 4.0)
					draw_line(p, p + Vector2(-2, -1), Color(1.0, 0.85, 0.4, 1.0 - k), 1.0)
		Place.LOUNGE_ROOM:
			# Dust in the lamplight, and the fairy lights twinkling.
			for i in 18:
				var p: Vector2 = Vector2(330, 90) + _wrap(_spot(i) + Vector2(sin(_t * 0.5 + i) * 10.0, _t * -3.0)) * Vector2(0.36, 0.5)
				draw_rect(Rect2(p, Vector2.ONE), Color(1.0, 0.9, 0.6, 0.25 + 0.25 * sin(_t * 1.6 + i)))
			for i in 31:
				var x: float = 6.0 + i * 17.0
				var glow: float = maxf(0.0, sin(_t * 2.2 + i * 1.7))
				draw_circle(Vector2(x + 0.5, 32.5 + roundf(7.0 * absf(sin(x * 0.03)))), 5.0, Color(1.0, 0.9, 0.6, 0.28 * glow))

class_name FxLayer
extends Node2D

# Every spark, puff and slash in the game, drawn by one node from a
# fixed pool. Hits allocate nothing and add nothing to the tree. Purely
# visual; variation comes from particle index, never from SeededRng.

enum Kind { NONE, DUST, SPARK, RING, SWOOSH }
const CAPACITY: int = 96

static var current: FxLayer = null

var _kind: PackedInt32Array = PackedInt32Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _pos: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _col: PackedColorArray = PackedColorArray()
var _next: int = 0
var _alive: int = 0


func _init() -> void:
	_kind.resize(CAPACITY)
	_age.resize(CAPACITY)
	_life.resize(CAPACITY)
	_pos.resize(CAPACITY)
	_vel.resize(CAPACITY)
	_size.resize(CAPACITY)
	_col.resize(CAPACITY)


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func dust(at: Vector2, dir: float, count: int) -> void:
	for i in count:
		var side: float = dir if dir != 0.0 else (-1.0 if i % 2 == 0 else 1.0)
		var v: Vector2 = Vector2(side * (24.0 + 13.0 * (i % 3)), -10.0 - 9.0 * (i % 2))
		_add(Kind.DUST, at + Vector2(side * 3.0, -1.0), v, 0.36 + 0.05 * (i % 3),
			2.0 + 0.6 * (i % 3), Color(0.93, 0.84, 0.68, 0.8))


func impact(at: Vector2, heft: float, blocked: bool) -> void:
	var hot: Color = Color(0.6, 0.85, 1.0) if blocked else Color(1.0, 0.92, 0.5)
	var cool: Color = Color(0.35, 0.6, 1.0) if blocked else Color(1.0, 0.5, 0.2)
	_add(Kind.RING, at, Vector2.ZERO, 0.2, 11.0 * heft, Color(1, 1, 1, 0.9))
	for i in 9:
		var a: float = TAU * i / 9.0 + 0.35
		var speed: float = (95.0 + 40.0 * (i % 3)) * heft
		_add(Kind.SPARK, at, Vector2(cos(a), sin(a)) * speed, 0.2 + 0.04 * (i % 3),
			3.5 + heft, hot if i % 2 == 0 else cool)
	var cam: Node = get_tree().get_first_node_in_group(&"stage_camera")
	if cam != null:
		cam.shake((1.0 + 2.2 * heft) * (0.5 if blocked else 1.0))


# Heavy landing.
# A crisp starburst: bigger and cleaner than a hit.
func parry(at: Vector2) -> void:
	_add(Kind.RING, at, Vector2.ZERO, 0.26, 26.0, Color(1, 1, 1, 0.95))
	_add(Kind.RING, at, Vector2.ZERO, 0.18, 14.0, Color(1.0, 0.85, 0.3, 0.95))
	for i in 12:
		var a: float = TAU * i / 12.0
		_add(Kind.SPARK, at, Vector2(cos(a), sin(a)) * (150.0 if i % 2 == 0 else 95.0), 0.22, 2.0,
			Color(1, 1, 1) if i % 2 == 0 else Color(1.0, 0.85, 0.3))
	var cam: Node = get_tree().get_first_node_in_group(&"stage_camera")
	if cam != null:
		cam.shake(1.5)


func slam(at: Vector2) -> void:
	dust(at, 0.0, 12)
	_add(Kind.RING, at, Vector2.ZERO, 0.28, 30.0, Color(1.0, 0.93, 0.78, 0.8))
	var cam: Node = get_tree().get_first_node_in_group(&"stage_camera")
	if cam != null:
		cam.shake(5.0)


# A body slamming into a side wall. The middle of the view is x = 240.
func wall_hit(at: Vector2) -> void:
	var inward: float = 1.0 if at.x < 240.0 else -1.0
	for i in 7:
		_add(Kind.DUST, at + Vector2(-inward * 8.0, (i - 3) * 5.0),
			Vector2(inward * (34.0 + 12.0 * (i % 3)), (i - 3) * 13.0), 0.34, 2.2, Color(0.93, 0.84, 0.68, 0.85))
	var cam: Node = get_tree().get_first_node_in_group(&"stage_camera")
	if cam != null:
		cam.shake(2.5)


# Venom rising off a poisoned fighter. `n` varies the drift.
func bubble(at: Vector2, n: int) -> void:
	_add(Kind.DUST, at + Vector2(((n * 7) % 5 - 2) * 4.0, 0), Vector2(((n * 3) % 3 - 1) * 8.0, -26.0),
		0.6, 1.3 + 0.4 * (n % 2), Color(0.62, 0.95, 0.3, 0.9))


# Crescent sweeping through a melee hitbox. `reach` points from the
# fighter to the hitbox centre.
func swoosh(from: Vector2, reach: Vector2, height: float) -> void:
	_add(Kind.SWOOSH, from, reach, 0.14, height, Color(1.0, 0.97, 0.85, 0.85))


func _add(kind: int, at: Vector2, v: Vector2, life: float, size: float, c: Color) -> void:
	# Overwrites the oldest when full; nobody will miss it.
	var i: int = _next
	_next = (_next + 1) % CAPACITY
	_kind[i] = kind
	_age[i] = 0.0
	_life[i] = life
	_pos[i] = at
	_vel[i] = v
	_size[i] = size
	_col[i] = c
	_alive = 1


func _process(delta: float) -> void:
	if _alive == 0:
		return
	_alive = 0
	for i in CAPACITY:
		if _kind[i] == Kind.NONE:
			continue
		_age[i] += delta
		if _age[i] >= _life[i]:
			_kind[i] = Kind.NONE
			continue
		_alive += 1
		if _kind[i] != Kind.SWOOSH:
			_pos[i] += _vel[i] * delta
			_vel[i] *= exp(-5.0 * delta)
	queue_redraw()


func _draw() -> void:
	for i in CAPACITY:
		if _kind[i] == Kind.NONE:
			continue
		var k: float = _age[i] / _life[i]
		var c: Color = _col[i]
		c.a *= 1.0 - k
		match _kind[i]:
			Kind.DUST:
				draw_circle(_pos[i], _size[i] * (1.0 + k), c)
			Kind.SPARK:
				var tail: Vector2 = _vel[i].normalized() * _size[i] * (1.0 - k * 0.5)
				draw_line(_pos[i] - tail, _pos[i] + tail, c, 1.6)
			Kind.RING:
				var grow: float = 1.0 - (1.0 - k) * (1.0 - k)
				draw_arc(_pos[i], 2.0 + _size[i] * grow, 0.0, TAU, 18, c, 2.5 * (1.0 - k) + 0.5)
			Kind.SWOOSH:
				var r: float = _vel[i].length() + 5.0
				var mid: float = _vel[i].angle()
				var half: float = clampf(_size[i] / r, 0.5, 1.1)
				var lead: float = mid - half + 2.0 * half * minf(1.0, k * 2.2)
				draw_arc(_pos[i], r, mid - half, lead + 0.1, 12, c, 4.0 * (1.0 - k) + 1.0)
				draw_arc(_pos[i], r - 4.0, mid - half * 0.7, lead, 10, Color(c, c.a * 0.5), 2.0)

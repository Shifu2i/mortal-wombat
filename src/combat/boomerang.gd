class_name Boomerang
extends RefCounted

# A thrown boomerang: flies out slowing down, turns, then chases its owner
# home. It can hit once each way. Part of the sim, so ints only; positions
# are 16.16 fixed point. Every fighter has one, mostly not in use.

const FX_ONE: int = 65536
const HALF: Vector2i = Vector2i(9, 7)       # hitbox half size, px
const FLOOR_PX: int = 212                   # top of the stage floor
const EDGE_PX: int = 8                      # turns back this far from a wall
const VIEW_WIDTH: int = 480
const RETURN_GAIN: int = 30                 # 1/100 px per tick, per tick
const CATCH_PX: int = 16
const LOST_AFTER: int = 240                 # ticks, in case it is never caught

var live: bool = false
var x: int = 0
var y: int = 0
var vx: int = 0
var vy: int = 0
var age: int = 0
var returning_for: int = 0                  # ticks since it turned, 0 = outward
var can_hit: bool = false
var attack_id: int = 0
var damage: int = 0
var move: Resource = null

var caught: int = 0                         # counter for sound; sim ignores it
var _way: Vector2i = Vector2i.ZERO


func throw(p_move: Resource, at_x: int, at_y: int, way: Vector2i, p_damage: int, id: int) -> void:
	live = true
	move = p_move
	x = at_x
	y = at_y
	_way = way
	age = 0
	returning_for = 0
	can_hit = true
	damage = p_damage
	attack_id = id


func drop() -> void:
	live = false


func tick(owner_x: int, owner_y: int) -> void:
	if not live:
		return
	age += 1
	if returning_for == 0:
		# Slows evenly to a stop, then turns.
		var speed: int = move.throw_speed * (move.throw_ticks - age) / move.throw_ticks * FX_ONE / 100
		if _way.x != 0 and _way.y != 0:
			speed = speed * 181 / 256       # 1/sqrt(2)
		vx = _way.x * speed
		vy = _way.y * speed
		if age >= move.throw_ticks:
			turn_back()
	else:
		returning_for += 1
		var dx: int = owner_x - x
		var dy: int = owner_y - y
		# Close enough to the true distance, and exact on every machine.
		var far: int = maxi(absi(dx), absi(dy)) + mini(absi(dx), absi(dy)) * 3 / 8
		if far <= CATCH_PX * FX_ONE:
			live = false
			caught += 1
			return
		var speed: int = mini(move.throw_speed, returning_for * RETURN_GAIN) * FX_ONE / 100
		vx = dx * speed / far
		vy = dy * speed / far
	x += vx
	y += vy
	y = mini(y, (FLOOR_PX - HALF.y) * FX_ONE)
	if returning_for == 0 and (x < EDGE_PX * FX_ONE or x > (VIEW_WIDTH - EDGE_PX) * FX_ONE):
		x = clampi(x, EDGE_PX * FX_ONE, (VIEW_WIDTH - EDGE_PX) * FX_ONE)
		turn_back()
	if age > LOST_AFTER:
		live = false


# Coming back it can hit again.
func turn_back() -> void:
	if returning_for == 0:
		returning_for = 1
		can_hit = true


func overlaps(cx: int, cy: int, half_w: int, half_h: int) -> bool:
	return (absi(cx - x) < (HALF.x + half_w) * FX_ONE
		and absi(cy - y) < (HALF.y + half_h) * FX_ONE)


func state() -> Array:
	return [live, x, y, vx, vy, age, returning_for, can_hit, attack_id, damage] if live else [false]

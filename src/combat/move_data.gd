class_name MoveData
extends Resource

# One attack, as data. Everything is an int so hits resolve identically
# on every machine. Frame windows are half-open: the hitbox is live while
# startup <= f < active_end, and the move ends at f == total.

@export var move_name: String = "Move"
@export var anim: StringName = &"bite"      # pose the rig plays

@export var startup: int = 3
@export var active_end: int = 6
@export var total: int = 12

@export var damage: int = 8
@export var base_knockback: int = 30
@export var knockback_scale_pct: int = 100
@export var angle_degrees: int = 40         # 0 = forward, 90 = up

@export var size_px: Vector2i = Vector2i(20, 16)
@export var offset_px: Vector2i = Vector2i(12, -10)  # facing right
@export var reach_px: int = 16              # hitbox distance when aimed

@export var aimable: bool = true            # 8-way aim, plus a damage bonus in the air
@export var ground_only: bool = false
@export var once_per_air: bool = false      # refreshes on landing
@export var rehit_every: int = 0            # 0 = hits once

# Self-propulsion, in 1/100 px per tick. drive_x overrides walking for
# the whole move; launch_y is applied once when startup ends.
@export var drive_x: int = 0
@export var launch_y: int = 0

# Ticks of poison inflicted by an unblocked hit.
@export var poison: int = 0

# Ticks of dizziness (left and right swapped) from an unblocked hit.
@export var dizzy: int = 0

# Sky drop: climb out of view, steer, then fall on someone. Runs on its
# own phases (see character_base), so active_end and total only bound it.
@export var sky_drop: bool = false

# Boomerang: thrown when startup ends, one out at a time. Slows from
# throw_speed (1/100 px per tick) to nothing over throw_ticks, then returns.
@export var throws: bool = false
@export var throw_speed: int = 720
@export var throw_ticks: int = 46

# Gap to the opponent, in px, at which a bot considers this as a special.
@export var ai_range: Vector2i = Vector2i(45, 95)


static func make(values: Dictionary) -> Resource:
	var m: Resource = new()
	for key in values:
		m.set(key, values[key])
	return m

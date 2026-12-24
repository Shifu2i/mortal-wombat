class_name MenuNav
extends RefCounted

# Menu input. Arrows, Enter and the pad always work, whatever the player
# has rebound; their own movement and light attack keys work too.


static func _hit(fixed: StringName, custom: StringName) -> bool:
	return Input.is_action_just_pressed(fixed) or Input.is_action_just_pressed(custom)


static func x() -> int:
	return int(_hit(&"ui_right", &"move_right")) - int(_hit(&"ui_left", &"move_left"))


static func y() -> int:
	return int(_hit(&"ui_down", &"move_down")) - int(_hit(&"ui_up", &"move_up"))


# Jump is here because it is A on a pad, which Godot's own ui_accept does
# not include. Moving wins, so Space or Enter bound to a direction does not also select.
static func accept() -> bool:
	return x() == 0 and y() == 0 and (
		_hit(&"ui_accept", &"attack") or Input.is_action_just_pressed(&"jump"))


static func back() -> bool:
	return Input.is_action_just_pressed(&"menu")

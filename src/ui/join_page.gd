class_name JoinPage
extends "res://src/ui/menu_page.gd"

# Each player presses a button to claim their controller. First press is
# player 1. One of them may use the keyboard.

const Buffer := preload("res://src/core/input_buffer.gd")

const NOBODY: int = -99

var sources: Array[int] = [NOBODY, NOBODY]
var _both_since: float = -1.0


func _init() -> void:
	super()
	dim_behind = 0.35


func _opened() -> void:
	sources = [NOBODY, NOBODY]
	_both_since = -1.0


func _navigate() -> void:
	if Nav.back():
		menu.back()
	elif _both_since >= 0.0 and _t - _both_since > 0.6:
		menu.go(menu.versus)


func _input(event: InputEvent) -> void:
	if not visible or _deaf > 0 or event.is_action(&"menu"):
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_B and event.device in sources:
			_leave(event.device)
		else:
			_join(event.device)
	elif event is InputEventKey and event.pressed and not event.echo:
		_join(Buffer.KEYBOARD)


func _join(source: int) -> void:
	if source in sources:
		return
	var free: int = sources.find(NOBODY)
	if free < 0:
		return
	sources[free] = source
	if not NOBODY in sources:
		_both_since = _t


func _leave(source: int) -> void:
	sources[sources.find(source)] = NOBODY
	_both_since = -1.0


func _draw_behind() -> void:
	heading("TWO PLAYERS", 40)
	for i in 2:
		var r: Rect2 = Rect2(60 + i * 190, 84, 170, 62)
		var here: bool = sources[i] != NOBODY
		if here:
			warning_sign(r)
		else:
			plank(r, i)
		var ink: Color = INK if here else PAPER
		text("PLAYER %d" % (i + 1), r.position + Vector2(0, 20), ink, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, HEAVY)
		var line: String = "Press any button"
		if here:
			line = "Keyboard" if sources[i] == Buffer.KEYBOARD else "Gamepad ready"
		if here or fmod(_t, 1.0) < 0.7:
			text(line, r.position + Vector2(0, 42), ink, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	text_on_scene("Pick up a gamepad each and press a button.", Vector2(0, 170), PAPER, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)
	text_on_scene("Someone short a gamepad? They can use the keyboard.", Vector2(0, 184), DIM, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)

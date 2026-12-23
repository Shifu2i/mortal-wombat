class_name ControlsPage
extends "res://src/ui/menu_page.gd"

# Lists every control and lets the player replace it by pressing the new
# key or pad button. Changes save as they are made.

const Bindings := preload("res://src/ui/key_bindings.gd")

const KEYS_X: float = 128.0
const PADS_X: float = 244.0

var _listening: bool = false


func _init() -> void:
	super()
	area = Rect2(34, 42, 412, 0)
	row_h = 16.0
	dim_behind = 0.6


func _ready() -> void:
	for title in Bindings.TITLES:
		add_row(title, func() -> void: _listening = true)
	add_row("Reset to defaults", func() -> void: Bindings.reset(); Bindings.save())
	add_row("Back", func() -> void: menu.back())


func _opened() -> void:
	_listening = false


func _navigate() -> void:
	if not _listening:
		super()


func _input(event: InputEvent) -> void:
	if not visible or not _listening:
		return
	if event.is_action_pressed(&"menu"):
		_stop_listening()
		return
	var picked: InputEvent = Bindings.bindable(event)
	if picked != null:
		Bindings.rebind(Bindings.ACTIONS[index], picked)
		Bindings.save()
		_stop_listening()


func _stop_listening() -> void:
	_listening = false
	_deaf = 2


func _gui_input(event: InputEvent) -> void:
	if not _listening:
		super(event)


func _draw_behind() -> void:
	heading("CONTROLS", 7)
	text_on_scene("Keyboard", area.position + Vector2(KEYS_X, -4), SIGN)
	text_on_scene("Gamepad", area.position + Vector2(PADS_X, -4), SIGN)
	var hint: String = "Press the new key or button. Esc cancels." if _listening else "Enter: change    Esc: back"
	text_on_scene(hint, Vector2(0, 250), PAPER, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)


func _draw_row(i: int) -> void:
	if i >= Bindings.ACTIONS.size():
		super(i)
		return
	var r: Rect2 = row_rect(i)
	var picked: bool = i == index
	if picked:
		warning_sign(r)
		boomerang(Vector2(r.position.x - 11.0, r.get_center().y))
	else:
		plank(r, i)
	var ink: Color = INK if picked else PAPER
	text(rows[i].label, r.position + Vector2(9, 10), ink)
	if picked and _listening:
		if fmod(_t, 0.6) < 0.4:
			text("...", r.position + Vector2(KEYS_X, 10), ink)
		return
	text(Bindings.describe(Bindings.ACTIONS[i], false), r.position + Vector2(KEYS_X, 10), ink)
	text(Bindings.describe(Bindings.ACTIONS[i], true), r.position + Vector2(PADS_X, 10), ink)

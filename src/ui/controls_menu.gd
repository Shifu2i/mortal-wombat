class_name ControlsMenu
extends ColorRect

# Lists every control and lets the player replace it by pressing the new
# key or pad button. Changes save as they are made.

const Bindings := preload("res://src/ui/key_bindings.gd")
const Nav := preload("res://src/ui/menu_nav.gd")

const ROW_HEIGHT: int = 15
const TOP: int = 40
const IDLE_COLOUR: Color = Color(0.8, 0.76, 0.86)
const PICKED_COLOUR: Color = Color(1, 0.85, 0.45)

@onready var _hint: Label = $Hint

var _rows: Array[Label] = []
var _keys: Array[Label] = []
var _pads: Array[Label] = []
var _row: int = 0
var _listening: bool = false
# Frames to ignore menu input after a rebind, so the key just pressed does
# not also act as a menu key.
var _deaf: int = 0


func _ready() -> void:
	visible = false
	var titles: PackedStringArray = Bindings.TITLES.duplicate()
	titles.append_array(["Reset to defaults", "Back"])
	for i in titles.size():
		var y: int = TOP + i * ROW_HEIGHT + (4 if i >= Bindings.ACTIONS.size() else 0)
		_rows.append(_label(titles[i], 16, y, 110))
		_keys.append(_label("", 130, y, 110))
		_pads.append(_label("", 240, y, 150))


func _label(text: String, x: int, y: int, width: int) -> Label:
	var l: Label = _hint.duplicate()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = Vector2(x, y)
	l.size = Vector2(width, ROW_HEIGHT)
	add_child(l)
	return l


func open() -> void:
	_row = 0
	_listening = false
	_deaf = 2
	visible = true
	_refresh()


func _process(_delta: float) -> void:
	if not visible or _listening:
		return
	if _deaf > 0:
		_deaf -= 1
		return
	var move: int = Nav.y()
	if move != 0:
		_row = posmod(_row + move, _rows.size())
		_refresh()
	elif Nav.back():
		visible = false
	elif Nav.accept():
		if _row < Bindings.ACTIONS.size():
			_listening = true
		elif _row == Bindings.ACTIONS.size():
			Bindings.reset()
			Bindings.save()
		else:
			visible = false
		_refresh()


func _input(event: InputEvent) -> void:
	if not visible or not _listening:
		return
	if event.is_action_pressed(&"menu"):
		_stop_listening()
		return
	var picked: InputEvent = Bindings.bindable(event)
	if picked != null:
		Bindings.rebind(Bindings.ACTIONS[_row], picked)
		Bindings.save()
		_stop_listening()


func _stop_listening() -> void:
	_listening = false
	_deaf = 2
	_refresh()


func _refresh() -> void:
	for i in _rows.size():
		var colour: Color = PICKED_COLOUR if i == _row else IDLE_COLOUR
		_rows[i].modulate = colour
		_keys[i].modulate = colour
		_pads[i].modulate = colour
		if i < Bindings.ACTIONS.size():
			var waiting: bool = _listening and i == _row
			_keys[i].text = "Press a key or button" if waiting else Bindings.describe(Bindings.ACTIONS[i], false)
			_pads[i].text = "" if waiting else Bindings.describe(Bindings.ACTIONS[i], true)
	_hint.text = "Esc: cancel" if _listening else "Up / Down: choose    Enter: change    Esc: back"

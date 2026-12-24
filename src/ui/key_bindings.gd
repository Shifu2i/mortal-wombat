class_name KeyBindings
extends RefCounted

# Changes, names and saves the player's controls. It only edits Godot's
# InputMap, so InputBuffer and the sim never know a key was rebound.
#
# Two rules keep every layout playable: a key belongs to one action at a
# time, and an action never ends up without one (the two swap instead).

const PATH: String = "user://controls.cfg"

# Rebindable actions with their on-screen names. Order is menu order.
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump",
	&"attack", &"kick", &"roll", &"block", &"reset"]
const TITLES: PackedStringArray = [
	"Left", "Right", "Aim up", "Aim down", "Jump",
	"Light attack", "Heavy attack", "Special", "Block", "Restart"]

# Kept free so there is always a way back to the menu.
const RESERVED_KEYS: PackedInt32Array = [KEY_ESCAPE, KEY_F3]
const RESERVED_BUTTONS: PackedInt32Array = [JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]

const STICK_THRESHOLD: float = 0.6
const BUTTON_NAMES: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right"}
const AXIS_NAMES: Dictionary = {
	"0-": "Stick left", "0+": "Stick right", "1-": "Stick up", "1+": "Stick down",
	"2-": "R-stick left", "2+": "R-stick right", "3-": "R-stick up", "3+": "R-stick down",
	"4+": "LT", "5+": "RT"}


# A clean event to bind, or null if this input cannot be used.
static func bindable(event: InputEvent) -> InputEvent:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return null if code == 0 or code in RESERVED_KEYS else _key(code)
	if event is InputEventJoypadButton and event.pressed:
		return null if event.button_index in RESERVED_BUTTONS else _button(event.button_index)
	if event is InputEventJoypadMotion and absf(event.axis_value) > STICK_THRESHOLD:
		return _axis(event.axis, signf(event.axis_value))
	return null


static func rebind(action: StringName, event: InputEvent) -> void:
	var mine: Array[InputEvent] = _events(action, _is_pad(event))
	for e in mine:
		if _same(e, event):
			return
	var old: InputEvent = mine[0] if not mine.is_empty() else null

	for other in ACTIONS:
		for e in _events(other, _is_pad(event)):
			if _same(e, event):
				InputMap.action_erase_event(other, e)
				if old != null and _events(other, _is_pad(event)).is_empty():
					InputMap.action_add_event(other, old)

	# The new input goes first, where labels and the next rebind look.
	if old != null:
		InputMap.action_erase_event(action, old)
	var rest: Array[InputEvent] = InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	for e in rest:
		InputMap.action_add_event(action, e)


static func reset() -> void:
	for action in ACTIONS:
		InputMap.action_erase_events(action)
		for e in ProjectSettings.get_setting("input/" + action).events:
			InputMap.action_add_event(action, e)


# "A / Left" for the keyboard, "Stick left / D-pad left" for the pad.
static func describe(action: StringName, pad: bool) -> String:
	var names: PackedStringArray = PackedStringArray()
	for e in _events(action, pad):
		names.append(_name(e))
	return " / ".join(names)


# Just the main key or button, for hints.
static func short_key(action: StringName, pad: bool = false) -> String:
	var keys: Array[InputEvent] = _events(action, pad)
	return _name(keys[0]) if not keys.is_empty() else "-"


static func save(path: String = PATH) -> void:
	var file: ConfigFile = ConfigFile.new()
	for action in ACTIONS:
		var out: Array = []
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				out.append(["key", e.physical_keycode])
			elif e is InputEventJoypadButton:
				out.append(["button", e.button_index])
			elif e is InputEventJoypadMotion:
				out.append(["axis", e.axis, int(signf(e.axis_value))])
		file.set_value("controls", action, out)
	file.save(path)


# Anything missing or unreadable keeps its default.
static func load_saved(path: String = PATH) -> void:
	reset()
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return
	for action in ACTIONS:
		if not file.has_section_key("controls", action):
			continue
		var saved: Variant = file.get_value("controls", action)
		if not saved is Array:
			continue
		var events: Array[InputEvent] = []
		for row in saved:
			if not row is Array or row.size() < 2 or not row[1] is int:
				continue
			match row[0]:
				"key": events.append(_key(row[1]))
				"button": events.append(_button(row[1]))
				"axis":
					if row.size() == 3 and row[2] is int:
						events.append(_axis(row[1], row[2]))
		if events.is_empty():
			continue
		InputMap.action_erase_events(action)
		for e in events:
			InputMap.action_add_event(action, e)


static func _events(action: StringName, pad: bool) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	for e in InputMap.action_get_events(action):
		if _is_pad(e) == pad:
			out.append(e)
	return out


static func _is_pad(e: InputEvent) -> bool:
	return not e is InputEventKey


static func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return a.physical_keycode == b.physical_keycode
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return a.button_index == b.button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		return a.axis == b.axis and signf(a.axis_value) == signf(b.axis_value)
	return false


static func _name(e: InputEvent) -> String:
	if e is InputEventKey:
		return OS.get_keycode_string(e.physical_keycode)
	if e is InputEventJoypadButton:
		return BUTTON_NAMES.get(e.button_index, "Button %d" % e.button_index)
	var id: String = "%d%s" % [e.axis, "+" if e.axis_value > 0.0 else "-"]
	return AXIS_NAMES.get(id, "Axis " + id)


# device -1 means any keyboard or pad.
static func _key(code: int) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.device = -1
	e.physical_keycode = code
	return e


static func _button(index: int) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.device = -1
	e.button_index = index
	return e


static func _axis(axis: int, direction: float) -> InputEventJoypadMotion:
	var e: InputEventJoypadMotion = InputEventJoypadMotion.new()
	e.device = -1
	e.axis = axis
	e.axis_value = direction
	return e

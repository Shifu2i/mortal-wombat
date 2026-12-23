class_name FighterSelect
extends CanvasLayer

# Pick a fighter, a rival and how hard the rival tries. The picks appear
# live on the stage behind the panel, standing idle, until you start.

const Manager := preload("res://src/core/fight_manager.gd")
const Roster := preload("res://src/characters/roster.gd")
const Bot := preload("res://src/ai/bot_brain.gd")

@export var manager_path: NodePath = ^".."

@onready var _manager: Manager = get_node(manager_path)
@onready var _rows: Array[Label] = [$Panel/You, $Panel/Rival, $Panel/Level]
@onready var _blurb: Label = $Panel/Blurb

var _row: int = 0
var _you: int = Roster.WOMBAT
var _rival: int = Roster.KANGAROO
var _level: int = Bot.Level.EASY


func _ready() -> void:
	open()


func open() -> void:
	visible = true
	_preview()


func _process(_delta: float) -> void:
	if not visible:
		if Input.is_action_just_pressed(&"menu"):
			open()
		return
	if Input.is_action_just_pressed(&"ui_accept") or Input.is_action_just_pressed(&"attack"):
		visible = false
		_manager.start_match([_you, _rival] as Array[int], [Manager.HUMAN, _level] as Array[int])
		return
	var down: int = int(Input.is_action_just_pressed(&"move_down")) - int(Input.is_action_just_pressed(&"move_up"))
	var side: int = int(Input.is_action_just_pressed(&"move_right")) - int(Input.is_action_just_pressed(&"move_left"))
	if down != 0:
		_row = posmod(_row + down, _rows.size())
		_refresh()
	if side != 0:
		var count: int = Roster.all().size()
		match _row:
			0: _you = posmod(_you + side, count)
			1: _rival = posmod(_rival + side, count)
			2: _level = posmod(_level + side, Bot.LEVEL_NAMES.size())
		if _row == 2:
			_refresh()
		else:
			_preview()


func _preview() -> void:
	_manager.start_match([_you, _rival] as Array[int], [Bot.Level.DUMMY, Bot.Level.DUMMY] as Array[int])
	_refresh()


func _refresh() -> void:
	var all: Array[Resource] = Roster.all()
	var values: Array[String] = [all[_you].display_name, all[_rival].display_name, Bot.LEVEL_NAMES[_level]]
	var titles: Array[String] = ["You", "Rival", "Skill"]
	for i in _rows.size():
		_rows[i].text = "%s   %s" % [titles[i], ("< %s >" if i == _row else "%s") % values[i]]
		_rows[i].modulate = Color(1, 0.85, 0.45) if i == _row else Color(0.8, 0.76, 0.86)
	_blurb.text = all[_rival if _row == 1 else _you].blurb

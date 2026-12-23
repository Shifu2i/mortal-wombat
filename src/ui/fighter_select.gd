class_name FighterSelect
extends CanvasLayer

# Pick a fighter, a rival and how hard the rival tries. The picks appear
# live on the stage behind the panel, standing idle, until you start.

const Manager := preload("res://src/core/fight_manager.gd")
const Roster := preload("res://src/characters/roster.gd")
const Bot := preload("res://src/ai/bot_brain.gd")
const Bindings := preload("res://src/ui/key_bindings.gd")
const Habitat := preload("res://src/visual/habitat.gd")
const Nav := preload("res://src/ui/menu_nav.gd")
const Controls := preload("res://src/ui/controls_menu.gd")

const PLACE_ROW: int = 3
const CONTROLS_ROW: int = 4

@export var manager_path: NodePath = ^".."
@export var habitat_path: NodePath = ^"../TestStage/Art"

@onready var _manager: Manager = get_node(manager_path)
@onready var _habitat: Habitat = get_node(habitat_path)
@onready var _rows: Array[Label] = [$Panel/You, $Panel/Rival, $Panel/Level, $Panel/Place, $Panel/Controls]
@onready var _blurb: Label = $Panel/Blurb
@onready var _moves: Label = $Panel/Moves
@onready var _hint: Label = $Panel/Hint
@onready var _panel: ColorRect = $Panel
@onready var _controls: Controls = $ControlsMenu

var _row: int = 0
var _you: int = Roster.WOMBAT
var _rival: int = Roster.KANGAROO
var _level: int = Bot.Level.EASY
# Fights happen on the rival's home ground until the player picks a place.
var _place: int = 0
var _place_picked: bool = false


func _ready() -> void:
	Bindings.load_saved()
	open()


func open() -> void:
	visible = true
	_preview()


func _process(_delta: float) -> void:
	if not visible:
		if Nav.back():
			open()
		return
	if not _panel.visible:
		# The controls page is up. Come back once it closes, ignoring the
		# press that closed it.
		if not _controls.visible:
			_panel.visible = true
			_refresh()
		return
	if Nav.accept():
		if _row == CONTROLS_ROW:
			_panel.visible = false
			_controls.open()
			return
		visible = false
		_manager.start_match([_you, _rival] as Array[int], [Manager.HUMAN, _level] as Array[int])
		return
	var down: int = Nav.y()
	var side: int = Nav.x()
	if down != 0:
		_row = posmod(_row + down, _rows.size())
		_refresh()
	if side != 0:
		var count: int = Roster.all().size()
		match _row:
			0: _you = posmod(_you + side, count)
			1: _rival = posmod(_rival + side, count)
			2: _level = posmod(_level + side, Bot.LEVEL_NAMES.size())
			PLACE_ROW:
				_place = posmod(_place + side, Habitat.NAMES.size())
				_place_picked = true
		if _row >= 2:
			_refresh()
		else:
			_preview()


func _preview() -> void:
	_manager.start_match([_you, _rival] as Array[int], [Bot.Level.DUMMY, Bot.Level.DUMMY] as Array[int])
	_refresh()


func _refresh() -> void:
	var all: Array[Resource] = Roster.all()
	if not _place_picked:
		_place = all[_rival].home
	_habitat.show_place(_place)
	var values: Array[String] = [all[_you].display_name, all[_rival].display_name, Bot.LEVEL_NAMES[_level], Habitat.NAMES[_place]]
	var titles: Array[String] = ["You", "Rival", "Skill", "Place"]
	for i in _rows.size():
		if i == CONTROLS_ROW:
			_rows[i].text = "Change controls"
		else:
			_rows[i].text = "%s   %s" % [titles[i], ("< %s >" if i == _row else "%s") % values[i]]
		_rows[i].modulate = Color(1, 0.85, 0.45) if i == _row else Color(0.8, 0.76, 0.86)
	var shown: Resource = all[_rival if _row == 1 else _you]
	_blurb.text = shown.blurb
	_moves.text = "%s: %s    %s: %s    %s: %s    %s: Block" % [
		Bindings.short_key(&"attack"), shown.moves[0].move_name,
		Bindings.short_key(&"kick"), shown.moves[1].move_name,
		Bindings.short_key(&"roll"), shown.moves[2].move_name,
		Bindings.short_key(&"block")]
	_hint.text = "Arrows: choose    Enter: %s    Esc: back here" % (
		"open" if _row == CONTROLS_ROW else "fight")

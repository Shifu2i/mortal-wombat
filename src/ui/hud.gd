class_name MatchHud
extends CanvasLayer

# Match readout. Text is only rebuilt when a value changes.

const Manager := preload("res://src/core/fight_manager.gd")
const Bot := preload("res://src/ai/bot_brain.gd")

@export var manager_path: NodePath = ^".."

@onready var _manager: Manager = get_node(manager_path)
@onready var _names: Array[Label] = [$Left/Name, $Right/Name]
@onready var _percents: Array[Label] = [$Left/Percent, $Right/Percent]
@onready var _scores: Array[Label] = [$Left/Score, $Right/Score]
@onready var _banner: Label = $Banner

var _shown: Array[int] = [-1, -1]
var _pop: Array[float] = [0.0, 0.0]


func _process(delta: float) -> void:
	if _manager.fighters.is_empty():
		return
	# Slot 0 only has a bot while the select screen is previewing.
	visible = _manager.bots[0] == null
	for i in 2:
		var f: Node = _manager.fighters[i]
		var foe: Node = _manager.fighters[1 - i]
		var key: int = hash([f.get_instance_id(), f.damage_percent, foe.falls])
		if key != _shown[i]:
			_shown[i] = key
			_refresh(i, f, foe)
			_pop[i] = 1.0
		_pop[i] = maxf(0.0, _pop[i] - delta * 6.0)
		_percents[i].scale = Vector2.ONE * (1.0 + 0.35 * _pop[i])

	var age: int = _manager.clock.frame - _manager.last_event_frame
	_banner.visible = age < 50 and _manager.last_event != ""
	if _banner.visible:
		_banner.text = _manager.last_event
		_banner.modulate.a = clampf((50 - age) / 15.0, 0.0, 1.0)
		_banner.scale = Vector2.ONE * (1.0 + maxf(0.0, 8 - age) * 0.08)


func _refresh(i: int, f: Node, foe: Node) -> void:
	var who: String = "You"
	if _manager.bots[i] != null:
		who = Bot.LEVEL_NAMES[_manager.bots[i].level]
	_names[i].text = "%s · %s" % [f.stats.display_name, who]
	_percents[i].text = "%d%%" % f.damage_percent
	# White, through orange, to red by 120%.
	_percents[i].modulate = Color(1, 0.97, 0.9).lerp(Color(1, 0.22, 0.16), clampf(f.damage_percent / 120.0, 0.0, 1.0))
	_scores[i].text = "KOs %d" % foe.falls

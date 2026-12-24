class_name MatchHud
extends CanvasLayer

# Health bars, names, KO counts and the banner.

const Manager := preload("res://src/core/fight_manager.gd")
const Bot := preload("res://src/ai/bot_brain.gd")

@export var manager_path: NodePath = ^".."

@onready var _manager: Manager = get_node(manager_path)
@onready var _sides: Array[Control] = [$Left, $Right]
@onready var _banner: Label = $Banner

const FULL: Color = Color(0.38, 0.86, 0.42)
const LOW: Color = Color(0.95, 0.25, 0.18)
const POISONED: Color = Color(0.70, 0.95, 0.20)

# Set by the menu. Previews and demos have no HUD.
var shown: bool = false

# What each bar currently shows, 0..1. The trail lags behind so the size of
# a hit stays readable for a moment.
var _trail: Array[float] = [1.0, 1.0]
var _shown: Array[int] = [-1, -1]


func _process(delta: float) -> void:
	if _manager.fighters.is_empty():
		return
	visible = shown
	for i in 2:
		_update_side(i, delta)

	var age: int = _manager.clock.frame - _manager.last_event_frame
	_banner.visible = age < 50 and _manager.last_event != ""
	if _banner.visible:
		_banner.text = _manager.last_event
		_banner.modulate.a = clampf((50 - age) / 15.0, 0.0, 1.0)
		_banner.scale = Vector2.ONE * (1.0 + maxf(0.0, 8 - age) * 0.08)


func _update_side(i: int, delta: float) -> void:
	var f: Node = _manager.fighters[i]
	var foe: Node = _manager.fighters[1 - i]
	var side: Control = _sides[i]
	var ratio: float = float(f.health) / f.stats.max_health
	_trail[i] = maxf(ratio, _trail[i] - delta * 0.45)

	_fill(side.get_node("Fill"), side.get_node("Back"), i, ratio)
	_fill(side.get_node("Trail"), side.get_node("Back"), i, _trail[i])
	var colour: Color = LOW.lerp(FULL, smoothstep(0.2, 0.65, ratio))
	if f.poison > 0:
		colour = POISONED
	side.get_node("Fill").color = colour

	var key: int = hash([f.get_instance_id(), f.health, foe.falls])
	if key == _shown[i]:
		return
	_shown[i] = key
	var who: String = "Player %d" % (i + 1) if _manager.is_versus() else "You"
	if _manager.bots[i] != null:
		who = Bot.LEVEL_NAMES[_manager.bots[i].level]
	side.get_node("Name").text = "%s · %s" % [f.stats.display_name, who]
	side.get_node("Score").text = "KOs %d" % foe.falls
	side.get_node("Health").text = str(f.health)


# Both bars empty toward the screen edge, so what is left meets in the middle.
func _fill(bar: ColorRect, back: ColorRect, i: int, ratio: float) -> void:
	var full: float = back.size.x - 2.0
	bar.size.x = full * ratio
	bar.position.x = back.position.x + 1.0 + (full * (1.0 - ratio) if i == 0 else 0.0)

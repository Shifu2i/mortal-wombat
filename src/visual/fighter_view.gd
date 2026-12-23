class_name FighterView
extends Node2D

# Everything on screen that belongs to one fighter: the rig, its shadow,
# the percentage and the stamina bar. Reads the fighter, never writes it.

const Fighter := preload("res://src/characters/character_base.gd")
const ALT_TINT: Color = Color(0.70, 0.86, 1.12)

@onready var _shadow: Polygon2D = $Shadow
@onready var _percent: Label = $Percent
@onready var _bar_bg: ColorRect = $StaminaBg
@onready var _bar: ColorRect = $StaminaBar

var _fighter: Fighter = null
var _shown_percent: int = -1


func _ready() -> void:
	_fighter = get_parent()
	var rig: Node2D = _fighter.stats.rig.new()
	add_child(rig)
	move_child(rig, 1)
	rig.attach(_fighter)
	# Mirror matches need telling apart.
	if _fighter.alt_colours:
		rig.tint = ALT_TINT
	var top: float = -_fighter.stats.half_h - 14.0
	_bar_bg.position.y = top
	_bar.position.y = top + 1.0
	_percent.position.y = top - 16.0


func _process(_delta: float) -> void:
	if _fighter.damage_percent != _shown_percent:
		_shown_percent = _fighter.damage_percent
		_percent.text = "%d%%" % _shown_percent

	# Only show stamina when it is telling you something.
	var ratio: float = float(_fighter.stamina) / Fighter.STAMINA_MAX
	var show: bool = ratio < 1.0 or _fighter.block_lockout > 0
	_bar.visible = show
	_bar_bg.visible = show
	if show:
		_bar.size.x = 24.0 * ratio
		if _fighter.block_lockout > 0:
			_bar.color = Color(0.85, 0.25, 0.25)
		elif ratio < 0.33:
			_bar.color = Color(0.95, 0.7, 0.25)
		else:
			_bar.color = Color(0.35, 0.85, 0.4)

	_shadow.visible = _fighter.grounded
	_shadow.position.y = _fighter.stats.half_h
	_shadow.scale.x = _fighter.stats.half_w / 12.0

class_name FighterView
extends Node2D

# Everything on screen that belongs to one fighter: the rig, its shadow,
# the stamina bar and the drop marker. Reads the fighter, never writes it.

const Fighter := preload("res://src/characters/character_base.gd")
const BoomerangView := preload("res://src/visual/boomerang_view.gd")
# Top of the stage floor. The tests check it against test_stage.tscn.
const FLOOR_TOP: int = 212
const ALT_TINT: Color = Color(0.70, 0.86, 1.12)

@onready var _shadow: Polygon2D = $Shadow
@onready var _bar_bg: ColorRect = $StaminaBg
@onready var _bar: ColorRect = $StaminaBar

var _fighter: Fighter = null
var _seen_tired: int = 0
var _tired_flash: float = 0.0


func _ready() -> void:
	_fighter = get_parent()
	var rig: Node2D = _fighter.stats.rig.new()
	add_child(rig)
	move_child(rig, 1)
	rig.attach(_fighter)
	var rang: BoomerangView = BoomerangView.new()
	rang.fighter = _fighter
	rang.z_index = 4
	add_child(rang)
	# Mirror matches need telling apart.
	if _fighter.alt_colours:
		rig.tint = ALT_TINT
	var top: float = -_fighter.stats.half_h - 14.0
	_bar_bg.position.y = top
	_bar.position.y = top + 1.0


func _process(delta: float) -> void:
	# Only show stamina when it is telling you something.
	var ratio: float = float(_fighter.stamina) / Fighter.STAMINA_MAX
	var show: bool = ratio < 1.0 or _fighter.block_lockout > 0
	_bar.visible = show
	_bar_bg.visible = show
	if show:
		_bar.size.x = 24.0 * ratio
		if _fighter.tired_presses != _seen_tired:
			_seen_tired = _fighter.tired_presses
			_tired_flash = 0.18
		if _tired_flash > 0.0:
			_bar_bg.color = Color(1.0, 0.35, 0.25)
			_tired_flash -= delta
		else:
			_bar_bg.color = Color(0.1, 0.06, 0.08, 0.9)
		if _fighter.block_lockout > 0:
			_bar.color = Color(0.85, 0.25, 0.25)
		elif ratio < 0.33:
			_bar.color = Color(0.95, 0.7, 0.25)
		else:
			_bar.color = Color(0.35, 0.85, 0.4)

	_shadow.visible = _fighter.grounded
	_shadow.position.y = _fighter.stats.half_h
	_shadow.scale.x = _fighter.stats.half_w / 12.0
	queue_redraw()


# Marks where a sky drop will land, so it can be dodged.
func _draw() -> void:
	if _fighter.dizzy > 0:
		_draw_stars()
	var phase: int = _fighter.sky_phase
	if phase != Fighter.SkyPhase.HANG and phase != Fighter.SkyPhase.DROP:
		return
	var at: Vector2 = Vector2(0, FLOOR_TOP - _fighter.position.y)
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	draw_set_transform(at, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 18.0, Color(0.9, 0.12, 0.1, 0.35 + 0.25 * pulse))
	draw_arc(Vector2.ZERO, 21.0 + 3.0 * pulse, 0.0, TAU, 24, Color(1.0, 0.35, 0.25, 0.95), 2.5)
	draw_set_transform(at + Vector2(0, -14.0 - 3.0 * pulse))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(0, 7)]), Color(1.0, 0.4, 0.3))


# Seeing stars: left and right are swapped while these circle.
func _draw_stars() -> void:
	var t: float = Time.get_ticks_msec() * 0.006
	for i in 4:
		var a: float = t + TAU * i / 4.0
		var at: Vector2 = Vector2(cos(a) * 15.0, -_fighter.stats.half_h - 7.0 + sin(a) * 4.0)
		var star: PackedVector2Array = PackedVector2Array()
		for k in 10:
			var r: float = (4.0 if k % 2 == 0 else 1.7) * (1.0 + 0.2 * sin(a))
			star.append(at + Vector2(0, -r).rotated(TAU * k / 10.0 + t * 0.5))
		var ring: PackedVector2Array = star.duplicate()
		ring.append(star[0])
		draw_polyline(ring, Color(0.11, 0.07, 0.07), 2.0)
		draw_colored_polygon(star, Color(1.0, 0.88, 0.3))

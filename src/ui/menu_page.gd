class_name MenuPage
extends Control

# A screen made of roadside signs: timber planks, with the chosen one
# painted warning-sign yellow. Handles keyboard, pad and mouse; subclasses
# add rows and draw whatever else they need.

const Nav := preload("res://src/ui/menu_nav.gd")
const BODY: FontFile = preload("res://assets/fonts/silkscreen.ttf")
const HEAVY: FontFile = preload("res://assets/fonts/press_start_2p.ttf")

const VIEW: Vector2 = Vector2(480, 270)
const INK: Color = Color(0.10, 0.06, 0.08)
const SIGN: Color = Color(0.98, 0.77, 0.17)
const WOOD_HI: Color = Color(0.56, 0.37, 0.24)
const WOOD_LO: Color = Color(0.38, 0.23, 0.15)
const PAPER: Color = Color(1.0, 0.93, 0.80)
const DIM: Color = Color(0.86, 0.72, 0.56)

const ROW_H: float = 17.0
const SLIDER_W: float = 84.0
const SLIDER_STEP: float = 0.05


class Row:
	var label: String = ""
	var value: Callable                     # () -> String, optional
	var on_side: Callable                   # (int) -> void, optional
	var on_accept: Callable                 # () -> void, optional
	var level: Callable                     # () -> float 0..1, sliders only
	var on_level: Callable                  # (float) -> void, sliders only


var menu: Node = null                       # the GameMenu that owns this page
var rows: Array[Row] = []
var index: int = 0
var area: Rect2 = Rect2(150, 60, 180, 0)    # where the first plank goes
var row_h: float = ROW_H
var dim_behind: float = 0.0

var _t: float = 0.0
var _dragging: int = -1                     # slider row held by the mouse
# Frames to ignore input after opening, so the press that opened this page
# does not also act on it.
var _deaf: int = 0


func _init() -> void:
	size = VIEW
	visible = false


func add_row(label: String, on_accept: Callable, value: Callable = Callable(), on_side: Callable = Callable()) -> void:
	var r: Row = Row.new()
	r.label = label
	r.on_accept = on_accept
	r.value = value
	r.on_side = on_side
	rows.append(r)


func add_slider(label: String, level: Callable, on_level: Callable) -> void:
	add_row(label, Callable(), Callable(),
		func(d: int) -> void: on_level.call(clampf(level.call() + d * SLIDER_STEP, 0.0, 1.0)))
	rows.back().level = level
	rows.back().on_level = on_level


func open() -> void:
	visible = true
	_dragging = -1
	_deaf = 2
	_opened()


func close() -> void:
	visible = false


func _opened() -> void:
	pass


func _went_back() -> void:
	menu.back()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	queue_redraw()
	if _deaf > 0:
		_deaf -= 1
		return
	_navigate()


func _navigate() -> void:
	var down: int = Nav.y()
	var side: int = Nav.x()
	if down != 0:
		index = posmod(index + down, rows.size())
	elif side != 0:
		if rows[index].on_side.is_valid():
			rows[index].on_side.call(side)
	elif Nav.back():
		_went_back()
	elif Nav.accept():
		_activate(1)


func _activate(side: int) -> void:
	var r: Row = rows[index]
	if r.on_accept.is_valid():
		r.on_accept.call()
	elif r.on_side.is_valid() and not r.level.is_valid():
		r.on_side.call(side)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse or _deaf > 0:
		return
	if _dragging >= 0:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_slide(event.position.x)
			return
		_dragging = -1
	for i in rows.size():
		if not row_rect(i).has_point(event.position):
			continue
		if event is InputEventMouseMotion:
			index = i
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			index = i
			if rows[i].level.is_valid():
				_dragging = i
				_slide(event.position.x)
				return
			# Clicking the left half of a choice steps backwards.
			_activate(-1 if event.position.x < row_rect(i).get_center().x else 1)
		return


func _slide(x: float) -> void:
	var bar: Rect2 = slider_rect(_dragging)
	rows[_dragging].on_level.call(clampf((x - bar.position.x) / bar.size.x, 0.0, 1.0))


func slider_rect(i: int) -> Rect2:
	var r: Rect2 = row_rect(i)
	return Rect2(r.end.x - SLIDER_W - 38.0, r.position.y + 5.0, SLIDER_W, 5.0)


func row_rect(i: int) -> Rect2:
	return Rect2(area.position.x, area.position.y + i * row_h, area.size.x, row_h - 2.0)


# --- drawing ---

func _draw() -> void:
	if dim_behind > 0.0:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.06, 0.03, 0.08, dim_behind))
	_draw_behind()
	for i in rows.size():
		_draw_row(i)


func _draw_behind() -> void:
	pass


func _draw_row(i: int) -> void:
	var r: Rect2 = row_rect(i)
	var picked: bool = i == index
	if picked:
		warning_sign(r)
		boomerang(Vector2(r.position.x - 11.0, r.get_center().y))
	else:
		plank(r, i)
	var ink: Color = INK if picked else PAPER
	if rows[i].level.is_valid():
		text(rows[i].label, r.position + Vector2(9, 11), ink)
		var level: float = rows[i].level.call()
		var bar: Rect2 = slider_rect(i)
		draw_rect(bar.grow(1.0), INK)
		draw_rect(bar, WOOD_LO.darkened(0.4))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * level, bar.size.y)), Color(0.9, 0.42, 0.18))
		var knob: Rect2 = Rect2(roundf(bar.position.x + bar.size.x * level) - 2.0, bar.position.y - 2.0, 4, 9)
		draw_rect(knob.grow(1.0), INK)
		draw_rect(knob, PAPER)
		text("%d%%" % roundi(level * 100.0), r.position + Vector2(0, 11), ink, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6.0)
	elif rows[i].value.is_valid():
		text(rows[i].label, r.position + Vector2(9, 11), ink)
		var v: String = rows[i].value.call()
		if picked and rows[i].on_side.is_valid():
			v = "< %s >" % v
		text(v, r.position + Vector2(0, 11), ink, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 9.0)
	else:
		text(rows[i].label, r.position + Vector2(0, 11), ink, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func text(s: String, at: Vector2, c: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, px: int = 8, font: Font = BODY) -> void:
	draw_string(font, at.round(), s, align, width, px, c)


# For text that sits on scenery rather than a sign.
func text_on_scene(s: String, at: Vector2, c: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, px: int = 8, font: Font = BODY) -> void:
	draw_string_outline(font, at.round(), s, align, width, px, 4, INK)
	draw_string(font, at.round(), s, align, width, px, c)


func plank(r: Rect2, salt: int = 0) -> void:
	draw_rect(r.grow(1.0), INK)
	draw_rect(r, WOOD_LO)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.55)), WOOD_LO.lerp(WOOD_HI, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), WOOD_HI)
	# Grain, different on every plank.
	for g in int(r.size.x / 34.0) + 1:
		var x: float = r.position.x + fposmod(g * 47.0 + salt * 23.0, r.size.x - 20.0)
		var y: float = r.position.y + 3.0 + fposmod(g * 5.0 + salt * 3.0, r.size.y - 5.0)
		draw_rect(Rect2(x, y, 9 + (g * 7 + salt) % 11, 1), Color(0.24, 0.13, 0.09, 0.45))
	for x in [r.position.x + 3.0, r.end.x - 5.0]:
		draw_rect(Rect2(x, r.position.y + 2.0, 2, 2), Color(0.75, 0.72, 0.70))


func warning_sign(r: Rect2) -> void:
	draw_rect(r.grow(2.0), INK)
	draw_rect(r.grow(1.0), SIGN)
	draw_rect(r.grow(-1.0), INK, false, 1.0)


func heading(s: String, y: float) -> void:
	var w: float = HEAVY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 26.0
	var r: Rect2 = Rect2(((VIEW.x - w) * 0.5), y, w, 16).abs()
	r.position = r.position.round()
	warning_sign(r)
	text(s, r.position + Vector2(0, 13), INK, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, HEAVY)


# The cursor.
func boomerang(at: Vector2) -> void:
	draw_set_transform(at, _t * 7.0)
	var shape: PackedVector2Array = PackedVector2Array([
		Vector2(-6, 4), Vector2(-4, -2), Vector2(0, -5), Vector2(4, -2), Vector2(6, 4),
		Vector2(3.5, 4.5), Vector2(2, 0.5), Vector2(0, -1), Vector2(-2, 0.5), Vector2(-3.5, 4.5)])
	var ring: PackedVector2Array = shape.duplicate()
	ring.append(shape[0])
	draw_polyline(ring, INK, 2.5)
	draw_colored_polygon(shape, Color(0.86, 0.36, 0.18))
	draw_line(Vector2(-4, 2), Vector2(-3, -0.5), PAPER, 1.0)
	draw_line(Vector2(4, 2), Vector2(3, -0.5), PAPER, 1.0)
	draw_set_transform(Vector2.ZERO)

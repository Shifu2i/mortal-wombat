class_name VersusPage
extends "res://src/ui/menu_page.gd"

# Both players choose at the same time, each on their own controller, and
# the fight starts once both are ready.

const Buffer := preload("res://src/core/input_buffer.gd")
const Bits := preload("res://src/core/input_bits.gd")
const Roster := preload("res://src/characters/roster.gd")
const Habitat := preload("res://src/visual/habitat.gd")
const Card := preload("res://src/ui/fighter_card.gd")

const CONFIRM: int = Bits.JUMP | Bits.LIGHT         # A or X
const CANCEL: int = Bits.HEAVY | Bits.SPECIAL       # Y or LB

var picks: Array[int] = [Roster.WOMBAT, Roster.KANGAROO]
var ready_: Array[bool] = [false, false]
var place: int = 0
var _place_picked: bool = false
var _held: Array[int] = [0, 0]
var _go_at: float = -1.0


func _opened() -> void:
	ready_ = [false, false]
	_go_at = -1.0
	for i in 2:
		_held[i] = Buffer.sample(menu.join.sources[i])
	_preview()


func _navigate() -> void:
	if Nav.back():
		menu.back()
		return
	for i in 2:
		var now: int = Buffer.sample(menu.join.sources[i])
		_choose(i, now & ~_held[i])
		_held[i] = now
	if ready_[0] and ready_[1]:
		if _go_at < 0.0:
			_go_at = _t + 0.5
		elif _t >= _go_at:
			menu.start_versus(picks, place, menu.join.sources)
	else:
		_go_at = -1.0


func _choose(i: int, pressed: int) -> void:
	if pressed & CANCEL:
		ready_[i] = false
	elif pressed & CONFIRM:
		ready_[i] = true
	var up_down: int = Bits.axis_y(pressed)
	if up_down != 0:
		place = posmod(place + up_down, Habitat.NAMES.size())
		_place_picked = true
		menu.habitat.show_place(place)
	var side: int = Bits.axis_x(pressed)
	if side != 0 and not ready_[i]:
		picks[i] = posmod(picks[i] + side, Roster.all().size())
		_preview()


func _preview() -> void:
	if not _place_picked:
		place = Roster.all()[picks[1]].home
	menu.preview(picks[0], picks[1], place)


func _draw_behind() -> void:
	heading("CHOOSE YOUR FIGHTERS", 7)
	for i in 2:
		var r: Rect2 = Rect2(30 + i * 220, 36, 200, 34)
		if ready_[i]:
			warning_sign(r)
		else:
			plank(r, i * 4)
		var ink: Color = INK if ready_[i] else PAPER
		var fighter: String = Roster.all()[picks[i]].display_name
		text("Player %d" % (i + 1), r.position + Vector2(0, 12), ink if ready_[i] else SIGN, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		text("%s  READY!" % fighter if ready_[i] else "< %s >" % fighter, r.position + Vector2(0, 26), ink, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		var pad: bool = menu.join.sources[i] != Buffer.KEYBOARD
		Card.draw(self, i, Roster.all()[picks[i]], Card.GAMEPAD if pad else Card.KEYBOARD)
	text_on_scene("Place: %s" % Habitat.NAMES[place], Vector2(0, 88), SIGN, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)
	text_on_scene("Left / Right: fighter    Up / Down: place    Jump: ready    Heavy: undo", Vector2(0, 102), PAPER, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)

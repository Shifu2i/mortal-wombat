class_name FightPage
extends "res://src/ui/menu_page.gd"

# Choose both fighters, the bot's skill and the place. The picks stand on
# the real stage behind the signs.

const Roster := preload("res://src/characters/roster.gd")
const Bot := preload("res://src/ai/bot_brain.gd")
const Habitat := preload("res://src/visual/habitat.gd")
const Bindings := preload("res://src/ui/key_bindings.gd")

var you: int = Roster.WOMBAT
var rival: int = Roster.KANGAROO
var level: int = Bot.Level.EASY
# Fights happen on the rival's home ground until the player picks a place.
var place: int = 0
var _place_picked: bool = false


func _init() -> void:
	super()
	area = Rect2(130, 30, 220, 0)


func _ready() -> void:
	var all: Array[Resource] = Roster.all()
	add_row("You", Callable(), func() -> String: return all[you].display_name,
		func(d: int) -> void: you = posmod(you + d, all.size()); _preview())
	add_row("Rival", Callable(), func() -> String: return all[rival].display_name,
		func(d: int) -> void: rival = posmod(rival + d, all.size()); _preview())
	add_row("Skill", Callable(), func() -> String: return Bot.LEVEL_NAMES[level],
		func(d: int) -> void: level = posmod(level + d, Bot.LEVEL_NAMES.size()))
	add_row("Place", Callable(), func() -> String: return Habitat.NAMES[place], _change_place)
	add_row("Start fight", func() -> void: menu.start_fight(you, rival, level, place))


# Enter anywhere starts the fight, so nobody has to scroll down first. The
# mouse still changes the choice it clicks.
func _navigate() -> void:
	if Nav.accept():
		menu.start_fight(you, rival, level, place)
		return
	super()


func _change_place(d: int) -> void:
	place = posmod(place + d, Habitat.NAMES.size())
	_place_picked = true
	menu.habitat.show_place(place)


func _opened() -> void:
	_preview()


func _preview() -> void:
	if not _place_picked:
		place = Roster.all()[rival].home
	menu.preview(you, rival, place)


func _draw_behind() -> void:
	heading("CHOOSE YOUR FIGHTER", 7)
	_card(Rect2(8, 219, 229, 45), Roster.all()[you], true)
	_card(Rect2(243, 219, 229, 45), Roster.all()[rival], false)


func _card(r: Rect2, s: Resource, mine: bool) -> void:
	plank(r, 3 if mine else 8)
	text(s.blurb, r.position + Vector2(8, 10), SIGN)
	# Bars are relative to the best on the roster.
	var power: float = (s.moves[0].damage + s.moves[1].damage) / 30.0
	var bars: Array = [["Health", s.max_health / 260.0], ["Speed", s.walk / 265.0], ["Power", power]]
	for i in 3:
		var y: float = r.position.y + 21.0 + i * 10.0
		text(bars[i][0], Vector2(r.position.x + 8, y), PAPER)
		draw_rect(Rect2(r.position.x + 47, y - 6, 42, 6), INK)
		draw_rect(Rect2(r.position.x + 48, y - 5, 40.0 * minf(1.0, bars[i][1]), 4), Color(0.9, 0.42, 0.18))
	var keys: Array[StringName] = [&"attack", &"kick", &"roll"]
	for i in 3:
		var line: String = s.moves[i].move_name
		if mine:
			line = "%s: %s" % [Bindings.short_key(keys[i]), line]
		text(line, r.position + Vector2(100, 21 + i * 10), PAPER)

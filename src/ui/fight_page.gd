class_name FightPage
extends "res://src/ui/menu_page.gd"

# Choose both fighters, the bot's skill and the place. The picks stand on
# the real stage behind the signs.

const Roster := preload("res://src/characters/roster.gd")
const Bot := preload("res://src/ai/bot_brain.gd")
const Habitat := preload("res://src/visual/habitat.gd")
const Card := preload("res://src/ui/fighter_card.gd")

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
	Card.draw(self, 0, Roster.all()[you], Card.KEYBOARD)
	Card.draw(self, 1, Roster.all()[rival], Card.NO_KEYS)

class_name PausePage
extends "res://src/ui/menu_page.gd"


func _init() -> void:
	super()
	area = Rect2(150, 82, 180, 0)
	dim_behind = 0.5


# Shown when something other than a player paused the fight.
var notice: String = ""


func _ready() -> void:
	add_row("Resume", func() -> void: menu.resume())
	add_row("Restart", func() -> void: menu.restart())
	add_row("Change fighters", func() -> void: menu.change_fighters())
	add_row("Settings", func() -> void: menu.go(menu.settings))
	add_row("Main menu", func() -> void: menu.leave_fight(menu.title))


func _went_back() -> void:
	menu.resume()


func _draw_behind() -> void:
	heading("SMOKO", 48)
	text_on_scene(notice if notice != "" else "(paused)", Vector2(0, 76), PAPER, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)

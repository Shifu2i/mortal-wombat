class_name HelpPage
extends "res://src/ui/menu_page.gd"

const Bindings := preload("res://src/ui/key_bindings.gd")


func _init() -> void:
	super()
	area = Rect2(170, 226, 140, 0)
	dim_behind = 0.6


func _ready() -> void:
	add_row("Back", func() -> void: menu.back())


func _draw_behind() -> void:
	heading("HOW TO PLAY", 14)
	var key: Callable = Bindings.short_key
	var lines: Array = [
		["Win", "Empty your rival's health bar for a KO."],
		["Jump", "%s. Press again in the air to double jump." % key.call(&"jump")],
		["Attack", "%s is quick, %s hits hard, %s is your special." % [key.call(&"attack"), key.call(&"kick"), key.call(&"roll")]],
		["Aim", "Hold a direction in the air. Air hits hurt more."],
		["Block", "Hold %s. It wears out, then breaks." % key.call(&"block")],
		["Launch", "The more hurt they are, the further they fly."],
		["Drop Bear", "A red ring on the ground? Get out of it."],
		["Platypus", "Its spur poisons you, unless you block it."]]
	for i in lines.size():
		var r: Rect2 = Rect2(40, 42 + i * 22, 400, 18)
		plank(r, i)
		text(lines[i][0], r.position + Vector2(10, 12), SIGN)
		text(lines[i][1], r.position + Vector2(84, 12), PAPER)

class_name TitlePage
extends "res://src/ui/menu_page.gd"

const LOGO: Texture2D = preload("res://assets/ui/logo.png")
const CROSSING: Texture2D = preload("res://assets/ui/crossing.png")


func _init() -> void:
	super()
	area = Rect2(42, 122, 142, 0)


func _ready() -> void:
	add_row("Fight a bot", func() -> void: menu.go(menu.fight))
	add_row("Two players", func() -> void: menu.go(menu.join))
	add_row("Settings", func() -> void: menu.go(menu.settings))
	add_row("Controls", func() -> void: menu.go(menu.controls))
	add_row("How to play", func() -> void: menu.go(menu.help))
	# A browser tab cannot quit itself.
	if not OS.has_feature("web"):
		add_row("Quit", func() -> void: get_tree().quit())


func _opened() -> void:
	menu.start_demo()


# Nothing behind the title to go back to.
func _went_back() -> void:
	pass


func _draw_behind() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.08, 0.03, 0.10, 0.28))
	draw_texture(CROSSING, Vector2(366, 66))
	# Posts holding up the planks.
	var end: float = 216.0
	for x in [area.position.x + 14.0, area.end.x - 20.0]:
		draw_rect(Rect2(x - 1, area.position.y - 6.0, 8, end - area.position.y + 6.0), INK)
		draw_rect(Rect2(x, area.position.y - 5.0, 6, end - area.position.y + 4.0), WOOD_LO)
	draw_texture(LOGO, Vector2(114, 10 + roundf(sin(_t * 1.6) * 1.5)))
	text_on_scene("Five animals. All of them want you dead.", Vector2(0, 114), PAPER, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)

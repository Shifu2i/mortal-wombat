class_name SettingsPage
extends "res://src/ui/menu_page.gd"

const Settings := preload("res://src/ui/settings.gd")


func _init() -> void:
	super()
	area = Rect2(130, 66, 220, 0)
	dim_behind = 0.45


func _ready() -> void:
	add_row("Fullscreen", Callable(), func() -> String: return "On" if Settings.fullscreen else "Off",
		func(_d: int) -> void: Settings.fullscreen = not Settings.fullscreen; Settings.apply_window(); Settings.save())
	add_row("Screen shake", Callable(), func() -> String: return Settings.SHAKE_NAMES[Settings.shake],
		func(d: int) -> void: Settings.shake = posmod(Settings.shake + d, Settings.SHAKE_NAMES.size()); Settings.save())
	add_row("Hit flashes", Callable(), func() -> String: return "On" if Settings.flashes else "Off",
		func(_d: int) -> void: Settings.flashes = not Settings.flashes; Settings.save())
	add_row("Weather", Callable(), func() -> String: return "On" if Settings.weather else "Off",
		func(_d: int) -> void: Settings.weather = not Settings.weather; Settings.save())
	add_row("Controls", func() -> void: menu.go(menu.controls))
	add_row("Back", func() -> void: menu.back())


func _draw_behind() -> void:
	heading("SETTINGS", 38)

class_name SettingsPage
extends "res://src/ui/menu_page.gd"

const Settings := preload("res://src/ui/settings.gd")


func _init() -> void:
	super()
	area = Rect2(130, 54, 220, 0)
	dim_behind = 0.45


func _ready() -> void:
	add_slider("Music volume", func() -> float: return Settings.music_volume / 100.0, _set_volume)
	add_row("Mute music", Callable(), func() -> String: return "On" if Settings.music_muted else "Off",
		func(_d: int) -> void: Settings.music_muted = not Settings.music_muted; Settings.save())
	add_row("Music track", Callable(), func() -> String: return menu.music.track_label(),
		func(d: int) -> void: menu.music.choose_track(d))
	add_row("Your own track", func() -> void: menu.music.choose_own(), func() -> String: return menu.music.own_label())
	add_slider("Sound effects", func() -> float: return Settings.sound_volume / 100.0, _set_sound)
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


func _set_volume(level: float) -> void:
	var percent: int = clampi(roundi(level * 20.0) * 5, 0, 100)
	if percent == Settings.music_volume and not Settings.music_muted:
		return
	Settings.music_volume = percent
	# Reaching for the volume means you want to hear it.
	Settings.music_muted = false
	Settings.save()


func _set_sound(level: float) -> void:
	var percent: int = clampi(roundi(level * 20.0) * 5, 0, 100)
	if percent == Settings.sound_volume:
		return
	Settings.sound_volume = percent
	Settings.save()
	menu.sfx.sample()


func _draw_behind() -> void:
	heading("SETTINGS", 29)

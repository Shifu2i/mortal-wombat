class_name Settings
extends RefCounted

# Player preferences. All of them are presentation; none reaches the sim.

const PATH: String = "user://settings.cfg"
const SHAKE_NAMES: PackedStringArray = ["Off", "Low", "Full"]
const SHAKE_SCALE: PackedFloat32Array = [0.0, 0.45, 1.0]

static var fullscreen: bool = false
static var music_volume: int = 60           # percent
static var sound_volume: int = 80           # percent, 0 is off
static var music_muted: bool = false
static var music_track: String = "auto"     # a key of Music.TRACKS
static var shake: int = 2                   # index into SHAKE_NAMES
static var flashes: bool = true
static var weather: bool = true


static func load_saved(path: String = PATH) -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return
	fullscreen = _read(file, "fullscreen", fullscreen)
	music_volume = clampi(_read(file, "music_volume", music_volume), 0, 100)
	sound_volume = clampi(_read(file, "sound_volume", sound_volume), 0, 100)
	music_muted = _read(file, "music_muted", music_muted)
	music_track = _read(file, "music_track", music_track)
	shake = clampi(_read(file, "shake", shake), 0, SHAKE_NAMES.size() - 1)
	flashes = _read(file, "flashes", flashes)
	weather = _read(file, "weather", weather)


# Ignores values of the wrong type.
static func _read(file: ConfigFile, key: String, fallback: Variant) -> Variant:
	if not file.has_section_key("settings", key):
		return fallback
	var value: Variant = file.get_value("settings", key)
	return value if typeof(value) == typeof(fallback) else fallback


static func save(path: String = PATH) -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("settings", "fullscreen", fullscreen)
	file.set_value("settings", "music_volume", music_volume)
	file.set_value("settings", "sound_volume", sound_volume)
	file.set_value("settings", "music_muted", music_muted)
	file.set_value("settings", "music_track", music_track)
	file.set_value("settings", "shake", shake)
	file.set_value("settings", "flashes", flashes)
	file.set_value("settings", "weather", weather)
	file.save(path)


static func apply_window() -> void:
	var want: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)

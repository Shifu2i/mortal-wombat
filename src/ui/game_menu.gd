class_name GameMenu
extends CanvasLayer

# Decides which page is showing and what the match behind it is doing.
# Runs while the tree is paused, which is how pausing works.

const Manager := preload("res://src/core/fight_manager.gd")
const Habitat := preload("res://src/visual/habitat.gd")
const Hud := preload("res://src/ui/hud.gd")
const Bot := preload("res://src/ai/bot_brain.gd")
const Roster := preload("res://src/characters/roster.gd")
const Bindings := preload("res://src/ui/key_bindings.gd")
const Settings := preload("res://src/ui/settings.gd")
const Nav := preload("res://src/ui/menu_nav.gd")
const Music := preload("res://src/audio/music.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Page := preload("res://src/ui/menu_page.gd")

const DEMO_SECONDS: float = 18.0

@onready var manager: Manager = get_parent()
@onready var habitat: Habitat = $"../TestStage/Art"
@onready var hud: Hud = $"../Hud"

var music: Music = Music.new()
var sfx: Sfx = Sfx.new()
var title: Page = preload("res://src/ui/title_page.gd").new()
var fight: Page = preload("res://src/ui/fight_page.gd").new()
var join: Page = preload("res://src/ui/join_page.gd").new()
var versus: Page = preload("res://src/ui/versus_page.gd").new()
var settings: Page = preload("res://src/ui/settings_page.gd").new()
var controls: Page = preload("res://src/ui/controls_page.gd").new()
var help: Page = preload("res://src/ui/help_page.gd").new()
var pause: Page = preload("res://src/ui/pause_page.gd").new()

var _trail: Array[Page] = []                # open pages, last one showing
var _demo: bool = false
var _demo_left: float = 0.0
var _demo_count: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.load_saved()
	Bindings.load_saved()
	if Settings.fullscreen and not OS.has_feature("web"):
		Settings.apply_window()
	for page: Page in [title, fight, join, versus, settings, controls, help, pause]:
		page.menu = self
		add_child(page)
	add_child(music)
	sfx.setup(manager)
	add_child(sfx)
	Input.joy_connection_changed.connect(_on_pad_changed)
	go(title)


func _process(delta: float) -> void:
	music.in_fight = hud.shown
	sfx.in_fight = hud.shown
	if _trail.is_empty():
		# Two players share the screen, so Start pauses rather than restarts.
		if Nav.back() or (manager.is_versus() and Input.is_action_just_pressed(&"reset")):
			pause_fight()
		return
	if _demo:
		_demo_left -= delta
		if _demo_left <= 0.0:
			_next_demo()


# --- moving between pages ---

func go(page: Page) -> void:
	if not _trail.is_empty():
		_trail.back().close()
	_trail.append(page)
	page.open()


func back() -> void:
	_trail.pop_back().close()
	if not _trail.is_empty():
		_trail.back().open()


func _close_all() -> void:
	for page in _trail:
		page.close()
	_trail.clear()


# --- the match behind the menu ---

# Bots spar behind the title screen, somewhere new each time.
func start_demo() -> void:
	if not _demo:
		_demo = true
		_next_demo()


func _next_demo() -> void:
	var count: int = Roster.all().size()
	var a: int = _demo_count % count
	var b: int = (_demo_count * 2 + 3) % count
	_demo_count += 1
	_demo_left = DEMO_SECONDS
	hud.shown = false
	habitat.show_place(Roster.all()[b].home)
	manager.start_match([a, b] as Array[int], [Bot.Level.HARD, Bot.Level.HARD] as Array[int], _fresh_seed())


func preview(you: int, rival: int, place: int) -> void:
	_demo = false
	hud.shown = false
	habitat.show_place(place)
	manager.start_match([you, rival] as Array[int], [Bot.Level.DUMMY, Bot.Level.DUMMY] as Array[int])


func start_fight(you: int, rival: int, level: int, place: int) -> void:
	_demo = false
	_close_all()
	habitat.show_place(place)
	hud.shown = true
	manager.start_match([you, rival] as Array[int], [Manager.HUMAN, level] as Array[int], _fresh_seed())


func start_versus(picks: Array[int], place: int, sources: Array[int]) -> void:
	_demo = false
	_close_all()
	habitat.show_place(place)
	hud.shown = true
	manager.start_match(picks, [Manager.HUMAN, Manager.HUMAN] as Array[int], _fresh_seed(), sources)


func pause_fight(notice: String = "") -> void:
	pause.notice = notice
	get_tree().paused = true
	if _trail.is_empty():
		go(pause)


# A pad dropping out pauses the fight. Plugging any pad back in hands it to
# the player who lost theirs.
func _on_pad_changed(device: int, connected: bool) -> void:
	if not manager.is_versus() or not hud.shown:
		return
	var slot: int = manager.sources.find(device)
	if not connected and slot >= 0:
		pause_fight("Player %d's gamepad came unplugged" % (slot + 1))
	elif connected and slot < 0:
		for i in 2:
			var s: int = manager.sources[i]
			if s >= 0 and not s in Input.get_connected_joypads():
				manager.sources[i] = device
				join.sources[i] = device
				pause.notice = "Player %d is back" % (i + 1)
				return
	elif connected:
		pause.notice = "Player %d is back" % (slot + 1)


func resume() -> void:
	_close_all()
	get_tree().paused = false


func restart() -> void:
	manager.rng_seed = _fresh_seed()
	manager.reset_round()
	resume()


func leave_fight(to: Page) -> void:
	resume()
	hud.shown = false
	go(to)


func change_fighters() -> void:
	var two_players: bool = manager.is_versus()
	resume()
	_trail.append(title)
	go(versus if two_players else fight)


# Chosen once, outside the sim, so every match plays out differently while
# each one stays reproducible from its seed.
static func _fresh_seed() -> int:
	return Time.get_ticks_usec() ^ int(Time.get_unix_time_from_system() * 1000.0)

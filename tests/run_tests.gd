extends SceneTree

# Headless checks:  godot --headless -s res://tests/run_tests.gd
# Add "-- --bench" for sim timing or "-- --ladder N" (0-24) for bot win rates
# and "-- --balance N" (0-20) for a longer look at one fighter pairing.

const Manager := preload("res://src/core/fight_manager.gd")
const Bits := preload("res://src/core/input_bits.gd")
const Fsm := preload("res://src/combat/state_machine.gd")
const Kb := preload("res://src/combat/knockback.gd")
const Fighter := preload("res://src/characters/character_base.gd")
const Roster := preload("res://src/characters/roster.gd")
const View := preload("res://src/visual/fighter_view.gd")
const Bot := preload("res://src/ai/bot_brain.gd")
const Settings := preload("res://src/ui/settings.gd")
const Bindings := preload("res://src/ui/key_bindings.gd")
const Stats := preload("res://src/characters/fighter_stats.gd")

var m: Manager = null
var failures: int = 0
var checks: int = 0


# Feeds a fixed script of inputs through the bot socket.
class Script_ extends "res://src/ai/bot_brain.gd":
	var steps: Dictionary = {}      # frame -> bits
	func think(_me: Fighter, _foe: Fighter) -> int:
		_tick += 1
		return steps.get(_tick, 0)


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")


func _process(_delta: float) -> bool:
	if current_scene == null or not current_scene.is_node_ready():
		return false
	m = current_scene
	m.set_physics_process(false)
	m.get_node("Menu").process_mode = Node.PROCESS_MODE_DISABLED
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--bench" in args:
		_bench()
	elif "--balance" in args:
		_balance(int(args[args.size() - 1]))
	elif "--ladder" in args:
		_ladder(int(args[args.size() - 1]))
	else:
		_run()
	return true


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func _run() -> void:
	_test_menus()
	_test_settings()
	_test_music()
	_test_sounds()
	_test_bindings()
	_test_two_pads()
	_test_knockback()
	_test_aim()
	_test_stage()
	_test_settle_and_menu_input()
	_test_moves()
	_test_trade()
	_test_block()
	_test_ko_and_reset()
	_test_walls()
	_test_wall_bounce()
	_test_turning()
	_test_no_infinite()
	_test_combo_cap()
	_test_multihit()
	_test_sky_drop()
	_test_poison()
	_test_block_and_parry()
	_test_doug()
	_test_input_queue()
	_test_boomerang()
	_test_attack_stamina()
	_test_ground_aim()
	_test_determinism()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func match_(a: int, b: int, ca: int = 0, cb: int = 0) -> void:
	m.start_match([a, b] as Array[int], [ca, cb] as Array[int])


func script_input(slot: int, steps: Dictionary) -> void:
	var s: Script_ = Script_.new(Bot.Level.HARD, 1)
	s.steps = steps
	m.bots[slot] = s


func lost(f: Fighter) -> int:
	return f.stats.max_health - f.health


func run(ticks: int) -> void:
	for i in ticks:
		m.step()


# Moves sideways only by default, so a grounded fighter stays grounded.
func place(f: Fighter, x: int, y: int = -1) -> void:
	f.fixed_position_x = x << 16
	if y >= 0:
		f.fixed_position_y = y << 16
	f.sync_to_physics_engine()


# Walks every route through the menus.
func _test_menus() -> void:
	var menu: Node = m.get_node("Menu")
	check(menu.title.visible and not m.get_node("Hud").shown, "opens on the title")
	for page in [menu.title, menu.fight, menu.settings, menu.controls, menu.help, menu.pause]:
		for r in page.rows:
			check(r.on_accept.is_valid() or r.on_side.is_valid(), "%s does something" % r.label)
			check(not r.value.is_valid() or str(r.value.call()) != "", "%s shows its value" % r.label)
	menu.go(menu.settings)
	menu.go(menu.controls)
	check(menu.controls.visible and not menu.settings.visible, "one page at a time")
	menu.back()
	check(menu.settings.visible, "back returns to the page before")
	menu.back()
	menu.go(menu.fight)
	menu.start_fight(Roster.PLATYPUS, Roster.DROP_BEAR, Bot.Level.EASY, 3)
	check(not menu.fight.visible and m.bots[0] == null and m.bots[1].level == Bot.Level.EASY, "fight starts with a human in slot 0")
	check(m.get_node("Hud").shown and menu.habitat.place == 3, "HUD and chosen place are showing")
	var seed: int = m.rng_seed
	paused = true
	menu.go(menu.pause)
	menu.restart()
	check(not paused and not menu.pause.visible, "restart unpauses")
	check(m.rng_seed != seed, "each match gets its own seed")
	paused = true
	menu.go(menu.pause)
	menu.change_fighters()
	check(not paused and menu.fight.visible, "can change fighters from pause")
	menu.back()
	check(menu.title.visible, "and back out to the title")


func _test_settings() -> void:
	var path: String = "user://test_settings.cfg"
	Settings.shake = 0
	Settings.weather = false
	Settings.music_volume = 35
	Settings.music_muted = true
	Settings.save(path)
	Settings.shake = 2
	Settings.weather = true
	Settings.music_volume = 60
	Settings.music_muted = false
	Settings.load_saved(path)
	check(Settings.music_volume == 35 and Settings.music_muted, "music settings survive too")
	check(Settings.shake == 0 and not Settings.weather, "settings survive save and load")
	var bad: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	bad.store_string("[settings]\nshake=99\nweather=\"yes\"\n")
	bad.close()
	Settings.load_saved(path)
	check(Settings.shake == 2 and not Settings.weather, "bad settings values are ignored or clamped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Settings.weather = true


func _test_music() -> void:
	# The settings page saves as it goes; put the developer's own file back.
	var had: bool = FileAccess.file_exists(Settings.PATH)
	var saved: PackedByteArray = FileAccess.get_file_as_bytes(Settings.PATH) if had else PackedByteArray()
	var menu: Node = m.get_node("Menu")
	var music: Node = menu.music
	Settings.music_muted = false
	Settings.music_volume = 50
	music.in_fight = false
	music._process(1.0)
	check(music._player.playing and music._player.stream == music.menu_tune, "menu tune plays")
	music.in_fight = true
	music._process(1.0)
	check(music._player.stream == music.fight_tune, "fights change the tune")
	check(is_equal_approx(db_to_linear(music._player.volume_db), 0.25), "slider sets the volume")
	# Picking a track overrides the menu and fight tunes, wherever you are.
	music._own.clear()
	Settings.music_track = "auto"
	menu.settings.rows[2].on_side.call(1)
	music._process(1.0)
	check(Settings.music_track == "dusk" and music._player.stream == music.menu_tune, "a picked track plays at once")
	music.in_fight = false
	music._process(1.0)
	menu.settings.rows[2].on_side.call(1)
	music._process(1.0)
	check(music._player.stream == music.fight_tune, "and plays in the menus too")
	Settings.music_track = "own"
	music._process(1.0)
	check(music._player.stream == music.menu_tune and music.track_label() == "Auto", "a missing own track falls back to auto")
	music._own = [music.fight_tune.duplicate()] as Array[AudioStream]
	music._process(1.0)
	check(music._player.stream == music._own[0] and music.track_label() == "Your own", "own track plays when picked")
	music._own.clear()
	Settings.music_track = "nonsense"
	check(music.track_label() == "Auto" and music._wanted() == "dusk", "an unknown saved track means auto")
	Settings.music_track = "auto"
	Settings.music_muted = true
	music._process(1.0)
	check(music._player.stream_paused, "mute silences it")

	# The mouse drags the slider, stops at the ends and unmutes.
	var page: Control = menu.settings
	page._deaf = 0
	var bar: Rect2 = page.slider_rect(0)
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.pressed = true
	e.position = bar.get_center()
	page._gui_input(e)
	check(Settings.music_volume == 50 and not Settings.music_muted, "clicking the slider sets it and unmutes")
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = bar.end + Vector2(300, 40)
	page._gui_input(drag)
	check(Settings.music_volume == 100, "dragging past the end stops at 100")
	page.rows[0].on_side.call(-1)
	check(Settings.music_volume == 95, "left turns it down a step")

	# Own tracks: good files load, junk is skipped.
	var dir: String = "user://test_music"
	DirAccess.make_dir_recursive_absolute(dir)
	for file in ["junk.mp3", "notes.txt"]:
		var f: FileAccess = FileAccess.open(dir.path_join(file), FileAccess.WRITE)
		f.store_string("not music")
		f.close()
	check(music.own_tunes(dir).is_empty(), "files that are not music are skipped")
	if FileAccess.file_exists("res://assets/music/dusk.ogg"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://assets/music/dusk.ogg"), ProjectSettings.globalize_path(dir + "/mine.ogg"))
		check(music.own_tunes(dir).size() == 1, "a player's own file loads")
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	Settings.music_volume = 60
	if had:
		var back: FileAccess = FileAccess.open(Settings.PATH, FileAccess.WRITE)
		back.store_buffer(saved)
		back.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))


# Steps the sim with the sound watcher following, and returns what it heard.
func _listen(sfx: Node, ticks: int) -> Dictionary:
	sfx.heard.clear()
	for i in ticks:
		m.step()
		sfx._physics_process(0.0)
	return sfx.heard


func _test_sounds() -> void:
	var sfx: Node = m.get_node("Menu").sfx
	sfx.in_fight = true
	for c in Roster.all().size():
		for i in 3:
			var button: int = [Bits.LIGHT, Bits.HEAVY, Bits.SPECIAL][i]
			var move: Resource = Roster.all()[c].moves[i]
			var pair: String = sfx.family(move)
			var who: String = "%s %s" % [Roster.all()[c].display_name, move.move_name]
			for hit in [false, true]:
				match_(c, Roster.CROCODILE)
				run(60)
				place(m.fighters[0], 200)
				place(m.fighters[1], 232 if hit else 440)
				script_input(0, {2: button})
				var h: Dictionary = _listen(sfx, 150)
				var made: bool = h.has(StringName(pair + "_hit"))
				check(made == hit, "%s %s" % [who, "sounds like a hit" if hit else "makes no hit sound on a miss"])
				if not hit:
					check(h.get(StringName(pair + "_miss"), 0) == 1, "%s has one miss sound" % who)

	# Blocked hits sound like the block, not the attack.
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	place(m.fighters[0], 200)
	place(m.fighters[1], 226)
	script_input(0, {12: Bits.HEAVY})
	var guard: Dictionary = {}
	for i in range(1, 60):
		guard[i] = Bits.BLOCK
	script_input(1, guard)
	var b: Dictionary = _listen(sfx, 40)
	check(b.has(&"block") and not b.has(&"kick_hit"), "a blocked kick sounds blocked")

	# Ground: dropping in, walking, jumping.
	match_(Roster.WOMBAT, Roster.WOMBAT)
	var g: Dictionary = _listen(sfx, 60)
	check(g.get(&"land", 0) == 2 and g.size() == 1, "both fighters land once at the start, then silence")
	var walk: Dictionary = {}
	for i in range(1, 40):
		walk[i] = Bits.RIGHT
	script_input(0, walk)
	check(_listen(sfx, 40).get(&"step", 0) >= 3, "walking makes footsteps")
	script_input(0, {2: Bits.JUMP, 20: Bits.JUMP})
	g = _listen(sfx, 110)
	check(g.get(&"jump", 0) == 2 and g.get(&"land", 0) == 1, "two jumps and one landing")

	# Walls and knockouts.
	place(m.fighters[1], 430)
	m.fighters[1].health = 5
	m.fighters[1].apply_hit(m.fighters[0].stats.moves[1], 13, 20)
	g = _listen(sfx, 70)
	check(g.has(&"ko") and g.has(&"wall") and g.has(&"body_fall"), "a knockout into the wall is heard: KO, wall, floor")

	sfx.in_fight = false
	run(30)
	check(_listen(sfx, 200).is_empty(), "silent outside fights")


func _pad_button(device: int, button: int, down: bool) -> void:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	# Headless Godot updates Input but does not pass events on to nodes.
	m.get_node("Menu").join._input(e)


func _pad_stick(device: int, value: float) -> void:
	var e: InputEventJoypadMotion = InputEventJoypadMotion.new()
	e.device = device
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _test_two_pads() -> void:
	var menu: Node = m.get_node("Menu")
	var none: int = menu.join.NOBODY
	menu.go(menu.join)
	menu.join._deaf = 0
	_pad_button(3, JOY_BUTTON_A, true)
	_pad_button(3, JOY_BUTTON_A, false)
	_pad_button(3, JOY_BUTTON_X, true)
	_pad_button(3, JOY_BUTTON_X, false)
	check(menu.join.sources == [3, none], "one pad cannot take both seats")
	_pad_button(1, JOY_BUTTON_A, true)
	_pad_button(1, JOY_BUTTON_A, false)
	check(menu.join.sources == [3, 1], "second pad becomes player 2")

	menu.go(menu.versus)
	menu.start_versus([Roster.WOMBAT, Roster.WOMBAT] as Array[int], 0, menu.join.sources)
	check(m.is_versus() and not menu.versus.visible, "fight starts with two humans")
	run(60)
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	var ax: int = a.px()
	var bx: int = b.px()
	_pad_stick(3, 1.0)
	run(10)
	check(a.px() > ax and b.px() == bx, "player 1's stick moves only player 1")
	_pad_stick(3, 0.0)
	_pad_stick(1, 1.0)
	ax = a.px()
	run(10)
	check(b.px() > bx and a.px() == ax, "player 2's stick moves only player 2")
	_pad_stick(1, 0.0)
	_pad_button(1, JOY_BUTTON_X, true)
	run(2)
	check(b.move_index == Stats.LIGHT and a.move_index == -1, "player 2's attack is player 2's")
	_pad_button(1, JOY_BUTTON_X, false)
	Bindings.rebind(&"kick", Bindings.bindable(_joy(JOY_BUTTON_B)))
	run(30)
	_pad_button(3, JOY_BUTTON_B, true)
	run(2)
	check(a.move_index == Stats.HEAVY, "rebound buttons work for each pad")
	_pad_button(3, JOY_BUTTON_B, false)
	Bindings.reset()

	menu._on_pad_changed(1, false)
	check(paused and menu.pause.visible and "Player 2" in menu.pause.notice, "unplugging pauses the fight")
	menu.resume()
	menu.pause_fight()
	menu.change_fighters()
	check(menu.versus.visible, "changing fighters keeps both players")
	menu.back()
	check(menu.title.visible, "and backs out to the title")


func _joy(button: int) -> InputEventJoypadButton:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


func _press(code: int) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func _test_bindings() -> void:
	var path: String = "user://test_controls.cfg"
	Bindings.reset()
	check(Bindings.describe(&"attack", false) == "J", "default light key")

	Bindings.rebind(&"attack", Bindings.bindable(_press(KEY_F)))
	check(Bindings.describe(&"attack", false) == "F", "rebinds to a free key")
	check(Bindings.describe(&"attack", true) == "X", "pad binding untouched by a key")
	check(InputMap.event_is_action(_press(KEY_F), &"attack"), "new key fires the action")
	check(not InputMap.event_is_action(_press(KEY_J), &"attack"), "old key no longer does")

	Bindings.rebind(&"kick", Bindings.bindable(_press(KEY_F)))
	check(Bindings.describe(&"kick", false) == "F" and Bindings.describe(&"attack", false) == "I", "taking a used key swaps")

	Bindings.rebind(&"jump", Bindings.bindable(_press(KEY_LEFT)))
	check(Bindings.describe(&"move_left", false) == "A", "taking a spare key leaves the main one")

	check(Bindings.bindable(_press(KEY_ESCAPE)) == null, "Esc cannot be bound")

	Bindings.save(path)
	Bindings.reset()
	Bindings.load_saved(path)
	check(Bindings.describe(&"kick", false) == "F" and Bindings.describe(&"jump", false) == "Left", "survives save and load")
	check(Bindings.describe(&"move_right", true) == "Stick right / D-pad right", "pad survives save and load")

	var bad: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	bad.store_string("[controls]\nattack=[[\"key\"], 3, [\"key\", \"x\"]]\nkick=7\n")
	bad.close()
	Bindings.load_saved(path)
	check(Bindings.describe(&"attack", false) == "J" and Bindings.describe(&"kick", false) == "I", "damaged file falls back to defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Bindings.reset()


# The integer version must equal the formula as specified.
func _test_knockback() -> void:
	for dp in [0, 1, 8, 37, 99, 150, 333]:
		for v in [[8, 100, 30], [13, 130, 45], [8, 90, 25], [17, 135, 52]]:
			var want: float = (dp * 0.1 + dp * v[0] * 0.05) * (v[1] / 100.0) + v[2]
			var milli: int = Kb.launch_milli(dp, v[0], v[1], v[2])
			check(absf(milli / 1000.0 - want) < 0.002, "launch %d%% %s" % [dp, v])
			check(Kb.hitstun(milli) == int(floor(want * 0.4 + 1e-6)), "hitstun %d%% %s" % [dp, v])


func _test_aim() -> void:
	for d in Bot.DIRS:
		var rad: int = SGFixed.deg_to_rad(Fighter.aim_angle(d.x, d.y) << 16)
		var n: Vector2 = Vector2(d).normalized()
		check(absf(SGFixed.cos(rad) / 65536.0 - n.x) < 0.01 and absf(-SGFixed.sin(rad) / 65536.0 - n.y) < 0.01, "aim %s" % d)


func _test_stage() -> void:
	var stage: Node = m.get_node("TestStage")
	var body: Node = stage.get_node("Floor")
	var top: int = (body.fixed_position_y - body.get_node("Shape").shape.extents_y) >> 16
	check(top == View.FLOOR_TOP and top == Fighter.Boomerang.FLOOR_PX, "floor height matches the drop marker and boomerang")
	var art: Node = stage.get_node("Art")
	var homes: Dictionary = {}
	for s in Roster.all():
		art.show_place(s.home)
		homes[s.home] = true
		check(art.texture.get_size() == Vector2(520, 310), "%s has a home backdrop" % s.display_name)
	check(homes.size() == Roster.all().size(), "every fighter has its own habitat")
	check(stage.find_children("*", "SGStaticBody2D", true, false).size() == 3, "only the floor and two walls are solid")


# Sky drop: untouchable while up, steerable, hits below, punishable after.
func _test_sky_drop() -> void:
	match_(Roster.DROP_BEAR, Roster.WOMBAT)
	run(60)
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	var steps: Dictionary = {2: Bits.SPECIAL}
	for i in range(3, 200):
		steps[i] = Bits.RIGHT if i < 72 else 0
	steps[74] = Bits.SPECIAL
	script_input(0, steps)
	run(50)
	check(a.sky_phase == Fighter.SkyPhase.HANG and not a.hittable(), "bear is up and out of reach")
	run(23)
	place(b, a.px())
	run(3)
	check(a.sky_phase == Fighter.SkyPhase.DROP, "pressing special again lets go")
	run(24)
	check(lost(b) >= 14, "lands on the foe")
	check(a.sky_phase == Fighter.SkyPhase.LAND and a.hittable(), "landing is punishable")
	run(Fighter.SKY_LAND_LAG)
	check(a.sky_phase == Fighter.SkyPhase.NONE and a.move_index == -1, "bear recovers")

	# Holding a direction must not carry it off the stage.
	match_(Roster.DROP_BEAR, Roster.WOMBAT)
	run(60)
	place(m.fighters[0], 40)
	steps = {2: Bits.SPECIAL}
	for i in range(3, 80):
		steps[i] = Bits.LEFT
	script_input(0, steps)
	run(200)
	check(m.fighters[0].px() > 0 and m.fighters[0].grounded, "drop stays over the stage")


func _hold(bits: int, ticks: int) -> Dictionary:
	var d: Dictionary = {}
	for i in range(1, ticks):
		d[i] = bits
	return d


# Out, back and into the hand, hitting once each way.
func _test_boomerang() -> void:
	match_(Roster.TRADIE, Roster.CROCODILE)
	run(60)
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	place(a, 120)
	place(b, 440)
	script_input(0, {2: Bits.SPECIAL, 40: Bits.SPECIAL})
	var furthest: int = 0
	var air: int = 0
	for i in 150:
		run(1)
		if a.boomerang.live:
			air += 1
			furthest = maxi(furthest, a.boomerang.x >> 16)
	check(furthest > 250 and furthest < 330, "boomerang reaches mid range (%d)" % (furthest - 120))
	check(a.boomerang.caught == 1 and not a.boomerang.live and air < 130, "and comes back to be caught (%d ticks)" % air)
	check(a.attacks_started == 1, "only one boomerang at a time")

	match_(Roster.TRADIE, Roster.CROCODILE)
	run(60)
	place(a, 120)
	a = m.fighters[0]
	b = m.fighters[1]
	place(a, 120)
	place(b, 190)
	script_input(0, {2: Bits.SPECIAL})
	var pushed: Array[int] = []
	var hits: int = 0
	for i in 150:
		run(1)
		if b.hits_taken != hits:
			hits = b.hits_taken
			pushed.append(signi(b.velocity.x))
	check(hits == 2, "hits once going out and once coming back (%d)" % hits)
	check(pushed.size() == 2 and pushed[0] == 1 and pushed[1] == -1, "and knocks them the way it is flying")

	match_(Roster.TRADIE, Roster.CROCODILE)
	run(60)
	a = m.fighters[0]
	b = m.fighters[1]
	place(a, 120)
	place(b, 190)
	script_input(0, {12: Bits.SPECIAL})
	script_input(1, _hold(Bits.BLOCK, 70))
	run(60)
	check(b.hits_taken == 1 and b.last_hit_blocked and (a.boomerang.returning_for > 0 or a.boomerang.caught == 1), "a block sends it home")
	check(lost(b) == 0, "and takes no damage")

	# Against the wall, and aimed up.
	place(b, 60)
	run(120)
	place(a, 440)
	script_input(0, {2: Bits.SPECIAL | Bits.RIGHT})
	run(140)
	check(a.boomerang.caught == 2, "turns at the wall")
	script_input(0, {30: Bits.SPECIAL | Bits.UP})
	run(60)
	check(a.boomerang.live and (a.boomerang.y >> 16) < a.py() - 60, "can be thrown straight up")
	a.apply_hit(b.stats.moves[0], 999, 20)
	run(Fighter.KO_TICKS + 5)
	check(not a.boomerang.live, "gone after a KO")


# Ten attacks in a row empties the meter; it fills again once left alone.
func _test_attack_stamina() -> void:
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	var a: Fighter = m.fighters[0]
	place(m.fighters[1], 440)
	place(a, 100)
	var mash: Dictionary = {}
	for i in range(1, 400, 2):
		mash[i] = Bits.LIGHT
	script_input(0, mash)
	while a.attacks_started < 9:
		run(1)
	check(a.stamina == Fighter.ATTACK_COST, "one attack left after nine")
	run(200)
	check(a.attacks_started == 10 and a.stamina == 0, "ten attacks in a row empties it (%d, %d)" % [a.attacks_started, a.stamina])
	check(a.tired_presses > 0, "and further presses do nothing")
	script_input(0, {})
	run(Fighter.REGEN_DELAY + 1)
	var low: int = a.stamina
	run(20)
	check(low <= 4 and a.stamina == low + 20 * Fighter.STAMINA_REGEN, "refills once the buttons are left alone")
	run(120)
	check(a.stamina == Fighter.STAMINA_MAX, "all the way")
	script_input(0, {2: Bits.LIGHT})
	run(3)
	check(a.attacks_started == 11, "and attacks work again")


# Holding up or down aims light and heavy attacks on the ground.
func _test_ground_aim() -> void:
	for c in Roster.all().size():
		for button in [Bits.LIGHT, Bits.HEAVY]:
			var who: String = "%s %s" % [Roster.all()[c].display_name, Roster.all()[c].moves[0 if button == Bits.LIGHT else 1].move_name]
			for dir in [Bits.UP, Bits.UP | Bits.RIGHT, Bits.DOWN]:
				match_(c, Roster.WOMBAT)
				run(60)
				var a: Fighter = m.fighters[0]
				place(a, 200)
				place(m.fighters[1], 440)
				script_input(0, {2: button | dir})
				run(3)
				check(a.grounded and a.move_index >= 0, "%s swings from the ground" % who)
				check(signi(a.move_offset.y) == (1 if dir == Bits.DOWN else -1), "%s goes %s" % [who, "low" if dir == Bits.DOWN else "high"])
				check(a.move_damage == a.current_move().damage, "%s gets no air bonus" % who)
	# It has to matter: a foe overhead is only reached by aiming up.
	for up in [false, true]:
		match_(Roster.WOMBAT, Roster.WOMBAT)
		run(60)
		var b: Fighter = m.fighters[1]
		place(m.fighters[0], 200)
		script_input(0, {2: Bits.LIGHT | (Bits.UP if up else 0)})
		run(1)
		place(b, 200, m.fighters[0].py() - 47)
		b.velocity.y = -90000
		run(8)
		check((b.hits_taken > 0) == up, "aiming up %s" % ("hits someone overhead" if up else "is needed to do it"))


# Blocking interrupts recovery, and a well-timed one parries.
func _test_block_and_parry() -> void:
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	var a: Fighter = m.fighters[0]
	place(a, 100)
	place(m.fighters[1], 440)
	script_input(0, {2: Bits.BLOCK, 3: Bits.BLOCK})
	run(2)
	check(a.fsm.state == Fsm.State.BLOCK, "block is up on the tick it is pressed")
	run(30)
	var late: Dictionary = {2: Bits.HEAVY}
	for i in range(5, 40):
		late[i] = Bits.BLOCK
	script_input(0, late)
	run(6)
	check(a.fsm.state == Fsm.State.ATTACK, "no blocking while the kick is live")
	run(7)
	check(a.fsm.state == Fsm.State.BLOCK and a.state_frame() <= 2, "but the follow-through gives way to it")

	# The kick below goes live on a known tick; raise the block 0-6 before.
	for early in range(0, 7):
		match_(Roster.WOMBAT, Roster.WOMBAT)
		run(60)
		a = m.fighters[0]
		var b: Fighter = m.fighters[1]
		place(a, 200)
		place(b, 228)
		script_input(0, {2: Bits.HEAVY})
		var guard: Dictionary = {}
		for i in range(8 - early, 60):
			guard[i] = Bits.BLOCK
		script_input(1, guard)
		var stun: int = 0
		var from: int = a.px()
		var full: int = b.stamina
		for i in 20:
			run(1)
			stun += int(a.fsm.state == Fsm.State.HITSTUN)
			if i == 7:
				full = b.stamina
		if early < Fighter.PARRY_WINDOW:
			check(b.parries == 1 and lost(b) == 0 and b.hits_taken == 0, "blocked %d frames before the hit: parry" % early)
			check(stun == Fighter.PARRY_STUN and a.px() < from - 15 and a.move_index == -1, "attacker is stunned %d and shoved %d px" % [stun, from - a.px()])
		else:
			check(b.parries == 0 and b.last_hit_blocked and lost(b) > 0, "%d frames before: an ordinary block" % early)

	# The shove must not stretch an old combo past its limit.
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	a = m.fighters[0]
	for i in Fighter.COMBO_MAX:
		a.apply_hit(a.stats.moves[0], 1, 40, i + 1)
	while a.fsm.state == Fsm.State.HITSTUN:
		run(1)
	run(20)
	a.be_parried(1)
	run(10)
	check(a.combo_attacks == 0, "being parried does not keep a combo alive")

	# Tapping block repeatedly does not keep the window open.
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	a = m.fighters[0]
	var taps: Dictionary = {}
	for i in range(1, 60):
		taps[i] = Bits.BLOCK if i % 3 != 0 else 0
	script_input(0, taps)
	var open: int = 0
	for i in 58:
		run(1)
		open += int(a.can_parry())
	check(open <= Fighter.PARRY_WINDOW, "tapping block gives one window, not many (%d)" % open)


func _test_doug() -> void:
	match_(Roster.DOUG, Roster.WOMBAT)
	run(60)
	var b: Fighter = m.fighters[1]
	place(m.fighters[0], 200)
	place(b, 232)
	script_input(0, {2: Bits.SPECIAL})
	run(16)
	check(b.dizzy > 0 and lost(b) > 0, "discombobulate lands")
	run(20)
	place(m.fighters[0], 60)
	place(b, 240)
	script_input(1, _hold(Bits.RIGHT, 30))
	var from: int = b.px()
	run(12)
	check(b.dizzy > 0 and b.px() < from, "and swaps left and right")
	script_input(1, {})
	run(100)
	from = b.px()
	script_input(1, _hold(Bits.RIGHT, 30))
	run(12)
	check(b.dizzy == 0 and b.px() > from, "until it wears off")


# Presses made while busy come out afterwards, in order.
func _test_input_queue() -> void:
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	var a: Fighter = m.fighters[0]
	place(a, 200)
	place(m.fighters[1], 440)
	script_input(0, {2: Bits.HEAVY, 6: Bits.LIGHT, 9: Bits.SPECIAL, 12: Bits.JUMP})
	var order: Array[int] = []
	var seen: int = a.attacks_started
	var jumped: bool = false
	for i in 100:
		run(1)
		if a.attacks_started != seen:
			seen = a.attacks_started
			order.append(a.move_index)
		jumped = jumped or a.jumps_used > 0
	check(order == [Stats.HEAVY, Stats.LIGHT, Stats.SPECIAL] and jumped, "kick, bite, roll and jump all happen, in order")

	# The direction held at the press is remembered.
	place(a, 200)
	script_input(0, {2: Bits.HEAVY, 8: Bits.LIGHT | Bits.UP | Bits.LEFT})
	run(26)
	check(a.move_index == Stats.LIGHT and a.move_aim == Vector2i(-1, -1) and a.facing == -1, "with the direction held at the time")

	# A burst of mashing does not run on.
	run(60)
	var mash: Dictionary = {}
	for i in range(1, 24, 2):
		mash[i] = Bits.LIGHT
	script_input(0, mash)
	run(24)
	seen = a.attacks_started
	run(120)
	check(a.attacks_started - seen <= Fighter.QUEUE_MAX, "mashing stops soon after the player does (%d)" % (a.attacks_started - seen))

	# Pressed just before landing.
	run(100)
	script_input(0, {2: Bits.JUMP})
	run(3)
	while a.velocity.y < 0 or a.py() < 185:
		run(1)
	script_input(0, {1: Bits.SPECIAL})
	seen = a.attacks_started
	run(10)
	check(a.attacks_started == seen + 1 and a.move_index == Stats.SPECIAL, "a roll pressed just before landing comes out on landing")

	# Pressing during stun acts once it ends.
	run(80)
	a.apply_hit(a.stats.moves[0], 5, 30)
	script_input(0, {2: Bits.HEAVY})
	seen = a.attacks_started
	run(3)
	check(a.attacks_started == seen, "nothing while stunned")
	run(30)
	check(a.attacks_started == seen + 1, "then the kick")


func _test_poison() -> void:
	match_(Roster.PLATYPUS, Roster.WOMBAT)
	run(60)
	var b: Fighter = m.fighters[1]
	place(m.fighters[0], 200)
	place(b, 230)
	script_input(0, {2: Bits.SPECIAL})
	run(28)
	var after_hit: int = lost(b)
	check(b.poison > 0, "spur poisons")
	run(300)
	check(b.poison == 0 and lost(b) > after_hit + 9 and lost(b) <= after_hit + 12, "poison ticks then stops (%d to %d)" % [after_hit, lost(b)])

	match_(Roster.PLATYPUS, Roster.WOMBAT)
	run(60)
	b = m.fighters[1]
	place(m.fighters[0], 200)
	place(b, 230)
	script_input(0, {6: Bits.SPECIAL})
	var hold: Dictionary = {}
	for i in range(1, 60):
		hold[i] = Bits.BLOCK
	script_input(1, hold)
	run(35)
	check(lost(b) > 0 and b.poison == 0, "blocking stops the poison")
	b.poison = 100
	m.reset_round()
	check(b.poison == 0, "a fresh start clears poison")


func _test_settle_and_menu_input() -> void:
	for c in Roster.all().size():
		match_(c, c)
		run(60)
		for f in m.fighters:
			check(f.grounded and f.fsm.state == Fsm.State.IDLE, "%s stands idle" % f.stats.display_name)
			check(absi(f.py() + f.stats.half_h - 212) <= 1, "%s feet on floor" % f.stats.display_name)
	m.inputs.reset(Bits.LIGHT)
	m.inputs.push(0, 1, Bits.LIGHT)
	check(m.inputs.pressed(0, 1) == 0, "button held from menu is not a press")


func _test_moves() -> void:
	var buttons: Array[int] = [Bits.LIGHT, Bits.HEAVY, Bits.SPECIAL]
	for c in Roster.all().size():
		for i in 3:
			match_(c, Roster.WOMBAT)
			run(60)
			var a: Fighter = m.fighters[0]
			var b: Fighter = m.fighters[1]
			place(a, 200)
			place(b, 200 + a.stats.half_w + 16)
			script_input(0, {2: buttons[i]})
			run(3)
			var label: String = "%s %s" % [a.stats.display_name, a.stats.moves[i].move_name]
			check(a.move_index == i, label + " starts")
			run(a.stats.moves[i].total)
			check(lost(b) > 0, label + " connects")
			run(60)
			check(a.move_index == -1, label + " ends")


# Same move, same tick: both must be hurt, whoever is in slot 0.
func _test_trade() -> void:
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	place(m.fighters[0], 220)
	place(m.fighters[1], 246)
	script_input(0, {2: Bits.LIGHT})
	script_input(1, {2: Bits.LIGHT})
	run(12)
	check(lost(m.fighters[0]) > 0 and lost(m.fighters[1]) > 0, "trade hits both")


func _test_block() -> void:
	match_(Roster.WOMBAT, Roster.WOMBAT)
	run(60)
	var b: Fighter = m.fighters[1]
	place(m.fighters[0], 220)
	place(b, 246)
	script_input(0, {10: Bits.LIGHT})
	var hold: Dictionary = {}
	for i in range(1, 200):
		hold[i] = Bits.BLOCK
	script_input(1, hold)
	run(20)
	check(lost(b) > 0 and lost(b) <= 4, "block cuts damage")
	check(b.fsm.state == Fsm.State.BLOCK, "block survives a light hit")
	run(100)
	check(b.block_lockout > 0, "holding block forever breaks it")


func _test_ko_and_reset() -> void:
	match_(Roster.WOMBAT, Roster.KANGAROO)
	run(60)
	var a: Fighter = m.fighters[0]
	var b: Fighter = m.fighters[1]
	place(a, 200)
	place(b, 226)
	b.health = 5
	script_input(0, {2: Bits.LIGHT})
	run(10)
	check(b.health == 0 and b.is_ko() and b.falls == 1, "empty health bar is a KO")
	check(not b.hittable(), "no hitting a downed fighter")
	run(Fighter.KO_TICKS + 60)
	check(b.falls == 1 and b.health == b.stats.max_health and b.grounded, "gets up once, at full health")
	b.health = 1
	b.poison = 200
	run(210)
	check(b.health == 1, "poison never lands the KO")
	m.reset_round()
	check(b.falls == 0, "reset is not a KO")


# The hardest launch in the game must not get past the walls.
func _test_walls() -> void:
	for side in [0, 180]:
		match_(Roster.CROCODILE, Roster.PLATYPUS)
		run(60)
		var b: Fighter = m.fighters[1]
		place(b, 440 if side == 0 else 40)
		b.health = 40
		b.apply_hit(m.fighters[0].stats.moves[1], 36, side + (20 if side == 0 else -20))
		var out: bool = false
		for i in 150:
			run(1)
			out = out or b.px() < 0 or b.px() > 480
		check(not out and b.falls == 0 and b.grounded, "stays in the arena (%d)" % side)


# Turning round has to stay smooth: no part collapsing, no sudden tilt.
func _test_turning() -> void:
	for c in Roster.all().size():
		match_(c, Roster.WOMBAT)
		run(60)
		var a: Fighter = m.fighters[0]
		var rig: Node2D = null
		for view in a.get_children():
			for n in view.get_children():
				if n.has_method("attach"):
					rig = n
		var right: Dictionary = {}
		for i in range(1, 40):
			right[i] = Bits.RIGHT if i < 20 else Bits.LEFT
		script_input(0, right)
		var thinnest: float = 9.0
		var tilt: float = 0.0
		var was: float = rig.rotation
		for i in 38:
			run(1)
			rig._process(1.0 / 60.0)
			thinnest = minf(thinnest, rig.body.transform.x.length())
			tilt = maxf(tilt, absf(rig.rotation - was))
			was = rig.rotation
		var who: String = a.stats.display_name
		check(thinnest > 0.55, "%s keeps its bulk turning (%.2f)" % [who, thinnest])
		check(tilt < 0.2, "%s does not jerk its lean (%.2f)" % [who, tilt])
		check(a.facing == -1 and rig.head.transform.x.x < -0.9 and rig.head.position.x < 0.0, "%s ends up facing left" % who)


func _test_wall_bounce() -> void:
	match_(Roster.WOMBAT, Roster.KANGAROO)
	run(60)
	var b: Fighter = m.fighters[1]
	place(b, 430)
	b.health = 60
	b.apply_hit(m.fighters[0].stats.moves[1], 13, 20)
	var furthest: int = 0
	for i in 60:
		run(1)
		furthest = maxi(furthest, b.px())
	check(b.wall_hits >= 1, "a launched fighter hits the wall")
	check(b.px() < furthest - 8, "and bounces back off it (%d to %d)" % [furthest, b.px()])

	match_(Roster.WOMBAT, Roster.KANGAROO)
	run(60)
	place(m.fighters[0], 30)
	var left: Dictionary = {}
	for i in range(1, 60):
		left[i] = Bits.LEFT
	script_input(0, left)
	run(50)
	check(m.fighters[0].wall_hits == 0 and m.fighters[0].px() <= 13, "walking into the wall does not bounce")


# Mashing in the corner must let the victim act between hits.
func _test_no_infinite() -> void:
	for c in Roster.all().size():
		match_(c, Roster.WOMBAT)
		run(60)
		var a: Fighter = m.fighters[0]
		var b: Fighter = m.fighters[1]
		place(b, 468)
		place(a, 440)
		var mash: Dictionary = {}
		for i in range(1, 1200, 2):
			mash[i] = Bits.LIGHT | Bits.RIGHT
		script_input(0, mash)
		var stuck: int = 0
		var worst: int = 0
		for i in 1000:
			a.stamina = Fighter.STAMINA_MAX
			run(1)
			if b.is_ko():
				break
			stuck = stuck + 1 if b.fsm.state == Fsm.State.HITSTUN else 0
			worst = maxi(worst, stuck)
		check(worst < 120, "%s corner mash releases (%d ticks)" % [a.stats.display_name, worst])


# However it is done, a fifth attack in a row never lands.
func _test_combo_cap() -> void:
	for c in Roster.all().size():
		for button in [Bits.LIGHT, Bits.HEAVY, Bits.SPECIAL, Bits.LIGHT | Bits.JUMP]:
			match_(c, Roster.CROCODILE)
			run(60)
			var a: Fighter = m.fighters[0]
			var b: Fighter = m.fighters[1]
			var real_health: int = b.stats.max_health
			b.stats.max_health = 99999
			b.health = 60000
			place(b, 464)
			place(a, 430)
			var mash: Dictionary = {}
			for i in range(1, 1200, 2):
				mash[i] = button | Bits.RIGHT
			script_input(0, mash)
			var chain: int = 0
			var worst: int = 0
			var last_id: int = -1
			var hits: int = 0
			var quiet: int = 99
			for i in 1100:
				a.stamina = Fighter.STAMINA_MAX   # the cap must hold on its own
				run(1)
				quiet += 1
				if b.fsm.state == Fsm.State.HITSTUN:
					quiet = 0
				if b.hits_taken != hits:
					hits = b.hits_taken
					if a.attacks_started != last_id:
						last_id = a.attacks_started
						chain += 1
						worst = maxi(worst, chain)
				elif quiet >= Fighter.COMBO_GAP:
					chain = 0
			b.stats.max_health = real_health
			check(worst <= Fighter.COMBO_MAX, "%s button %d combo stops at 4 (%d)" % [a.stats.display_name, button, worst])

	# Two hits of one Death Roll are one attack.
	match_(Roster.CROCODILE, Roster.CROCODILE)
	run(60)
	place(m.fighters[0], 200)
	place(m.fighters[1], 238)
	script_input(0, {2: Bits.SPECIAL})
	run(40)
	check(m.fighters[1].hits_taken >= 2 and m.fighters[1].combo_attacks <= 1, "a multi-hit attack counts once")


func _test_multihit() -> void:
	match_(Roster.CROCODILE, Roster.CROCODILE)
	run(60)
	place(m.fighters[0], 200)
	place(m.fighters[1], 238)
	script_input(0, {2: Bits.SPECIAL})
	run(60)
	check(m.fighters[1].hits_taken >= 2, "death roll hits repeatedly (%d)" % m.fighters[1].hits_taken)


# Two runs from the same seed must agree on every single tick.
func _test_determinism() -> void:
	for pair in [[0, 1], [1, 2], [2, 0], [3, 4]]:
		var first: PackedInt64Array = PackedInt64Array()
		match_(pair[0], pair[1], Bot.Level.HARD, Bot.Level.MEDIUM)
		for i in 3600:
			m.step()
			first.append(m.state_hash())
		match_(pair[0], pair[1], Bot.Level.HARD, Bot.Level.MEDIUM)
		var same: bool = true
		for i in 3600:
			m.step()
			if m.state_hash() != first[i]:
				same = false
				printerr("diverged at tick ", i + 1)
				break
		check(same, "deterministic %s" % [pair])


func _bench() -> void:
	for mode in [["idle dummies", 0, 0], ["hard vs hard", 3, 3]]:
		match_(Roster.WOMBAT, Roster.KANGAROO, mode[1], mode[2])
		var best: int = 1 << 60
		for r in 5:
			var t: int = Time.get_ticks_usec()
			run(3000)
			best = mini(best, Time.get_ticks_usec() - t)
		match_(Roster.WOMBAT, Roster.KANGAROO)
		run(60)
		var slide: int = Time.get_ticks_usec()
		for i in 3000:
			# Press into the floor, as gravity does every real tick.
			for f in m.fighters:
				f.velocity.y = 13107
				f.move_and_slide()
		print("  of which move_and_slide: %.1f us" % ((Time.get_ticks_usec() - slide) / 3000.0))
		print("BENCH %s: %.1f us/tick, %d nodes" % [mode[0], best / 3000.0, get_node_count()])


# KO share for one pairing over many seeds, at two skill levels. Jobs 0-20.
func _balance(job: int) -> void:
	var pairs: Array = []
	for a in Roster.all().size():
		for b in range(a + 1, Roster.all().size()):
			pairs.append([a, b])
	var who: Array = pairs[job]
	var kos: Array[int] = [0, 0]
	var longest: int = 0
	for level in [Bot.Level.MEDIUM, Bot.Level.HARD]:
		for seed in 6:
			for swap in 2:
				m.start_match([who[swap], who[1 - swap]] as Array[int], [level, level] as Array[int], 170000 + seed * 257 + level)
				for i in 16000:
					m.step()
					longest = maxi(longest, maxi(m.fighters[0].combo_attacks, m.fighters[1].combo_attacks))
				kos[0] += m.fighters[1 - swap].falls
				kos[1] += m.fighters[swap].falls
	print("BAL %d %d %d %d %d" % [who[0], who[1], kos[0], kos[1], longest])


# Two minutes per pairing, both slot orders, every matchup. Takes one job
# index (-- --ladder 0..24) so the jobs can run side by side.
func _ladder(job: int) -> void:
	var levels: Array = [[1, 2], [2, 3], [1, 3], [2, 0]]
	if job < levels.size():
		var pair: Array = levels[job]
		var score: Array[int] = [0, 0]
		for a in Roster.all().size():
			for b in Roster.all().size():
				for swap in 2:
					match_(a, b, pair[swap], pair[1 - swap])
					run(7200)
					score[0] += m.fighters[1 - swap].falls
					score[1] += m.fighters[swap].falls
		print("LADDER %s %d - %d %s" % [Bot.LEVEL_NAMES[pair[0]], score[0], score[1], Bot.LEVEL_NAMES[pair[1]]])
		return
	var pairs: Array = []
	for a in Roster.all().size():
		for b in range(a + 1, Roster.all().size()):
			pairs.append([a, b])
	if job - levels.size() >= pairs.size():
		return
	var who: Array = pairs[job - levels.size()]
	var kos: Array[int] = [0, 0]
	for swap in 2:
		match_(who[swap], who[1 - swap], 3, 3)
		run(36000)
		kos[0] += m.fighters[1 - swap].falls
		kos[1] += m.fighters[swap].falls
	var all: Array[Resource] = Roster.all()
	print("MATCHUP %s %d - %d %s" % [all[who[0]].display_name, kos[0], kos[1], all[who[1]].display_name])

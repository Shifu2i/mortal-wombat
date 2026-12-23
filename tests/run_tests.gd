extends SceneTree

# Headless checks:  godot --headless -s res://tests/run_tests.gd
# Add "-- --bench" for sim timing or "-- --ladder N" (0-6) for bot win rates.

const Manager := preload("res://src/core/fight_manager.gd")
const Bits := preload("res://src/core/input_bits.gd")
const Fsm := preload("res://src/combat/state_machine.gd")
const Kb := preload("res://src/combat/knockback.gd")
const Fighter := preload("res://src/characters/character_base.gd")
const Roster := preload("res://src/characters/roster.gd")
const Bot := preload("res://src/ai/bot_brain.gd")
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
	m.get_node("Select").visible = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--bench" in args:
		_bench()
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
	_test_bindings()
	_test_knockback()
	_test_aim()
	_test_platforms()
	_test_settle_and_menu_input()
	_test_moves()
	_test_trade()
	_test_block()
	_test_ko_and_reset()
	_test_multihit()
	_test_determinism()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func match_(a: int, b: int, ca: int = 0, cb: int = 0) -> void:
	m.start_match([a, b] as Array[int], [ca, cb] as Array[int])


func script_input(slot: int, steps: Dictionary) -> void:
	var s: Script_ = Script_.new(Bot.Level.HARD, 1)
	s.steps = steps
	m.bots[slot] = s


func run(ticks: int) -> void:
	for i in ticks:
		m.step()


# Moves sideways only by default, so a grounded fighter stays grounded.
func place(f: Fighter, x: int, y: int = -1) -> void:
	f.fixed_position_x = x << 16
	if y >= 0:
		f.fixed_position_y = y << 16
	f.sync_to_physics_engine()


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


# The bot's idea of the stage must match the stage.
func _test_platforms() -> void:
	var names: Array[String] = ["LeftPlatform", "RightPlatform", "TopPlatform"]
	for i in names.size():
		var body: Node = m.get_node("TestStage/" + names[i])
		var box: Resource = body.get_node("Shape").shape
		var x: int = body.fixed_position_x >> 16
		var w: int = box.extents_x >> 16
		var top: int = (body.fixed_position_y - box.extents_y) >> 16
		check(Bot.PLATFORMS[i] == Vector3i(x - w, x + w, top), "platform " + names[i])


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
			check(b.damage_percent > 0, label + " connects")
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
	check(m.fighters[0].damage_percent > 0 and m.fighters[1].damage_percent > 0, "trade hits both")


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
	check(b.damage_percent > 0 and b.damage_percent <= 4, "block cuts damage")
	check(b.fsm.state == Fsm.State.BLOCK, "block survives a light hit")
	run(100)
	check(b.block_lockout > 0, "holding block forever breaks it")


func _test_ko_and_reset() -> void:
	match_(Roster.WOMBAT, Roster.KANGAROO)
	run(60)
	var b: Fighter = m.fighters[1]
	b.damage_percent = 80
	place(b, 600, 100)
	run(1)
	check(b.falls == 1 and b.damage_percent == 0, "leaving the zone is one KO")
	run(120)
	check(b.falls == 1 and b.grounded, "respawns once and lands")
	m.reset_round()
	check(b.falls == 0, "reset is not a KO")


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
	for pair in [[0, 1], [1, 2], [2, 0]]:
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


# Two minutes per pairing, both slot orders, every matchup. Takes one job
# index (-- --ladder 0..6) so the jobs can run side by side.
func _ladder(job: int) -> void:
	var levels: Array = [[1, 2], [2, 3], [1, 3], [2, 0]]
	if job < levels.size():
		var pair: Array = levels[job]
		var score: Array[int] = [0, 0]
		for a in 3:
			for b in 3:
				for swap in 2:
					match_(a, b, pair[swap], pair[1 - swap])
					run(7200)
					score[0] += m.fighters[1 - swap].falls
					score[1] += m.fighters[swap].falls
		print("LADDER %s %d - %d %s" % [Bot.LEVEL_NAMES[pair[0]], score[0], score[1], Bot.LEVEL_NAMES[pair[1]]])
		return
	var who: Array = [[0, 1], [0, 2], [1, 2]][job - levels.size()]
	var kos: Array[int] = [0, 0]
	for swap in 2:
		match_(who[swap], who[1 - swap], 3, 3)
		run(36000)
		kos[0] += m.fighters[1 - swap].falls
		kos[1] += m.fighters[swap].falls
	var all: Array[Resource] = Roster.all()
	print("MATCHUP %s %d - %d %s" % [all[who[0]].display_name, kos[0], kos[1], all[who[1]].display_name])

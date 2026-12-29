class_name Sfx
extends Node

# Sound effects. Like the rigs, it watches the fighters after every tick
# and compares counters to notice things; the sim does not know it exists.
#
# Every attack has two sounds. The _miss one is the swing itself and starts
# when the move goes live. If the move lands, the swing is cut short and
# the _hit one plays instead. Sounds come from art_src/make_sfx.py.

const Settings := preload("res://src/ui/settings.gd")
const Manager := preload("res://src/core/fight_manager.gd")
const Fighter := preload("res://src/characters/character_base.gd")
const Fsm := preload("res://src/combat/state_machine.gd")

const SOUNDS: Dictionary = {
	&"bite_miss": preload("res://assets/sfx/bite_miss.wav"),
	&"bite_hit": preload("res://assets/sfx/bite_hit.wav"),
	&"punch_miss": preload("res://assets/sfx/punch_miss.wav"),
	&"punch_hit": preload("res://assets/sfx/punch_hit.wav"),
	&"kick_miss": preload("res://assets/sfx/kick_miss.wav"),
	&"kick_hit": preload("res://assets/sfx/kick_hit.wav"),
	&"leap_miss": preload("res://assets/sfx/leap_miss.wav"),
	&"leap_hit": preload("res://assets/sfx/leap_hit.wav"),
	&"tail_miss": preload("res://assets/sfx/tail_miss.wav"),
	&"tail_hit": preload("res://assets/sfx/tail_hit.wav"),
	&"claw_miss": preload("res://assets/sfx/claw_miss.wav"),
	&"claw_hit": preload("res://assets/sfx/claw_hit.wav"),
	&"stab_miss": preload("res://assets/sfx/stab_miss.wav"),
	&"stab_hit": preload("res://assets/sfx/stab_hit.wav"),
	&"roll_miss": preload("res://assets/sfx/roll_miss.wav"),
	&"roll_hit": preload("res://assets/sfx/roll_hit.wav"),
	&"thrash_miss": preload("res://assets/sfx/thrash_miss.wav"),
	&"thrash_hit": preload("res://assets/sfx/thrash_hit.wav"),
	&"elbow_miss": preload("res://assets/sfx/elbow_miss.wav"),
	&"elbow_hit": preload("res://assets/sfx/elbow_hit.wav"),
	&"boomerang_miss": preload("res://assets/sfx/boomerang_miss.wav"),
	&"boomerang_hit": preload("res://assets/sfx/boomerang_hit.wav"),
	&"catch": preload("res://assets/sfx/catch.wav"),
	&"tired": preload("res://assets/sfx/tired.wav"),
	&"whip_miss": preload("res://assets/sfx/whip_miss.wav"),
	&"whip_hit": preload("res://assets/sfx/whip_hit.wav"),
	&"clap_miss": preload("res://assets/sfx/clap_miss.wav"),
	&"clap_hit": preload("res://assets/sfx/clap_hit.wav"),
	&"parry": preload("res://assets/sfx/parry.wav"),
	&"sky_climb": preload("res://assets/sfx/sky_climb.wav"),
	&"sky_miss": preload("res://assets/sfx/sky_miss.wav"),
	&"sky_hit": preload("res://assets/sfx/sky_hit.wav"),
	&"sky_land": preload("res://assets/sfx/sky_land.wav"),
	&"block": preload("res://assets/sfx/block.wav"),
	&"shield_break": preload("res://assets/sfx/shield_break.wav"),
	&"crit": preload("res://assets/sfx/crit.wav"),
	&"ko": preload("res://assets/sfx/ko.wav"),
	&"step": preload("res://assets/sfx/step.wav"),
	&"jump": preload("res://assets/sfx/jump.wav"),
	&"land": preload("res://assets/sfx/land.wav"),
	&"body_fall": preload("res://assets/sfx/body_fall.wav"),
	&"wall": preload("res://assets/sfx/wall.wav"),
}

const VOICES: int = 12                      # sounds that can overlap
const STEP_PX: int = 30                     # ground covered per footstep
const SOFT_LANDING: int = 4                 # ticks; shorter hops are silent


# What we last saw of one fighter.
class Watch:
	var fighter: Fighter = null
	var hits: int = 0
	var attacks: int = 0
	var swung: int = 0                      # last attack that has made a sound
	var attack: String = ""                 # its sound family
	var swing: AudioStreamPlayer = null     # playing its _miss sound
	var move: Resource = null
	var caught: int = 0
	var tired: int = 0
	var parries: int = 0
	var walls: int = 0
	var jumps: int = 0
	var sky: int = 0
	var lockout: int = 0
	var airborne: int = 0
	var walked: int = 0
	var x: int = 0


var in_fight: bool = false                  # GameMenu keeps this current
var heard: Dictionary = {}                  # name -> times played, for the tests

var _manager: Manager = null
var _watch: Array[Watch] = [Watch.new(), Watch.new()]
var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _count: int = 0


func setup(manager: Manager) -> void:
	_manager = manager


func _ready() -> void:
	for i in VOICES:
		var v: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)


# Runs right after the manager's own step, so no tick is ever skipped.
func _physics_process(_delta: float) -> void:
	if _manager.fighters.size() < 2:
		return
	for i in 2:
		if _watch[i].fighter != _manager.fighters[i]:
			_start_watching(_watch[i], _manager.fighters[i])
	# Attacks first, then hits, so a hit knows what landed even in a trade
	# that has already ended both moves.
	for w in _watch:
		_notice_attack(w)
	for i in 2:
		_notice_hit(_watch[i], _watch[1 - i])
	for w in _watch:
		_notice_swing(w)
		_notice_sky(w)
		_notice_ground(w)


func _start_watching(w: Watch, f: Fighter) -> void:
	w.fighter = f
	w.hits = f.hits_taken
	w.attacks = f.attacks_started
	w.swung = f.attacks_started
	w.swing = null
	w.move = null
	w.caught = f.boomerang.caught
	w.tired = f.tired_presses
	w.parries = f.parries
	w.walls = f.wall_hits
	w.jumps = f.jumps_used
	w.sky = f.sky_phase
	w.lockout = f.block_lockout
	w.airborne = 0
	w.walked = 0
	w.x = f.px()


func _notice_attack(w: Watch) -> void:
	if w.fighter.tired_presses != w.tired:
		w.tired = w.fighter.tired_presses
		play(&"tired", _depth(w.fighter))
	if w.fighter.boomerang.caught != w.caught:
		w.caught = w.fighter.boomerang.caught
		play(&"catch")
	if w.fighter.attacks_started != w.attacks:
		w.attacks = w.fighter.attacks_started
		if w.fighter.move_index >= 0:
			w.move = w.fighter.current_move()
			w.attack = family(w.move)
		w.swing = null


# Which pair of sounds a move uses.
static func family(move: Resource) -> String:
	match move.anim:
		&"spin":
			return "thrash" if move.rehit_every > 0 else "roll"
		&"spur":
			return "stab"
	return String(move.anim)


func _notice_hit(victim: Watch, attacker: Watch) -> void:
	var f: Fighter = victim.fighter
	var broke: bool = f.block_lockout > victim.lockout
	victim.lockout = f.block_lockout
	if broke:
		play(&"shield_break")
	if f.parries != victim.parries:
		victim.parries = f.parries
		_cut_swing(attacker)
		play(&"parry")
	if f.hits_taken == victim.hits:
		return
	victim.hits = f.hits_taken
	# A boomerang can land while its owner is busy with something else.
	if f.last_hit_move == attacker.move:
		_cut_swing(attacker)
	if f.last_hit_blocked:
		if not broke:
			play(&"block")
		return
	play(StringName(family(f.last_hit_move) + "_hit"), _depth(f))
	if f.last_hit_crit:
		play(&"crit")
	if f.is_ko():
		play(&"ko")


func _cut_swing(w: Watch) -> void:
	w.swung = w.attacks
	if w.swing != null:
		w.swing.stop()
		w.swing = null


func _notice_swing(w: Watch) -> void:
	var move: Resource = w.fighter.current_move()
	if move == null or move.sky_drop or w.swung == w.attacks:
		return
	if w.fighter.state_frame() >= move.startup:
		w.swung = w.attacks
		w.swing = play(StringName(w.attack + "_miss"), _depth(w.fighter))


func _notice_sky(w: Watch) -> void:
	var phase: int = w.fighter.sky_phase
	if phase == w.sky:
		return
	w.sky = phase
	match phase:
		Fighter.SkyPhase.RISE:
			play(&"sky_climb")
		Fighter.SkyPhase.DROP:
			w.swing = play(&"sky_miss")
		Fighter.SkyPhase.LAND:
			if w.swing != null:
				w.swing.stop()
				w.swing = null
			play(&"sky_land")


func _notice_ground(w: Watch) -> void:
	var f: Fighter = w.fighter
	if f.wall_hits != w.walls:
		w.walls = f.wall_hits
		play(&"wall", _depth(f))
	if f.jumps_used > w.jumps:
		# The second jump is a lighter kick off nothing.
		play(&"jump", _depth(f) * (1.0 if f.jumps_used == 1 else 1.3))
	w.jumps = f.jumps_used

	var moved: int = absi(f.px() - w.x)
	w.x = f.px()
	if not f.grounded:
		w.airborne += 1
		return
	if w.airborne > SOFT_LANDING and f.sky_phase == Fighter.SkyPhase.NONE:
		var limp: bool = f.is_ko() or f.fsm.state == Fsm.State.HITSTUN
		play(&"body_fall" if limp else &"land", _depth(f))
		w.walked = 0
	w.airborne = 0
	if f.fsm.state == Fsm.State.RUN:
		w.walked += moved
		if w.walked >= STEP_PX:
			w.walked = 0
			play(&"step", _depth(f))
	else:
		# So the first step comes quickly after setting off.
		w.walked = STEP_PX / 2


# Heavy animals sound deeper.
static func _depth(f: Fighter) -> float:
	return clampf(sqrt(100.0 / f.stats.weight_pct), 0.8, 1.2)


# Returns the player used, or null when silent.
func play(sound: StringName, pitch: float = 1.0) -> AudioStreamPlayer:
	if not in_fight:
		return null
	heard[sound] = heard.get(sound, 0) + 1
	if Settings.sound_volume == 0:
		return null
	var v: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % VOICES
	for w in _watch:
		if w.swing == v:
			w.swing = null                  # its voice has been taken over
	# Slightly different every time, or repeats sound like a machine.
	_count += 1
	v.pitch_scale = pitch * (1.0 + 0.03 * ((_count * 7) % 5 - 2))
	v.volume_db = linear_to_db(pow(Settings.sound_volume / 100.0, 2.0))
	v.stream = SOUNDS[sound]
	v.play()
	return v


# So the volume slider can be heard while it moves.
func sample() -> void:
	var was: bool = in_fight
	in_fight = true
	play(&"kick_hit")
	in_fight = was


func _exit_tree() -> void:
	for v in _voices:
		v.stop()

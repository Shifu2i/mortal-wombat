class_name Music
extends Node

# Background music. On Auto there is one tune for the menus, and a rotation
# for fights that starts with the player's own track if they have added one.
# Otherwise the track picked in Settings plays throughout. Their own track
# only ever lives on their device: in the browser's storage on the web,
# in user://music otherwise. Never commit music we do not own.

const Settings := preload("res://src/ui/settings.gd")
var menu_tune: AudioStreamOggVorbis = preload("res://assets/music/dusk.ogg")
var fight_tune: AudioStreamOggVorbis = preload("res://assets/music/scrap.ogg")
const OWN_DIR: String = "user://music"
# What Settings offers, in order.
const TRACKS: Dictionary = {"auto": "Auto", "dusk": "Dusk", "scrap": "Scrap", "own": "Your own"}
const FADE_SECONDS: float = 0.6

# Browsers decode far more formats than Godot, video files included, so the
# web build plays the player's file with an <audio> element.
const WEB_PLAYER: String = """
window.wombatMusic = (() => {
	const audio = new Audio();
	audio.loop = true;
	const me = { label: '', ready: false, failed: false };
	const store = (mode, act) => new Promise((ok, no) => {
		const open = indexedDB.open('mortal-wombat-music', 1);
		open.onupgradeneeded = () => open.result.createObjectStore('files');
		open.onerror = () => no(open.error);
		open.onsuccess = () => {
			const t = open.result.transaction('files', mode);
			const r = act(t.objectStore('files'));
			t.oncomplete = () => { open.result.close(); ok(r.result); };
			t.onerror = () => { open.result.close(); no(t.error); };
		};
	});
	const use = (file) => {
		me.ready = false;
		me.failed = false;
		me.label = file.name.replace(/\\.[^.]*$/, '');
		if (audio.src) URL.revokeObjectURL(audio.src);
		audio.src = URL.createObjectURL(file);
	};
	audio.oncanplay = () => { me.ready = true; };
	audio.onerror = () => { if (me.label) { me.failed = true; me.ready = false; me.label = ''; } };
	me.pick = () => {
		const input = document.createElement('input');
		me.input = input;               // keep it alive while the picker is open
		input.type = 'file';
		input.accept = 'audio/*,video/mp4,video/webm';
		input.onchange = () => {
			const file = input.files[0];
			if (!file) return;
			use(file);
			store('readwrite', (s) => s.put(file, 'track')).catch(() => {});
		};
		input.click();
	};
	me.forget = () => {
		me.label = '';
		me.ready = false;
		audio.pause();
		audio.removeAttribute('src');
		store('readwrite', (s) => s.delete('track')).catch(() => {});
	};
	me.start = () => { audio.currentTime = 0; };
	me.level = (v) => {
		audio.volume = v;
		if (v > 0 && me.ready) { if (audio.paused) audio.play().catch(() => {}); }
		else if (!audio.paused) audio.pause();
	};
	store('readonly', (s) => s.get('track')).then((f) => { if (f && !me.label) use(f); }).catch(() => {});
	return me;
})();
"""

var in_fight: bool = false                  # GameMenu keeps this current

var _player: AudioStreamPlayer = AudioStreamPlayer.new()
var _web: JavaScriptObject = null
var _was_in_fight: bool = false
var _own: Array[AudioStream] = []           # their files, outside the browser
var _playing: String = ""                   # "dusk", "scrap", or "own0", "own1"...
var _turn: int = -1                         # fights so far, for the rotation
var _fade: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_tune.loop = true
	fight_tune.loop = true
	add_child(_player)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_PLAYER, true)
		_web = JavaScriptBridge.get_interface("wombatMusic")
	_find_own()


func _process(delta: float) -> void:
	if in_fight != _was_in_fight:
		_was_in_fight = in_fight
		if in_fight:
			_turn += 1
			_find_own()
	var want: String = _wanted()
	if want != _playing:
		_play(want)
	_fade = minf(1.0, _fade + delta / FADE_SECONDS)
	var level: float = loudness() * _fade
	var in_browser: bool = _web != null and _playing.begins_with("own")
	if _web != null:
		_web.level(level if in_browser else 0.0)
	_player.volume_db = linear_to_db(maxf(level, 0.0001))
	_player.stream_paused = in_browser or loudness() == 0.0


func _wanted() -> String:
	var own: int = _own_count()
	match Settings.music_track:
		"dusk", "scrap":
			return Settings.music_track
		"own":
			if own > 0:
				return "own0"
	# Auto, or their own track is gone.
	if not in_fight:
		return "dusk"
	var turn: int = _turn % (own + 1)
	return "own%d" % turn if turn < own else "scrap"


func _play(what: String) -> void:
	_playing = what
	_fade = 0.0
	if what.begins_with("own") and _web != null:
		_web.start()
		return
	match what:
		"dusk":
			_player.stream = menu_tune
		"scrap":
			_player.stream = fight_tune
		_:
			_player.stream = _own[what.trim_prefix("own").to_int()]
	_player.play()


func _own_count() -> int:
	if _web != null:
		return 1 if _web.ready else 0
	return _own.size()


func _find_own() -> void:
	if _web == null:
		_own = own_tunes(OWN_DIR)


func _exit_tree() -> void:
	_player.stop()


# Squared, because ears hear a straight line as nearly all volume at the
# bottom of the slider.
static func loudness() -> float:
	if Settings.music_muted:
		return 0.0
	return pow(Settings.music_volume / 100.0, 2.0)


# Every .mp3 and .ogg in the folder that Godot can read.
static func own_tunes(dir: String) -> Array[AudioStream]:
	var found: Array[AudioStream] = []
	if not DirAccess.dir_exists_absolute(dir):
		return found
	for file in DirAccess.get_files_at(dir):
		var path: String = dir.path_join(file)
		match file.get_extension().to_lower():
			"mp3":
				var mp3: AudioStreamMP3 = AudioStreamMP3.new()
				mp3.data = FileAccess.get_file_as_bytes(path)
				if mp3.get_length() > 0.0:
					mp3.loop = true
					found.append(mp3)
			"ogg":
				var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path)
				if ogg != null:
					ogg.loop = true
					found.append(ogg)
	return found


# --- the settings rows ---

func track_label() -> String:
	var track: String = Settings.music_track
	if not TRACKS.has(track) or (track == "own" and _own_count() == 0):
		track = "auto"
	return TRACKS[track]


# Your own is only offered once there is one.
func choose_track(step: int) -> void:
	_find_own()
	var keys: Array = TRACKS.keys()
	if _own_count() == 0:
		keys.erase("own")
	Settings.music_track = keys[posmod(maxi(0, keys.find(Settings.music_track)) + step, keys.size())]
	Settings.save()


func own_label() -> String:
	if _web == null:
		return "Open folder"
	if _web.label != "":
		return "Remove %s" % str(_web.label).left(12)
	return "Can't play that" if _web.failed else "Add"


func choose_own() -> void:
	if _web == null:
		DirAccess.make_dir_recursive_absolute(OWN_DIR)
		OS.shell_open(ProjectSettings.globalize_path(OWN_DIR))
	elif _web.label != "":
		_web.forget()
	else:
		_web.pick()

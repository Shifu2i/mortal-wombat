class_name InputBuffer
extends RefCounted

# Per-slot ring buffer of packed inputs (see InputBits), 60 ticks deep.
# sample() is the ONLY place gameplay input touches Input.*; bots
# push bits through the same door, so the sim cannot tell them apart.

const Bits := preload("res://src/core/input_bits.gd")

const DEPTH: int = 60
const SLOT_COUNT: int = 2

# Input sources. 0 and up are gamepad device ids.
const ANY: int = -2
const KEYBOARD: int = -1
const STICK_THRESHOLD: float = 0.5

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump",
	&"attack", &"kick", &"roll", &"block"]
const ACTION_BITS: PackedInt32Array = [
	Bits.LEFT, Bits.RIGHT, Bits.UP, Bits.DOWN, Bits.JUMP,
	Bits.LIGHT, Bits.HEAVY, Bits.SPECIAL, Bits.BLOCK]

var _ring: PackedInt32Array = PackedInt32Array()
# Input held on the tick before frame 1. Seeding it on reset stops the
# button that confirmed a menu from also firing a move.
var _initial: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	_ring.resize(DEPTH * SLOT_COUNT)
	_initial.resize(SLOT_COUNT)


func reset(held_0: int = 0, held_1: int = 0) -> void:
	_ring.fill(0)
	_initial.fill(0)
	_initial[0] = held_0
	_initial[1] = held_1


func push(slot: int, frame: int, bits: int) -> void:
	_ring[slot * DEPTH + frame % DEPTH] = bits


func held(slot: int, frame: int) -> int:
	if frame <= 0:
		return _initial[slot]
	return _ring[slot * DEPTH + frame % DEPTH]


# Buttons that went down on exactly this tick.
func pressed(slot: int, frame: int) -> int:
	return held(slot, frame) & ~held(slot, frame - 1)


# Reads one player's controls. ANY is every keyboard and pad together, for
# playing alone; two players each get their own source.
static func sample(source: int = ANY) -> int:
	var b: int = 0
	for i in ACTIONS.size():
		if _down(ACTIONS[i], source):
			b |= ACTION_BITS[i]
	return b


static func _down(action: StringName, source: int) -> bool:
	if source == ANY:
		return Input.is_action_pressed(action)
	# InputMap holds one layout with no notion of who pressed what, so look
	# up its bindings on this player's own device.
	for e in InputMap.action_get_events(action):
		if source == KEYBOARD:
			if e is InputEventKey and Input.is_physical_key_pressed(e.physical_keycode):
				return true
		elif e is InputEventJoypadButton:
			if Input.is_joy_button_pressed(source, e.button_index):
				return true
		elif e is InputEventJoypadMotion:
			if Input.get_joy_axis(source, e.axis) * signf(e.axis_value) > STICK_THRESHOLD:
				return true
	return false

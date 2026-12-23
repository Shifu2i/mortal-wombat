class_name InputBuffer
extends RefCounted

# Per-slot ring buffer of packed inputs (see InputBits), 60 ticks deep.
# sample_device() is the ONLY place gameplay input touches Input.*; bots
# push bits through the same door, so the sim cannot tell them apart.

const Bits := preload("res://src/core/input_bits.gd")

const DEPTH: int = 60
const SLOT_COUNT: int = 2

var _ring: PackedInt32Array = PackedInt32Array()
# Input held on the tick before frame 1. Seeding it on reset stops the
# button that confirmed a menu from also firing a move.
var _initial: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	_ring.resize(DEPTH * SLOT_COUNT)
	_initial.resize(SLOT_COUNT)


func reset(held_slot_0: int = 0) -> void:
	_ring.fill(0)
	_initial.fill(0)
	_initial[0] = held_slot_0


func push(slot: int, frame: int, bits: int) -> void:
	_ring[slot * DEPTH + frame % DEPTH] = bits


func held(slot: int, frame: int) -> int:
	if frame <= 0:
		return _initial[slot]
	return _ring[slot * DEPTH + frame % DEPTH]


# Buttons that went down on exactly this tick.
func pressed(slot: int, frame: int) -> int:
	return held(slot, frame) & ~held(slot, frame - 1)


static func sample_device() -> int:
	var b: int = 0
	if Input.is_action_pressed(&"move_left"): b |= Bits.LEFT
	if Input.is_action_pressed(&"move_right"): b |= Bits.RIGHT
	if Input.is_action_pressed(&"move_up"): b |= Bits.UP
	if Input.is_action_pressed(&"move_down"): b |= Bits.DOWN
	if Input.is_action_pressed(&"jump"): b |= Bits.JUMP
	if Input.is_action_pressed(&"attack"): b |= Bits.LIGHT
	if Input.is_action_pressed(&"kick"): b |= Bits.HEAVY
	if Input.is_action_pressed(&"roll"): b |= Bits.SPECIAL
	if Input.is_action_pressed(&"block"): b |= Bits.BLOCK
	return b

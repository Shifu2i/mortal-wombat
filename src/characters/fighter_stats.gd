class_name FighterStats
extends Resource

# Everything that makes one fighter different from another. Speeds are in
# 1/100 px per tick (ints, converted once to fixed point).

const Move := preload("res://src/combat/move_data.gd")

enum { LIGHT, HEAVY, SPECIAL }

@export var display_name: String = "Fighter"
@export var blurb: String = ""
@export var home: int = 0                   # Habitat.Place
@export var rig: Script = null

@export var half_w: int = 12
@export var half_h: int = 20
@export var max_health: int = 200
@export var weight_pct: int = 100

@export var walk: int = 200
@export var jump: int = 400
@export var double_jump: int = 350
@export var gravity: int = 20
@export var max_fall: int = 500

@export var moves: Array[Resource] = []     # indexed by LIGHT/HEAVY/SPECIAL


static func make(values: Dictionary) -> Resource:
	var s: Resource = new()
	for key in values:
		if key == "moves":
			for m in values[key]:
				s.moves.append(Move.make(m))
		else:
			s.set(key, values[key])
	return s


static func to_fx(hundredths: int) -> int:
	return hundredths * 65536 / 100

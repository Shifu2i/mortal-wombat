class_name Roster
extends RefCounted

# Every playable fighter. Adding one = an entry here plus a rig script.

const Stats := preload("res://src/characters/fighter_stats.gd")
const WombatRig := preload("res://src/visual/wombat_rig.gd")
const KangarooRig := preload("res://src/visual/kangaroo_rig.gd")
const CrocodileRig := preload("res://src/visual/crocodile_rig.gd")

enum { WOMBAT, KANGAROO, CROCODILE }

static var _all: Array[Resource] = []


static func all() -> Array[Resource]:
	if _all.is_empty():
		_all = [_wombat(), _kangaroo(), _crocodile()]
	return _all


# All-rounder. Numbers match the original Phase 1 prototype exactly.
static func _wombat() -> Resource:
	return Stats.make({
		"display_name": "Wombat", "rig": WombatRig,
		"blurb": "All-rounder. Rolls through trouble.",
		"moves": [
			{"move_name": "Bite", "anim": &"bite"},
			{"move_name": "Kick", "anim": &"kick",
				"startup": 6, "active_end": 10, "total": 20,
				"damage": 13, "base_knockback": 45, "knockback_scale_pct": 130,
				"angle_degrees": 35, "size_px": Vector2i(26, 14),
				"offset_px": Vector2i(16, -11), "reach_px": 20},
			{"move_name": "Barrel Roll", "anim": &"spin",
				"startup": 2, "active_end": 22, "total": 26,
				"damage": 8, "base_knockback": 25, "knockback_scale_pct": 90,
				"angle_degrees": 20, "size_px": Vector2i(28, 40),
				"offset_px": Vector2i(4, 0),
				"aimable": false, "ground_only": true, "drive_x": 400},
		],
	})


# Fast and floaty with the best recovery, but light: dies early.
static func _kangaroo() -> Resource:
	return Stats.make({
		"display_name": "Kangaroo", "rig": KangarooRig,
		"blurb": "Fast and floaty. Light, so KO'd early.",
		"half_w": 10, "half_h": 22, "weight_pct": 86,
		"walk": 265, "jump": 460, "double_jump": 400, "gravity": 21, "max_fall": 480,
		"moves": [
			{"move_name": "One-Two", "anim": &"punch",
				"startup": 2, "active_end": 5, "total": 10,
				"damage": 6, "base_knockback": 24,
				"size_px": Vector2i(20, 12), "offset_px": Vector2i(17, -8),
				"reach_px": 17},
			{"move_name": "Tail Kick", "anim": &"kick",
				"startup": 8, "active_end": 12, "total": 24,
				"damage": 12, "base_knockback": 46, "knockback_scale_pct": 135,
				"angle_degrees": 42, "size_px": Vector2i(28, 16),
				"offset_px": Vector2i(20, 2), "reach_px": 22},
			{"move_name": "Boomer Leap", "anim": &"leap",
				"startup": 5, "active_end": 24, "total": 32,
				"damage": 9, "base_knockback": 32, "knockback_scale_pct": 95,
				"angle_degrees": 60, "size_px": Vector2i(26, 30),
				"offset_px": Vector2i(8, 6),
				"aimable": false, "once_per_air": true,
				"drive_x": 330, "launch_y": -390},
		],
	})


# Slow and hard to launch. Everything it lands hurts.
static func _crocodile() -> Resource:
	return Stats.make({
		"display_name": "Saltie", "rig": CrocodileRig,
		"blurb": "Slow heavyweight. Hard to launch.",
		"half_w": 16, "half_h": 16, "weight_pct": 138,
		"walk": 168, "jump": 420, "double_jump": 370, "gravity": 24, "max_fall": 580,
		"moves": [
			{"move_name": "Snap", "anim": &"bite",
				"startup": 4, "active_end": 8, "total": 15,
				"damage": 12, "base_knockback": 38, "knockback_scale_pct": 115,
				"size_px": Vector2i(26, 18), "offset_px": Vector2i(22, -4),
				"reach_px": 22},
			{"move_name": "Tail Sweep", "anim": &"tail",
				"startup": 9, "active_end": 14, "total": 28,
				"damage": 18, "base_knockback": 56, "knockback_scale_pct": 135,
				"angle_degrees": 30, "size_px": Vector2i(36, 18),
				"offset_px": Vector2i(24, 2), "reach_px": 26},
			{"move_name": "Death Roll", "anim": &"spin",
				"startup": 9, "active_end": 33, "total": 44,
				"damage": 5, "base_knockback": 22, "knockback_scale_pct": 55,
				"angle_degrees": 35, "size_px": Vector2i(40, 26),
				"offset_px": Vector2i(6, 0),
				"aimable": false, "ground_only": true,
				"rehit_every": 8, "drive_x": 270},
		],
	})

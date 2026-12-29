class_name Roster
extends RefCounted

# Every playable fighter. Adding one = an entry here plus a rig script.

const Stats := preload("res://src/characters/fighter_stats.gd")
const WombatRig := preload("res://src/visual/wombat_rig.gd")
const KangarooRig := preload("res://src/visual/kangaroo_rig.gd")
const Habitat := preload("res://src/visual/habitat.gd")
const DropBearRig := preload("res://src/visual/drop_bear_rig.gd")
const PlatypusRig := preload("res://src/visual/platypus_rig.gd")
const TradieRig := preload("res://src/visual/tradie_rig.gd")
const DougRig := preload("res://src/visual/doug_rig.gd")
const CrocodileRig := preload("res://src/visual/crocodile_rig.gd")

enum { WOMBAT, KANGAROO, CROCODILE, DROP_BEAR, PLATYPUS, TRADIE, DOUG }

static var _all: Array[Resource] = []


static func all() -> Array[Resource]:
	if _all.is_empty():
		_all = [_wombat(), _kangaroo(), _crocodile(), _drop_bear(), _platypus(), _tradie(), _doug()]
	return _all


# All-rounder. Moves match the original Phase 1 prototype.
static func _wombat() -> Resource:
	return Stats.make({
		"display_name": "Wombat", "max_health": 190, "rig": WombatRig,
		"home": Habitat.Place.HIGH_COUNTRY,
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


# Fast and floaty, but light, so everything sends it flying.
static func _kangaroo() -> Resource:
	return Stats.make({
		"display_name": "Kangaroo", "max_health": 187, "rig": KangarooRig,
		"home": Habitat.Place.OUTBACK,
		"blurb": "Fast and floaty. Easy to launch.",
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
				"damage": 13, "base_knockback": 46, "knockback_scale_pct": 135,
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
		"display_name": "Saltie", "max_health": 240, "rig": CrocodileRig,
		"home": Habitat.Place.BILLABONG,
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
				"damage": 14, "base_knockback": 41, "knockback_scale_pct": 104,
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


# Ambusher. Vanishes upward, then lands on you. Slow on foot.
static func _drop_bear() -> Resource:
	return Stats.make({
		"display_name": "Drop Bear", "max_health": 160, "rig": DropBearRig,
		"home": Habitat.Place.GUM_FOREST,
		"blurb": "Ambusher. Drops on you from above.",
		"half_w": 12, "half_h": 19, "weight_pct": 106,
		"walk": 180, "jump": 430, "double_jump": 370, "gravity": 21, "max_fall": 540,
		"moves": [
			{"move_name": "Claw Swipe", "anim": &"claw",
				"startup": 4, "active_end": 7, "total": 13,
				"damage": 8, "base_knockback": 29,
				"size_px": Vector2i(24, 20), "offset_px": Vector2i(15, -6),
				"reach_px": 17},
			{"move_name": "Fang Lunge", "anim": &"bite",
				"startup": 8, "active_end": 13, "total": 25,
				"damage": 14, "base_knockback": 46, "knockback_scale_pct": 125,
				"angle_degrees": 38, "size_px": Vector2i(24, 18),
				"offset_px": Vector2i(17, -7), "reach_px": 19},
			{"move_name": "Sky Drop", "anim": &"sky",
				"startup": 12, "active_end": 110, "total": 110,
				"damage": 14, "base_knockback": 50, "knockback_scale_pct": 120,
				"angle_degrees": 55, "size_px": Vector2i(40, 34),
				"offset_px": Vector2i(0, 4),
				"aimable": false, "once_per_air": true, "sky_drop": true,
				"ai_range": Vector2i(60, 320)},
		],
	})


# Hit and run. Weak blows, but the venom keeps working after it leaves.
static func _platypus() -> Resource:
	return Stats.make({
		"display_name": "Platypus", "max_health": 186, "rig": PlatypusRig,
		"home": Habitat.Place.FERN_CREEK,
		"blurb": "Hit and run. Poison keeps hurting you.",
		"half_w": 14, "half_h": 15, "weight_pct": 90,
		"walk": 235, "jump": 430, "double_jump": 380, "gravity": 21, "max_fall": 490,
		"moves": [
			{"move_name": "Bill Jab", "anim": &"bite",
				"startup": 3, "active_end": 6, "total": 11,
				"damage": 6, "base_knockback": 26,
				"size_px": Vector2i(22, 14), "offset_px": Vector2i(19, -4),
				"reach_px": 18},
			{"move_name": "Tail Slap", "anim": &"tail",
				"startup": 7, "active_end": 11, "total": 22,
				"damage": 13, "base_knockback": 44, "knockback_scale_pct": 125,
				"angle_degrees": 48, "size_px": Vector2i(30, 18),
				"offset_px": Vector2i(20, 0), "reach_px": 21},
			{"move_name": "Venom Spur", "anim": &"spur",
				"startup": 6, "active_end": 16, "total": 28,
				"damage": 5, "base_knockback": 24, "knockback_scale_pct": 60,
				"angle_degrees": 40, "size_px": Vector2i(26, 22),
				"offset_px": Vector2i(12, 2),
				"aimable": false, "once_per_air": true, "drive_x": 340,
				"poison": 288},
		],
	})


# Keeps people at arm's length. The boomerang hits going out and coming
# back, but there is only one, so a bad throw leaves elbows and boots.
static func _tradie() -> Resource:
	return Stats.make({
		"display_name": "Tradie", "max_health": 178, "rig": TradieRig,
		"home": Habitat.Place.WORKSITE,
		"blurb": "Keeps you at range. It comes back.",
		"half_w": 11, "half_h": 22, "weight_pct": 100,
		"walk": 205, "jump": 420, "double_jump": 360, "gravity": 21, "max_fall": 510,
		"moves": [
			{"move_name": "Elbow", "anim": &"elbow",
				"startup": 3, "active_end": 6, "total": 12,
				"damage": 7, "base_knockback": 28,
				"size_px": Vector2i(20, 16), "offset_px": Vector2i(15, -9),
				"reach_px": 17},
			{"move_name": "Steel Cap", "anim": &"kick",
				"startup": 7, "active_end": 11, "total": 23,
				"damage": 13, "base_knockback": 45, "knockback_scale_pct": 130,
				"angle_degrees": 38, "size_px": Vector2i(28, 16),
				"offset_px": Vector2i(19, -4), "reach_px": 21},
			{"move_name": "Boomerang", "anim": &"boomerang",
				"startup": 9, "active_end": 10, "total": 24,
				"damage": 6, "base_knockback": 30, "knockback_scale_pct": 70,
				"angle_degrees": 35, "throws": true,
				"ai_range": Vector2i(55, 210)},
		],
	})


# Gets in your face. Being discombobulated swaps your left and right.
static func _doug() -> Resource:
	return Stats.make({
		"display_name": "Doug", "max_health": 184, "rig": DougRig,
		"home": Habitat.Place.LOUNGE_ROOM,
		"blurb": "All grin and hair. Scrambles your brain.",
		"half_w": 12, "half_h": 22, "weight_pct": 104,
		"walk": 208, "jump": 420, "double_jump": 360, "gravity": 21, "max_fall": 510,
		"moves": [
			{"move_name": "Bite", "anim": &"bite",
				"startup": 3, "active_end": 6, "total": 12,
				"damage": 8, "base_knockback": 29,
				"size_px": Vector2i(20, 16), "offset_px": Vector2i(15, -12),
				"reach_px": 17},
			{"move_name": "Hair Whip", "anim": &"whip",
				"startup": 7, "active_end": 12, "total": 24,
				"damage": 12, "base_knockback": 42, "knockback_scale_pct": 125,
				"angle_degrees": 40, "size_px": Vector2i(32, 18),
				"offset_px": Vector2i(21, -12), "reach_px": 23},
			{"move_name": "Discombobulate", "anim": &"clap",
				"startup": 9, "active_end": 15, "total": 28,
				"damage": 11, "base_knockback": 26, "knockback_scale_pct": 60,
				"angle_degrees": 30, "size_px": Vector2i(26, 24),
				"offset_px": Vector2i(16, -12),
				"aimable": false, "drive_x": 230, "dizzy": 90,
				"ai_range": Vector2i(30, 72)},
		],
	})

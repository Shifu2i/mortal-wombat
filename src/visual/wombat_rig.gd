class_name WombatRig
extends "res://src/visual/fighter_rig.gd"

const FUR_HI: Color = Color(0.66, 0.46, 0.29)
const FUR: Color = Color(0.50, 0.33, 0.20)
const FUR_LO: Color = Color(0.32, 0.20, 0.12)
const CREAM: Color = Color(0.76, 0.59, 0.42)
const DARK: Color = Color(0.12, 0.08, 0.08)


func _build() -> void:
	stride = 0.15
	leg_back = part(Vector2(-6, -8))
	leg_back.shape([Vector2(-4, -2), Vector2(4, -2), Vector2(4, 8), Vector2(-4, 8)], FUR, FUR_LO)
	leg_back.shape([Vector2(-3, 6), Vector2(5, 6), Vector2(5, 8), Vector2(-3, 8)], DARK, DARK, false)

	body = part(Vector2(0, -6))
	body.blob(-1, -11, 13, 13.5, FUR_HI, FUR_LO)
	body.blob(3, -7, 7, 7.5, CREAM, FUR, false)
	# Rump plate: the shield.
	body.blob(-9, -11, 4, 8, FUR_HI.lightened(0.12), FUR, false)
	body.blob(-3, -20, 6, 2, FUR_HI.lightened(0.2), FUR_HI, false)

	leg_front = part(Vector2(6, -8))
	leg_front.shape([Vector2(-4, -2), Vector2(4, -2), Vector2(4, 8), Vector2(-4, 8)], FUR_HI, FUR_LO)
	leg_front.shape([Vector2(-3, 6), Vector2(6, 6), Vector2(6, 8), Vector2(-3, 8)], DARK, DARK, false)

	head = part(Vector2(4, -26))
	head.shape([Vector2(-5, -9), Vector2(-3, -14), Vector2(1, -9)], FUR, FUR_LO)
	head.shape([Vector2(3, -10), Vector2(6, -15), Vector2(9, -9)], FUR_HI, FUR)
	head.shape([Vector2(4.6, -10), Vector2(6.2, -13), Vector2(7.6, -9.6)], Color(0.85, 0.55, 0.52), Color(0.7, 0.4, 0.4), false)
	jaw = part(Vector2(5, -1), head)
	jaw.shape([Vector2(-3, -1), Vector2(8, -1), Vector2(7, 3), Vector2(-1, 3.5)], CREAM, FUR)
	jaw.shape([Vector2(4, -2.6), Vector2(6, -2.6), Vector2(6, 0), Vector2(4, 0)], Color.WHITE, Color.WHITE, false)
	head.blob(2, -4, 9, 7.5, FUR_HI, FUR)
	head.blob(9.5, -3, 4.5, 3.6, CREAM, FUR_HI)
	head.blob(12.4, -4.6, 2.2, 1.7, DARK, DARK, false)
	head.blob(4.6, -6, 1.7, 2.0, DARK, DARK, false)
	head.blob(5.2, -6.8, 0.7, 0.7, Color.WHITE, Color.WHITE, false)
	head.shape([Vector2(2.4, -9.2), Vector2(7, -8.4), Vector2(7, -7.6), Vector2(2.4, -8.2)], FUR_LO, FUR_LO, false)
	# Jaw tucks behind the head.
	jaw.show_behind_parent = true


# Real wombats block burrows with a rump of cartilage.
func _turns_to_block() -> bool:
	return true

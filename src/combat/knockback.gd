class_name Knockback
extends RefCounted

# The locked Smash-style formula, in exact integer arithmetic:
#
#   launch = (dp * 0.1 + dp * base_damage * 0.05) * scale + base_knockback
#   hitstun = floor(launch * 0.4)
#
# Working in 1/1000ths makes every constant a whole number, so there is no
# rounding until the final division.

# Launch units -> px/tick. Raw values cross the screen in 16 ticks.
const SPEED_SCALE: int = 20
const FX_ONE: int = 65536


static func launch_milli(damage_percent: int, base_damage: int, scale_pct: int, base_knockback: int) -> int:
	var growth: int = damage_percent * 100 + damage_percent * base_damage * 50
	return growth * scale_pct / 100 + base_knockback * 1000


static func hitstun(milli: int) -> int:
	return milli * 4 / 10000


# Fixed-point px/tick. Heavier fighters (weight_pct > 100) fly slower;
# weight stays out of the formula itself and out of hitstun.
static func speed_fx(milli: int, weight_pct: int) -> int:
	return milli * FX_ONE / (1000 * SPEED_SCALE) * 100 / weight_pct

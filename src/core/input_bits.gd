class_name InputBits
extends RefCounted

# One tick of input packed into an int. Costs nothing to copy, compare,
# buffer or send, which is what rollback needs.

const LEFT: int = 1
const RIGHT: int = 2
const UP: int = 4
const DOWN: int = 8
const JUMP: int = 16
const LIGHT: int = 32
const HEAVY: int = 64
const SPECIAL: int = 128
const BLOCK: int = 256


static func swap_sides(bits: int) -> int:
	return (bits & ~(LEFT | RIGHT)) | (LEFT if bits & RIGHT else 0) | (RIGHT if bits & LEFT else 0)


static func axis_x(bits: int) -> int:
	return int(bits & RIGHT != 0) - int(bits & LEFT != 0)


# +1 is down, matching screen space.
static func axis_y(bits: int) -> int:
	return int(bits & DOWN != 0) - int(bits & UP != 0)

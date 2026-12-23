class_name CharacterStateMachine
extends RefCounted

# Tracks a fighter's state and when it was entered. Behaviour lives in
# character_base. Which attack is running is character_base.move_index.

enum State { IDLE, RUN, JUMP_RISE, FALL, ATTACK, BLOCK, HITSTUN, KO }

const NAMES: PackedStringArray = [
	"IDLE", "RUN", "JUMP", "FALL", "ATTACK", "BLOCK", "HITSTUN", "KO"]

var state: int = State.IDLE
var entered_on_frame: int = 0


# No-op when already there, so locomotion can call it every tick.
func transition_to(new_state: int, frame: int) -> void:
	if new_state != state:
		restart(new_state, frame)


# Always restarts the clock, e.g. being hit again during hitstun.
func restart(new_state: int, frame: int) -> void:
	state = new_state
	entered_on_frame = frame


func frames_in_state(frame: int) -> int:
	return frame - entered_on_frame

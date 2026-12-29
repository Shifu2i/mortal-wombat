class_name DebugOverlay
extends CanvasLayer

# F3: sim readout plus live hit and hurt boxes. Costs nothing when off.

const Manager := preload("res://src/core/fight_manager.gd")
const Bits := preload("res://src/core/input_bits.gd")
const Fsm := preload("res://src/combat/state_machine.gd")

@export var manager_path: NodePath = ^".."

@onready var _manager: Manager = get_node(manager_path)
@onready var _label: Label = $Label
@onready var _boxes: Node2D = $Boxes


func _ready() -> void:
	visible = false
	_boxes.draw.connect(_draw_boxes)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"debug"):
		visible = not visible
	if not visible or _manager.fighters.is_empty():
		return
	var lines: PackedStringArray = ["frame %d  fps %d" % [_manager.clock.frame, Engine.get_frames_per_second()]]
	for f in _manager.fighters:
		var state: String = Fsm.NAMES[f.fsm.state]
		if f.move_index >= 0:
			state = f.current_move().move_name
		lines.append("P%d %s:%d  [%s]  stam %d  stun %d" % [f.slot + 1, state, f.state_frame(),
			_glyphs(_manager.inputs.held(f.slot, _manager.clock.frame)), f.stamina, f.hitstun])
	_label.text = "\n".join(lines)
	_boxes.queue_redraw()


func _draw_boxes() -> void:
	for f in _manager.fighters:
		var at: Vector2 = Vector2(f.px(), f.py())
		var half: Vector2 = Vector2(f.stats.half_w, f.stats.half_h)
		_boxes.draw_rect(Rect2(at - half, half * 2.0), Color(0.3, 0.9, 1.0, 0.9), false, 1.0)
		if f.boomerang.live:
			var rang: Vector2 = Vector2(f.boomerang.x, f.boomerang.y) / 65536.0
			_boxes.draw_rect(Rect2(rang - Vector2(f.boomerang.HALF), Vector2(f.boomerang.HALF) * 2.0), Color(1, 0.25, 0.2, 0.55))
		if f.hitbox_live():
			var size: Vector2 = Vector2(f.current_move().size_px)
			_boxes.draw_rect(Rect2(at + Vector2(f.move_offset) - size * 0.5, size), Color(1, 0.25, 0.2, 0.55))


static func _glyphs(bits: int) -> String:
	var out: String = ""
	for i in 9:
		out += "<>^vJLHSB"[i] if bits & (1 << i) else "."
	return out

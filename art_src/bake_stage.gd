extends SceneTree

# Flattens stage_source.tscn into assets/stage/high_country.png so the game
# draws one sprite instead of ~320 polygons. Run after editing the source:
#
#   xvfb-run -a godot --rendering-driver opengl3 -s res://art_src/bake_stage.gd

const AREA: Rect2i = Rect2i(-20, -20, 520, 310)  # view + camera shake margin
const OUT: String = "res://assets/stage/high_country.png"

var _view: SubViewport = null
var _frames: int = 0


func _initialize() -> void:
	_view = SubViewport.new()
	_view.size = AREA.size
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var art: Node2D = load("res://art_src/stage_source.tscn").instantiate()
	for extra in ["Camera", "Vignette"]:
		var n: Node = art.get_node(extra)
		art.remove_child(n)
		n.free()
	art.position = -AREA.position
	_view.add_child(art)
	root.add_child(_view)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 5:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	_view.get_texture().get_image().save_png(OUT)
	print("baked ", OUT)
	return true

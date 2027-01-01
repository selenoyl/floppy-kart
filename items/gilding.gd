class_name Gilding
## Turns a gun to gold, for those who have bought everything there is for it.
## What is black, glass or orange stays that way.

const GOLD := Color(0.98, 0.66, 0.13)

static var _gold: StandardMaterial3D


## Before it is welded. What comes off the gun is ammunition, and stays as it is.
static func gild(model: Node3D, loose_paths: Array[String]) -> void:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.albedo_color = GOLD
		_gold.metallic = 0.55
		_gold.roughness = 0.24
	model.set_meta("gilded", true)
	var loose := loose_paths.map(func(path: String) -> Node: return model.get_node_or_null(path))
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part in loose or part.get_parent() in loose or part.mesh == null:
			continue
		for i in part.mesh.get_surface_count():
			var paint := part.get_active_material(i) as StandardMaterial3D
			if paint and _is_painted(paint.albedo_color):
				part.set_surface_override_material(i, _gold)


static func _is_painted(color: Color) -> bool:
	var most := maxf(color.r, color.g)
	var is_orange := color.r > 0.95 and color.b < 0.12
	return most > 0.3 and color.b < most * 0.8 and not is_orange

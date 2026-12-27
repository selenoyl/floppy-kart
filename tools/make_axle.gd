extends SceneTree
## Builds karts/axle.res: a bar from wheel to wheel, with two mounts that reach
## up into the body.
## Run: godot --headless --path . -s tools/make_axle.gd


func _initialize() -> void:
	var tool := SurfaceTool.new()
	var bar := CylinderMesh.new()
	bar.top_radius = 0.045
	bar.bottom_radius = 0.045
	bar.height = 1.24
	bar.radial_segments = 8
	bar.rings = 0
	tool.append_from(bar, 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO))
	var mount := BoxMesh.new()
	mount.size = Vector3(0.07, 0.19, 0.1)
	for side: float in [-1.0, 1.0]:
		tool.append_from(mount, 0, Transform3D(Basis.IDENTITY, Vector3(side * 0.24, 0.075, 0.0)))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.78, 0.8, 0.84)
	# A little light of its own, or it gets lost in the shade under the kart.
	steel.emission_enabled = true
	steel.emission = Color(0.13, 0.14, 0.16)
	steel.metallic = 0.1
	steel.roughness = 0.45
	tool.set_material(steel)
	ResourceSaver.save(tool.commit(), "res://karts/axle.res")
	quit()

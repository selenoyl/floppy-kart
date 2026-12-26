class_name Heads
extends Node
## Small pictures of what is on people's shoulders, hats and all.

const SIDE := 144
const FRAMES := 3


## A picture of this dummy's head. It is drawn once, soon after this.
func picture_of(dummy: Dummy) -> Texture2D:
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var head: Node3D = dummy.get_node("Parts/Head")
	for mesh: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() and dummy.is_visible_in_tree():
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.material_override = mesh.material_override
		for i in mesh.get_surface_override_material_count():
			copy.set_surface_override_material(i, mesh.get_surface_override_material(i))
		copy.transform = _within(mesh, head)
		view.add_child(copy)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.72
	view.add_child(camera)
	# They face -z. From a little to one side, looking up at nobody.
	camera.look_at_from_position(Vector3(-0.55, 0.32, -2.0), Vector3(0, 0.07, 0))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.1
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-1.0, 1.6, -1.4), Vector3.ZERO)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	view.add_child(world)
	_finish(view)
	return view.get_texture()


func forget() -> void:
	for view in get_children():
		view.queue_free()


func _within(thing: Node3D, top: Node3D) -> Transform3D:
	var place := thing.transform
	var above := thing.get_parent()
	while above != top and above is Node3D:
		place = above.transform * place
		above = above.get_parent()
	return place


func _finish(view: SubViewport) -> void:
	for i in FRAMES:
		await get_tree().process_frame
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED

extends SceneTree
## Photographs the item models for the on-screen slot. Needs a window.
## Run: godot --path . -s tools/make_icons.gd

const ANGLES := {"plunger": 60.0, "blower": 60.0, "soda": 35.0, "goose": 50.0, "wrap": 25.0, "grease": 25.0, "airbag": 30.0, "bowling": 20.0, "spring": 20.0, "toolbox": 30.0, "glove": 60.0, "pie": 20.0, "club": 60.0, "lid": 205.0, "chicken": 60.0, "blunderbuss": 60.0, "tennis": 55.0, "cue": 60.0, "glue": 20.0, "malfunction": 30.0, "jetpack": 205.0, "grenade": 35.0, "dynamite": 60.0, "machine_gun": 60.0, "mine": 35.0}
const SIZES := {"plunger": 0.72, "blower": 0.85, "soda": 0.75, "goose": 1.25, "wrap": 0.7, "grease": 1.0, "airbag": 0.68, "bowling": 0.68, "spring": 0.78, "toolbox": 0.95, "glove": 0.85, "pie": 0.7, "club": 1.3, "lid": 1.1, "chicken": 1.35, "blunderbuss": 1.3, "tennis": 1.05, "cue": 1.7, "glue": 0.85, "malfunction": 0.7, "jetpack": 0.85, "grenade": 0.42, "dynamite": 0.62, "machine_gun": 1.5, "mine": 0.5}


func _initialize() -> void:
	_take_all.call_deferred()


func _take_all() -> void:
	var only := OS.get_environment("ONLY").split(",", false)
	for item: String in ANGLES:
		if only and item not in only:
			continue
		var view := SubViewport.new()
		view.size = Vector2i(256, 256)
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var model: Node3D = load("res://items/%s.tscn" % item).instantiate()
		view.add_child(model)
		model.rotation_degrees = Vector3(0, ANGLES[item], 0)
		if item == "goose":
			model.position.y = -0.1
		if item in ["club", "chicken", "blunderbuss", "tennis", "cue", "machine_gun"]:
			# Their middle is well in front of the hand.
			model.position += model.basis.z * {"club": 0.42, "chicken": 0.35, "blunderbuss": 0.2, "tennis": 0.12, "cue": 0.6, "machine_gun": 0.2}[item]
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-45, -30, 0)
		light.light_energy = 1.3
		view.add_child(light)
		var world := WorldEnvironment.new()
		world.environment = Environment.new()
		world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world.environment.ambient_light_color = Color.WHITE
		world.environment.ambient_light_energy = 0.5
		view.add_child(world)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = SIZES[item]
		view.add_child(camera)
		camera.look_at_from_position(Vector3(0, 0.6, 2), Vector3.ZERO)
		for i in 4:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://items/icons/%s.png" % item)
		view.queue_free()
	quit()

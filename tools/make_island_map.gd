extends SceneTree
## Photographs Crash Island from straight above, for the screen where people
## choose where to start.
## Run: xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 -s tools/make_island_map.gd


func _initialize() -> void:
	_make.call_deferred()


func _make() -> void:
	load("res://menu/settings.gd").robots = 0
	load("res://menu/settings.gd").keeps_changes = false
	var battle: Node3D = load("res://island/island_battle.tscn").instantiate()
	root.add_child(battle)
	for i in 30:
		await physics_frame
	for layer: Node in battle.find_children("*", "CanvasLayer", true, false):
		layer.set("visible", false)
	for thing: Node in battle.get_children():
		if thing is Node3D and (str(thing.name).begins_with("Flag") or thing.name in ["Player", "Coins"]):
			thing.hide()
		if thing is DirectionalLight3D:
			# No glare on the sea.
			thing.light_specular = 0.0
	var world: WorldEnvironment = battle.find_children("*", "WorldEnvironment", true, false)[0]
	world.environment.fog_enabled = false
	var shown: Rect2 = load("res://island/deploy_screen.gd").SHOWN
	var view := SubViewport.new()
	view.size = Vector2i(shown.size * 1.8)
	view.world_3d = root.world_3d
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = shown.size.x
	camera.far = 600.0
	view.add_child(camera)
	var middle := shown.get_center()
	camera.look_at_from_position(Vector3(middle.x, 300, middle.y), Vector3(middle.x, 0, middle.y), Vector3.FORWARD)
	camera.make_current()
	for i in 6:
		await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_jpg("res://island/island_map.jpg", 0.9)
	quit()

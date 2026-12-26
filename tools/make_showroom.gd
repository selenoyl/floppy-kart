extends SceneTree
## Takes the pictures of the factory-built karts for the shop and the ads.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/make_showroom.gd

const SIZE := Vector2i(1024, 768)
const OUT := "res://karts/showroom/"


func _initialize() -> void:
	_make.call_deferred()


func _make() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for name: String in ["dentissimo", "brickwell", "ohmy"]:
		var view := SubViewport.new()
		view.size = SIZE
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_8X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		view.add_child(load("res://karts/showroom.gd").model(load("res://karts/stats/%s.tres" % name)))
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-42, -150, 0)
		light.light_energy = 0.75
		light.shadow_enabled = true
		view.add_child(light)
		var world := WorldEnvironment.new()
		world.environment = Environment.new()
		world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world.environment.ambient_light_color = Color(0.9, 0.94, 1.0)
		world.environment.ambient_light_energy = 0.4
		view.add_child(world)
		var camera := Camera3D.new()
		camera.fov = 24.0
		view.add_child(camera)
		camera.look_at_from_position(Vector3(-4.0, 1.9, -5.4), Vector3(0, 0.33 if name == "brickwell" else 0.2, 0))
		for i in 5:
			await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture = picture.get_region(picture.get_used_rect().grow(8).intersection(Rect2i(Vector2i.ZERO, SIZE)))
		picture.resize(512, 512 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
		picture.save_png(OUT + name + ".png")
		view.free()
	quit()

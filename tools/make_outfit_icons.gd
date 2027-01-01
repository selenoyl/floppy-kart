extends SceneTree
## Photographs a dummy in everything there is to wear, for the shop.
## Needs a window. Run: godot --path . -s tools/make_outfit_icons.gd --fixed-fps 60
## With ONLY=crown, just that one.

const SIZE := 144
## Where to look for each slot, and how much to show.
const VIEWS := {
	0: [Vector3(0, 1.56, 0), 0.98], 1: [Vector3(0, 1.42, 0.05), 0.95], 2: [Vector3(0, 1.38, 0), 0.5],
	3: [Vector3(0, 1.32, 0), 0.5], 4: [Vector3(0, 1.26, 0), 0.62], 5: [Vector3(0, 0.92, 0), 0.95],
}


func _initialize() -> void:
	_take_all.call_deferred()


func _take_all() -> void:
	var outfit: GDScript = load("res://outfits/outfit.gd")
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var dummy: Node3D = load("res://dummies/dummy.tscn").instantiate()
	view.add_child(dummy)
	dummy.process_mode = Node.PROCESS_MODE_DISABLED
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 150, 0)
	light.light_energy = 1.2
	view.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.5
	view.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	for slot: int in VIEWS:
		for thing in range(1, outfit.THINGS[slot].size() + 1):
			if OS.get_environment("ONLY") not in ["", outfit.thing_name(slot, thing)]:
				continue
			dummy.look = outfit.with(0, slot, thing)
			var at: Vector3 = VIEWS[slot][0]
			camera.size = VIEWS[slot][1]
			camera.look_at_from_position(at + (Vector3(-1.2, 0.35, 2.0) if thing_shows_behind(slot, thing) else Vector3(-0.8, 0.35, -2.0)), at)
			for i in 2:
				await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png("res://outfits/icons/%s.png" % outfit.thing_name(slot, thing))
	quit()


## Some look better from the other side.
func thing_shows_behind(slot: int, thing: int) -> bool:
	return slot == 5 and thing == 7 or slot == 1 and thing == 4

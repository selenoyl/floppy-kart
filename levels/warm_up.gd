class_name WarmUp
extends Node
## Draws everything that can pop up in a race once, before it does. Graphics
## cards prepare each new look the first time it is drawn, which would otherwise
## freeze the race for a moment.
##
## Behind the loading screen it only draws the place itself, and what the flight
## around the track is about to show. The rest is drawn during that flight, bit
## by bit, on a tiny picture nobody sees.

## The loading screen can go.
signal done
## Everything is ready.
signal finished
## How far along it is, from 0 to 1.
signal moved(share: float)

const FRAMES := 2
## The place itself appears bit by bit behind the loading screen. All its looks
## in one frame would take seconds, and the wheel there would stop spinning. How
## many come at once depends on how long the last ones took.
const MOST_AT_ONCE := 8
const SLOW_MS := 40
const AT_ONCE := 6
## During the flight there's one new look every so many frames.
const FRAMES_EACH := 3
const AHEAD := 6.0
## Far below the world, where no lamp or shadow gets in the way.
const DEPTH := 3000.0
const SIDE := 64
const PLACE_SIZE := 3.0
## Which ways it looks from each spot of a place without a flight.
const WAYS := 4
const OF_PLACE := &"of_place"

## What has been drawn in each level already. Racing there again needs none of it.
static var _known := {}
## Whether it is looking around a place right now. Nobody should hear that.
static var is_looking := false

var level: Level

var _things := Node3D.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _lamp := OmniLight3D.new()
var _spot := SpotLight3D.new()


func _ready() -> void:
	# Behind the start menu there is no time to do the rest later.
	var has_flight := level is RaceTrack and not level.is_show
	_build_view()
	_gather()
	var looks := _new_looks()
	# The same thing is a new look under another kind of light, so everything is
	# drawn with each mix of those the place has.
	var mixes := _light_mixes()
	var flight_camera: RaceCamera = level.get_node_or_null("RaceCamera")
	var flights: Array = flight_camera.flights if flight_camera else []
	var parts := _hide_level()
	var steps := FRAMES + parts.size() + flights.size() * 2.0
	var spots := [] if level is RaceTrack else level.look_spots()
	steps += spots.size() * WAYS
	if not has_flight:
		steps += mixes.size() * ceili(looks.size() / float(AT_ONCE))
	var step := 0
	_see_everything(true)
	var at_a_time := 2
	while parts:
		for part: Array in parts.slice(0, at_a_time):
			for thing: Variant in part:
				if is_instance_valid(thing):
					RenderingServer.instance_set_visible(thing.get_instance(), thing.is_visible_in_tree())
		step += mini(at_a_time, parts.size())
		parts = parts.slice(at_a_time)
		var before := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		at_a_time = maxi(at_a_time / 2, 1) if Time.get_ticks_msec() - before > SLOW_MS else mini(at_a_time + 2, MOST_AT_ONCE)
		moved.emit(step / steps)
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		step += 1
		moved.emit(step / steps)
	if flights:
		var before := get_viewport().get_camera_3d()
		var there := Camera3D.new()
		there.fov = RaceCamera.FOV
		add_child(there)
		for flight: Dictionary in flights:
			for end: String in ["from", "to"]:
				there.look_at_from_position(flight_camera.on_road(flight[end]), flight_camera.on_road(flight["look_" + end]))
				there.make_current()
				await RenderingServer.frame_post_draw
				step += 1
				moved.emit(step / steps)
		if is_instance_valid(before):
			before.make_current()
		there.queue_free()
	if spots:
		# The tiny picture isn't quite like the real one to every graphics card.
		var before := get_viewport().get_camera_3d()
		var there := Camera3D.new()
		there.fov = RaceCamera.FOV
		add_child(there)
		is_looking = true
		for spot: Vector3 in spots:
			for way in WAYS:
				there.global_transform = Transform3D(Basis(Vector3.UP, TAU * way / WAYS), spot)
				there.make_current()
				await RenderingServer.frame_post_draw
				step += 1
				moved.emit(step / steps)
		if is_instance_valid(before):
			before.make_current()
		there.queue_free()
		await RenderingServer.frame_post_draw
		is_looking = false
	_see_everything(false)
	if has_flight:
		done.emit()
	else:
		# Only the tiny picture matters now.
		get_viewport().disable_3d = true
	for mix: Vector2i in mixes:
		_lamp.visible = mix.x == 1
		_spot.visible = mix.y == 1
		var at_once := 1 if has_flight else AT_ONCE
		for i in range(0, looks.size(), at_once):
			var shown := looks.slice(i, i + at_once)
			for look: Node3D in shown:
				look.show()
			_view.render_target_update_mode = SubViewport.UPDATE_ONCE
			for frame in FRAMES_EACH if has_flight else 1:
				await RenderingServer.frame_post_draw
			for look: Node3D in shown:
				look.hide()
			if not has_flight:
				step += 1
				moved.emit(step / steps)
	if not has_flight:
		get_viewport().disable_3d = false
		done.emit()
	finished.emit()
	queue_free()


func _exit_tree() -> void:
	is_looking = false
	get_viewport().disable_3d = false


## Small things normally only show from nearby. The graphics card should have had
## all of them in its hands before anyone walks up to them.
func _see_everything(on: bool) -> void:
	for thing: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		if thing.visibility_range_end > 0.0:
			RenderingServer.instance_geometry_set_visibility_range(thing.get_instance(), 0.0 if on else thing.visibility_range_begin, 0.0 if on else thing.visibility_range_end,
					0.0 if on else thing.visibility_range_begin_margin, 0.0 if on else thing.visibility_range_end_margin, thing.visibility_range_fade_mode as int as RenderingServer.VisibilityRangeFadeMode)


## Hides everything that shows, and returns it in groups that look alike to the
## graphics card. The things themselves know nothing of this.
func _hide_level() -> Array:
	var parts := {}
	for thing: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		if is_ancestor_of(thing) or not thing.is_visible_in_tree():
			continue
		parts.get_or_add(" ".join(_keys_of(thing)), []).append(thing)
		RenderingServer.instance_set_visible(thing.get_instance(), false)
	return parts.values()


func _build_view() -> void:
	_view.size = Vector2i(SIDE, SIDE)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.scaling_3d_scale = get_viewport().scaling_3d_scale
	_view.msaa_3d = get_viewport().msaa_3d
	add_child(_view)
	_view.add_child(_things)
	_things.position = Vector3(0.0, -DEPTH, -AHEAD)
	_things.add_child(_camera)
	_camera.position = Vector3(0.0, 0.0, AHEAD)
	_camera.make_current()
	for light: Light3D in [_lamp, _spot]:
		_things.add_child(light)
		light.position = Vector3(0.0, 1.0, AHEAD - 1.0)
		light.hide()
	_lamp.omni_range = AHEAD * 3.0
	_spot.spot_range = AHEAD * 3.0
	_spot.spot_angle = 80.0


## Lamp and spot, on or off.
func _light_mixes() -> Array[Vector2i]:
	var mixes: Array[Vector2i] = [Vector2i.ZERO]
	var has_lamp := level.find_children("*", "OmniLight3D", true, false).any(_is_of_level)
	var has_spot := level.find_children("*", "SpotLight3D", true, false).any(_is_of_level)
	if has_lamp:
		mixes.append(Vector2i(1, 0))
	if has_spot:
		mixes.append(Vector2i(0, 1))
	if has_lamp and has_spot:
		mixes.append(Vector2i.ONE)
	return mixes


func _is_of_level(light: Light3D) -> bool:
	return not is_ancestor_of(light)


## One thing for each look that this level hasn't shown yet.
func _new_looks() -> Array[Node3D]:
	var known: Dictionary = _known.get_or_add(level.scene_file_path, {})
	var looks: Array[Node3D] = []
	for thing: GeometryInstance3D in _things.find_children("*", "GeometryInstance3D", true, false):
		var is_new := false
		for key: String in _keys_of(thing):
			is_new = is_new or key not in known
			known[key] = true
		if not is_new:
			thing.queue_free()
			continue
		# By itself, wherever it was.
		var copy := thing.duplicate(0) as GeometryInstance3D
		for child in copy.get_children():
			child.free()
		_things.add_child(copy)
		thing.queue_free()
		copy.top_level = false
		copy.position = Vector3.ZERO
		if copy.has_meta(OF_PLACE):
			# Parts of the place are of any size, and may lie far from their own middle.
			var box := copy.get_aabb()
			var small := PLACE_SIZE / maxf(box.get_longest_axis_size(), 0.01)
			copy.transform = Transform3D(Basis.from_scale(Vector3.ONE * small), -box.get_center() * small)
		copy.visibility_range_end = 0.0
		copy.hide()
		if copy is CPUParticles3D:
			copy.emitting = true
			copy.preprocess = copy.lifetime * 0.5
			if thing.name == "Stars":
				copy.mesh = StarMesh.small()
		looks.append(copy)
	for rest in _things.get_children():
		if rest not in looks and rest not in [_camera, _lamp, _spot]:
			rest.queue_free()
	return looks


## What decides how the graphics card has to draw it, for each of its parts.
static func _keys_of(thing: GeometryInstance3D) -> Array[String]:
	var mesh: Mesh
	var kind := thing.get_class()
	if thing is MeshInstance3D or thing is CPUParticles3D:
		mesh = thing.mesh
	elif thing is MultiMeshInstance3D and thing.multimesh:
		mesh = thing.multimesh.mesh
	if mesh == null:
		return [kind]
	var keys: Array[String] = []
	for i in mesh.get_surface_count():
		var paint: Material = thing.material_override
		if paint == null and thing is MeshInstance3D:
			paint = thing.get_surface_override_material(i)
		if paint == null:
			paint = mesh.surface_get_material(i)
		var shape: int = mesh.surface_get_format(i) if mesh is ArrayMesh else -1
		keys.append("%s %d %s %s" % [kind, shape, _look_of(paint), _look_of(thing.material_overlay)])
	return keys


static func _look_of(paint: Material) -> String:
	if paint == null:
		return "-"
	if paint is ShaderMaterial:
		return str(paint.shader.get_rid().get_id()) if paint.shader else "-"
	# Switches and choices make another look. Colors and amounts don't.
	var look := ""
	for property in paint.get_property_list():
		if property.type in [TYPE_BOOL, TYPE_INT] and property.usage & PROPERTY_USAGE_STORAGE:
			look += "%d," % int(paint.get(property.name))
	return look


func _gather() -> void:
	var effect := preload("res://items/effect.tscn").instantiate()
	effect.set_script(null)
	_things.add_child(effect)
	_things.add_child(TalkingHead.new_mouth())
	var stars := Dizzy.new_stars()
	for star in stars:
		_things.add_child(star)
	for model in Item.MODELS + [Item.PUDDLE, preload("res://items/rope.tscn"), preload("res://items/glove_rope.tscn"), preload("res://items/glue_rope.tscn"), preload("res://levels/road_chicken.tscn")]:
		if model:
			_things.add_child(model.instantiate())
	var wheel := preload("res://karts/loose_wheel.tscn").instantiate()
	wheel.set_script(null)
	wheel.freeze = true
	_things.add_child(wheel)
	if level.has_node("Spray"):
		_things.add_child(level.get_node("Spray").duplicate(0))
	if level is WestTrack:
		for look: Node3D in level.get_node("Bridge").hidden_looks():
			_things.add_child(look)
	if level is TreehouseTrack:
		for look in (level as TreehouseTrack).hidden_looks():
			_things.add_child(look)
	if level is ArmyTrack:
		for kind: int in Weapon.Shot.values():
			_things.add_child(ShotLooks.new_shot(kind))
		_things.add_child(ShotLooks.flash(Vector3.ZERO, Weapon.Shot.BULLET))
		_things.add_child(ShotLooks.puff(Vector3.ZERO, Vector3.UP))
		var ring := MeshInstance3D.new()
		ring.mesh = PlaneMesh.new()
		ring.material_override = level.get_node("Barrage").ring
		_things.add_child(ring)
		var shell := MeshInstance3D.new()
		shell.mesh = Barrage.shell_mesh()
		_things.add_child(shell)
	if level is BreakRoom:
		for look: Node3D in GolfCourse.hidden_looks():
			_things.add_child(look)
	if level is MineTrack:
		var cart := MultiMeshInstance3D.new()
		cart.multimesh = MineCarts.new_carts(1)
		_things.add_child(cart)
	if level is GolfTrack:
		_things.add_child(BallRain.new_balls(1))
	# Clothes all share one material, and jackets another.
	var hat := MeshInstance3D.new()
	hat.mesh = load("res://outfits/%s.res" % Outfit.thing_name(Outfit.Slot.HAT, 1).to_snake_case())
	_things.add_child(hat)
	var jacket := hat.duplicate() as MeshInstance3D
	jacket.material_override = preload("res://outfits/jacket.tres")
	_things.add_child(jacket)
	var karts := get_tree().get_nodes_in_group("karts")
	if karts:
		_things.add_child(karts[0].get_node("Effects").duplicate(0))
		for stack in range(1, Kart.STACK_COLORS.size()):
			var halo: MeshInstance3D = karts[0].get_node("Halo").duplicate(0)
			halo.material_override = karts[0].glow_for(stack) if stack > 1 else null
			_things.add_child(halo)
	# Bodies and karts, which drive from one light into the next.
	for thing: Node3D in [level.player] + karts.slice(0, 1):
		for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			var copy := MeshInstance3D.new()
			copy.mesh = mesh.mesh
			copy.material_override = mesh.material_override
			for i in mesh.get_surface_override_material_count():
				copy.set_surface_override_material(i, mesh.get_surface_override_material(i))
			_things.add_child(copy)
	_gather_place()
	# What people hold, blow and wear on their faces.
	var worn: Node = level.player.get_node("Parts/Torso/ItemView").duplicate(0)
	_things.add_child(worn)


## One part of the place itself for each look. Whatever is around a corner would
## otherwise be new to the graphics card when someone first drives up to it.
func _gather_place() -> void:
	var seen := {}
	for thing: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		var look := " ".join(_keys_of(thing))
		if look in seen or is_ancestor_of(thing) or thing is not MeshInstance3D and thing is not MultiMeshInstance3D and thing is not Label3D:
			continue
		seen[look] = true
		var copy := thing.duplicate(0) as GeometryInstance3D
		for child in copy.get_children():
			child.free()
		copy.set_meta(OF_PLACE, true)
		copy.visible = true
		_things.add_child(copy)

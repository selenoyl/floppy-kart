class_name WarmUp
extends Node
## Draws everything that can pop up in a race once, before it does. Graphics
## cards prepare each new look the first time it is drawn, which would otherwise
## freeze the race for a moment.
##
## All of it happens behind the loading screen.

## The loading screen can go.
signal done
## How far along it is, from 0 to 1.
signal moved(share: float)

const FRAMES := 2
## The place itself appears bit by bit behind the loading screen. All its looks
## in one frame would take seconds, and the wheel there would stop spinning. How
## many come at once depends on how long the last ones took.
const MOST_AT_ONCE := 8
const SLOW_MS := 40
const AT_ONCE := 4
const AHEAD := 6.0
## Far below the world, where no lamp or shadow gets in the way.
const DEPTH := 3000.0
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
var _camera := Camera3D.new()
var _signs := CanvasLayer.new()
var _lamp := OmniLight3D.new()
var _spot := SpotLight3D.new()


func _ready() -> void:
	is_looking = true
	_build_stage()
	_gather()
	_draw_signs()
	var looks := _new_looks()
	# The same thing is a new look under another kind of light, but the level
	# makes sure there's only one kind. See Level._light_evenly.
	_lamp.visible = _has_light("OmniLight3D")
	_spot.visible = _has_light("SpotLight3D")
	var flight_camera: RaceCamera = level.get_node_or_null("RaceCamera")
	var flights: Array = flight_camera.flights if flight_camera else []
	var parts := _hide_level()
	var steps := FRAMES + parts.size() + flights.size() * 2.0
	var spots: Array = [] if level is RaceTrack else level.look_spots()
	steps += spots.size() * WAYS
	steps += ceili(looks.size() / float(AT_ONCE))
	var step := 0
	_see_everything(true)
	var before := get_viewport().get_camera_3d()
	var over := _look_over()
	var at_a_time := 2
	while parts:
		for part: Array in parts.slice(0, at_a_time):
			for thing: Variant in part:
				if is_instance_valid(thing):
					RenderingServer.instance_set_visible(thing.get_instance(), thing.is_visible_in_tree())
		step += mini(at_a_time, parts.size())
		parts = parts.slice(at_a_time)
		var since := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		at_a_time = maxi(at_a_time / 2, 1) if Time.get_ticks_msec() - since > SLOW_MS else mini(at_a_time + 2, MOST_AT_ONCE)
		moved.emit(step / steps)
	if is_instance_valid(before):
		before.make_current()
	over.queue_free()
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		step += 1
		moved.emit(step / steps)
	if flights:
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
		var there := Camera3D.new()
		there.fov = RaceCamera.FOV
		add_child(there)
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
	_see_everything(false)
	# In the real picture, not in a small one on the side. To some graphics cards
	# those aren't the same.
	_camera.make_current()
	for i in range(0, looks.size(), AT_ONCE):
		var shown := looks.slice(i, i + AT_ONCE)
		for look: Node3D in shown:
			look.show()
		await RenderingServer.frame_post_draw
		for look: Node3D in shown:
			look.hide()
		step += 1
		moved.emit(step / steps)
	if is_instance_valid(before):
		before.make_current()
	_signs.hide()
	is_looking = false
	await RenderingServer.frame_post_draw
	done.emit()
	queue_free()


## Sees the whole place at once from high up. Whatever the graphics card hasn't
## drawn yet, it hasn't got yet either, and getting it takes a moment as well.
func _look_over() -> Camera3D:
	var box := AABB()
	for thing: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		if not is_ancestor_of(thing):
			var its := thing.global_transform * thing.get_aabb()
			box = box.merge(its) if box.has_volume() else its
	var size := maxf(box.size.length(), 1.0)
	var eye := Camera3D.new()
	eye.set_orthogonal(size, 1.0, size * 2.0)
	add_child(eye)
	eye.look_at_from_position(box.get_center() + Vector3(0.3, 1.0, 0.5).normalized() * size, box.get_center())
	eye.make_current()
	return eye


func _exit_tree() -> void:
	is_looking = false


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


func _build_stage() -> void:
	add_child(_things)
	_things.position = Vector3(0.0, -DEPTH, -AHEAD)
	_things.add_child(_camera)
	_camera.position = Vector3(0.0, 0.0, AHEAD)
	add_child(_signs)


## The flat things have looks too: every way of drawing them, and what's on the
## screen only now and then, like the edges during a boost.
func _draw_signs() -> void:
	var brush := Node2D.new()
	_signs.add_child(brush)
	brush.draw.connect(func() -> void:
		var corners := PackedVector2Array([Vector2.ZERO, Vector2(4, 0), Vector2(4, 4)])
		var icon: Texture2D = Item.ICONS[1]
		brush.draw_colored_polygon(corners, Color.BLACK)
		brush.draw_polyline(corners, Color.BLACK, 2.0, true)
		brush.draw_primitive(corners, PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK]), corners)
		brush.draw_circle(Vector2(2, 2), 2.0, Color.BLACK)
		brush.draw_arc(Vector2(2, 2), 2.0, 0.0, PI, 8, Color.BLACK, 1.0, true)
		brush.draw_line(Vector2.ZERO, Vector2(3, 3), Color.BLACK)
		brush.draw_rect(Rect2(0, 0, 3, 3), Color.BLACK)
		brush.draw_texture_rect(icon, Rect2(0, 0, 4, 4), false)
		brush.draw_style_box(StyleBoxFlat.new(), Rect2(0, 0, 4, 4)))
	var seen := {}
	for thing: CanvasItem in level.find_children("*", "CanvasItem", true, false):
		var paint := thing.material as ShaderMaterial
		if paint == null or paint.shader in seen:
			continue
		seen[paint.shader] = true
		var patch := ColorRect.new()
		patch.size = Vector2(4, 4)
		patch.material = paint
		_signs.add_child(patch)


	for light: Light3D in [_lamp, _spot]:
		_things.add_child(light)
		light.position = Vector3(0.0, 1.0, AHEAD - 1.0)
		light.hide()
	_lamp.omni_range = AHEAD * 3.0
	_spot.spot_range = AHEAD * 3.0
	_spot.spot_angle = 80.0


func _has_light(kind: String) -> bool:
	return level.find_children("*", kind, true, false).any(_is_of_level)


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
			var thing: Node3D = model.instantiate()
			_things.add_child(thing)
			# In hands and on the ground they are welded, which looks different to the
			# graphics card.
			var welded: Node3D = model.instantiate()
			_things.add_child(welded)
			Welder.weld_alike(welded, Weapon.loose_parts(maxi(Item.MODELS.find(model), 0) as Item.Kind))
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
	if level is TropicTrack:
		for look in (level as TropicTrack).hidden_looks():
			_things.add_child(look)
	if level is MoonTrack:
		for look in (level as MoonTrack).hidden_looks():
			_things.add_child(look)
	# There are guns nearly everywhere.
	for kind: int in Weapon.Shot.values():
		_things.add_child(ShotLooks.new_shot(kind))
	_things.add_child(ShotLooks.flash(Vector3.ZERO, Weapon.Shot.BULLET))
	_things.add_child(ShotLooks.puff(Vector3.ZERO, Vector3.UP))
	if level is HordeBattle:
		for look in (level as HordeBattle).hidden_looks():
			_things.add_child(look)
	if level is Battle:
		var smoke := CPUParticles3D.new()
		smoke.mesh = ShotLooks.cloud()
		smoke.preprocess = 0.5
		_things.add_child(smoke)
	if level is IslandBattle:
		for look in (level as IslandBattle).bridges[0].hidden_looks():
			_things.add_child(look)
	if level is ArmyTrack:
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
	var karts := level.get_tree().get_nodes_in_group("karts")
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
			for i in copy.get_surface_override_material_count():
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

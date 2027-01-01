class_name Welder
## Every separate mesh is an order for the graphics card, and laptops can only
## take so many of those per frame. This turns hundreds of little meshes that
## never move apart into a few big ones that look the same.

## Bigger things are left alone. They are few, and only show from nearby parts.
const HUGE := 60.0
## Things this small can't be seen from far away, so they go into meshes of
## their own that hide sooner. See FarThings.
const SIZES: Array[float] = [0.5, 1.5]

## Paint that only looks at where in the world it is, or at its place on the
## mesh. Things that share one of these can still be welded together.
const SHAREABLE: Array[String] = [
	"res://levels/panels.gdshader", "res://levels/hazard.gdshader", "res://levels/leds.gdshader",
	"res://levels/screen.gdshader", "res://breakroom/tunnel.gdshader", "res://west/desert.gdshader",
	"res://west/rock.gdshader", "res://space/rock.gdshader", "res://breakroom/bulb.gdshader",
]
const TIMBER := "res://golf/timber.gdshader"
const PLANK_LENGTH := 8.0

static var _paint: ShaderMaterial
static var _paint_both_sides: ShaderMaterial
static var _timber: ShaderMaterial
## Meshes of scenes that are in a level many times, by the scene's file.
static var _known := {}
## Set by tools/check_looks, which needs to see every thing by itself.
static var is_off := false


## The corners of everything that ends up in one mesh.
class Pile:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var gloss := PackedVector2Array()
	var glow := PackedVector2Array()
	var order := PackedInt32Array()
	## Only for wood: where on the plank it is and how long that is.
	var grain := PackedFloat32Array()

	func add(arrays: Array, place: Transform3D, paint: Material) -> void:
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var count := corners.size()
		var first := spots.size()
		spots.append_array(place * corners)
		normals.append_array(Transform3D(place.basis.inverse().transposed(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if paint is BaseMaterial3D:
			_add_paint(arrays, count, paint)
		elif paint.shader.resource_path == TIMBER:
			_add_wood(arrays, count, paint)
		else:
			gloss.append_array(arrays[Mesh.ARRAY_TEX_UV])
		var is_flipped := place.basis.determinant() < 0.0
		var own_order: Variant = arrays[Mesh.ARRAY_INDEX]
		var corner_order: PackedInt32Array = own_order if own_order != null and own_order.size() else PackedInt32Array(range(count))
		var from := order.size()
		order.append_array(corner_order)
		if first:
			for i in range(from, order.size()):
				order[i] += first
		if is_flipped:
			for i in range(from, order.size(), 3):
				var swap := order[i]
				order[i] = order[i + 1]
				order[i + 1] = swap

	func _add_paint(arrays: Array, count: int, paint: BaseMaterial3D) -> void:
		var color := paint.albedo_color
		var strength := 0.0
		if paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			# Colors above 1 are meant to glow.
			strength = maxf(maxf(color.r, color.g), maxf(color.b, 1.0))
			color = Color(color.r / strength, color.g / strength, color.b / strength)
		var own: Variant = arrays[Mesh.ARRAY_COLOR]
		if paint.vertex_color_use_as_albedo and own != null and own.size() == count:
			colors.append_array(own)
		else:
			colors.append_array(_filled(PackedColorArray(), count, color))
		gloss.append_array(_filled(PackedVector2Array(), count, Vector2(paint.roughness, paint.metallic)))
		glow.append_array(_filled(PackedVector2Array(), count, Vector2(strength, 0.0)))

	func _add_wood(arrays: Array, count: int, paint: ShaderMaterial) -> void:
		var wood: Variant = paint.get_shader_parameter("wood")
		var plank: Variant = paint.get_shader_parameter("plank_length")
		colors.append_array(_filled(PackedColorArray(), count, wood if wood else Color(0.62, 0.36, 0.17)))
		var length: float = plank if plank else PLANK_LENGTH
		var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in count:
			var way := ways[i].abs()
			gloss.append(Vector2(way.x, way.y))
			glow.append(Vector2(way.z, 0.0))
			var corner := corners[i]
			grain.append(corner.x)
			grain.append(corner.y)
			grain.append(corner.z)
			grain.append(length)

	func _filled(list: Variant, count: int, with: Variant) -> Variant:
		list.resize(count)
		list.fill(with)
		return list

	func to_mesh(paint: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_NORMAL] = normals
		if colors:
			arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = gloss
		if glow:
			arrays[Mesh.ARRAY_TEX_UV2] = glow
		var format := 0
		if grain:
			arrays[Mesh.ARRAY_CUSTOM0] = grain
			format = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		arrays[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
		mesh.surface_set_material(0, paint)
		return mesh


## Welds everything below `top` that stays where it is, except what is in
## `loose`, what has a script and what falls over. With a cell size, only things
## near each other end up together, so that what's out of view still costs nothing.
##
## Something with a script can have a `loose_parts` function that returns what
## moves or blinks in it. It then gets welded by itself, and so does each part.
static func weld(top: Node3D, cell := 0.0, loose: Array[Node3D] = [], sharp := 1.0) -> void:
	if is_off:
		return
	var piles := {}
	_gather(top, Transform3D.IDENTITY, cell, loose, piles, sharp)
	for key: Array in piles:
		LoadingScreen.beat()
		_show(top, piles[key].to_mesh(key[2]), key[3], _seen_from(key[1], cell) * sharp)
	for part in loose:
		if part.get_script() == null:
			weld(part)


## For something that is there many times over. It is only worked out for the
## first one. The loose parts are given by their paths.
static func weld_alike(top: Node3D, loose_paths: Array[String] = []) -> void:
	var loose: Array[Node3D] = []
	for path in loose_paths:
		if top.has_node(path):
			loose.append(top.get_node(path))
	var parts: Array[Node3D] = [top]
	parts.append_array(loose)
	for part in parts:
		var key := "%s:%s:%s" % [top.scene_file_path, top.get_path_to(part), top.has_meta("gilded")]
		if key in _known and top.scene_file_path:
			_clear(part, loose)
		else:
			var piles := {}
			_gather(part, Transform3D.IDENTITY, 0.0, loose, piles, 1.0)
			_known[key] = piles.keys().map(func(look: Array) -> Array: return [piles[look].to_mesh(look[2]), look[3]])
		for made: Array in _known[key]:
			_show(part, made[0], made[1], 0.0)


## One mesh that looks like all of these.
static func merge(things: Array[MeshInstance3D]) -> Mesh:
	var pile := Pile.new()
	for thing in things:
		pile.add(corners_of(thing.mesh, 0), thing.transform, thing.get_active_material(0))
	return pile.to_mesh(paint())


static func _clear(node: Node, loose: Array[Node3D]) -> void:
	for child in node.get_children():
		if _is_loose(child) or child in loose:
			continue
		if child is MeshInstance3D and _can_weld(child, child.transform):
			child.mesh = null
		_clear(child, loose)


static func _show(top: Node3D, mesh: Mesh, shadow: int, seen_from: float) -> void:
	var welded := MeshInstance3D.new()
	welded.name = "Welded"
	welded.mesh = mesh
	welded.cast_shadow = shadow as GeometryInstance3D.ShadowCastingSetting
	welded.visibility_range_end = seen_from
	if seen_from:
		welded.set_meta("seen_from_afar", true)
	top.add_child(welded, true)


static func _seen_from(size: int, cell: float) -> float:
	return maxf(SIZES[size] * FarThings.REACH, FarThings.CLOSEST) + cell if cell > 0.0 and size < SIZES.size() else 0.0


static func paint(both_sides := false) -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://looks/welded.gdshader")
		_paint_both_sides = ShaderMaterial.new()
		_paint_both_sides.shader = preload("res://looks/welded_both_sides.gdshader")
	return _paint_both_sides if both_sides else _paint


static func _gather(node: Node, place: Transform3D, cell: float, loose: Array[Node3D], piles: Dictionary, sharp: float) -> void:
	for child in node.get_children():
		if child.has_method("loose_parts"):
			weld(child, cell, child.loose_parts(), sharp)
			continue
		if _is_loose(child) or child in loose:
			continue
		var there: Transform3D = place * child.transform
		if child is MeshInstance3D and _can_weld(child, there):
			_add(child, there, cell, piles)
			child.mesh = null
		_gather(child, there, cell, loose, piles, sharp)


static func _is_loose(thing: Node) -> bool:
	# What has no owner was made by a script, which may well move it.
	if not thing is Node3D or thing.owner == null or thing.get_script() != null or not thing.visible or thing.top_level:
		return true
	return thing is PhysicsBody3D and thing.get_class() != "StaticBody3D"


static func is_plain(paint: Material) -> bool:
	if not paint is StandardMaterial3D or paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or paint.albedo_texture:
		return false
	return not (paint.emission_enabled or paint.rim_enabled or paint.clearcoat_enabled or paint.normal_enabled or paint.grow or paint.next_pass or paint.no_depth_test or paint.billboard_mode)


static func _paint_for(paint: Material) -> ShaderMaterial:
	if paint is BaseMaterial3D:
		return Welder.paint(paint.cull_mode == BaseMaterial3D.CULL_DISABLED)
	if paint.shader.resource_path != TIMBER:
		return paint
	if _timber == null:
		_timber = ShaderMaterial.new()
		_timber.shader = preload("res://looks/welded_timber.gdshader")
		_timber.set_shader_parameter("specks", paint.get_shader_parameter("specks"))
	return _timber


static func _can_weld(thing: MeshInstance3D, place: Transform3D) -> bool:
	if thing.mesh == null or thing.mesh.get_surface_count() == 0 or thing.material_overlay or thing.transparency > 0.0 or thing.visibility_range_end > 0.0:
		return false
	if (thing.mesh.get_aabb().size * place.basis.get_scale()).length() > HUGE:
		return false
	for i in thing.mesh.get_surface_count():
		var own := thing.get_active_material(i)
		if own is ShaderMaterial and own.shader and own.shader.resource_path in SHAREABLE:
			continue
		if own is ShaderMaterial and own.shader and own.shader.resource_path == TIMBER and not own.get_shader_parameter("is_bumper"):
			continue
		if not is_plain(own):
			return false
	return true


static func _add(thing: MeshInstance3D, place: Transform3D, cell: float, piles: Dictionary) -> void:
	var box := thing.mesh.get_aabb()
	var length := (box.size * place.basis.get_scale()).length()
	var size := SIZES.size()
	var square := Vector2i.ZERO
	var shadow := thing.cast_shadow
	if cell > 0.0:
		size = SIZES.bsearch(length)
		square = Vector2i((Vector2((place * box.get_center()).x, (place * box.get_center()).z) / cell).floor())
	if length < FarThings.LEAST_SHADOW:
		shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in thing.mesh.get_surface_count():
		var paint := thing.get_active_material(i)
		var pile: Pile = piles.get_or_add([square, size, _paint_for(paint), shadow], Pile.new())
		pile.add(corners_of(thing.mesh, i), place, paint)


static func corners_of(mesh: Mesh, part: int) -> Array:
	return mesh.get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(part)

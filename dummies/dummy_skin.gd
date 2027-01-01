class_name DummySkin
## What a dummy looks like. In its scene it is made of many little meshes. Here
## each part of the body becomes one, together with the clothes on it, because
## every mesh is another order for the graphics card.

const NODE := "Skin"
const CHEST := "res://dummies/chest_skin.gdshader"
const EARS := "res://dummies/ear_skin.gdshader"
## What starts with this gets the dummy's own color.
const PAINTED := "Paint"
## Only shows on someone angry.
const ANGRY := "Angry"
const PLAIN := 1.0
const CHECKERED := 0.5
const PLUS := 0.0
## Cloth is drawn this much nearer than it is.
const CLOTH_ROOM := 0.045
const CLOTH_ROUGHNESS := 0.55
## As in the shaders of the marks, which know them if the scene says nothing.
const MARK_SIZES := {body_radius = 0.2, square_size = 0.1, marker_height = 0.02, marker_radius = 0.042}
const MOST_KNOWN := 600

## What each scene's body is made of, by the scene's file and then by part.
static var _patterns := {}
## Finished meshes, by everything that decides how they look.
static var _known := {}
static var _cloth := {}
static var _paint: ShaderMaterial


## The corners of one body part.
class Pile:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var marks := PackedVector2Array()
	var finish := PackedVector2Array()
	var order := PackedInt32Array()

	func add(piece: Pile, new_colors := PackedColorArray()) -> void:
		var first := spots.size()
		spots.append_array(piece.spots)
		normals.append_array(piece.normals)
		colors.append_array(new_colors if new_colors else piece.colors)
		marks.append_array(piece.marks)
		finish.append_array(piece.finish)
		var from := order.size()
		order.append_array(piece.order)
		for i in range(from, order.size()):
			order[i] += first

	func to_mesh() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		if spots.is_empty():
			return mesh
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = marks
		arrays[Mesh.ARRAY_TEX_UV2] = finish
		arrays[Mesh.ARRAY_INDEX] = order
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, DummySkin.paint())
		return mesh


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://dummies/skin.gdshader")
	return _paint


## Dresses and paints the whole dummy the way it should look now.
static func put_on(dummy: Dummy) -> void:
	var scene := dummy.scene_file_path
	var pattern: Dictionary = _patterns.get(scene, {})
	if pattern.is_empty():
		for part: Node3D in dummy.get_node("Parts").get_children():
			pattern[part.name] = _pieces_of(part)
		if scene:
			_patterns[scene] = pattern
	var clothes := Outfit.clothes(dummy.look)
	var color := dummy.skin_color()
	var hair := Outfit.dyed(dummy.look, Outfit.Dye.HAIR, Color.TRANSPARENT)
	if _known.size() > MOST_KNOWN:
		_known.clear()
	for part: Node3D in dummy.get_node("Parts").get_children():
		var skin: MeshInstance3D = part.get_node_or_null(NODE)
		if skin == null:
			_strip(part, pattern[part.name])
			skin = MeshInstance3D.new()
			skin.name = NODE
			part.add_child(skin)
			skin.owner = dummy
		var worn: Array = clothes.get(part.name, [])
		var is_in_team := dummy.uniform.a > 0.0
		var key := "%s %s %s %s %s %s %s" % [scene, part.name, color, dummy.is_angry, worn, hair, is_in_team]
		if key not in _known or scene == "":
			_known[key] = _sew(pattern[part.name], worn, color, hair, dummy.is_angry, is_in_team)
		skin.mesh = _known[key]


static func _sew(pieces: Dictionary, worn: Array, color: Color, hair: Color, is_angry: bool, is_in_team: bool) -> ArrayMesh:
	var pile := Pile.new()
	var hidden := []
	for thing: Array in worn:
		hidden.append_array(Outfit.HIDES.get(thing[0], []))
	for name: String in pieces:
		if name in hidden or name.begins_with(ANGRY) and not is_angry:
			continue
		var piece: Pile = pieces[name]
		if name.begins_with(PAINTED):
			var colors := piece.colors.duplicate()
			for i in colors.size():
				colors[i] = Color(color, colors[i].a)
			pile.add(piece, colors)
		else:
			pile.add(piece)
	for thing: Array in worn:
		var cloth := _cloth_of(thing[1], thing[0] == Outfit.Slot.JACKET, thing[2])
		var colors := cloth.colors
		if hair.a > 0.0 and thing[0] in [Outfit.Slot.HAIR, Outfit.Slot.WHISKERS]:
			colors = _dye(colors, hair)
		if is_in_team and thing[0] not in [Outfit.Slot.EYES, Outfit.Slot.MOUTH]:
			colors = _for_team(colors, color)
		pile.add(cloth, colors)
	return pile.to_mesh()


## Nobody wears what the other team is known by: anything red or blue is in the
## color of their own.
static func _for_team(colors: PackedColorArray, team: Color) -> PackedColorArray:
	var changed := colors.duplicate()
	for i in changed.size():
		var color := changed[i]
		var is_red := color.h < 0.075 or color.h > 0.9
		var is_blue := color.h > 0.47 and color.h < 0.74
		if color.s > 0.22 and color.v > 0.12 and (is_red or is_blue):
			changed[i] = Color(Color.from_hsv(team.h, color.s, color.v), color.a)
	return changed


## The mesh's own colors only say what is lighter and what is darker.
static func _dye(colors: PackedColorArray, hair: Color) -> PackedColorArray:
	var dyed := colors.duplicate()
	for i in dyed.size():
		var light := dyed[i].r * 0.3 + dyed[i].g * 0.59 + dyed[i].b * 0.11
		var share := lerpf(0.7, 1.2, smoothstep(0.0, 0.8, light))
		dyed[i] = Color(hair.r * share, hair.g * share, hair.b * share, PLAIN)
	return dyed


static func _cloth_of(file: String, is_jacket: bool, hat := Outfit.NOTHING) -> Pile:
	var key := "%s %d" % [file, hat]
	if key not in _cloth:
		var arrays: Array = load(file).surface_get_arrays(0)
		var pile := Pile.new()
		if hat != Outfit.NOTHING:
			arrays = UnderHats.press(arrays, hat)
		_shape(pile, arrays, Transform3D.IDENTITY)
		for color: Color in arrays[Mesh.ARRAY_COLOR]:
			pile.colors.append(Color(color, PLAIN))
		_fill(pile, Vector2.ZERO, Vector2(CLOTH_ROUGHNESS, CLOTH_ROOM if is_jacket else 0.0))
		_cloth[key] = pile
	return _cloth[key]


static func _pieces_of(part: Node3D) -> Dictionary:
	var pieces := {}
	for mesh in part.get_children():
		if mesh is MeshInstance3D and _can_sew(mesh):
			pieces[str(mesh.name)] = _piece(mesh)
	return pieces


static func _can_sew(mesh: MeshInstance3D) -> bool:
	var own := mesh.get_active_material(0)
	if own is ShaderMaterial:
		return own.shader.resource_path in [CHEST, EARS]
	return Welder.is_plain(own) and own.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED


static func _strip(part: Node3D, pieces: Dictionary) -> void:
	for name: String in pieces:
		part.get_node(name).free()


static func _piece(mesh: MeshInstance3D) -> Pile:
	var arrays := Welder.corners_of(mesh.mesh, 0)
	var own := mesh.get_active_material(0)
	var pile := Pile.new()
	_shape(pile, arrays, mesh.transform)
	if own is BaseMaterial3D:
		pile.colors.resize(pile.spots.size())
		pile.colors.fill(Color(own.albedo_color, PLAIN))
		_fill(pile, Vector2(own.metallic, 0.0), Vector2(own.roughness, 0.0))
		return pile
	var is_chest: bool = own.shader.resource_path == CHEST
	pile.colors.resize(pile.spots.size())
	pile.colors.fill(Color(1.0, 1.0, 1.0, CHECKERED if is_chest else PLUS))
	_fill(pile, Vector2.ZERO, Vector2(0.7, 0.0))
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in corners.size():
		var spot := corners[i]
		if is_chest:
			# Measured around the body, so the squares follow its curve.
			var around := atan2(spot.x, absf(spot.z)) * _setting(own, "body_radius")
			pile.marks[i] = Vector2(around, spot.y - _setting(own, "marker_height")) / _setting(own, "square_size")
		else:
			pile.marks[i] = Vector2(spot.z, spot.y) / _setting(own, "marker_radius")
	return pile


static func _setting(own: ShaderMaterial, name: String) -> float:
	var value: Variant = own.get_shader_parameter(name)
	return value if value != null else MARK_SIZES[name]


static func _shape(pile: Pile, arrays: Array, place: Transform3D) -> void:
	pile.spots = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	pile.normals = Transform3D(place.basis.inverse().transposed(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	var order: Variant = arrays[Mesh.ARRAY_INDEX]
	pile.order = order if order else PackedInt32Array(range(pile.spots.size()))


static func _fill(pile: Pile, mark: Vector2, finish: Vector2) -> void:
	pile.marks.resize(pile.spots.size())
	pile.marks.fill(mark)
	pile.finish.resize(pile.spots.size())
	pile.finish.fill(finish)

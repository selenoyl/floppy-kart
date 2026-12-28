class_name BayShell
extends Node3D
## Everything standing around on the island: palms and jungle, huts, tiki heads,
## parasols, a waterfall, and boats out on the water. Nothing in here moves,
## except for the boats.

const CHUNK := 70.0
const PALMS := 210
const TREES := 200
const THICKETS := 330
const ROCKS := 60
const SEED := 77
const CLEAR_OF_ROAD := 3.0
## Whatever is further from the road than this can't be driven into anyway.
const SOLID_WITHIN := 34.0
const FLATTEST := 0.8
## The sea laps at anything lower than this.
const DRY := 0.35

const BAMBOO := Color(0.86, 0.7, 0.4)
const DARK_WOOD := Color(0.4, 0.26, 0.15)
const WOOD := Color(0.62, 0.42, 0.24)
const STRAW := Color(0.8, 0.62, 0.3)
const DARK_STRAW := Color(0.62, 0.46, 0.2)
const CREAM := Color(1.0, 0.95, 0.82)
const CORAL := Color(0.96, 0.42, 0.36)
const TEAL := Color(0.13, 0.62, 0.64)
const YELLOW := Color(1.0, 0.78, 0.2)
const WHITE := Color(0.95, 0.95, 0.93)
const BLACK := Color(0.07, 0.06, 0.07)
const PAINTS: Array[Color] = [CORAL, TEAL, YELLOW, Color(0.42, 0.5, 0.85), Color(0.5, 0.75, 0.35)]
const LILITA := preload("res://menu/fonts/lilita_one.woff2")

## Each as how far along the road, how far to the right of it, and its name.
const HUTS: Array = [
	[-52.0, 24.0, "SURF SHOP"], [-26.0, 24.0, "SNORKELS"], [0.0, 24.0, "COLD DRINKS"], [26.0, 24.0, "ICE CREAM"], [48.0, 22.0, "TOWELS"],
	[1248.0, 20.0, "COCONUTS"], [1272.0, 20.0, "SOUVENIRS"], [1296.0, 20.0, "SUNSCREEN"], [1255.0, -20.0, "BOAT TRIPS"], [1368.0, -20.0, "BEDS"],
]
const TIKIS: Array = [[530.0, 14.6, 1.5], [530.0, -14.6, 1.5], [600.0, -15.0, 1.0], [668.0, 14.6, 1.1], [1000.0, 14.8, 1.2], [1130.0, -14.6, 1.0], [1412.0, 14.8, 1.3], [1412.0, -14.8, 1.3], [1.0, -15.0, 1.0], [262.0, 15.0, 1.4], [262.0, -15.0, 1.4]]
const FALLS_AT := 1338.0
const SHIPS: Array[Vector3] = [Vector3(-232, 25, 1.9), Vector3(-236, -88, 0.7), Vector3(250, -120, 2.6), Vector3(150, 226, 1.1)]

var road: BayRoad
var ground: BayGround
## Boats, which bob.
var boats: Array[Node3D] = []

var _luck := RandomNumberGenerator.new()
var _solid := StaticBody3D.new()
## Nothing grows here: the middle and how far from it.
var _taken: Array[Vector3] = []
var _paints := {}


## See Welder.
func loose_parts() -> Array[Node3D]:
	return boats


func _ready() -> void:
	_luck.seed = SEED
	_solid.name = "Solid"
	_solid.physics_material_override = PhysicsMaterial.new()
	_solid.physics_material_override.friction = 0.2
	add_child(_solid)
	for hut: Array in HUTS:
		_build_hut(hut[0], hut[1], hut[2])
	for tiki: Array in TIKIS:
		_build_tiki(tiki[0], tiki[1], tiki[2])
	_build_falls()
	_build_beach()
	_build_torches()
	_build_boats()
	_build_far_things()
	_grow()


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i in boats.size():
		boats[i].position.y = 0.1 * sin(time * 0.9 + i * 2.0)
		boats[i].rotation.z = 0.035 * sin(time * 0.7 + i)
		boats[i].rotation.x = 0.03 * sin(time * 0.6 + i * 1.7)


#region Building

func _paint(color: Color, roughness := 0.85) -> StandardMaterial3D:
	if color not in _paints:
		_paints[color] = StandardMaterial3D.new()
		_paints[color].albedo_color = color
		_paints[color].roughness = roughness
	return _paints[color]


func _show(mesh: Mesh, place: Transform3D, paint: Material, to: Node3D = self) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "Thing%d" % to.get_child_count()
	made.mesh = mesh
	made.material_override = paint
	made.transform = place
	to.add_child(made)
	return made


func _block(size: Vector3, place: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_hold(shape, place)


func _hold(shape: Shape3D, place: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = place.orthonormalized()
	_solid.add_child(holder)


## Standing on the ground beside the road, facing it.
func _beside(along: float, side: float) -> Transform3D:
	var place := road.place_on(along, side)
	var out := place.basis.x * signf(side)
	return Transform3D(Basis.looking_at(out.slide(Vector3.UP).normalized()), ground.on(place.origin.x, place.origin.z))


## The same, but closer to the road if that would be in the sea.
func _on_sand(along: float, side: float) -> Transform3D:
	var place := _beside(along, side)
	while _ground_under(place, Vector2(4.0, 4.0)).x < DRY and absf(side) > 14.5:
		side -= signf(side)
		place = _beside(along, side)
	return place


## Lowest and highest ground under something this big.
func _ground_under(place: Transform3D, size: Vector2) -> Vector2:
	var found := Vector2(INF, -INF)
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			var at := place * Vector3(size.x * x, 0, size.y * z)
			var here := ground.height(at.x, at.z)
			found = Vector2(minf(found.x, here), maxf(found.y, here))
	return found


## Its front is at +z, towards the road.
func _build_hut(along: float, side: float, title: String) -> void:
	var place := _beside(along, side)
	var wide := 9.0
	var deep := 6.0
	var under := _ground_under(place, Vector2(wide + 1.0, deep + 2.0))
	place.origin.y = under.y + 0.3
	_taken.append(Vector3(place.origin.x, 8.0, place.origin.z))
	var foot := under.y - under.x + 0.7
	var parts := func(size: Vector3, at: Vector3, color: Color) -> void:
		_show(BayShapes.box(size), place * Transform3D(Basis.IDENTITY, at), _paint(color))
	var color := PAINTS[posmod(title.hash(), PAINTS.size())]
	parts.call(Vector3(wide + 1.0, foot, deep + 2.0), Vector3(0, -foot / 2.0, 0), WOOD)
	parts.call(Vector3(wide - 0.4, 3.2, 0.25), Vector3(0, 1.6, -deep / 2.0), BAMBOO)
	for end: float in [-1.0, 1.0]:
		parts.call(Vector3(0.25, 3.2, deep), Vector3(end * (wide / 2.0 - 0.13), 1.6, 0), BAMBOO.darkened(0.06))
		parts.call(Vector3(0.34, 3.4, 0.34), Vector3(end * (wide / 2.0 + 0.12), 1.7, deep / 2.0 + 0.3), DARK_WOOD)
	parts.call(Vector3(wide - 0.6, 1.15, 0.8), Vector3(0, 0.575, deep / 2.0 - 0.35), color)
	parts.call(Vector3(wide - 0.4, 0.14, 1.1), Vector3(0, 1.2, deep / 2.0 - 0.35), WOOD.lightened(0.2))
	parts.call(Vector3(wide - 1.4, 0.1, 0.6), Vector3(0, 1.5, -deep / 2.0 + 0.42), DARK_WOOD)
	parts.call(Vector3(wide - 1.4, 0.1, 0.6), Vector3(0, 2.3, -deep / 2.0 + 0.42), DARK_WOOD)
	for i in 14:
		var tall := 0.3 + 0.12 * (i % 3)
		var shelf := 1.55 if i % 2 else 2.35
		_show(BayShapes.box(Vector3(0.3, tall, 0.3)), place * Transform3D(Basis.IDENTITY, Vector3(-3.4 + i * 0.52, shelf + tall / 2.0, -deep / 2.0 + 0.42)), _paint(PAINTS[i % PAINTS.size()]))
	# Two layers of straw, the upper one over the lower.
	for layer: Array in [[0.55, 1.0, 3.0, 1.3, STRAW], [0.06, 0.62, 4.1, 1.5, DARK_STRAW]]:
		var roof := BayShapes.tube(0.7072 * layer[0], 0.7072 * layer[1], layer[3], 4)
		_show(roof, place * Transform3D(Basis.from_scale(Vector3(wide + 2.6, 1.0, deep + 3.4)) * Basis(Vector3.UP, PI / 4.0), Vector3(0, layer[2] + layer[3] / 2.0, 0)), _paint(layer[4], 1.0))
	parts.call(Vector3(wide + 0.5, 1.0, 0.16), Vector3(0, 2.3, deep / 2.0 + 0.54), color)
	_write(title, place * Transform3D(Basis.IDENTITY, Vector3(0, 2.3, deep / 2.0 + 0.63)), 0.62, wide - 2.2)
	_block(Vector3(wide + 1.0, 4.6 + foot, deep + 2.0), place.translated_local(Vector3(0, 2.3 - foot / 2.0, 0)))


## Letters this high, or lower if they would get wider than this.
func _write(text: String, place: Transform3D, high: float, most: float, color := CREAM) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = LILITA
	label.font_size = 96
	label.outline_size = 16
	label.outline_modulate = Color(0.2, 0.1, 0.06)
	label.modulate = color
	label.double_sided = false
	var wide := LILITA.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	label.pixel_size = minf(high / 70.0, most / wide)
	label.transform = place
	add_child(label)


## A carved head as tall as a house, looking at the road.
func _build_tiki(along: float, side: float, size: float) -> void:
	var place := _beside(along, side)
	var color := PAINTS[int(along) % PAINTS.size()]
	var stone := Color(0.5, 0.42, 0.36)
	var parts: Array = [
		[BayShapes.box(Vector3(2.0, 5.6, 1.6)), BayShapes.at(0, 1.0, 0), stone],
		[BayShapes.box(Vector3(2.3, 0.5, 1.9)), BayShapes.at(0, 3.55, 0), stone.darkened(0.25)],
		[BayShapes.box(Vector3(1.7, 0.9, 1.5)), BayShapes.at(0, 4.2, 0), color],
		[BayShapes.box(Vector3(0.5, 1.4, 0.7)), BayShapes.at(0, 2.35, 0.95), stone.lightened(0.12)],
		[BayShapes.box(Vector3(1.5, 0.75, 0.2)), BayShapes.at(0, 1.05, 0.78), BLACK],
		[BayShapes.box(Vector3(2.2, 0.35, 0.35)), BayShapes.at(0, 3.05, 0.8), color],
	]
	for end: float in [-1.0, 1.0]:
		parts.append([BayShapes.box(Vector3(0.55, 0.5, 0.2)), BayShapes.at(end * 0.55, 2.55, 0.78), CREAM])
		parts.append([BayShapes.box(Vector3(0.24, 0.26, 0.12)), BayShapes.at(end * 0.55, 2.52, 0.9), BLACK])
		parts.append([BayShapes.box(Vector3(0.4, 1.5, 0.8)), BayShapes.at(end * 1.15, 2.2, 0), color.darkened(0.15)])
		for tooth: float in [0.18, 0.55]:
			parts.append([BayShapes.box(Vector3(0.26, 0.24, 0.14)), BayShapes.at(end * tooth, 1.28, 0.86), CREAM])
			parts.append([BayShapes.box(Vector3(0.26, 0.2, 0.14)), BayShapes.at(end * tooth, 0.8, 0.86), CREAM])
	for i in 5:
		parts.append([BayShapes.tube(0.02, 0.28, 1.3, 5), BayShapes.at(-0.68 + i * 0.34, 5.1 - 0.12 * absi(i - 2), 0, Vector3(0, 0, 14.0 - i * 7.0)), PAINTS[(i + 1) % PAINTS.size()]])
	var turned := Transform3D(place.basis.scaled(Vector3.ONE * size), place.origin)
	_show(BayShapes.together(parts), turned, BayShapes.paint())
	_block(Vector3(2.6, 6.0, 1.9) * size, place.translated_local(Vector3(0, 2.4 * size, 0)))
	_taken.append(Vector3(place.origin.x, 2.6 * size, place.origin.z))


## A wall of rock on either side, rock across, and water coming down over the
## road.
func _build_falls() -> void:
	var place := road.place_on(FALLS_AT)
	var rock := ShaderMaterial.new()
	rock.shader = preload("res://west/rock.gdshader")
	rock.set_shader_parameter("specks", preload("res://levels/noise.png"))
	rock.set_shader_parameter("dark", Color(0.27, 0.24, 0.23))
	rock.set_shader_parameter("light", Color(0.5, 0.45, 0.4))
	rock.set_shader_parameter("on_top", Color(0.3, 0.52, 0.2))
	var piles: Array = [
		[Vector2(-30, -7), Vector2(-10.7, 6), -3.0, 9.6], [Vector2(10.7, -6), Vector2(21, 7), -3.0, 9.6],
		[Vector2(-26, -5.5), Vector2(18, 4.5), 7.4, 12.5],
	]
	for i in piles.size():
		var from: Vector2 = piles[i][0]
		var to: Vector2 = piles[i][1]
		var pile := RockPile.new()
		pile.name = "Falls%d" % i
		# Straight up on the side of the road, or it would lean over it.
		pile.outline = PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
		pile.bottom = piles[i][2]
		pile.top = piles[i][3]
		pile.rough = 1.4
		pile.number = 60 + i
		pile.material = rock
		pile.transform = Transform3D(Basis.looking_at(-place.basis.z.slide(Vector3.UP)), place.origin)
		add_child(pile)
	# The rock across the road, straight where you drive under it.
	var level_there := Transform3D(Basis.looking_at(-place.basis.z.slide(Vector3.UP)), place.origin)
	_show(BayShapes.box(Vector3(24.0, 1.8, 8.8)), level_there.translated_local(Vector3.UP * 8.2), rock)
	_show(BayShapes.box(Vector3(23.9, 0.1, 8.7)), level_there.translated_local(Vector3.UP * 7.28), _paint(Color(0.3, 0.27, 0.25), 1.0))
	var water := ShaderMaterial.new()
	water.shader = preload("res://tropics/falls.gdshader")
	water.set_shader_parameter("noise", preload("res://levels/noise.png"))
	water.set_shader_parameter("thin", 0.5)
	water.set_shader_parameter("crest", 0.05)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(road.edge * 2.0 + 0.6, 8.4)
	var curtain := _show(sheet, Transform3D(Basis.looking_at(-place.basis.z.slide(Vector3.UP)), place.origin + place.basis.z * 5.0 + Vector3.UP * 4.0), water)
	curtain.name = "Curtain"
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_taken.append(Vector3(place.origin.x, 32.0, place.origin.z))


## Parasols, towels and boards on the sand where no wave gets, and a lifeguard's
## tower.
func _build_beach() -> void:
	for i in 13:
		# Between the sea and the road, east of the waves, then behind the road.
		var along: float = [-50.0, -36.0, -22.0, -8.0, 8.0, 22.0, 36.0, 74.0, 89.0, 109.0, 131.0, 157.0, 172.0][i]
		_build_parasol(along + _luck.randf_range(-2, 2), -19.0 - 4.0 * (i % 2) if i < 7 else 21.0 + 4.0 * (i % 2), i)
	for spot: Array in [[-44.0, -16.5], [-41.8, -16.8], [70.0, 17.5], [72.4, 17.2], [74.6, 17.6]]:
		var place := _beside(spot[0], spot[1])
		var board := BayShapes.together([
			[BayShapes.ball(1.0, 14), BayShapes.at(0, 1.25, 0, Vector3.ZERO, Vector3(0.36, 1.75, 0.07)), PAINTS[int(absf(spot[0])) % 5]],
			[BayShapes.box(Vector3(0.07, 2.9, 0.15)), BayShapes.at(0, 1.25, 0), WHITE],
		])
		_show(board, place * Transform3D(Basis.from_euler(Vector3(0.12, _luck.randf_range(-0.3, 0.3), 0.05)), Vector3.DOWN * 0.15), BayShapes.paint())
		_taken.append(Vector3(place.origin.x, 1.0, place.origin.z))
	_build_tower(58.0, -23.0)


func _build_parasol(along: float, side: float, number: int) -> void:
	var place := _on_sand(along, side)
	if _taken.any(func(taken: Vector3) -> bool: return Vector2(taken.x - place.origin.x, taken.z - place.origin.z).length() < taken.y + 1.0):
		return
	var color := PAINTS[number % PAINTS.size()]
	var parts: Array = [BayShapes.stick(Vector3(0, -0.4, 0), Vector3(0, 2.7, 0), 0.05, WHITE)]
	var top := SurfaceTool.new()
	var panels := 10
	# Every other panel is white, and it is closed below.
	for half in 2:
		top.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(half, panels, 2):
			var a := Vector3(cos(i * TAU / panels) * 1.75, 2.15, sin(i * TAU / panels) * 1.75)
			var b := Vector3(cos((i + 1) * TAU / panels) * 1.75, 2.15, sin((i + 1) * TAU / panels) * 1.75)
			var tip := Vector3(0, 2.85, 0)
			var inside := Vector3(0, 2.7, 0)
			for corners: Array in [[tip, a, b], [inside, b, a]]:
				top.set_normal(-(corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized())
				for corner: Vector3 in corners:
					top.add_vertex(corner)
		top.index()
		parts.append([top.commit(), Transform3D.IDENTITY, color if half else WHITE])
		top.clear()
	_show(BayShapes.together(parts), place * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), BayShapes.paint())
	var up := ground.up_at(place.origin.x, place.origin.z)
	for end: float in [-1.0, 1.0]:
		var at := place * Vector3(end * 1.15, 0, 0.3)
		var flat := Transform3D(Basis(Quaternion(Vector3.UP, up)) * place.basis, ground.on(at.x, at.z))
		var towel := PAINTS[(number + 2 + int(end)) % PAINTS.size()]
		_show(BayShapes.box(Vector3(1.05, 0.1, 2.1)), flat, _paint(towel))
		_show(BayShapes.box(Vector3(1.11, 0.15, 0.2)), flat.translated_local(Vector3(0, 0, 0.7)), _paint(WHITE))
	_taken.append(Vector3(place.origin.x, 2.6, place.origin.z))


func _build_tower(along: float, side: float) -> void:
	var place := _on_sand(along, side)
	var parts: Array = []
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.append(BayShapes.stick(Vector3(x * 1.5, -0.8, z * 1.5), Vector3(x * 1.2, 3.1, z * 1.2), 0.13, WHITE))
	parts.append([BayShapes.box(Vector3(3.6, 0.2, 3.6)), BayShapes.at(0, 3.1, 0), WOOD])
	parts.append([BayShapes.box(Vector3(2.6, 2.0, 2.0)), BayShapes.at(0, 4.2, 0.35), CORAL])
	parts.append([BayShapes.box(Vector3(1.9, 0.9, 0.1)), BayShapes.at(0, 4.5, -0.67), BLACK])
	parts.append([BayShapes.box(Vector3(3.3, 0.18, 3.2)), BayShapes.at(0, 5.28, 0.1), WHITE])
	for i in 7:
		parts.append([BayShapes.box(Vector3(0.8, 0.08, 0.12)), BayShapes.at(0, 0.35 + i * 0.42, 1.62 - i * 0.045), WHITE])
	for x: float in [-0.4, 0.4]:
		parts.append(BayShapes.stick(Vector3(x, -0.3, 1.7), Vector3(x, 3.1, 1.3), 0.06, WHITE))
	_show(BayShapes.together(parts), place, BayShapes.paint())
	_write("LIFEGUARD", place * Transform3D(Basis.IDENTITY, Vector3(0, 4.35, 1.36)), 0.42, 2.3)
	_block(Vector3(3.2, 6.0, 3.2), place.translated_local(Vector3(0, 2.4, 0)))
	_taken.append(Vector3(place.origin.x, 4.0, place.origin.z))


## Bamboo torches along the road, wherever it is a bit dark.
func _build_torches() -> void:
	var poles: Array[Transform3D] = []
	var bowls: Array[Transform3D] = []
	var flames: Array[Transform3D] = []
	for stretch: Vector2 in [Vector2(525, 822), Vector2(890, 1236), Vector2(1240, 1320), Vector2(1352, 1410)]:
		var along := stretch.x
		while along < stretch.y:
			for side: float in [-1.0, 1.0]:
				var there := road.place_on(along, side * (road.edge + 1.5)).origin
				if TIKIS.any(func(tiki: Array) -> bool: return absf(tiki[0] - along) < 4.0 and signf(tiki[1]) == side):
					continue
				there.y = ground.height(there.x, there.z)
				# The verge covers the ground there.
				var top := maxf(there.y, road.place_on(along).origin.y - 0.4) + 3.0
				poles.append(Transform3D(Basis.from_scale(Vector3(1, top - there.y + 0.3, 1)), Vector3(there.x, (top + there.y - 0.3) / 2.0, there.z)))
				bowls.append(Transform3D(Basis.IDENTITY, Vector3(there.x, top + 0.12, there.z)))
				flames.append(Transform3D(Basis.IDENTITY, Vector3(there.x, top + 0.5, there.z)))
			along += 26.0
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.9, 0.95, 0.25)
	add_child(TreeRoad.many_of(poles, BayShapes.tube(0.08, 0.08, 1.0, 7), _paint(BAMBOO)))
	add_child(TreeRoad.many_of(bowls, BayShapes.tube(0.24, 0.12, 0.3, 8), _paint(DARK_WOOD)))
	var flame := BayShapes.tube(0.0, 0.17, 0.55, 7)
	add_child(TreeRoad.many_of(flames, flame, fire))


## Catamarans at anchor.
func _build_boats() -> void:
	for i in SHIPS.size():
		var color := PAINTS[i % PAINTS.size()]
		var parts: Array = [
			[BayShapes.box(Vector3(3.6, 0.16, 3.4)), BayShapes.at(0, 0.62, 0.2), WOOD],
			BayShapes.stick(Vector3(0, 0.6, -0.6), Vector3(0, 9.0, -0.6), 0.09, WHITE),
			BayShapes.stick(Vector3(0, 1.5, -0.5), Vector3(0, 1.5, 4.2), 0.07, WHITE),
		]
		for side: float in [-1.0, 1.0]:
			parts.append([BayShapes.ball(1.0, 12), BayShapes.at(side * 1.7, 0.12, 0, Vector3.ZERO, Vector3(0.42, 0.62, 4.2)), WHITE])
			parts.append([BayShapes.box(Vector3(0.3, 0.12, 5.6)), BayShapes.at(side * 1.7, 0.7, 0), color])
		# The sails, with cloth on both sides.
		for sail: Array in [[Vector3(0.02, 1.6, -0.4), Vector3(0.02, 8.7, -0.45), Vector3(0.5, 1.6, 4.0), color], [Vector3(0.02, 1.0, -3.9), Vector3(0.02, 7.6, -0.7), Vector3(-0.35, 1.5, -0.8), WHITE]]:
			var cloth := SurfaceTool.new()
			cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
			for corners: Array in [[sail[0], sail[1], sail[2]], [sail[0], sail[2], sail[1]]]:
				cloth.set_normal(-(corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized())
				for corner: Vector3 in corners:
					cloth.add_vertex(corner)
			cloth.index()
			parts.append([cloth.commit(), Transform3D.IDENTITY, sail[3]])
		var boat := Node3D.new()
		boat.name = "Boat%d" % i
		boat.position = Vector3(SHIPS[i].x, 0, SHIPS[i].y)
		boat.rotation.y = SHIPS[i].z
		add_child(boat)
		var hull := _show(BayShapes.together(parts), Transform3D.IDENTITY, BayShapes.paint(), boat)
		hull.name = "Hull"
		boats.append(boat)


## A cruise ship going by and a few more islands, to look at.
func _build_far_things() -> void:
	var parts: Array = [
		[BayShapes.box(Vector3(120, 13, 20)), BayShapes.at(0, 4.5, 0), WHITE],
		[BayShapes.box(Vector3(120.4, 2.6, 20.4)), BayShapes.at(0, 0.6, 0), CORAL],
		[BayShapes.tube(10.0, 10.0, 13, 3), BayShapes.at(64.6, 4.5, 0, Vector3(0, 90, 0), Vector3(1.155, 1, 1)), WHITE],
	]
	for deck in 4:
		var long := 98.0 - deck * 13.0
		parts.append([BayShapes.box(Vector3(long, 3.4, 17.0 - deck * 1.5)), BayShapes.at(-4.0, 12.7 + deck * 3.4, 0), WHITE])
		parts.append([BayShapes.box(Vector3(long - 4.0, 1.2, 17.3 - deck * 1.5)), BayShapes.at(-4.0, 13.0 + deck * 3.4, 0), Color(0.2, 0.42, 0.55)])
	parts.append([BayShapes.tube(3.2, 3.8, 9.0, 12), BayShapes.at(-22, 28.5, 0, Vector3.ZERO, Vector3(1.5, 1, 0.8)), CORAL])
	parts.append([BayShapes.tube(3.3, 3.3, 1.6, 12), BayShapes.at(-22, 33.4, 0, Vector3.ZERO, Vector3(1.5, 1, 0.8)), BLACK])
	var ship := _show(BayShapes.together(parts), BayShapes.at(-40, 0, 430, Vector3(0, 8, 0)), BayShapes.paint())
	ship.name = "CruiseShip"
	ship.set_meta("seen_from_afar", true)
	for isle: Array in [[-430, -190, 90, 26], [-500, -60, 50, 14], [420, -300, 110, 34], [470, 150, 60, 16], [180, -480, 80, 24]]:
		var hills: Array = [
			[BayShapes.ball(1.0, 16), BayShapes.at(0, -2.0, 0, Vector3.ZERO, Vector3(isle[2], 4.0, isle[2] * 0.7)), Color(0.93, 0.83, 0.6)],
			[BayShapes.ball(1.0, 14), BayShapes.at(0, -2.0, 0, Vector3.ZERO, Vector3(isle[2] * 0.75, isle[3], isle[2] * 0.5)), Color(0.27, 0.52, 0.27)],
			[BayShapes.ball(1.0, 12), BayShapes.at(isle[2] * 0.3, -2.0, 4, Vector3.ZERO, Vector3(isle[2] * 0.4, isle[3] * 0.65, isle[2] * 0.35)), Color(0.33, 0.58, 0.28)],
		]
		_show(BayShapes.together(hills), BayShapes.at(isle[0], 0, isle[1]), BayShapes.paint())

#endregion
#region Plants

func _grow() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = false
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.85
	var palms: Array[Mesh] = []
	for i in 3:
		palms.append(IslandShell.palm_mesh(6.2 + i * 1.5, 1.0 + i * 0.7))
	_plant("Palms", palms, paint, _spots(PALMS, 1.2, Vector2(0.9, 22.0), 95.0), 0.24, 4.0, 1.0)
	_plant("Trees", [IslandShell.tree_mesh(1), IslandShell.tree_mesh(2)], paint, _spots(TREES, 1.8, Vector2(3.4, 36.0), 70.0), 0.34, 4.0, 1.45)
	_plant("Thickets", [IslandShell.thicket_mesh(3), IslandShell.thicket_mesh(4)], paint, _spots(THICKETS, 1.7, Vector2(3.2, 36.0), 48.0), 0.0, 0.0, 1.25, true)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.36, 0.32, 0.31)
	stone.roughness = 0.95
	_plant("Stones", [BayShapes.ball(1.0, 7)], stone, _spots(ROCKS, 1.6, Vector2(1.0, 44.0), 70.0), 0.95, 0.0, 1.2)


## Free places on the ground, no higher or lower than that, and not further from
## the road than this.
func _spots(count: int, room: float, heights: Vector2, furthest: float) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i in count * 40:
		if found.size() == count:
			break
		var at := Vector2(_luck.randf_range(-235, 235), _luck.randf_range(-205, 205))
		var high := ground.height(at.x, at.y)
		if high < heights.x or high > heights.y or ground.up_at(at.x, at.y).y < FLATTEST:
			continue
		var along := road.curve.get_closest_offset(Vector3(at.x, high, at.y))
		var middle := road.place_on(along).origin
		var gap := Vector2(middle.x, middle.z).distance_to(at)
		# Under the open part of the pier the road is further off than it seems.
		if gap < road.edge + CLEAR_OF_ROAD + room or gap > furthest or road.is_on_pier(along) and gap < 24.0:
			continue
		if _taken.any(func(taken: Vector3) -> bool: return Vector2(taken.x, taken.z).distance_to(at) < taken.y + room):
			continue
		if _is_in_the_way(along, middle, at):
			continue
		_taken.append(Vector3(at.x, room, at.y))
		found.append(Vector3(at.x, high, at.y))
	return found


## Keeps the short cut open, the way the wave goes, and wherever the open side
## of the road is.
func _is_in_the_way(along: float, _middle: Vector3, at: Vector2) -> bool:
	if absf(at.x + 30.0) < BigWave.HALF_WIDTH + 4.0 and at.y > 128.0:
		return true
	if ground.is_near_lava(at.x, at.y):
		return true
	if at.x > 14.0 and at.x < 50.0 and at.y > 60.0 and at.y < 122.0:
		return true
	return along > 1390.0 and at.y > 60.0 and absf(at.x - 210.0) < 30.0 and _luck.randf() < 0.6


## Drawn in chunks, so that what is behind you isn't.
func _plant(called: String, meshes: Array, paint: Material, places: Array[Vector3], thick: float, tall: float, size: float, lies := false) -> void:
	var chunks := {}
	for at in places:
		var up := ground.up_at(at.x, at.z) if lies else Vector3.UP
		var scale_ := size * _luck.randf_range(0.8, 1.25)
		var turn := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, _luck.randf() * TAU)
		var sunk := 0.3 + 0.5 * (1.0 - ground.up_at(at.x, at.z).y) if thick else 0.15
		var place := Transform3D(turn.scaled(Vector3.ONE * scale_), at + Vector3.DOWN * sunk)
		var key := [_luck.randi() % meshes.size(), floori(at.x / CHUNK), floori(at.z / CHUNK)]
		if key not in chunks:
			chunks[key] = [] as Array[Transform3D]
		chunks[key].append(place)
		if thick > 0.0 and road.curve.get_closest_point(at).distance_to(at) < SOLID_WITHIN:
			if tall > 0.0:
				var trunk := CylinderShape3D.new()
				trunk.radius = thick * scale_
				trunk.height = tall
				_hold(trunk, Transform3D(Basis.IDENTITY, at + Vector3.UP * (tall / 2.0 - 0.3)))
			else:
				var ball := SphereShape3D.new()
				ball.radius = thick * scale_
				_hold(ball, Transform3D(Basis.IDENTITY, place.origin))
	for key: Array in chunks:
		var made := TreeRoad.many_of(chunks[key], meshes[key[0]], paint)
		made.name = "%s%d" % [called, get_child_count()]
		add_child(made)

#endregion

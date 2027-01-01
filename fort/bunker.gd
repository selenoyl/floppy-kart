class_name Bunker
extends Builder
## The way in is through the back wall of the fort. A hall with a plan of the
## whole thing, somewhere to sleep and somewhere to eat, and an armory that sells
## what is in Arsenal.Perk for scrap. What stands inside is drawn as one mesh, in
## its own light. See bunker.gdshader.

const INSIDE := Rect2(-3.4, -25.5, 21.75, 8.7)
const HIGH := 3.0
## Of the walls around it. The containers of the fort stand right in front.
const THICK := 0.34
const ROOF := 3.4
const FRONT := -16.8
const BACK := -25.5
const WEST := -3.4
const EAST := 18.35
## The way in: its middle, how wide and tall, and how far it sticks out.
const DOOR := Vector3(6.0, 0, -14.0)
const DOOR_SIZE := Vector2(2.4, 2.15)
## Between the three parts of it, from west to east.
const HALL_WEST := 1.75
const HALL_EAST := 10.25
const BUNKS_BACK := -21.1
const INNER := 0.3

const CONCRETE := Color(0.56, 0.55, 0.52)
const OLIVE := Color(0.3, 0.34, 0.2)
const PLANK := Color(0.53, 0.42, 0.29)
const STEEL := Color(0.38, 0.39, 0.42)
const DARK := Color(0.1, 0.1, 0.11)
const HAZARD := Color(0.95, 0.66, 0.1)
const RED := Color(0.75, 0.13, 0.08)
const PAPER := Color(0.86, 0.8, 0.64)

const LAMPS: Array[Vector3] = [Vector3(6.0, 2.42, -19.0), Vector3(6.0, 2.42, -23.2), Vector3(12.6, 2.42, -21.1), Vector3(16.1, 2.42, -21.1), Vector3(-0.9, 2.42, -18.9), Vector3(-0.9, 2.42, -23.4)]

## What is for sale, in the order of Arsenal.Perk: where it stands and which way
## it faces, and what it says on the board.
const STATIONS: Array = [
	[Vector3(12.6, 0, -17.3), PI, "MORE AMMO", "Bigger magazines, more to throw"],
	[Vector3(16.0, 0, -17.3), PI, "TRACER ROUNDS", "Every gun hits harder"],
	[Vector3(17.85, 0, -19.6), -PI / 2.0, "STRONGER ROCKETS", "Launchers do more damage"],
	[Vector3(17.85, 0, -22.7), -PI / 2.0, "MORE ROCKETS", "Two more, launcher included"],
	[Vector3(16.0, 0, -25.0), 0.0, "LANDMINES", "One more to bury"],
	[Vector3(12.6, 0, -25.0), 0.0, "SENTRY UPGRADE", "All of them shoot faster and harder"],
]
## In front of each, where people stand to buy.
const REACH := 1.9

## The price on each board, and how much of it there is already.
var prices: Array[Label3D] = []
var levels: Array[Label3D] = []

var _spots := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _order := PackedInt32Array()


func _init() -> void:
	super()
	name = "Bunker"
	_luck.seed = 24
	_build_shell()
	_build_hall()
	_build_bunks()
	_build_mess()
	_build_armory()
	for lamp in LAMPS:
		_build_lamp(lamp)
	_weld_inside()


static func spot_of(which: int) -> Vector3:
	return STATIONS[which][0] + Basis(Vector3.UP, STATIONS[which][1]).z * 1.05


## The station someone stands at, or -1.
static func station_at(at: Vector3) -> int:
	var best := -1
	var closest := REACH
	for which in STATIONS.size():
		var far := Vector2(at.x - STATIONS[which][0].x, at.z - STATIONS[which][0].z).length()
		if far < closest:
			closest = far
			best = which
	return best


#region Pieces

## For things in the light of the lamps.
func _lit(color: Color) -> StandardMaterial3D:
	var paint := _paint(color, 0.77)
	paint.set_meta("lit", true)
	return paint


func _show(mesh: Mesh, place: Transform3D, paint: Material) -> MeshInstance3D:
	if Welder.is_off or keeps_records or not paint.has_meta("lit"):
		return super(mesh, place, paint)
	var arrays := Welder.corners_of(mesh, 0)
	var first := _spots.size()
	_spots.append_array(place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	_normals.append_array(Transform3D(place.basis, Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var colors := PackedColorArray()
	colors.resize(_spots.size() - first)
	colors.fill((paint as StandardMaterial3D).albedo_color.srgb_to_linear())
	_colors.append_array(colors)
	for corner: int in arrays[Mesh.ARRAY_INDEX]:
		_order.append(first + corner)
	return null


func _weld_inside() -> void:
	if _spots.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _spots
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://fort/bunker.gdshader")
	paint.set_shader_parameter("lamps", PackedVector3Array(LAMPS))
	paint.set_shader_parameter("specks", preload("res://levels/noise.png"))
	var shown := MeshInstance3D.new()
	shown.name = "Inside"
	shown.mesh = mesh
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)


## Something at that place in front of a wall: to its right, up and towards the
## room.
func _put(size: Vector3, here: Transform3D, at: Vector3, color: Color, is_solid := false) -> void:
	_box(size, here.translated_local(at), _lit(color), is_solid)


func _rod(radius: float, long: float, place: Transform3D, color: Color, top := -1.0, sides := 10) -> void:
	_tube(radius, long, place, _lit(color), top, sides)


func _ball(radius: float, at: Vector3, color: Color) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	_show(ball, _place(at), _lit(color))


func _write(text: String, place: Transform3D, letters: float, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = LILITA
	label.font_size = 96
	label.pixel_size = letters / 96.0
	label.outline_size = 0
	label.modulate = ink
	label.transform = place
	add_child(label)
	return label


## A wall between two rooms, from here to there along x or z, with doors at so
## many meters from the start, each that wide.
func _wall(from: Vector2, to: Vector2, doors: Array = []) -> void:
	var way := (to - from).normalized()
	var start := 0.0
	var long := from.distance_to(to)
	for door: Array in doors + [[long + 1.0, 2.0]]:
		var end: float = minf(door[0] - door[1] / 2.0, long)
		var middle := from + way * (start + end) / 2.0
		var size := Vector3(absf(way.x) * (end - start) + absf(way.y) * INNER, HIGH, absf(way.y) * (end - start) + absf(way.x) * INNER)
		_box(size, _place(Vector3(middle.x, HIGH / 2.0, middle.y)), _lit(CONCRETE))
		_block(Vector3(middle.x, 0, middle.y), Vector2(size.x, size.z) / 2.0)
		start = door[0] + door[1] / 2.0
		if end < long:
			var over: Vector2 = from + way * door[0]
			var tall := HIGH - DOOR_SIZE.y
			_box(Vector3(absf(way.x) * door[1] + absf(way.y) * INNER, tall, absf(way.y) * door[1] + absf(way.x) * INNER), _place(Vector3(over.x, HIGH - tall / 2.0, over.y)), _lit(CONCRETE))
			# A steel frame around it, a little wider than the wall.
			for side: float in [-1.0, 1.0]:
				var edge: Vector2 = over + way * side * (door[1] / 2.0 - 0.04)
				_box(Vector3(absf(way.x) * 0.1 + absf(way.y) * (INNER + 0.08), DOOR_SIZE.y, absf(way.y) * 0.1 + absf(way.x) * (INNER + 0.08)), _place(Vector3(edge.x, DOOR_SIZE.y / 2.0, edge.y)), _lit(STEEL), false)
			_box(Vector3(absf(way.x) * (door[1] + 0.02) + absf(way.y) * (INNER + 0.08), 0.1, absf(way.y) * (door[1] + 0.02) + absf(way.x) * (INNER + 0.08)), _place(Vector3(over.x, DOOR_SIZE.y + 0.01, over.y)), _lit(STEEL), false)


func _build_lamp(at: Vector3) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.2, 1.8, 1.15)
	_rod(0.015, HIGH - at.y - 0.06, _place(Vector3(at.x, (HIGH + at.y + 0.06) / 2.0, at.z)), DARK, -1.0, 5)
	_rod(0.27, 0.16, _place(at + Vector3.UP * 0.1), OLIVE, 0.06, 14)
	var bulb := SphereMesh.new()
	bulb.radius = 0.085
	bulb.height = 0.17
	bulb.radial_segments = 10
	bulb.rings = 5
	super._show(bulb, _place(at), glow)

#endregion
#region The building

func _build_shell() -> void:
	var outside := _paint(CONCRETE)
	var front := FRONT + INNER
	# The way in, where one of the containers would be, with the same top.
	for side: float in [-1.0, 1.0]:
		var wide := (5.98 - DOOR_SIZE.x) / 2.0
		_box(Vector3(wide, 2.6, 2.54), _place(Vector3(DOOR.x + side * (DOOR_SIZE.x + wide) / 2.0, 1.3, DOOR.z - 1.23)), outside)
		_block(Vector3(DOOR.x + side * (DOOR_SIZE.x + wide) / 2.0, 0, DOOR.z - 1.25), Vector2(wide / 2.0, 1.25))
		_box(Vector3(0.14, DOOR_SIZE.y, 0.1), _place(Vector3(DOOR.x + side * (DOOR_SIZE.x / 2.0 + 0.06), DOOR_SIZE.y / 2.0, DOOR.z + 0.06)), _paint(HAZARD, 0.7), false)
	_box(Vector3(DOOR_SIZE.x, 2.6 - DOOR_SIZE.y, 2.54), _place(Vector3(DOOR.x, (2.6 + DOOR_SIZE.y) / 2.0, DOOR.z - 1.23)), outside)
	_box(Vector3(DOOR_SIZE.x + 0.28, 0.14, 0.1), _place(Vector3(DOOR.x, DOOR_SIZE.y + 0.06, DOOR.z + 0.07)), _paint(HAZARD, 0.7), false)
	# Behind that, what nobody sees from outside but the roof.
	var wide := EAST - WEST + 2.0 * THICK
	var middle := (EAST + WEST) / 2.0
	var long := front - BACK + THICK
	_box(Vector3(wide, ROOF - HIGH - 0.05, long), _place(Vector3(middle, (ROOF + HIGH + 0.05) / 2.0, front - long / 2.0)), outside)
	_box(Vector3(wide, 0.05, long), _place(Vector3(middle, HIGH + 0.025, front - long / 2.0)), _lit(CONCRETE.darkened(0.1)), false)
	_box(Vector3(wide - THICK, 0.2, long - THICK), _place(Vector3(middle, -0.08, front - (long - THICK) / 2.0 - 0.005)), _lit(CONCRETE.darkened(0.25)), false)
	_box(Vector3(DOOR_SIZE.x, 0.2, 2.5), _place(Vector3(DOOR.x, -0.08, front + 1.25)), _paint(CONCRETE.darkened(0.25)), false)
	for x: float in [WEST - THICK / 2.0, EAST + THICK / 2.0]:
		_box(Vector3(THICK, HIGH, long), _place(Vector3(x, HIGH / 2.0, front - long / 2.0)), _lit(CONCRETE))
		_block(Vector3(x, 0, front - long / 2.0), Vector2(THICK, long) / 2.0)
	_box(Vector3(EAST - WEST, HIGH, THICK), _place(Vector3(middle, HIGH / 2.0, BACK - THICK / 2.0)), _lit(CONCRETE))
	_block(Vector3(middle, 0, BACK - THICK / 2.0), Vector2(wide, THICK) / 2.0)
	_wall(Vector2(WEST, FRONT + INNER / 2.0), Vector2(EAST, FRONT + INNER / 2.0), [[DOOR.x - WEST, DOOR_SIZE.x]])
	_wall(Vector2(HALL_WEST, FRONT), Vector2(HALL_WEST, BACK), [[1.7, 1.6], [6.7, 1.6]])
	_wall(Vector2(HALL_EAST, FRONT), Vector2(HALL_EAST, BACK), [[3.7, 1.9]])
	_wall(Vector2(WEST, BUNKS_BACK), Vector2(HALL_WEST - INNER / 2.0, BUNKS_BACK))
	# Pipes under the ceiling, held by straps, and a cable.
	for pipe: Array in [[BACK + 0.3, 0.06, STEEL], [BACK + 0.48, 0.045, RED]]:
		for part: Vector2 in [Vector2(WEST, HALL_WEST - INNER / 2.0), Vector2(HALL_WEST + INNER / 2.0, HALL_EAST - INNER / 2.0), Vector2(HALL_EAST + INNER / 2.0, EAST)]:
			_rod(pipe[1], part.y - part.x, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3((part.x + part.y) / 2.0, HIGH - 0.15, pipe[0])), pipe[2], -1.0, 8)
	for x: float in [-2.2, 0.6, 2.8, 5.0, 7.0, 9.2, 11.4, 14.3, 17.2]:
		_box(Vector3(0.06, 0.24, 0.42), _place(Vector3(x, HIGH - 0.12, BACK + 0.38)), _lit(DARK), false)
	# The stove's pipe comes out at the top.
	var chimney := Vector3(-2.75, 0, -24.9)
	_tube(0.13, 4.4, _place(chimney + Vector3.UP * (ROOF + 2.1)), _paint(Color(0.25, 0.22, 0.2)), -1.0, 10)
	_tube(0.26, 0.16, _place(chimney + Vector3.UP * (ROOF + 4.42)), _paint(Color(0.25, 0.22, 0.2)), 0.05, 10)
	_tube(0.2, 0.12, _place(chimney + Vector3.UP * (ROOF + 0.05)), _paint(STEEL), -1.0, 10)

#endregion
#region Rooms

func _build_hall() -> void:
	# The plan of the fort on a table, with the lanes and who comes down them.
	var here := _place(Vector3(5.2, 0, -21.3))
	_put(Vector3(2.6, 0.09, 1.7), here, Vector3(0, 0.84, 0), PLANK)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_put(Vector3(0.12, 0.8, 0.12), here, Vector3(x * 1.15, 0.4, z * 0.7), PLANK.darkened(0.3))
	for z: float in [-1.0, 1.0]:
		_put(Vector3(2.18, 0.1, 0.06), here, Vector3(0, 0.3, z * 0.7), PLANK.darkened(0.3))
	var solid := BoxShape3D.new()
	solid.size = Vector3(2.6, 0.9, 1.7)
	_solid(solid, here.translated_local(Vector3.UP * 0.45))
	_block(here.origin, Vector2(1.3, 0.85))
	_put(Vector3(2.3, 0.02, 1.44), here, Vector3(0, 0.895, 0), Color(0.5, 0.4, 0.28))
	var boxes: Array[Color] = [Color(0.62, 0.2, 0.13), Color(0.12, 0.36, 0.42), Color(0.72, 0.47, 0.12), Color(0.24, 0.36, 0.2)]
	var on := here.translated_local(Vector3(0, 0.9, -0.16))
	for i in 7:
		_put(Vector3(0.11, 0.06, 0.05), on, Vector3((i - 3) * 0.115, 0.03, -0.3), boxes[i % 4])
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_put(Vector3(0.11, 0.06, 0.05), on, Vector3(side * (0.12 + i * 0.115), 0.03, 0.3), boxes[(i + 1) % 4])
		for z: float in [-0.21, -0.1, 0.1, 0.21]:
			_put(Vector3(0.05, 0.06, 0.1), on, Vector3(side * 0.375, 0.03, z), boxes[int(absf(z) * 10.0) % 4])
		# The walls of the lanes.
		_put(Vector3(0.62, 0.04, 0.04), on, Vector3(side * 0.79, 0.02, 0.14), STEEL)
		_put(Vector3(0.62, 0.04, 0.04), on, Vector3(side * 0.79, 0.02, -0.14), STEEL)
		_put(Vector3(0.04, 0.04, 0.38), on, Vector3(side * 0.14, 0.02, 0.63), STEEL)
		for i in 3:
			_rod(0.022, 0.07, on.translated_local(Vector3(side * (0.62 + i * 0.16), 0.045, 0.03 * (i % 2 * 2 - 1))), RED, 0.008, 6)
	for i in 3:
		_rod(0.022, 0.07, on.translated_local(Vector3(0.04 * (i % 2 * 2 - 1), 0.045, 0.5 + i * 0.13)), RED, 0.008, 6)
	_rod(0.045, 0.1, on.translated_local(Vector3(0, 0.05, -0.05)), Color(1.0, 0.55, 0.1), -1.0, 10)
	_rod(0.045, 0.11, here.translated_local(Vector3(-1.05, 0.95, 0.62)), Color(0.85, 0.84, 0.8), -1.0, 10)
	for stool: Vector2 in [Vector2(-1.9, 0.2), Vector2(1.95, -0.3), Vector2(0.4, 1.35)]:
		_stool(here.origin + Vector3(stool.x, 0, stool.y))
	# The same on the wall, as somebody saw it from above.
	here = _place(Vector3(5.2, 1.65, BACK))
	_put(Vector3(2.5, 1.5, 0.05), here, Vector3(0, 0, 0.025), PLANK.darkened(0.2))
	_put(Vector3(2.3, 1.32, 0.02), here, Vector3(0, 0, 0.056), PAPER)
	for side: float in [-1.0, 1.0]:
		_put(Vector3(0.05, 0.56, 0.012), here, Vector3(side * 0.42, 0.08, 0.07), DARK)
		_put(Vector3(0.36, 0.05, 0.012), here, Vector3(side * 0.265, -0.2, 0.07), DARK)
		# Arrows in red for who is coming.
		_arrow(here * Transform3D(Basis(Vector3.BACK, PI / 2.0 if side < 0.0 else -PI / 2.0), Vector3(side * 0.78, 0.08, 0.07)).rotated_local(Vector3.BACK, PI))
	_put(Vector3(0.89, 0.05, 0.012), here, Vector3(0, 0.355, 0.07), DARK)
	_put(Vector3(0.14, 0.14, 0.012), here, Vector3(0, 0.1, 0.07), Color(0.95, 0.5, 0.1))
	_arrow(here.translated_local(Vector3(0, -0.45, 0.07)))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			_put(Vector3(0.05, 0.05, 0.02), here, Vector3(x * 1.1, y * 0.61, 0.07), RED)
	# A radio that is always on.
	here = _place(Vector3(8.8, 0, BACK + 0.42))
	_desk(here, 1.9, 0.72)
	_put(Vector3(0.9, 0.46, 0.36), here, Vector3(-0.15, 1.01, -0.1), OLIVE)
	_put(Vector3(0.82, 0.38, 0.02), here, Vector3(-0.15, 1.01, 0.085), DARK)
	for i in 3:
		_rod(0.045, 0.03, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.42 + i * 0.13, 0.91, 0.108)), PAPER, -1.0, 10)
	for i in 4:
		_put(Vector3(0.05, 0.05, 0.02), here, Vector3(0.02 + i * 0.07, 0.91, 0.1), RED if i == 2 else HAZARD)
	_put(Vector3(0.42, 0.14, 0.014), here, Vector3(-0.28, 1.09, 0.1), Color(0.95, 0.78, 0.42))
	_put(Vector3(0.012, 0.12, 0.016), here, Vector3(-0.2, 1.09, 0.102), RED)
	_rod(0.01, 0.9, here.translated_local(Vector3(0.24, 1.67, -0.2)), STEEL, -1.0, 5)
	_ball(0.025, here * Vector3(0.24, 2.13, -0.2), RED)
	_put(Vector3(0.3, 0.02, 0.4), here, Vector3(0.68, 0.79, 0.06), PAPER)
	_stool(here.origin + Vector3(-0.1, 0, 0.95))
	# Crates, and a cabinet with all that was ever written down about oil.
	for crate: Array in [[Vector3(2.55, 0, -24.95), 0.1, 0.9], [Vector3(3.5, 0, -25.0), -0.15, 0.78], [Vector3(2.65, 0.9, -24.95), -0.25, 0.66]]:
		_crate(crate[0], crate[1], crate[2])
	_block(Vector3(2.95, 0, -24.95), Vector2(1.0, 0.5))
	here = _place(Vector3(HALL_EAST - INNER / 2.0 - 0.29, 0, -17.6), -PI / 2.0)
	for i in 2:
		_cabinet(here.translated_local(Vector3((i - 0.5) * 0.62, 0, 0)), Vector3(0.6, 1.35, 0.56), OLIVE if i else STEEL, 4)
	_block(here.origin, Vector2(0.3, 0.62))
	_doorsign("ARMORY", Vector3(HALL_EAST - INNER / 2.0, 0, FRONT - 3.7), -PI / 2.0, HAZARD)
	_doorsign("BUNKS", Vector3(HALL_WEST + INNER / 2.0, 0, FRONT - 1.7), PI / 2.0, PAPER)
	_doorsign("MESS", Vector3(HALL_WEST + INNER / 2.0, 0, FRONT - 6.7), PI / 2.0, PAPER)


## Points down, 0.4 tall.
func _arrow(place: Transform3D) -> void:
	_put(Vector3(0.07, 0.24, 0.012), place, Vector3(0, -0.06, 0), RED)
	for side: float in [-1.0, 1.0]:
		_put(Vector3(0.07, 0.2, 0.012), place * Transform3D(Basis(Vector3.BACK, side * 0.7), Vector3(side * 0.055, 0.1, 0.001 * side)), Vector3.ZERO, RED)


func _doorsign(text: String, at: Vector3, yaw: float, color: Color) -> void:
	var here := _place(at + Vector3.UP * (DOOR_SIZE.y + 0.38), yaw)
	_put(Vector3(1.3, 0.4, 0.05), here, Vector3(0, 0, 0.025), color)
	_write(text, here.translated_local(Vector3(0, 0, 0.055)), 0.27, DARK)


func _stool(at: Vector3) -> void:
	_rod(0.19, 0.05, _place(at + Vector3.UP * 0.475), PLANK, -1.0, 12)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0 + at.x)
		_box(Vector3(0.05, 0.47, 0.05), Transform3D(turn * Basis(Vector3.RIGHT, -0.16), at + turn * Vector3(0, 0.235, 0.13)), _lit(PLANK.darkened(0.3)), false)
	var solid := CylinderShape3D.new()
	solid.radius = 0.19
	solid.height = 0.5
	_solid(solid, _place(at + Vector3.UP * 0.25))
	_block(at, Vector2.ONE * 0.15)


func _desk(here: Transform3D, wide: float, deep: float) -> void:
	_put(Vector3(wide, 0.06, deep), here, Vector3(0, 0.75, 0), PLANK)
	for x: float in [-1.0, 1.0]:
		_put(Vector3(0.06, 0.72, deep - 0.06), here, Vector3(x * (wide / 2.0 - 0.06), 0.36, 0), PLANK.darkened(0.3))
	_put(Vector3(wide - 0.18, 0.4, 0.04), here, Vector3(0, 0.52, -deep / 2.0 + 0.05), PLANK.darkened(0.3))
	var solid := BoxShape3D.new()
	solid.size = Vector3(wide, 0.78, deep)
	_solid(solid, here.translated_local(Vector3.UP * 0.39))
	_block(here.origin, Vector2(wide, deep) / 2.0, here.basis.get_euler().y)


func _crate(at: Vector3, yaw: float, size: float) -> void:
	var here := _place(at + Vector3.UP * size / 2.0, yaw)
	_box(Vector3.ONE * (size - 0.06), here, _lit(PLANK))
	for axis in 3:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
			var half := size / 2.0 - 0.045
			var turn: Basis = [Basis.IDENTITY, Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.BACK, PI / 2.0)][axis]
			_box(Vector3(0.09, size - 0.01 * axis, 0.09), here * Transform3D(turn, turn * Vector3(corner.x * half, 0, corner.y * half)), _lit(PLANK.darkened(0.3)), false)


## With drawers, or doors if there is only one row.
func _cabinet(here: Transform3D, size: Vector3, color: Color, rows: int) -> void:
	_box(size, here.translated_local(Vector3.UP * size.y / 2.0), _lit(color))
	var tall := (size.y - 0.08) / rows
	for i in rows:
		var y := 0.04 + tall * (i + 0.5)
		_put(Vector3(size.x - 0.08, tall - 0.05, 0.03), here, Vector3(0, y, size.z / 2.0), color.lightened(0.1))
		if rows > 1:
			_put(Vector3(0.16, 0.03, 0.05), here, Vector3(0, y + tall * 0.2, size.z / 2.0 + 0.02), DARK)
		else:
			_put(Vector3(0.03, 0.18, 0.05), here, Vector3(size.x * 0.32, size.y * 0.55, size.z / 2.0 + 0.02), DARK)
			for slit in 3:
				_put(Vector3(size.x * 0.5, 0.02, 0.012), here, Vector3(0, size.y * 0.86 - slit * 0.06, size.z / 2.0 + 0.018), DARK)


func _build_bunks() -> void:
	var blankets: Array[Color] = [OLIVE, Color(0.5, 0.2, 0.14), Color(0.2, 0.3, 0.42), OLIVE.lightened(0.15)]
	for i in 2:
		var here := _place(Vector3(WEST + 0.52, 0, FRONT - 1.05 - 2.04 * i))
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				_put(Vector3(0.07, 1.75, 0.07), here, Vector3(x * 0.46, 0.875, z * 0.94), STEEL)
		for level in 2:
			var high := 0.42 + level * 0.98
			_put(Vector3(0.9, 0.07, 1.86), here, Vector3(0, high, 0), STEEL.darkened(0.2))
			_put(Vector3(0.84, 0.15, 1.8), here, Vector3(0, high + 0.1, 0), PAPER)
			_put(Vector3(0.88, 0.05, 1.2), here, Vector3(0, high + 0.19, 0.3), blankets[i * 2 + level])
			_put(Vector3(0.9, 0.17, 1.18), here, Vector3(0, high + 0.11, 0.3), blankets[i * 2 + level])
			_put(Vector3(0.55, 0.11, 0.36), here, Vector3(0, high + 0.22, -0.66), Color(0.9, 0.88, 0.82))
		var solid := BoxShape3D.new()
		solid.size = Vector3(1.0, 1.7, 1.96)
		_solid(solid, here.translated_local(Vector3.UP * 0.85))
		_block(here.origin, Vector2(0.5, 1.0))
	for i in 4:
		_cabinet(_place(Vector3(-1.25 + i * 0.56, 0, BUNKS_BACK + INNER / 2.0 + 0.25)), Vector3(0.54, 1.85, 0.48), STEEL if i % 2 else OLIVE, 1)
	_block(Vector3(-0.41, 0, BUNKS_BACK + INNER / 2.0 + 0.25), Vector2(1.12, 0.25))
	# A chest at the foot of the wall, and somebody's ball.
	var chest := _place(Vector3(-1.0, 0, FRONT - 0.3), PI)
	_put(Vector3(1.1, 0.42, 0.5), chest, Vector3(0, 0.21, 0), OLIVE, true)
	_put(Vector3(1.14, 0.07, 0.54), chest, Vector3(0, 0.45, 0), OLIVE.darkened(0.25))
	for x: float in [-0.35, 0.35]:
		_put(Vector3(0.08, 0.14, 0.03), chest, Vector3(x, 0.4, 0.275), STEEL)
	_block(chest.origin, Vector2(0.55, 0.25))
	_ball(0.12, Vector3(0.9, 0.14, FRONT - 0.35), Color(0.8, 0.95, 0.15))
	# The door is no place to sleep, but the wall next to it is for calendars.
	var wall := _place(Vector3(-1.0, 1.65, FRONT), PI)
	_put(Vector3(0.6, 0.8, 0.02), wall, Vector3(0, 0, 0.01), PAPER)
	_put(Vector3(0.6, 0.2, 0.012), wall, Vector3(0, 0.3, 0.024), RED)
	for i in 15:
		_put(Vector3(0.07, 0.07, 0.012), wall, Vector3((i % 5 - 2) * 0.105, 0.08 - (i / 5) * 0.14, 0.024), DARK if i < 9 else PAPER.darkened(0.25))


func _build_mess() -> void:
	var table := _place(Vector3(-0.95, 0, -23.5))
	_put(Vector3(0.95, 0.07, 2.1), table, Vector3(0, 0.77, 0), PLANK)
	for z: float in [-1.0, 1.0]:
		_put(Vector3(0.7, 0.74, 0.08), table, Vector3(0, 0.37, z * 0.8), PLANK.darkened(0.3))
	var solid := BoxShape3D.new()
	solid.size = Vector3(0.95, 0.8, 2.1)
	_solid(solid, table.translated_local(Vector3.UP * 0.4))
	_block(table.origin, Vector2(0.5, 1.05))
	for side: float in [-1.0, 1.0]:
		_put(Vector3(0.32, 0.06, 1.9), table, Vector3(side * 0.78, 0.46, 0), PLANK, true)
		for z: float in [-1.0, 1.0]:
			_put(Vector3(0.26, 0.43, 0.07), table, Vector3(side * 0.78, 0.215, z * 0.7), PLANK.darkened(0.3))
		_block(table.origin + Vector3(side * 0.78, 0, 0), Vector2(0.15, 0.95))
		for z: float in [-0.6, 0.05, 0.62]:
			_rod(0.14, 0.02, table.translated_local(Vector3(side * 0.3, 0.815, z)), Color(0.8, 0.8, 0.77), -1.0, 14)
			_rod(0.045, 0.11, table.translated_local(Vector3(side * 0.13, 0.86, z + 0.15)), [RED, HAZARD, OLIVE][int(z * 2.0 + 2.0) % 3], -1.0, 10)
	# The stove.
	var stove := Vector3(-2.75, 0, -24.9)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0)
		_box(Vector3(0.06, 0.2, 0.06), Transform3D(turn, stove + turn * Vector3(0, 0.1, 0.24)), _lit(DARK), false)
	_rod(0.34, 0.75, _place(stove + Vector3.UP * 0.55), Color(0.2, 0.19, 0.19), -1.0, 16)
	_rod(0.37, 0.05, _place(stove + Vector3.UP * 0.94), DARK, -1.0, 16)
	_rod(0.13, HIGH - 0.96, _place(stove + Vector3.UP * (HIGH + 0.96) / 2.0), Color(0.2, 0.19, 0.19), -1.0, 10)
	var door := Transform3D(Basis(Vector3.UP, 0.6), stove)
	_put(Vector3(0.3, 0.3, 0.06), door, Vector3(0, 0.52, 0.34), DARK)
	var embers := StandardMaterial3D.new()
	embers.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	embers.albedo_color = Color(2.2, 0.7, 0.12)
	for i in 3:
		_box(Vector3(0.2, 0.03, 0.012), door.translated_local(Vector3(0, 0.44 + i * 0.07, 0.375)), embers, false)
	_rod(0.17, 0.2, _place(stove + Vector3(-0.14, 1.065, 0.12)), STEEL, -1.0, 14)
	_block(stove, Vector2(0.35, 0.35))
	# A shelf with cans, and more oil than anyone could drink.
	var shelf := _place(Vector3(WEST, 0, -22.7), PI / 2.0)
	for row in 3:
		_put(Vector3(1.7, 0.05, 0.34), shelf, Vector3(0, 0.95 + row * 0.5, 0.17), PLANK)
		for i in 7:
			if (i * 3 + row * 5) % 7 < 5:
				_rod(0.075, 0.2, shelf.translated_local(Vector3(-0.69 + i * 0.23, 1.075 + row * 0.5, 0.17)), [RED, Color(0.85, 0.82, 0.72), HAZARD, Color(0.2, 0.42, 0.46)][(i + row) % 4], -1.0, 10)
	for x: float in [-0.82, 0.82]:
		_put(Vector3(0.05, 1.3, 0.3), shelf, Vector3(x, 1.35, 0.15), PLANK.darkened(0.3))
	var keg := _place(Vector3(0.35, 0, BUNKS_BACK - INNER / 2.0 - 0.42), PI)
	for x: float in [-0.3, 0.3]:
		_put(Vector3(0.1, 0.4, 0.6), keg, Vector3(x, 0.2, 0), PLANK.darkened(0.3))
	_rod(0.34, 0.95, keg * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.68, 0)), PLANK, -1.0, 16)
	for x: float in [-0.36, 0.0, 0.36]:
		_rod(0.35, 0.05, keg * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 0.68, 0)), STEEL, -1.0, 16)
	_rod(0.03, 0.14, keg * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.18, 0.55, 0.37)), HAZARD, -1.0, 8)
	_put(Vector3(0.03, 0.09, 0.03), keg, Vector3(0.18, 0.6, 0.41), HAZARD)
	_block(keg.origin, Vector2(0.5, 0.35))

#endregion
#region What is for sale

func _build_armory() -> void:
	for which in STATIONS.size():
		_build_station(which)
	# A bench in the middle, with somebody's rifle in pieces on it.
	var here := _place(Vector3(14.3, 0, -21.1))
	_desk(here, 2.2, 0.95)
	_put(Vector3(1.9, 0.05, 0.7), here, Vector3(0, 0.25, 0.05), PLANK.darkened(0.15))
	_put(Vector3(0.26, 0.16, 0.2), here, Vector3(-0.85, 0.86, 0.2), STEEL)
	_put(Vector3(0.06, 0.12, 0.2), here, Vector3(-0.79, 0.98, 0.2), STEEL.darkened(0.3))
	_put(Vector3(0.06, 0.12, 0.2), here, Vector3(-0.93, 0.98, 0.2), STEEL.darkened(0.3))
	_rod(0.016, 0.3, here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.62, 0.92, 0.2)), DARK, -1.0, 6)
	_put(Vector3(0.9, 0.015, 0.5), here, Vector3(0.25, 0.787, 0.05), OLIVE)
	_model(Item.Kind.RIFLE, here * Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.2) * Basis(Vector3.BACK, PI / 2.0), Vector3(0.25, 0.84, 0.1)), 1.0)
	_crate(Vector3(HALL_EAST + INNER / 2.0 + 0.5, 0, BACK + 0.55), 0.08, 0.85)
	_crate(Vector3(HALL_EAST + INNER / 2.0 + 0.5, 0.85, BACK + 0.55), -0.2, 0.6)
	_block(Vector3(HALL_EAST + INNER / 2.0 + 0.5, 0, BACK + 0.55), Vector2(0.45, 0.45))
	# More of them on the wall by the door.
	var rack := _place(Vector3(HALL_EAST + INNER / 2.0, 0, -23.3), PI / 2.0)
	for y: float in [0.95, 1.65]:
		_put(Vector3(1.3, 0.1, 0.07), rack, Vector3(0, y, 0.035), PLANK.darkened(0.2))
	for i in 3:
		_model(Item.Kind.RIFLE if i != 1 else Item.Kind.MACHINE_GUN, rack * Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0), Vector3(-0.42 + i * 0.42, 1.2, 0.16)), 1.0)
		for y: float in [0.95, 1.65]:
			_put(Vector3(0.05, 0.05, 0.14), rack, Vector3(-0.42 + i * 0.42 + 0.1, y, 0.13), STEEL)


func _build_station(which: int) -> void:
	var at: Vector3 = STATIONS[which][0]
	var here := _place(at, STATIONS[which][1])
	# It stands against the wall, low enough to see the board above it from up
	# close, below everything that is written on the screen.
	_put(Vector3(1.7, 0.07, 0.8), here, Vector3(0, 0.39, -0.1), PLANK)
	_put(Vector3(1.6, 0.36, 0.68), here, Vector3(0, 0.18, -0.12), OLIVE)
	_put(Vector3(1.7, 0.08, 0.02), here, Vector3(0, 0.39, 0.305), HAZARD)
	for x: float in [-0.53, 0.0, 0.53]:
		_put(Vector3(0.05, 0.3, 0.02), here, Vector3(x, 0.18, 0.225), OLIVE.darkened(0.3))
	var solid := BoxShape3D.new()
	solid.size = Vector3(1.7, 0.43, 0.8)
	_solid(solid, here.translated_local(Vector3(0, 0.215, -0.1)))
	_block(at - here.basis.z * 0.1, Vector2(0.85, 0.4), STATIONS[which][1])
	var board := here.translated_local(Vector3(0, 1.34, -0.5))
	_put(Vector3(1.9, 0.94, 0.06), board, Vector3(0, 0, 0.03), PLANK.darkened(0.35))
	_put(Vector3(1.8, 0.84, 0.02), board, Vector3(0, 0, 0.066), Color(0.13, 0.16, 0.13))
	_write(STATIONS[which][2], board.translated_local(Vector3(0, 0.25, 0.08)), 0.235 if STATIONS[which][2].length() < 15 else 0.2, Color(0.98, 0.95, 0.86))
	_write(STATIONS[which][3], board.translated_local(Vector3(0, 0.03, 0.08)), 0.105, Color(0.72, 0.72, 0.66))
	prices.append(_write("%d SCRAP" % HordeMatch.PERK_PRICES[which][0], board.translated_local(Vector3(0.2, -0.25, 0.08)), 0.23, HAZARD))
	levels.append(_write("0 / %d" % Arsenal.MOST, board.translated_local(Vector3(-0.64, -0.25, 0.08)), 0.17, Color(0.98, 0.95, 0.86)))
	var top := here.translated_local(Vector3(0, 0.425, -0.1))
	match which:
		Arsenal.Perk.AMMO:
			for box: Array in [[-0.5, 0.0, 0.1], [-0.48, 0.24, -0.06], [0.05, 0.0, -0.05]]:
				var can := top * Transform3D(Basis(Vector3.UP, box[2]), Vector3(box[0], box[1], -0.02))
				_put(Vector3(0.46, 0.22, 0.24), can, Vector3(0, 0.11, 0), OLIVE.lightened(0.06))
				_put(Vector3(0.48, 0.03, 0.26), can, Vector3(0, 0.225, 0), OLIVE.darkened(0.2))
				_put(Vector3(0.14, 0.025, 0.05), can, Vector3(0, 0.25, 0), DARK)
			for i in 9:
				_shell(top.translated_local(Vector3(0.42 + (i % 3) * 0.13, 0, -0.14 + (i / 3) * 0.13)), 0.03, 0.17, Color(0.85, 0.65, 0.25), Color(0.7, 0.35, 0.2))
		Arsenal.Perk.TRACERS:
			_put(Vector3(1.3, 0.1, 0.5), top, Vector3(0, 0.05, 0), PLANK.darkened(0.25))
			for i in 6:
				_shell(top.translated_local(Vector3(-0.5 + i * 0.2, 0.1, 0.06 if i % 2 else -0.08)), 0.055, 0.3, Color(0.85, 0.65, 0.25), Color(0.5, 2.5, 0.5))
		Arsenal.Perk.BOOM:
			_put(Vector3(1.3, 0.12, 0.34), top, Vector3(0, 0.06, 0), PLANK.darkened(0.25))
			var lying := top * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(-0.05, 0.28, 0))
			_rod(0.17, 0.75, lying, RED, -1.0, 14)
			_rod(0.17, 0.3, lying.translated_local(Vector3(0, 0.525, 0)), HAZARD, 0.02, 14)
			for i in 4:
				_put(Vector3(0.02, 0.24, 0.16), lying * Transform3D(Basis(Vector3.UP, TAU * i / 4.0 + PI / 4.0), Vector3(0, -0.3, 0)), Vector3(0, 0, 0.22), DARK)
			_rod(0.175, 0.06, lying.translated_local(Vector3(0, 0.2, 0)), PAPER, -1.0, 14)
		Arsenal.Perk.ROCKETS:
			_model(Item.Kind.BAZOOKA, top * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0.0, 0.3, -0.05)), 1.0)
			for x: float in [-0.35, 0.35]:
				_put(Vector3(0.08, 0.2, 0.3), top, Vector3(x, 0.1, -0.05), PLANK.darkened(0.3))
			for i in 3:
				var stood := top.translated_local(Vector3(-0.68 + i * 0.68, 0, 0.18 if i == 1 else 0.05))
				_rod(0.065, 0.36, stood.translated_local(Vector3.UP * 0.18), RED, -1.0, 10)
				_rod(0.065, 0.14, stood.translated_local(Vector3.UP * 0.43), HAZARD, 0.01, 10)
		Arsenal.Perk.MINES:
			for i in 3:
				_model(Item.Kind.MINE, top * Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(-0.5 + i * 0.5, 0.06, 0.02)), 1.15)
		Arsenal.Perk.SENTRIES:
			_rod(0.24, 0.05, top.translated_local(Vector3.UP * 0.025), HAZARD, -1.0, 16)
			_rod(0.05, 0.1, top.translated_local(Vector3.UP * 0.08), STEEL, -1.0, 10)
			_put(Vector3(0.2, 0.07, 0.2), top, Vector3(0, 0.15, 0), HAZARD)
			_model(Item.Kind.TENNIS, top * Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(0, 0.28, 0)), 0.7)
			for x: float in [-0.55, 0.55]:
				_rod(0.13, 0.16, top.translated_local(Vector3(x, 0.08, 0.0)), STEEL, -1.0, 12)
				_rod(0.06, 0.06, top.translated_local(Vector3(x, 0.19, 0.0)), DARK, -1.0, 10)


func _shell(here: Transform3D, radius: float, tall: float, color: Color, tip: Color) -> void:
	_rod(radius, tall * 0.68, here.translated_local(Vector3.UP * tall * 0.34), color, -1.0, 8)
	var end := here.translated_local(Vector3.UP * tall * 0.84)
	if tip.g <= 1.0:
		_rod(radius * 0.85, tall * 0.32, end, tip, radius * 0.2, 8)
		return
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = tip
	_tube(radius * 0.85, tall * 0.32, end, glow, radius * 0.2, 8)


func _model(kind: Item.Kind, place: Transform3D, size: float) -> void:
	var model: Node3D = Item.MODELS[kind].instantiate()
	model.transform = place.scaled_local(Vector3.ONE * size)
	add_child(model)

#endregion

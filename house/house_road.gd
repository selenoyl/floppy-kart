@tool
class_name HouseRoad
extends TrackRoad
## A road that runs over floors and furniture. Where furniture doesn't carry it, piles of things out of the
## cupboard do.

enum { BOOKS, BOXES, BLOCKS }

const PILE_SPACING := 13.0
const LEAST_HEIGHT := 1.0
const ANOTHER_PART := 100.0
## Each kind of thing: how long, how high and how deep at least, and at most.
const SIZES := [
	[Vector3(17, 1.5, 9), Vector3(20.5, 3.2, 12)],
	[Vector3(14, 6, 8), Vector3(18, 10, 10)],
	[Vector3(9, 7, 9), Vector3(9, 7, 9)],
]
const PAINTS: Array[Color] = [
	Color(0.62, 0.17, 0.14), Color(0.16, 0.34, 0.5), Color(0.25, 0.45, 0.28), Color(0.86, 0.62, 0.2), Color(0.42, 0.26, 0.48),
	Color(0.14, 0.42, 0.44), Color(0.8, 0.42, 0.18), Color(0.8, 0.75, 0.62),
]
const PAPER := Color(0.93, 0.89, 0.78)
## What the paint of the house makes of the second coordinate.
const PLAIN := 0.0
const WOOD := 1.0
const CLOTH := 2.0

## The same as left_openings.
@export var right_openings: Array[Vector2] = []
## Where the road needs holding up: from, to, and what with.
@export var piles: Array[Vector3] = []
@export var pile_material: Material

var _dice := RandomNumberGenerator.new()


func _openings_at(side: float) -> Array[Vector2]:
	return openings + (left_openings if side < 0.0 else right_openings)


func _next_slice(distance: float) -> float:
	var next := super(distance)
	for opening in right_openings:
		for stop: float in [opening.x, opening.y]:
			if distance < stop - 0.001 and next > stop:
				next = stop
	return next


## Only where the road has no walls. A bank up to the top of a wall would let people drive in from the floor.
func _add_bank(side: float, outer: float, top: float, in_openings: bool) -> void:
	if in_openings:
		super(side, outer, top, in_openings)


## This place has no lights along its walls.
func _add_lights(_outline: Array[Vector2]) -> void:
	pass


func _add_pillars() -> void:
	_dice.seed = 4
	for stretch in piles:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var distance := stretch.x
		while distance < stretch.y:
			_add_pile(tool, distance, int(stretch.z))
			distance += PILE_SPACING
		var mesh := MeshInstance3D.new()
		mesh.mesh = tool.commit()
		mesh.material_override = pile_material
		_body.add_child(mesh)


## Whether another part of the road goes through under this one.
func _is_over_road(distance: float, point: Vector3) -> bool:
	for i in floori(length / 4.0):
		var other := curve.sample_baked(i * 4.0)
		if absf(i * 4.0 - distance) > ANOTHER_PART and other.y < point.y - 3.0 and (other - point).slide(Vector3.UP).length() < edge * 2.0:
			return true
	return false


func _add_pile(tool: SurfaceTool, distance: float, kind: int) -> void:
	var frame := _frame(distance)
	# Low enough to stay under a road that slopes.
	var reach: float = SIZES[kind][1].z * 0.65
	var lowest := minf(frame.origin.y, minf(_middle_at(distance - reach).y, _middle_at(distance + reach).y))
	var height := lowest - THICKNESS - ground_height
	if height < LEAST_HEIGHT or _is_over_road(distance, frame.origin):
		return
	var middle := Transform3D(Basis(Vector3.UP, frame.basis.get_euler().y), Vector3(frame.origin.x, ground_height, frame.origin.z))
	var top := 0.0
	while top < height - 0.05:
		var size := Vector3(
			_dice.randf_range(SIZES[kind][0].x, SIZES[kind][1].x), _dice.randf_range(SIZES[kind][0].y, SIZES[kind][1].y),
			_dice.randf_range(SIZES[kind][0].z, SIZES[kind][1].z),
		)
		size.y = minf(size.y, height - top)
		var place := middle * Transform3D(Basis(Vector3.UP, _dice.randf_range(-0.12, 0.12)), Vector3(_dice.randf_range(-0.6, 0.6), top + size.y / 2.0, 0.0))
		_add_thing(tool, place, size, kind, PAINTS[_dice.randi() % PAINTS.size()])
		top += size.y
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	# Without gaps, or karts that fell off would get lost under the road.
	shape.shape.size = Vector3(half_width * 2.0 + 3.0, height, PILE_SPACING)
	shape.transform = middle.translated_local(Vector3.UP * height / 2.0)
	_body.add_child(shape)


func _add_thing(tool: SurfaceTool, place: Transform3D, size: Vector3, kind: int, paint: Color) -> void:
	match kind:
		BOOKS:
			_add_box(tool, place, size - Vector3(0.8, 0.2, 0.6), PAPER, 0.95, PLAIN)
			var cover := Vector3(size.x, minf(0.22, size.y * 0.3), size.z)
			for side: float in [-1.0, 1.0]:
				_add_box(tool, place.translated_local(Vector3.UP * side * (size.y - cover.y) / 2.0), cover, paint, 0.7, CLOTH)
			_add_box(tool, place.translated_local(Vector3.BACK * (size.z / 2.0 - 0.1)), Vector3(size.x, size.y, 0.25), paint, 0.7, CLOTH)
		BOXES:
			_add_box(tool, place, size, paint, 0.75, PLAIN)
			_add_box(tool, place, size * Vector3(1.01, 0.3, 1.01), PAPER, 0.75, PLAIN)
		BLOCKS:
			_add_box(tool, place, size, paint, 0.5, WOOD)
			_add_box(tool, place, size * Vector3(0.72, 0.72, 1.02), PAPER, 0.6, WOOD)
			_add_box(tool, place, size * Vector3(1.02, 0.72, 0.72), PAPER, 0.6, WOOD)


func _add_box(tool: SurfaceTool, place: Transform3D, size: Vector3, paint: Color, rough: float, stuff: float) -> void:
	tool.set_color(paint)
	tool.set_uv(Vector2(rough, stuff))
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = way
			var up := Vector3.ZERO
			up[(axis + 1) % 3] = 1.0
			var right := up.cross(out)
			tool.set_normal(place.basis * out)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
				tool.add_vertex(place * ((out + right * corner.x + up * corner.y) * size / 2.0))

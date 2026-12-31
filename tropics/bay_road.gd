@tool
class_name BayRoad
extends TrackRoad
## A road that lies on the island instead of standing over it, and goes out to
## sea on a pier. Where it has no wall, people can drive off onto the sand.

const VERGE := 3.7
const VERGE_DROP := 0.75
const PILES_EVERY := 8.0
const PILE_BOTTOM := -5.0
const PILE_RADIUS := 0.28

## Where the pier is, in meters along the road.
@export var pier := Vector2.ZERO
@export var right_openings: Array[Vector2] = []


func _openings_at(side: float) -> Array[Vector2]:
	return openings + (left_openings if side < 0.0 else right_openings)


func is_on_pier(distance: float) -> bool:
	return distance >= pier.x - 0.001 and distance < pier.y - 0.001


func _next_slice(distance: float) -> float:
	var next := super(distance)
	for opening: Vector2 in right_openings + [pier]:
		for stop: float in [opening.x, opening.y]:
			if distance < stop - 0.001 and next > stop:
				next = stop
	return next


## Torches do that here, see BayShell.
func _add_lights(_outline_: Array[Vector2]) -> void:
	pass


## Slopes down from the sidewalk into the ground, on both sides of the road and
## under its walls. Closed below, since the ground drops away at the lava.
func _add_bank(side: float, _outer: float, _top: float, in_openings: bool) -> void:
	if not in_openings:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var had_any := false
	for i in _slices.size() - 1:
		var has_any := not _is_in_gap(i) and not is_on_pier(_distances[i])
		if has_any != had_any:
			var cut := _corners_of_verge(i, side)
			# Where the verge stops, seen from outside of it.
			if (side > 0.0) == has_any:
				_add_corner(tool, [cut[0], cut[1], cut[2]])
			else:
				_add_corner(tool, [cut[0], cut[2], cut[1]])
		had_any = has_any
		if not has_any:
			continue
		var near := _corners_of_verge(i, side)
		var far := _corners_of_verge(i + 1, side)
		for part: Array in [[0, 1], [1, 2]]:
			var strip: Array[Vector3] = [near[part[0]], far[part[0]], far[part[1]], near[part[1]]]
			if side < 0.0:
				strip = [near[part[1]], far[part[1]], far[part[0]], near[part[0]]]
			_add_piece(tool, i, strip)
	_finish_strip(tool, bank_material, _body)


## At the sidewalk, out on the ground, and below the sidewalk.
func _corners_of_verge(slice: int, side: float) -> Array[Vector3]:
	var size := _size_of_verge(slice, side)
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-0.02, kerb_height - 0.01), Vector2(size.x, -size.y), Vector2(-0.02, -size.y)]:
		corners.append(_slices[slice] * Vector3(side * (edge + corner.x), corner.y, 0.0))
	return corners


## How wide it is, and how far down it goes.
func _size_of_verge(_slice: int, _side: float) -> Vector2:
	return Vector2(VERGE, VERGE_DROP)


func _add_corner(tool: SurfaceTool, corners: Array[Vector3]) -> void:
	tool.set_normal((corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized())
	for corner in corners:
		tool.set_uv(Vector2.ZERO)
		tool.add_vertex(corner)


## The logs the pier stands on, the beams across them, and the sides of its deck.
func _add_pillars() -> void:
	var piles: Array[Transform3D] = []
	var beams: Array[Transform3D] = []
	var count := floori((pier.y - pier.x) / PILES_EVERY)
	for i in count + 1:
		var at := pier.x + 0.5 + i * (pier.y - pier.x - 1.0) / count
		var frame := _frame(at)
		beams.append(frame.translated_local(Vector3(0.0, -THICKNESS - 0.24, 0.0)))
		for side: float in [-1.0, 1.0]:
			var is_bare := is_open(at, side)
			var top := frame * Vector3(side * (edge + (0.34 if is_bare else 0.86)), 0.95 if is_bare else 1.5, 0.0)
			var tall := top.y - PILE_BOTTOM
			piles.append(Transform3D(Basis.from_scale(Vector3(1.0, tall, 1.0)), Vector3(top.x, top.y - tall / 2.0, top.z)))
	var log_ := CylinderMesh.new()
	log_.top_radius = PILE_RADIUS
	log_.bottom_radius = PILE_RADIUS
	log_.height = 1.0
	log_.radial_segments = 9
	log_.rings = 1
	_body.add_child(TreeRoad.many_of(piles, log_, underside_material))
	_body.add_child(TreeRoad.many(beams, Vector3((edge + 1.1) * 2.0, 0.5, 0.5), underside_material))
	for side: float in [-1.0, 1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var outer := edge + WALL_THICKNESS
		for i in _slices.size() - 1:
			if not is_on_pier(_distances[i]) or not is_open(_distances[i], side):
				continue
			for line: Array[Vector2] in [_outline(side, [Vector2(edge, kerb_height), Vector2(outer, kerb_height)]), _outline(side, [Vector2(outer, kerb_height), Vector2(outer, -THICKNESS)])]:
				_add_piece(tool, i, [_corner(i, line[0]), _corner(i + 1, line[0]), _corner(i + 1, line[1]), _corner(i, line[1])])
		_finish_strip(tool, sidewalk_material, _body)

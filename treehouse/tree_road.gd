@tool
class_name TreeRoad
extends TrackRoad
## A road along branches, plank decks and rope bridges. It has no wall unless it
## is told to, and hangs in the air instead of standing on pillars.

enum Kind { BRANCH, DECK, BRIDGE, SLIDE }

## How deep a branch hangs below the road, in the middle of it.
const BRANCH_DEPTH := 8.5
const BRANCH_COLUMNS := 10
## Branches round off over this distance at their ends.
const BLUNT := 14.0
const BRIDGE_SAG := 3.2
## The sides of the slide curl up this far.
const CURL := 2.6
const CURL_EASE := 12.0
const JOISTS_EVERY := 7.0
const POSTS_EVERY := 4.0

## What the road is made of, each as from and to in metres. Everything else is
## plank deck.
@export var branches: Array[Vector2] = []
@export var bridges: Array[Vector2] = []
@export var slide := Vector2.ZERO
## Where there is a rail to stop people from falling out of the tree.
@export var left_rails: Array[Vector2] = []
@export var right_rails: Array[Vector2] = []
@export var bark: Material
## Light rope along the open edges, so that everyone sees where the road ends.
@export var rim: Material


func kind_at(distance: float) -> Kind:
	distance = fposmod(distance, length)
	if _is_in(bridges, distance):
		return Kind.BRIDGE
	if _is_in(branches, distance):
		return Kind.BRANCH
	return Kind.SLIDE if distance >= slide.x and distance < slide.y else Kind.DECK


static func _is_in(stretches: Array[Vector2], distance: float) -> bool:
	return stretches.any(func(stretch: Vector2) -> bool: return distance >= stretch.x - 0.001 and distance < stretch.y - 0.001)


## Open wherever there is no rail.
func is_open(distance: float, side: float, margin := -0.001) -> bool:
	return not _rails_at(side).any(func(rail: Vector2) -> bool: return distance >= rail.x - absf(margin) and distance < rail.y + margin)


func _rails_at(side: float) -> Array[Vector2]:
	return left_rails if side < 0.0 else right_rails


func _next_slice(distance: float) -> float:
	var next := super(distance)
	for stretch: Vector2 in branches + bridges + left_rails + right_rails + [slide]:
		for stop: float in [stretch.x, stretch.y]:
			if distance < stop - 0.001 and next > stop:
				next = stop
	return next


## The bridges have a floor of their own, which moves.
func _is_in_gap(slice: int) -> bool:
	return super(slice) or _is_in(bridges, _distances[slice])


func _rise_at(distance: float) -> float:
	var rise := super(distance)
	for bridge in bridges:
		if distance > bridge.x and distance < bridge.y:
			rise -= BRIDGE_SAG * sin((distance - bridge.x) / (bridge.y - bridge.x) * PI) ** 2.0
	return rise


## How far the sides of the slide are curled up here, from 0 to 1.
func _curl_at(distance: float) -> float:
	return smoothstep(slide.x, slide.x + CURL_EASE, distance) * (1.0 - smoothstep(slide.y - CURL_EASE, slide.y, distance))


func _corner(slice: int, point: Vector2) -> Vector3:
	var corner := super(slice, point)
	var out := absf(point.x) - half_width - KERB_WIDTH
	# Not the bottom, which goes straight across.
	if out > 0.0 and point.y > -0.1:
		corner += _slices[slice].basis.y * minf(out / sidewalk_width, 1.0) * CURL * _curl_at(_distances[slice] if slice < _slices.size() - 1 else 0.0)
	return corner


## No strips of light, no banks of rubble.
func _add_lights(_outline_: Array[Vector2]) -> void:
	pass


func _add_bank(_side: float, _outer: float, _top: float, _in_openings: bool) -> void:
	pass


## What it hangs from, instead of pillars.
func _add_pillars() -> void:
	var outer := edge + WALL_THICKNESS
	for side: float in [-1.0, 1.0]:
		_add_fascia(side, outer)
	for branch in branches:
		_add_branch(branch)
	_add_joists()
	_add_posts()


## Closes the side of the road where no wall does.
func _add_fascia(side: float, outer: float) -> void:
	var line := _outline(side, [Vector2(edge - 0.15, kerb_height), Vector2(edge - 0.1, kerb_height + 0.2), Vector2(outer, kerb_height + 0.2), Vector2(outer, -0.05), Vector2(outer, -THICKNESS)])
	for part: Array in [[range(3), rim], [[3], underside_material]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in _slices.size() - 1:
			if _is_in_gap(i) or not is_open(_distances[i], side):
				continue
			for k: int in part[0]:
				var j := k if side > 0.0 else 3 - k
				_add_piece(tool, i, [_corner(i, line[j]), _corner(i + 1, line[j]), _corner(i + 1, line[j + 1]), _corner(i, line[j + 1])])
		_finish_strip(tool, part[1], _body)


## The round underside of a branch, blunt at both ends.
func _add_branch(stretch: Vector2) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(roundi((stretch.y - stretch.x) / 5.0), 4)
	for i in steps + 1:
		var at := lerpf(stretch.x, stretch.y, float(i) / steps)
		var frame := _frame(at)
		var from_end := minf(at - stretch.x, stretch.y - at)
		var round_off := sqrt(1.0 - (1.0 - clampf(from_end / BLUNT, 0.0, 1.0)) ** 2.0)
		var depth := lerpf(0.55, BRANCH_DEPTH * (1.0 + 0.12 * sin(at * 0.09) + 0.08 * sin(at * 0.23 + 1.0)), round_off)
		for j in BRANCH_COLUMNS + 1:
			var angle := PI * j / BRANCH_COLUMNS
			var lump := 1.0 + 0.07 * sin(at * 0.31 + j * 1.9) * sin(angle) * round_off
			var spot := Vector3(cos(angle) * (edge + 0.1) * lump, kerb_height - 0.02 - sin(angle) * depth * lump, 0.0)
			tool.set_uv(Vector2(j / float(BRANCH_COLUMNS) * 24.0, at))
			tool.set_smooth_group(0)
			tool.add_vertex(frame * spot)
	var row := BRANCH_COLUMNS + 1
	for i in steps:
		for j in BRANCH_COLUMNS:
			var a := i * row + j
			for corner: int in [a, a + row, a + 1, a + 1, a + row, a + row + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	_finish_strip(tool, bark, _body)


## Beams under the decks.
func _add_joists() -> void:
	var places: Array[Transform3D] = []
	for i in floori(length / JOISTS_EVERY):
		var at := (i + 0.5) * JOISTS_EVERY
		if kind_at(at - 1.0) == Kind.DECK and kind_at(at + 1.0) == Kind.DECK and not is_near_jump(at, 0.0):
			places.append(_frame(at).translated_local(Vector3(0.0, -THICKNESS - 0.35, 0.0)))
	_body.add_child(many(places, Vector3((edge + 1.4) * 2.0, 0.7, 0.7), underside_material))
	var beams: Array[Transform3D] = []
	for i in floori(length / 4.0):
		var at := (i + 0.5) * 4.0
		if kind_at(at - 2.0) != Kind.DECK or kind_at(at + 2.0) != Kind.DECK or is_near_jump(at, 2.0):
			continue
		for side: float in [-6.0, 6.0]:
			beams.append(_frame(at).translated_local(Vector3(side, -THICKNESS - 1.15, 0.0)))
	_body.add_child(many(beams, Vector3(0.9, 0.95, 4.3), underside_material))


## Posts along the rails.
func _add_posts() -> void:
	var places: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for rail: Vector2 in _rails_at(side):
			var count := maxi(roundi((rail.y - rail.x) / POSTS_EVERY), 1)
			for i in count + 1:
				var at := lerpf(rail.x + 0.3, rail.y - 0.3, float(i) / count)
				if not is_near_jump(at, 0.0):
					places.append(_frame(at).translated_local(Vector3(side * (edge + 0.3), 0.45 + CURL * _curl_at(at), 0.0)))
	_body.add_child(many(places, Vector3(0.75, 1.95, 0.6), kerb_material))


static func many(places: Array[Transform3D], size: Vector3, material: Material) -> MultiMeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return many_of(places, box, material)


static func many_of(places: Array[Transform3D], mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.mesh = mesh
	made.material_override = material
	made.multimesh.instance_count = places.size()
	for i in places.size():
		made.multimesh.set_instance_transform(i, places[i])
	return made

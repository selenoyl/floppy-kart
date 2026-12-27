@tool
class_name TrackRoad
extends Path3D
## Builds a road along its curve, with sidewalks and walls beside it. Drag the curve's points in the editor
## and the road follows. The race starts at the first point, and the last point
## should sit on top of the first.

const THICKNESS := 0.5
const WALL_THICKNESS := 0.5
const SPACING := 2.0
const PILLAR_SPACING := 16.0

## Banks of rubble outside the walls let karts that flew off drive back on.
const BANK_WIDTH := 3.2
const TALLEST_BANK := 2.6
const KERB_WIDTH := 0.3

## In the corkscrew the road rolls all the way over, around a line this far above
## its middle. It is narrower there, and raised to keep its edges off the floor.
const TWIST_RADIUS := 5.2
const TWIST_LIFT := 2.4
const TWIST_WIDTH := 0.55
## Its walls are this much taller.
const TWIST_WALLS := 1.6
## The lift and narrowing happen over this distance before and after.
const TWIST_APPROACH := 26.0
## Share of the corkscrew spent easing into the roll, and out of it again.
const TWIST_EASE := 0.2
const TWIST_SPACING := 0.5
const TWIST_COLUMNS := 8
## Karts flying this far outside its walls still get pulled back in.
const TWIST_REACH := 2.0
const TWIST_PULL := 4.0
const HOOPS := 7
## The road sweeps up to its ramp height over this distance before a jump.
const RAMP_LENGTH := 14.0
const RAMP_SPACING := 1.0
## Room to get up to speed again before the ramp.
const RUN_UP := 40.0
## Karts stick to surfaces in this group, whichever way up they are.
const STICKY := "sticky"

## From the middle to the kerb.
@export var half_width := 7.5
@export var sidewalk_width := 2.5
@export var kerb_height := 0.14
## Above the sidewalk.
@export var wall_height := 1.0
## Height of the ground around the road.
@export var ground_height := -0.4
## Where the road rolls over, in metres along it. It should be straight there.
@export var corkscrew_from := 0.0
@export var corkscrew_to := 0.0
## Where the curve goes round a loop-the-loop.
@export var loop_from := 0.0
@export var loop_to := 0.0
## Where the walls have gaps in them, from and to, in metres along the road.
@export var openings: Array[Vector2] = []
## The same for only the left wall.
@export var left_openings: Array[Vector2] = []
## A gap in the road to jump over, in metres along it.
@export var jump_from := 0.0
@export var jump_to := 0.0
@export var ramp_height := 2.0
@export var road_material: Material
@export var kerb_material: Material
@export var sidewalk_material: Material
@export var bank_material: Material
@export var wall_material: Material
@export var underside_material: Material
@export var hoop_material: Material
## Lights along the tops of the walls.
@export var led_material: Material

## Things on the road that robots would rather drive around, each as metres
## along, metres to the right of the middle, and half its width.
var nuisances: Array[Vector3] = []
## Whoever else drives here, if there is any traffic. See HighwayTraffic.
var traffic: Node
## Whether something lies across the gap of the jump for now.
var is_bridged := false
var length := 0.0
## From the middle to the wall.
var edge := 0.0

## What stays to the right all the way round the loop.
var _loop_right := Vector3.RIGHT
var _stunts: Array[Vector2] = []
var _known := {}
var _known_at := -1
var _body: StaticBody3D
var _sticky_body: StaticBody3D
## Slices across the road, with the first one repeated at the end, and how far
## along the road each one is.
var _slices: Array[Transform3D] = []
var _distances: Array[float] = []


func _ready() -> void:
	curve_changed.connect(_rebuild)
	_rebuild()


## A spot on the road, facing along it. Distance is from the start line, and
## side is in metres to the right of the middle.
func place_on(distance: float, side := 0.0, height := 0.0) -> Transform3D:
	var frame := _frame(fposmod(distance, length))
	return global_transform * frame.translated_local(Vector3(side * width_share(distance), height, 0.0))


## How far along the road the nearest bit of it is.
## Finding it is slow, and many ask about the same karts, so answers are kept for
## the rest of the step.
func distance_along(point: Vector3) -> float:
	var now := Engine.get_physics_frames()
	if now != _known_at:
		_known_at = now
		_known.clear()
	if point not in _known:
		_known[point] = curve.get_closest_offset(to_local(point))
	return _known[point]


## Whether a point is on the road rather than beside, under or over it.
func has_on_it(point: Vector3) -> bool:
	var distance := distance_along(point)
	var local := _frame(distance).affine_inverse() * to_local(point)
	return absf(local.x) < (edge + WALL_THICKNESS) * width_share(distance) and local.y > -1.0


## How wide the road is here, compared to usual.
func width_share(distance: float) -> float:
	return lerpf(1.0, TWIST_WIDTH, _tightness(fposmod(distance, length)))


## Karts put down inside a stunt or right before the jump would just fall
## off, so this gives a spot in front of it instead. Other distances stay as they
## are.
func before_stunts(distance: float) -> float:
	distance = fposmod(distance, length)
	if has_jump() and distance > jump_from - RAMP_LENGTH - RUN_UP and distance < jump_to + 2.0:
		return jump_from - RAMP_LENGTH - RUN_UP
	for stunt in _stunts:
		if _tightness_of(stunt, distance) > 0.0:
			return stunt.x - TWIST_APPROACH
	return distance


## How far ahead to aim at this speed. Aiming far through a stunt would
## point at road that faces another way.
func look_ahead(distance: float, speed: float) -> float:
	var ahead := 7.0 + speed * 0.45
	return minf(ahead, 11.0) if is_in_stunt(distance) else ahead


## How far a kart must turn, in radians, to follow the road so many metres to
## the right of its middle.
func turn_needed(kart: Kart, side: float) -> float:
	var distance := distance_along(kart.global_position)
	var goal := place_on(distance + look_ahead(distance, kart.linear_velocity.length()), side).origin
	return (-kart.global_basis.z).slide(kart.up).signed_angle_to((goal - kart.global_position).slide(kart.up), kart.up)


func has_jump() -> bool:
	return jump_to > jump_from


## Whether the jump is less than this far ahead, or being jumped.
func is_near_jump(distance: float, ahead: float) -> bool:
	return has_jump() and distance > jump_from - ahead and distance < jump_to


## The corkscrew and the loop, where there are any, each as from and to.
func stunts() -> Array[Vector2]:
	return _stunts


## Where the road is sticky, and may be upside down.
func is_in_stunt(distance: float) -> bool:
	return _tightness(fposmod(distance, length)) > 0.0


## Whether the wall is missing here, on the left for a side below 0.
func is_open(distance: float, side: float, margin := -0.001) -> bool:
	return _openings_at(side).any(func(opening: Vector2) -> bool: return distance >= opening.x - absf(margin) and distance < opening.y + margin)


func _openings_at(side: float) -> Array[Vector2]:
	return openings + left_openings if side < 0.0 else openings


## Which way is up for something flying just over a stunt, or zero for
## anything that isn't.
func up_in_stunt(point: Vector3) -> Vector3:
	var distance := distance_along(point)
	if not is_in_stunt(distance):
		return Vector3.ZERO
	var frame := place_on(distance)
	var local := frame.affine_inverse() * point
	var is_over := absf(local.x) < edge * width_share(distance) + TWIST_REACH and local.y > 0.0 and local.y < TWIST_RADIUS
	return frame.basis.y if is_over else Vector3.ZERO


## Keeps karts that bounce in a stunt from missing the road, which has
## twisted away by the time they come down.
func pull_to_middle(point: Vector3) -> Vector3:
	var frame := place_on(distance_along(point))
	var side := (point - frame.origin).dot(frame.basis.x)
	return frame.basis.x * -side * TWIST_PULL


## 0 on normal road, rising to 1 for the whole corkscrew.
func _lift_at(distance: float) -> float:
	return _tightness_of(Vector2(corkscrew_from, corkscrew_to), distance) if corkscrew_to > corkscrew_from else 0.0


## The same for the corkscrew and the loop, which are both narrow.
func _tightness(distance: float) -> float:
	var most := 0.0
	for stunt in _stunts:
		most = maxf(most, _tightness_of(stunt, distance))
	return most


func _tightness_of(stunt: Vector2, distance: float) -> float:
	var outside := maxf(stunt.x - distance, distance - stunt.y)
	return smoothstep(TWIST_APPROACH, 0.0, maxf(outside, 0.0))


## How far the road has rolled over. Steady in the middle, eased at both ends.
func _roll_at(distance: float) -> float:
	var share := clampf((distance - corkscrew_from) / (corkscrew_to - corkscrew_from), 0.0, 1.0)
	var pace := 1.0 / (1.0 - TWIST_EASE)
	if share < TWIST_EASE:
		return TAU * pace * share * share / (2.0 * TWIST_EASE)
	if share > 1.0 - TWIST_EASE:
		return TAU * (1.0 - pace * (1.0 - share) * (1.0 - share) / (2.0 * TWIST_EASE))
	return TAU * pace * (share - TWIST_EASE / 2.0)


## The ramp before the jump. Over the gap it sinks back to normal.
func _rise_at(distance: float) -> float:
	if not has_jump():
		return 0.0
	if distance <= jump_from:
		var share := clampf(1.0 - (jump_from - distance) / RAMP_LENGTH, 0.0, 1.0)
		return ramp_height * share * share
	return ramp_height * clampf(1.0 - (distance - jump_from) / (jump_to - jump_from), 0.0, 1.0)


func _middle_at(distance: float) -> Vector3:
	return curve.sample_baked(fposmod(distance, length), true) + Vector3.UP * _rise_at(distance)


func _frame(distance: float) -> Transform3D:
	var from := distance - 0.5
	var to := distance + 0.5
	# The ends of the gap face the way their road goes.
	if has_jump() and from < jump_from and distance <= jump_from:
		to = minf(to, jump_from)
	elif has_jump() and distance >= jump_to:
		from = maxf(from, minf(jump_to, distance - 0.01))
	var way := (_middle_at(to) - _middle_at(from)).normalized()
	if loop_to > loop_from and distance > loop_from and distance < loop_to:
		var above := _loop_right.cross(way).normalized()
		return Transform3D(Basis(way.cross(above), above, -way), _middle_at(distance))
	var frame := Transform3D(Basis.looking_at(way), _middle_at(distance))
	var lift := _lift_at(distance)
	if lift > 0.0:
		var middle := frame.origin + Vector3.UP * (TWIST_LIFT * lift + TWIST_RADIUS)
		frame.basis = frame.basis * Basis(Vector3.FORWARD, _roll_at(distance))
		frame.origin = middle - frame.basis.y * TWIST_RADIUS
	return frame


func _rebuild() -> void:
	if curve == null or curve.point_count < 3:
		return
	length = curve.get_baked_length()
	_known.clear()
	_stunts.clear()
	if corkscrew_to > corkscrew_from:
		_stunts.append(Vector2(corkscrew_from, corkscrew_to))
	if loop_to > loop_from:
		_stunts.append(Vector2(loop_from, loop_to))
		_loop_right = (curve.sample_baked(loop_from) - curve.sample_baked(loop_from - 1.0)).cross(Vector3.UP).normalized()
	if _body:
		_body.queue_free()
		_sticky_body.queue_free()
	_body = _new_body()
	_sticky_body = _new_body()
	_sticky_body.add_to_group(STICKY)
	edge = half_width + sidewalk_width
	var outer := edge + WALL_THICKNESS
	var top := kerb_height + wall_height
	_slices.clear()
	_distances.clear()
	var distance := 0.0
	while distance < length - 0.1:
		_add_slice(distance)
		distance = _next_slice(distance)
	_slices.append(_slices[0])
	_distances.append(length)
	_add_strip([Vector2(-half_width, 0.0), Vector2(half_width, 0.0)], road_material, true)
	for side: float in [-1.0, 1.0]:
		var kerb := half_width + KERB_WIDTH
		_add_strip(_outline(side, [Vector2(half_width, 0.0), Vector2(kerb, kerb_height)]), kerb_material, true)
		_add_strip(_outline(side, [Vector2(kerb, kerb_height), Vector2(edge, kerb_height)]), sidewalk_material, true)
		_add_strip(_outline(side, [
			Vector2(edge, kerb_height), Vector2(edge, top), Vector2(outer, top), Vector2(outer, -THICKNESS),
		]), wall_material, false, true)
		_add_wall_ends(side, outer, top)
		var inside := edge - 0.03
		_add_lights(_outline(side, [Vector2(inside, top - 0.2), Vector2(inside, top - 0.08)]))
		_add_bank(side, outer, top, false)
		_add_bank(side, edge, kerb_height, true)
	_add_strip([Vector2(outer, -THICKNESS), Vector2(-outer, -THICKNESS)], underside_material)
	_add_ends(outer, top)
	_add_pillars()
	_add_hoops()


## Slices are close together where the road bends most, with one right at each
## end of the ramp and the gap.
func _next_slice(distance: float) -> float:
	var next := distance + SPACING
	if _tightness(distance) > 0.0:
		next = distance + TWIST_SPACING
	elif is_near_jump(distance, RAMP_LENGTH + 0.1):
		next = distance + RAMP_SPACING
	if has_jump():
		for stop: float in [jump_from - RAMP_LENGTH, jump_from, jump_to]:
			if distance < stop - 0.001 and next > stop:
				next = stop
	for opening in openings + left_openings:
		for stop: float in [opening.x, opening.y]:
			if distance < stop - 0.001 and next > stop:
				next = stop
	return next


func _is_in_gap(slice: int) -> bool:
	return has_jump() and _distances[slice] >= jump_from - 0.001 and _distances[slice] < jump_to - 0.001


## Closes the walls where they stop and start again. Those at the jump are done by
## _add_ends.
func _add_wall_ends(side: float, outer: float, top: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := _slices.size() - 2
	var has_any := false
	var had_wall := _has_wall(last, side)
	for i in last + 1:
		var has_wall := _has_wall(i, side)
		var is_at_jump := has_jump() and minf(absf(_distances[i] - jump_from), absf(_distances[i] - jump_to)) < 0.01
		if has_wall != had_wall and not is_at_jump:
			# Seen from the gap, from left to right.
			var way := 1.0 if had_wall else -1.0
			var sides := [side * outer, side * edge] if side * way > 0.0 else [side * edge, side * outer]
			# Painted like the last bit of the wall it closes.
			var paint := _distances[i] - way * WALL_THICKNESS
			_add_piece(tool, i, [
				_corner(i, Vector2(sides[0], -THICKNESS)), _corner(i, Vector2(sides[0], top)),
				_corner(i, Vector2(sides[1], top)), _corner(i, Vector2(sides[1], -THICKNESS)),
			], 0.0, 1.0, Vector2(paint - 0.2, paint + 0.2))
			has_any = true
		had_wall = has_wall
	if has_any:
		_finish_strip(tool, wall_material, _body)


func _has_wall(slice: int, side: float) -> bool:
	return not _is_in_gap(slice) and not is_open(_distances[slice], side)


## Closes the cut ends of the road at the jump, with a strip of lights on each.
func _add_ends(outer: float, top: float) -> void:
	if not has_jump():
		return
	var face := SurfaceTool.new()
	var lights := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: float in [jump_from, jump_to]:
		var frame := _frame(at)
		var way := 1.0 if at == jump_from else -1.0
		var add := func(tool: SurfaceTool, left: float, right: float, low: float, high: float, out: float) -> void:
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(right, low), Vector2(right, high), Vector2(left, high), Vector2(left, low)]:
				corners.append(frame * Vector3(corner.x * way, corner.y, -out * way))
			_add_piece(tool, 0, corners)
		add.call(face, -outer, outer, -THICKNESS, 0.0, 0.0)
		add.call(face, -outer, -half_width, 0.0, kerb_height, 0.0)
		add.call(face, half_width, outer, 0.0, kerb_height, 0.0)
		add.call(face, -outer, -edge, kerb_height, top, 0.0)
		add.call(face, edge, outer, kerb_height, top, 0.0)
		add.call(lights, -outer, outer, -0.32, -0.12, 0.03)
	_finish_strip(face, underside_material, _body)
	var mesh := MeshInstance3D.new()
	mesh.mesh = lights.commit()
	mesh.material_override = led_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(mesh)


func _new_body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.physics_material_override = PhysicsMaterial.new()
	# Karts should slide along the walls, not stick to them.
	body.physics_material_override.friction = 0.1
	add_child(body)
	return body


func _add_slice(distance: float) -> void:
	var slice := _frame(distance)
	slice.basis.x *= width_share(distance)
	_slices.append(slice)
	_distances.append(distance)


## An outline for the right side, or its mirror image. Outlines run from left to
## right, so that they face outwards.
func _outline(side: float, points: Array[Vector2]) -> Array[Vector2]:
	if side > 0.0:
		return points
	var mirrored: Array[Vector2] = []
	for point in points:
		mirrored.push_front(Vector2(-point.x, point.y))
	return mirrored


## Pulls an outline along the whole road. Where the road twists it is cut into
## columns, because big twisted squares would be bumpy.
func _add_strip(outline: Array[Vector2], material: Material, is_driven_on := false, is_wall := false) -> void:
	var plain := SurfaceTool.new()
	var sticky := SurfaceTool.new()
	plain.begin(Mesh.PRIMITIVE_TRIANGLES)
	sticky.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_sticky := false
	for i in _slices.size() - 1:
		if _is_in_gap(i) or is_wall and is_open(_distances[i], outline[0].x):
			continue
		var is_twisted := is_in_stunt(_distances[i])
		has_sticky = has_sticky or is_twisted and is_driven_on
		var columns := TWIST_COLUMNS if is_twisted and is_driven_on else 1
		for side in outline.size() - 1:
			for column in columns:
				var left := float(column) / columns
				var right := float(column + 1) / columns
				var a2 := outline[side].lerp(outline[side + 1], left)
				var b2 := outline[side].lerp(outline[side + 1], right)
				_add_piece(
					sticky if is_twisted and is_driven_on else plain, i,
					[_corner(i, a2), _corner(i + 1, a2), _corner(i + 1, b2), _corner(i, b2)], left, right,
				)
	_finish_strip(plain, material, _body)
	if has_sticky:
		_finish_strip(sticky, material, _sticky_body)


## A point of an outline on a slice. Stunts have almost no kerb, because
## leaning karts would catch on it, and taller walls.
func _corner(slice: int, point: Vector2) -> Vector3:
	var lift := _tightness(_distances[slice] if slice < _slices.size() - 1 else 0.0)
	var kerb := clampf(point.y, 0.0, kerb_height)
	var height := point.y - kerb + kerb * (1.0 - 0.9 * lift)
	if point.y > kerb_height:
		height += (point.y - kerb_height) * (TWIST_WALLS - 1.0) * lift
	return _slices[slice] * Vector3(point.x, height, 0.0)


func _add_lights(outline: Array[Vector2]) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _slices.size() - 1:
		if _is_in_gap(i) or is_open(_distances[i], outline[0].x):
			continue
		_add_piece(tool, i, [
			_corner(i, outline[0]), _corner(i + 1, outline[0]), _corner(i + 1, outline[1]), _corner(i, outline[1]),
		])
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = led_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(mesh)


func _add_piece(tool: SurfaceTool, slice: int, corners: Array[Vector3], left := 0.0, right := 1.0, along := Vector2(_distances[slice], _distances[slice + 1])) -> void:
	var from := along.x
	var to := along.y
	var spots: Array[Vector2] = [Vector2(left, from), Vector2(left, to), Vector2(right, to), Vector2(right, from)]
	tool.set_normal((corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized() * -1.0)
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(spots[corner])
		tool.add_vertex(corners[corner])


## Slopes from the top of the wall down to the ground, where the road is low and
## nothing else is in the way. Where the wall has openings they start at the
## sidewalk instead, so that karts can drive off and back on.
func _add_bank(side: float, outer: float, top: float, in_openings: bool) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var feet: Array[Vector3] = []
	var fits: Array[bool] = []
	for i in _slices.size():
		var foot := _slices[i] * Vector3(side * (outer + BANK_WIDTH), 0.0, 0.0)
		foot.y = ground_height
		feet.append(foot)
		var is_low := _slices[i].origin.y + top - ground_height < TALLEST_BANK
		# The closest road to the foot has to be this bit of it.
		var closest := curve.get_closest_point(Vector3(foot.x, _slices[i].origin.y, foot.z))
		is_low = is_low and not (loop_to > loop_from and _tightness_of(Vector2(loop_from, loop_to), _distances[i]) > 0.0)
		is_low = is_low and _openings_at(side).any(_is_at.bind(_distances[i], 0.01)) if in_openings else is_low and not _openings_at(side).any(_is_at.bind(_distances[i], -0.01))
		fits.append(is_low and closest.distance_to(_slices[i].origin) < 3.0)
	for i in _slices.size() - 1:
		if fits[i] != fits[i + 1]:
			var at := i if fits[i] else i + 1
			if fits[maxi(at - 1, 0)] or fits[mini(at + 1, fits.size() - 1)]:
				_close_bank(tool, _slices[at] * Vector3(side * outer, top, 0.0), feet[at])
		if not (fits[i] and fits[i + 1]):
			continue
		var near := _slices[i] * Vector3(side * outer, top, 0.0)
		var far := _slices[i + 1] * Vector3(side * outer, top, 0.0)
		if side > 0.0:
			_add_piece(tool, i, [near, far, feet[i + 1], feet[i]])
		else:
			_add_piece(tool, i, [feet[i], feet[i + 1], far, near])
		# The back, which shows wherever the road is off the ground.
		var low_near := Vector3(near.x, ground_height, near.z)
		var low_far := Vector3(far.x, ground_height, far.z)
		_add_piece(tool, i, [near, far, low_far, low_near])
		_add_piece(tool, i, [low_near, low_far, far, near])
	if fits.has(true):
		_finish_strip(tool, bank_material, _body)


static func _is_at(opening: Vector2, distance: float, margin: float) -> bool:
	return distance > opening.x - margin and distance < opening.y + margin


## A wall under the end of a bank, seen from both sides.
func _close_bank(tool: SurfaceTool, top: Vector3, foot: Vector3) -> void:
	var under := Vector3(top.x, ground_height, top.z)
	var normal := (foot - top).cross(under - top).normalized()
	for corners: Array in [[top, foot, under, -normal], [top, under, foot, normal]]:
		tool.set_normal(corners[3])
		for corner: Vector3 in corners.slice(0, 3):
			tool.set_uv(Vector2.ZERO)
			tool.add_vertex(corner)


func _finish_strip(tool: SurfaceTool, material: Material, body: StaticBody3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	body.add_child(shape)


## Holds up the raised parts, without blocking any road underneath.
func _add_pillars() -> void:
	var ground := INF
	for i in curve.point_count:
		ground = minf(ground, curve.get_point_position(i).y)
	for i in floori(length / PILLAR_SPACING):
		var frame := _frame(i * PILLAR_SPACING)
		var height := frame.origin.y - THICKNESS - ground + 1.0
		if height < 2.5 or is_in_stunt(i * PILLAR_SPACING) or _is_road_below(frame.origin) or is_near_jump(i * PILLAR_SPACING, RAMP_LENGTH):
			continue
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.mesh.size = Vector3(half_width, height, 1.2)
		mesh.material_override = underside_material
		mesh.position = frame.origin + Vector3.DOWN * (THICKNESS + height / 2.0)
		mesh.rotation.y = frame.basis.get_euler().y
		_body.add_child(mesh)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = mesh.mesh.size
		shape.transform = mesh.transform
		_body.add_child(shape)


## Big rings standing around the corkscrew, which seem to hold it up.
func _add_hoops() -> void:
	if corkscrew_to <= corkscrew_from:
		return
	var ring := TorusMesh.new()
	ring.inner_radius = TWIST_RADIUS + 3.4
	ring.outer_radius = ring.inner_radius + 0.7
	ring.rings = 40
	ring.ring_segments = 8
	for i in HOOPS:
		var distance := lerpf(corkscrew_from, corkscrew_to, i / (HOOPS - 1.0))
		var frame := _frame(distance)
		var hoop := MeshInstance3D.new()
		hoop.mesh = ring
		hoop.material_override = hoop_material
		hoop.transform = Transform3D(frame.basis * Basis(Vector3.RIGHT, PI / 2.0), frame.origin + frame.basis.y * TWIST_RADIUS)
		_body.add_child(hoop)


func _is_road_below(point: Vector3) -> bool:
	for i in floori(length / 4.0):
		var other := curve.sample_baked(i * 4.0)
		if other.y < point.y - 3.0 and Vector2(other.x - point.x, other.z - point.z).length() < edge * 2.2:
			return true
	return false

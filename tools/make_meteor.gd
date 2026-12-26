extends SceneTree
## Shapes the meteor of the space level around its road and saves it, so that
## every PC has exactly the same one. gen_space.py makes the road first.
## Run: godot --headless --path . -s tools/make_meteor.gd

const SIDES := 176
const TOP_ROWS := 27
const FLANK_ROWS := 17
const PIT := 86.0
const PIT_FLOOR := 32.0
const FLOOR_Y := 40.0
const RIM_Y := 72.5
const BOTTOM_Y := -92.0
const UNDER_ROAD := 0.75
const HEIGHTS := 160
const CELL := 1.5
const CUT := 13.5
const CUT_EASE := 9.0
## Bowls that other rocks left: x, z, how wide and how deep.
const BOWLS: Array[Vector4] = [Vector4(-20, -96, 11, 4), Vector4(62, -78, 9, 3), Vector4(98, 8, 12, 4), Vector4(70, 72, 10, 3.5), Vector4(4, 99, 9, 3), Vector4(-62, 82, 12, 4), Vector4(-96, 34, 9, 3)]

var _road: Curve3D = load("res://space/road.tres")
var _info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/levels/space_road.json"))
var _noise := FastNoiseLite.new()
## The stretches of road that lie on the rock, flattened, to look up quickly.
var _stretches: Array[Curve3D] = []


func _initialize() -> void:
	_noise.seed = 5
	_noise.frequency = 0.021
	_noise.fractal_octaves = 3
	for part: Array in _info.on_rock:
		var line := Curve3D.new()
		var at: float = part[0]
		while at <= part[1]:
			line.add_point(_road.sample_baked(at, true) * Vector3(1, 0, 1))
			at += 3.0
		_stretches.append(line)
	var spots := PackedVector3Array()
	for row in TOP_ROWS:
		for side in SIDES:
			spots.append(_on_top(float(row) / (TOP_ROWS - 1), TAU * side / SIDES))
	for row in range(1, FLANK_ROWS + 1):
		for side in SIDES:
			spots.append(_on_flank(float(row) / FLANK_ROWS, TAU * side / SIDES))
	var order := PackedInt32Array()
	for row in TOP_ROWS + FLANK_ROWS - 1:
		for side in SIDES:
			var a := row * SIDES + side
			var b := row * SIDES + (side + 1) % SIDES
			for corners: Array in [[a, b + SIDES, b], [a, a + SIDES, b + SIDES]]:
				var middle := (spots[corners[0]] + spots[corners[1]] + spots[corners[2]]) / 3.0
				if not _is_in_tunnel(middle):
					order.append_array(corners)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = _normals(spots, order)
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	print("meteor: %d triangles, error %d" % [order.size() / 3.0, ResourceSaver.save(mesh, "res://space/meteor.res", ResourceSaver.FLAG_COMPRESS)])
	var along: float = _info.tunnel[0] - 12.0
	while along < _info.tunnel[1] + 40.0:
		var at := _road.sample_baked(along, true)
		var angle := atan2(at.z, at.x)
		print("  %.0f m: %.1f from the middle, ground at %.1f, side of the rock at %.1f" % [along, Vector2(at.x, at.z).length(), _natural(at.x, at.z), _flank_reach(at.y, angle)])
		along += 6.0
	_make_boulders()
	_note_heights(mesh.generate_triangle_mesh())
	quit()


## So that gen_space.py knows where the ground is.
func _note_heights(mesh: TriangleMesh) -> void:
	var heights := []
	for j in HEIGHTS:
		for i in HEIGHTS:
			var from := Vector3((i - HEIGHTS / 2.0) * CELL, 200.0, (j - HEIGHTS / 2.0) * CELL)
			var hit := mesh.intersect_ray(from, Vector3.DOWN)
			heights.append(snappedf(hit.position.y, 0.01) if hit else -100.0)
	FileAccess.open("res://tools/levels/space_heights.json", FileAccess.WRITE).store_string(JSON.stringify({n = HEIGHTS, cell = CELL, y = heights}))


## Three shapes of loose rock, one meter in radius.
func _make_boulders() -> void:
	for number in 3:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 9 + number
		ball.rings = 5 + number
		var arrays := ball.get_mesh_arrays()
		var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in spots.size():
			var lump := _noise.get_noise_3dv(spots[i] * 34.0 + Vector3.ONE * number * 90.0)
			spots[i] *= Vector3(1.0, 0.8, 0.9) * (1.0 + lump * 0.75)
		arrays[Mesh.ARRAY_VERTEX] = spots
		var kept := []
		kept.resize(Mesh.ARRAY_MAX)
		for part: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			kept[part] = arrays[part]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept)
		ResourceSaver.save(mesh, "res://space/boulder%d.res" % number, ResourceSaver.FLAG_COMPRESS)


func _rim(angle: float) -> float:
	return 106.0 + 7.0 * _noise.get_noise_2d(cos(angle) * 40.0, sin(angle) * 40.0)


func _on_top(share: float, angle: float) -> Vector3:
	# More rows where the road and the pit wall are.
	var reach := _rim(angle) * pow(share, 0.72)
	var x := cos(angle) * reach
	var z := sin(angle) * reach
	return Vector3(x, _carved(x, z, _natural(x, z)), z)


func _natural(x: float, z: float) -> float:
	var reach := Vector2(x, z).length()
	var pit := PIT + 7.0 * _noise.get_noise_2d(x * 0.6 + 300.0, z * 0.6)
	var up := clampf((reach - PIT_FLOOR) / (pit - PIT_FLOOR), 0.0, 1.0)
	# Dug out in steps.
	var steps := up * 4.0
	up = lerpf(up, (floorf(steps) + smoothstep(0.35, 0.95, fposmod(steps, 1.0))) / 4.0, 0.8)
	var y := lerpf(FLOOR_Y, RIM_Y, up) + 2.2 * _noise.get_noise_2d(x * 1.7, z * 1.7) * (0.4 + up)
	if reach > pit:
		y += 5.0 * _noise.get_noise_2d(x * 1.1 + 70.0, z * 1.1) - pow(maxf(reach - 96.0, 0.0) / 11.0, 2.0) * 2.5
	for bowl in BOWLS:
		var away := Vector2(x - bowl.x, z - bowl.y).length() / bowl.z
		if away < 1.35:
			y += bowl.w * (0.35 * smoothstep(1.35, 1.0, away) if away > 1.0 else away * away * 1.35 - 1.0)
	return y


## Makes way for the road, or room for it to lie on.
func _carved(x: float, z: float, natural: float) -> float:
	var y := natural
	for i in _stretches.size():
		var line := _stretches[i]
		var offset := line.get_closest_offset(Vector3(x, 0, z))
		var away := line.sample_baked(offset).distance_to(Vector3(x, 0, z))
		if away > CUT + CUT_EASE:
			continue
		var part: Array = _info.on_rock[i]
		var road := _road.sample_baked(lerpf(part[0], part[1], offset / line.get_baked_length()), true).y - UNDER_ROAD
		var share := smoothstep(CUT + CUT_EASE, CUT, away)
		# Where the road is far above the ground, it is a bridge.
		if road > y:
			share *= smoothstep(11.0, 5.0, road - y)
		y = lerpf(y, road, share)
	return y


## How far out the side of the rock is at this height.
func _flank_reach(y: float, angle: float) -> float:
	var share := clampf((RIM_Y - y) / (RIM_Y - BOTTOM_Y), 0.0, 1.0)
	var round_ := pow(maxf(1.0 - pow(share, 1.7), 0.0), 0.62) * (1.0 + 0.1 * sin(minf(share / 0.42, 1.0) * PI))
	var lumps := 11.0 * _noise.get_noise_3d(cos(angle) * 75.0, y * 0.9, sin(angle) * 75.0)
	return maxf(_rim(angle) * round_ + lumps * smoothstep(0.0, 0.1, share) * minf((1.0 - share) * 3.0, 1.0), 0.0)


func _on_flank(share: float, angle: float) -> Vector3:
	var edge := _on_top(1.0, angle)
	var y := lerpf(edge.y, BOTTOM_Y, pow(share, 1.15))
	var reach := _flank_reach(y, angle)
	reach = lerpf(Vector2(edge.x, edge.z).length(), reach, smoothstep(0.0, 0.12, share))
	return Vector3(cos(angle) * reach, y, sin(angle) * reach)


func _is_in_tunnel(point: Vector3) -> bool:
	var along := _road.get_closest_offset(point)
	if along < _info.tunnel[0] - 3.0 or along > _info.tunnel[1] + 3.0:
		return false
	var at := _road.sample_baked(along, true)
	var up := point.y - at.y
	return Vector2(point.x - at.x, point.z - at.z).length() < 12.5 and up > -0.6 and up < 10.0


func _normals(spots: PackedVector3Array, order: PackedInt32Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(spots.size())
	for i in range(0, order.size(), 3):
		var normal := (spots[order[i + 2]] - spots[order[i]]).cross(spots[order[i + 1]] - spots[order[i]])
		for j in 3:
			normals[order[i + j]] += normal
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 0.0 else Vector3.UP
	return normals

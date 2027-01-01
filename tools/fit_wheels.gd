extends SceneTree
## Measures how far out every set of wheels has to sit on every kart to stay
## clear of its bodywork, steering included, and writes that into karts/stats.
## Wheels on a bare stick look silly, so sets that need too much room get smaller.
## Rods that hold the wheels may touch them. Run after changing a body or a set:
## godot --headless --path . --fixed-fps 60 -s tools/fit_wheels.gd
## Add "-- check" to only look.

const RODS := ["Arm", "Strut", "Spring", "Rod", "Axle"]
const MOST := 0.42
const STEP := 0.01
## A set may sit this much further out than the ordinary one, and wide ones a
## little more.
const ROOM := 0.09
const SMALLEST := 0.7
## The front and the back never differ by more.
const APART := 0.08


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var is_check := "check" in OS.get_cmdline_user_args()
	load("res://menu/settings.gd").keeps_changes = false
	var level: Node = load("res://levels/test_box.tscn").instantiate()
	root.add_child(level)
	for i in 20:
		await physics_frame
	var kart: Node = level.first_kart()
	var wheels: Script = load("res://karts/wheels.gd")
	var faults := 0
	for file in DirAccess.get_files_at("res://karts/stats"):
		var stats: Resource = load("res://karts/stats/" + file)
		if stats.size != 1.0 or stats.has_treads or stats.is_fixed or stats.floats or stats.flies:
			continue
		kart.stats = stats
		kart.place_at(Vector3(0, 1.0, 0), 0.0)
		var room := PackedFloat32Array()
		room.resize((wheels.SETS.size() + 1) * 2)
		var sizes := PackedFloat32Array()
		var sets: int = wheels.SETS.size() + 1
		var points := {}
		for which in wheels.SETS.size() + 1:
			kart._change_wheels(which)
			for i in 40:
				await physics_frame
			if points.is_empty():
				points = _points(stats, kart)
			var at: Array[Vector3] = []
			for pair in 2:
				var ray: Node3D = kart._wheels[pair * 2]
				at.append(ray.position + ray.get_node("Visual").position * Vector3(0, 1, 1))
			var size := 1.0
			if is_check and which < stats.wheel_sizes.size():
				size = stats.wheel_sizes[which]
			var needs := _needs(points.values(), at, wheels.radius(which) * size, wheels.width(which) * size)
			while which and not is_check and size > SMALLEST + 0.001 and range(2).any(func(pair: int) -> bool: return needs[pair] > room[pair * sets] + ROOM + maxf(wheels.width(which) * size - wheels.ORDINARY_WIDTH, 0.0) / 4.0 + 0.001):
				size -= 0.02
				needs = _needs(points.values(), at, wheels.radius(which) * size, wheels.width(which) * size)
			if not is_check and which:
				var gap: float = (needs[0] - room[0]) - (needs[1] - room[sets])
				needs[1] += maxf(gap - APART, 0.0)
				needs[0] += maxf(-gap - APART, 0.0)
			sizes.append(snappedf(size, 0.01))
			for pair in 2:
				room[which + pair * sets] = snappedf(needs[pair], 0.01)
				if needs[pair] > MOST - STEP / 2.0:
					print("  %s with %s: no room" % [file, wheels.SETS[which - 1][0]])
		if is_check:
			for i in room.size():
				if i >= stats.wheel_room.size() or room[i] > stats.wheel_room[i] + 0.011:
					faults += 1
					print("  FAIL %s: wheels %d cut into the body" % [file, i % sets])
				elif stats.wheel_room[i] > stats.wheel_room[i - i % sets] + 0.2:
					faults += 1
					print("  FAIL %s: wheels %d stick way out" % [file, i % sets])
			continue
		print(file, " ", room, " ", sizes)
		var path := "res://karts/stats/" + file
		var text := FileAccess.get_file_as_string(path)
		var lines := Array(text.strip_edges().split("\n")).filter(func(line: String) -> bool: return not line.begins_with("wheel_room") and not line.begins_with("wheel_sizes"))
		for list: Array in [["wheel_room", room], ["wheel_sizes", sizes]]:
			lines.append("%s = PackedFloat32Array(%s)" % [list[0], ", ".join(Array(list[1]).map(func(value: float) -> String: return String.num(value, 2)))])
		FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	print("%d failure(s)" % faults)
	quit(faults)


## How far out the front and the back have to be.
func _needs(points: Array, at: Array[Vector3], radius: float, width: float) -> Array[float]:
	var needs: Array[float] = [0.0, 0.0]
	for pair in 2:
		for angle: float in ([0.0, 0.25, 0.5, -0.25, -0.5] if pair == 0 else [0.0]):
			while needs[pair] < MOST and _touches(points, Transform3D(Basis(Vector3.UP, angle), at[pair] + Vector3.LEFT * needs[pair]), radius - 0.02, width / 2.0):
				needs[pair] += STEP
	return needs


## Points all over the body, close together, on the left side.
func _points(stats: Resource, kart: Node) -> Dictionary:
	var found := {}
	var body: Node3D = stats.body_scene.instantiate()
	body.transform = kart._body.transform
	kart.add_child(body)
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or RODS.any(func(rod: String) -> bool: return part.name.begins_with(rod)):
			continue
		var into: Transform3D = kart.global_transform.affine_inverse() * part.global_transform
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := into * faces[i]
			var b := into * faces[i + 1]
			var c := into * faces[i + 2]
			var steps := clampi(ceili(maxf(maxf(a.distance_to(b), b.distance_to(c)), a.distance_to(c)) / 0.035), 1, 50)
			for j in steps + 1:
				for k in steps + 1 - j:
					var point := (a * j + b * k + c * (steps - j - k)) / steps
					if point.x < -0.2 and point.y < 0.6:
						found[Vector3i((point * 40.0).round())] = point
	body.free()
	return found


func _touches(points: Array, wheel: Transform3D, radius: float, half_width: float) -> bool:
	var into := wheel.affine_inverse()
	for point: Vector3 in points:
		var at := into * point
		if absf(at.x) < half_width:
			var off := Vector2(at.y, at.z).length_squared()
			if off < radius * radius and off > 0.01:
				return true
	return false

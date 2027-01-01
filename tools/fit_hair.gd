extends SceneTree
## Finds out how much room there is for hair under every hat (UnderHats), and
## then looks whether any hairstyle still comes through any hat.
## Run: godot --headless --path . -s tools/fit_hair.gd, and with "-- check" to
## only look.

## Hair stays this far under a hat.
const SKIN := 0.007
## How many cells next to a hat are as tight as under it, and how much more room
## there is for each metre further away.
const TIGHT := 3
const SLOPE := 1.5
## What may stick out without anyone seeing it.
const ALLOWED := 0.004
const HEAD := 0.2
## Next to a hat, hair lies at least this far above the skin.
const OVER_SKIN := 0.008

var _bad := 0


func _initialize() -> void:
	var outfit := load("res://outfits/outfit.gd")
	var hats: Array = outfit.THINGS[0]
	if "check" not in OS.get_cmdline_user_args():
		var all := PackedByteArray()
		for hat: Array in hats:
			all.append_array(_room_under(load("res://outfits/%s.res" % hat[0]), hat[0] in outfit.GONE))
		ResourceSaver.save(Image.create_from_data(UnderHats.AROUND, UnderHats.DOWN * hats.size(), false, Image.FORMAT_L8, all), UnderHats.FILE, ResourceSaver.FLAG_COMPRESS)
		print("measured %d hats" % hats.size())
		UnderHats._rooms = all
	for i in hats.size():
		if hats[i][0] in outfit.GONE:
			continue
		var hat := (load("res://outfits/%s.res" % hats[i][0]) as Mesh).generate_triangle_mesh()
		for hair: Array in outfit.THINGS[1]:
			_look(hats[i][0], hat, i + 1, hair[0])
	print("%s: %d hats with %d hairstyles, %d come through" % ["ok" if _bad == 0 else "FAIL", hats.size() - outfit.GONE.size(), outfit.THINGS[1].size(), _bad])
	quit(0 if _bad == 0 else 1)


func _way(x: float, y: float) -> Vector3:
	var around := x / UnderHats.AROUND * TAU
	var down := y / UnderHats.DOWN * PI
	return Vector3(sin(around) * sin(down), cos(down), cos(around) * sin(down))


func _room_under(mesh: Mesh, is_gone: bool) -> PackedByteArray:
	var wide := UnderHats.AROUND
	var high := UnderHats.DOWN
	var hat := mesh.generate_triangle_mesh()
	var room := PackedFloat32Array()
	room.resize(wide * high)
	room.fill(9.0)
	if not is_gone:
		for y in high:
			for x in wide:
				for i in 9:
					var hit := hat.intersect_ray(UnderHats.MIDDLE, _way(x + 0.17 + 0.33 * (i % 3), y + 0.17 + 0.33 * floorf(i / 3.0)))
					if hit:
						room[y * wide + x] = minf(room[y * wide + x], UnderHats.MIDDLE.distance_to(hit.position) - SKIN)
		for again in TIGHT + 18:
			var was := room.duplicate()
			for y in high:
				var step := PI / high
				var side := maxf(TAU / wide * sin((y + 0.5) / high * PI), 0.004)
				for i in 8:
					var dx: int = [-1, 1, 0, 0, -1, 1, -1, 1][i]
					var dy: int = [0, 0, -1, 1, -1, -1, 1, 1][i]
					if y + dy < 0 or y + dy >= high:
						continue
					var more := 0.0 if again < TIGHT else SLOPE * Vector2(dx * side, dy * step).length()
					for x in wide:
						var other := was[(y + dy) * wide + posmod(x + dx, wide)] + more
						if other < room[y * wide + x]:
							room[y * wide + x] = maxf(other, minf(room[y * wide + x], UnderHats.skin(_way(x + 0.5, y + 0.5)) + OVER_SKIN))
	var bytes := PackedByteArray()
	for far in room:
		bytes.append(UnderHats.FREE if far > UnderHats.FARTHEST else clampi(floori(far / UnderHats.FARTHEST * 254.0), 0, 254))
	return bytes


func _look(hat_name: String, hat: TriangleMesh, number: int, hair_name: String) -> void:
	var spots := (UnderHats.press((load("res://outfits/%s.res" % hair_name) as Mesh).surface_get_arrays(0), number)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var most := 0.0
	var where := Vector3.ZERO
	var count := 0
	for i in range(0, spots.size(), 3):
		var a := spots[i]
		var b := spots[i + 1]
		var c := spots[i + 2]
		for at: Vector3 in [a, b, c, (a + b) / 2.0, (b + c) / 2.0, (c + a) / 2.0, (a + b + c) / 3.0]:
			if at.length() < HEAD:
				continue
			var away := at - UnderHats.MIDDLE
			var hit := hat.intersect_ray(UnderHats.MIDDLE, away.normalized())
			# Where the hat itself is under the skin, there is nothing to come through.
			if hit and hit.position.length() > HEAD:
				var out := away.length() - UnderHats.MIDDLE.distance_to(hit.position)
				# Inside something thick is as good as under it.
				if out <= ALLOWED or hat.intersect_ray(at, away.normalized()):
					continue
				count += 1
				if out > most:
					most = out
					where = at
	if count:
		_bad += 1
		print("  %s through %s: %d spots, %.0f mm at %s" % [hair_name, hat_name, count, most * 1000.0, where.snappedf(0.01)])

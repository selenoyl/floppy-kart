class_name UnderHats
## Hair gets pressed down by whatever hat sits on it. How much room there is under
## each hat, in every direction from the middle of the head, is in a picture made
## by tools/fit_hair.gd. That has to run again after changing a hat.

const FILE := "res://outfits/under_hats.res"
## Where the directions start, in metres from the middle of the head.
const MIDDLE := Vector3(0, 0.03, 0.01)
## Directions around and from top to bottom. The hats are below one another.
const AROUND := 256
const DOWN := 128
## The brightest is as far as this, and white is no hat at all.
const FARTHEST := 0.6
const FREE := 255
const HEAD := 0.203

static var _rooms := PackedByteArray()


## How far hair can go this way under a hat, counting hats from 1.
static func room(hat: int, way: Vector3) -> float:
	if _rooms.is_empty():
		_rooms = (load(FILE) as Image).get_data()
	var first := (hat - 1) * AROUND * DOWN
	if first < 0 or first >= _rooms.size():
		return INF
	var x := fposmod(atan2(way.x, way.z) / TAU, 1.0) * AROUND - 0.5
	var y := clampf(way.angle_to(Vector3.UP) / PI * DOWN - 0.5, 0.0, DOWN - 1.0)
	var left := floori(x)
	var top := mini(floori(y), DOWN - 2)
	var found := 0.0
	for i in 4:
		var column := posmod(left + i % 2, AROUND)
		@warning_ignore("integer_division")
		var line := top + i / 2
		var here := _rooms[first + line * AROUND + column]
		var share_x := x - left if i % 2 else 1.0 - x + left
		var share_y := y - top if i > 1 else 1.0 - y + top
		found += (here / 254.0 * FARTHEST if here != FREE else 9.0) * share_x * share_y
	return found


## The hair of a mesh the way it is under this hat. What is not to be seen at all
## is left out, and it is cut right where it goes under.
static func press(arrays: Array, hat: int) -> Array:
	var was: Array = [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_COLOR]]
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	# Corners come up many times.
	var known := {}
	for i in range(0, was[0].size(), 3):
		var corners := []
		var hidden := 0
		for j in 3:
			var at: Vector3 = was[0][i + j]
			if at not in known:
				known[at] = _pressed(at, hat)
			var new: Vector4 = known[at]
			hidden += int(new.w > 0.0)
			corners.append([at, was[1][i + j], new.w > 0.0, Vector3(new.x, new.y, new.z)])
		if hidden == 3:
			continue
		var seen := []
		for j in 3:
			var here: Array = corners[j]
			var next: Array = corners[(j + 1) % 3]
			if not here[2]:
				seen.append([here[3], here[1]])
			if here[2] != next[2]:
				seen.append(_cut(here, next, hat))
		for j in range(1, seen.size() - 1):
			for corner: Array in [seen[0], seen[j], seen[j + 1]]:
				spots.append(corner[0])
				normals.append(corner[1])
				colors.append(was[2][i])
	var pressed := []
	pressed.resize(Mesh.ARRAY_MAX)
	pressed[Mesh.ARRAY_VERTEX] = spots
	pressed[Mesh.ARRAY_NORMAL] = normals
	pressed[Mesh.ARRAY_COLOR] = colors
	return pressed


## Where it ends up, and 1 if that is under the skin.
static func _pressed(at: Vector3, hat: int) -> Vector4:
	var away := at - MIDDLE
	var far := away.length()
	var way := away / maxf(far, 0.0001)
	var most := room(hat, way)
	var new := MIDDLE + way * minf(far, most)
	return Vector4(new.x, new.y, new.z, float(far > most and most < skin(way)))


## How far it is to just above the skin.
static func skin(way: Vector3) -> float:
	var along := MIDDLE.dot(way)
	return -along + sqrt(along * along + HEAD * HEAD - MIDDLE.length_squared())


## The last corner that can be seen between these two.
static func _cut(here: Array, next: Array, hat: int) -> Array:
	var seen: Array = next if here[2] else here
	var gone: Array = here if here[2] else next
	var from := 0.0
	var to := 1.0
	var found: Vector3 = seen[3]
	for i in 5:
		var half := (from + to) / 2.0
		var new := _pressed((seen[0] as Vector3).lerp(gone[0], half), hat)
		if new.w > 0.0:
			to = half
		else:
			from = half
			found = Vector3(new.x, new.y, new.z)
	return [found, (seen[1] as Vector3).lerp(gone[1], from).normalized()]

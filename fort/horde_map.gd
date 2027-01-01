class_name HordeMap
## Where there is room to walk around the fort, in squares of a meter, and from
## each of them the shortest way to the oil.

const CORNER := Vector2i(-76, -26)
const SIZE := Vector2i(152, 104)
const AROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
## Keeps them off the walls: how much further a square next to one seems.
const ALONG_WALLS := 2.5
## How many squares ahead they look.
const LOOKS_AHEAD := 4
const ROOM := 0.35

var _free := PackedByteArray()
## Steps to the oil, and which way to go.
var _far := PackedFloat32Array()
var _ways := PackedVector2Array()
var _grid := AStarGrid2D.new()


## With everything in the way, as in Builder.blocked, and where the oil is.
func _init(blocked: Array, oil: Vector2) -> void:
	_free.resize(SIZE.x * SIZE.y)
	_free.fill(1)
	for thing: Array in blocked:
		_block(thing[0], thing[1] + Vector2.ONE * ROOM, thing[2])
	# Nobody leaves that way, and it saves looking past the edges.
	for x in SIZE.x:
		_free[x] = 0
		_free[x + (SIZE.y - 1) * SIZE.x] = 0
	for y in SIZE.y:
		_free[y * SIZE.x] = 0
		_free[(y + 1) * SIZE.x - 1] = 0
	_grid.region = Rect2i(Vector2i.ZERO, SIZE)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in _free.size():
		if not _free[i]:
			_grid.set_point_solid(Vector2i(i % SIZE.x, i / SIZE.x))
	_spread(oil)


func _block(middle: Vector2, half: Vector2, yaw: float) -> void:
	var reach := ceili(half.length()) + 1
	var at := square(Vector3(middle.x, 0, middle.y))
	for x in range(maxi(at.x - reach, 0), mini(at.x + reach + 1, SIZE.x)):
		for y in range(maxi(at.y - reach, 0), mini(at.y + reach + 1, SIZE.y)):
			var gap := (middle_of(Vector2i(x, y)) - middle).rotated(yaw)
			if absf(gap.x) < half.x and absf(gap.y) < half.y:
				_free[x + y * SIZE.x] = 0


## From the oil outwards, each time from the nearest square that isn't done.
func _spread(oil: Vector2) -> void:
	_far.resize(_free.size())
	_far.fill(INF)
	_ways.resize(_free.size())
	var next := PackedInt32Array()
	next.resize(_free.size())
	next.fill(-1)
	var costs := PackedFloat32Array()
	costs.resize(_free.size())
	costs.fill(1.0)
	for y in range(1, SIZE.y - 1):
		for x in range(1, SIZE.x - 1):
			var i := x + y * SIZE.x
			if not (_free[i - 1] and _free[i + 1] and _free[i - SIZE.x] and _free[i + SIZE.x]):
				costs[i] = ALONG_WALLS
	var middle := square(Vector3(oil.x, 0, oil.y))
	var edge: Array[int] = []
	# The tank itself is in the way, so it starts right next to it.
	for x in range(-4, 5):
		for y in range(-4, 5):
			var i := middle.x + x + (middle.y + y) * SIZE.x
			if _free[i]:
				_far[i] = Vector2(x, y).length()
				edge.append(i)
	while edge:
		var further: Array[int] = []
		for i in edge:
			for step in AROUND:
				var to := i + step.x + step.y * SIZE.x
				if to < 0 or to >= _free.size() or not _free[to]:
					continue
				if step.x and step.y and not (_free[i + step.x] and _free[i + step.y * SIZE.x]):
					continue
				var far := _far[i] + costs[to] * (1.414 if step.x and step.y else 1.0)
				if far < _far[to] - 0.001:
					_far[to] = far
					next[to] = i
					further.append(to)
		edge = further
	for i in _free.size():
		var to := i
		for step in LOOKS_AHEAD:
			if next[to] >= 0:
				to = next[to]
		var goal := oil if to == i or next[to] < 0 else middle_of(Vector2i(to % SIZE.x, to / SIZE.x))
		_ways[i] = (goal - middle_of(Vector2i(i % SIZE.x, i / SIZE.x))).normalized()


static func square(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x), floori(at.z)) - CORNER


static func middle_of(which: Vector2i) -> Vector2:
	return Vector2(which + CORNER) + Vector2.ONE * 0.5


func _number(at: Vector3) -> int:
	var here := square(at)
	return here.x + here.y * SIZE.x if here.x >= 0 and here.y >= 0 and here.x < SIZE.x and here.y < SIZE.y else -1


func is_free(at: Vector3) -> bool:
	var i := _number(at)
	return i >= 0 and _free[i] == 1


## Whether the oil can be reached from there.
func leads_to_oil(at: Vector3) -> bool:
	var i := _number(at)
	return i >= 0 and is_finite(_far[i])


## Which way the oil is from there.
func way_from(at: Vector3) -> Vector2:
	var i := _number(at)
	return _ways[i] if i >= 0 and is_finite(_far[i]) else Vector2(-at.x, -at.z).normalized()


## Whether there is nothing between those two.
func is_clear(from: Vector3, to: Vector3) -> bool:
	var gap := to - from
	var steps := ceili(Vector2(gap.x, gap.z).length() / 0.7)
	for i in range(1, steps):
		if not is_free(from + gap * float(i) / steps):
			return false
	return true


## The closest place to stand.
func free_near(at: Vector3) -> Vector3:
	if is_free(at):
		return at
	for reach in range(1, 9):
		for turn in 12:
			var there := at + Vector3(cos(turn * PI / 6.0), 0, sin(turn * PI / 6.0)) * reach
			if is_free(there):
				return there
	return at


## For people: around everything on the ground.
func way(from: Vector3, to: Vector3) -> PackedVector2Array:
	var found := _grid.get_id_path(square(free_near(from)), square(free_near(to)), true)
	var path := PackedVector2Array()
	for which: Vector2i in found:
		path.append(middle_of(which))
	return path

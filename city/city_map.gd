class_name CityMap
## Where there is room in the city to walk and to drive, and the way from one
## place to another: through doors, and up and down stairs.

const CELL := 1.0
const ROOM := 0.36
const WHEEL_CELL := 1.5
const WHEEL_ROOM := 1.45
## Close to a wall or a wreck it seems this much further, for both.
const TIGHT := 1.6
const TIGHT_ON_WHEELS := 5.0
## Above this someone is upstairs.
const UPSTAIRS := 1.7
const RINGS := 12

var _shell: CityShell
var _feet := AStarGrid2D.new()
var _wheels := AStarGrid2D.new()


func _init(shell: CityShell) -> void:
	_shell = shell
	_lay(_feet, CELL)
	_lay(_wheels, WHEEL_CELL)
	for thing: Array in shell.blocked:
		_block(_feet, thing, ROOM, TIGHT)
		_block(_wheels, thing, WHEEL_ROOM, TIGHT_ON_WHEELS)
	for thing: Array in shell.rough:
		_block(_wheels, thing, WHEEL_ROOM, TIGHT_ON_WHEELS)


func _lay(grid: AStarGrid2D, cell: float) -> void:
	var half := Vector2i((CityShell.HALF / cell).floor())
	grid.region = Rect2i(-half, half * 2 + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * cell
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()


func _block(grid: AStarGrid2D, thing: Array, room: float, tight: float) -> void:
	var cell := grid.cell_size.x
	var far: float = (thing[1] as Vector2).length() + room + cell
	var from := Vector2i(((thing[0] - Vector2.ONE * far) / cell).floor())
	var to := Vector2i(((thing[0] + Vector2.ONE * far) / cell).ceil())
	for x in range(from.x, to.x + 1):
		for z in range(from.y, to.y + 1):
			if not grid.is_in_bounds(x, z):
				continue
			var gap: float = ((Vector2(x, z) * cell - thing[0]).rotated(thing[2]).abs() - thing[1]).max(Vector2.ZERO).length()
			if gap < room:
				grid.set_point_solid(Vector2i(x, z))
			elif gap < room + cell * 0.8:
				grid.set_point_weight_scale(Vector2i(x, z), tight)


static func _cell(grid: AStarGrid2D, at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x, at.z) / grid.cell_size.x).round()).clamp(grid.region.position, grid.region.end - Vector2i.ONE)


## The free one closest to there.
static func _free_cell(grid: AStarGrid2D, at: Vector3) -> Vector2i:
	var middle := _cell(grid, at)
	for ring in RINGS:
		var best := Vector2i.MAX
		var closest := INF
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, z)
				if maxi(absi(x), absi(z)) == ring and grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
					var gap := Vector2(cell).distance_to(Vector2(at.x, at.z) / grid.cell_size.x)
					if gap < closest:
						closest = gap
						best = cell
		if best != Vector2i.MAX:
			return best
	return middle


func is_free(at: Vector3) -> bool:
	if at.y > UPSTAIRS:
		var house := house_at(at)
		if house < 0:
			return false
		var ruin: Ruin = _shell.houses[house][3]
		var local: Vector3 = ruin.place.affine_inverse() * at
		return ruin.has_room(storey_of(at), Vector2i(floori(local.x / Ruin.BAY), floori(local.z / Ruin.BAY)))
	var cell := Vector2i((Vector2(at.x, at.z) / CELL).round())
	return _feet.is_in_boundsv(cell) and not _feet.is_point_solid(cell)


func free_near(at: Vector3) -> Vector3:
	var cell := Vector2(_free_cell(_feet, at)) * CELL
	return Vector3(cell.x, CityShell.height(cell.x, cell.y), cell.y)


static func storey_of(at: Vector3) -> int:
	return roundi(at.y / Ruin.STOREY)


## The number of the building that is around there, or -1.
func house_at(at: Vector3) -> int:
	for i in _shell.houses.size():
		var local: Vector3 = (_shell.houses[i][0] as Transform3D).affine_inverse() * at
		if local.x > 0.0 and local.z > 0.0 and local.x < _shell.houses[i][1].x and local.z < _shell.houses[i][1].y:
			return i
	return -1


## Points to walk past, without the first.
func way(from: Vector3, to: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	var down := _stairs(from)
	var up := _stairs(to)
	if down and up and house_at(from) == house_at(to) and storey_of(from) == storey_of(to):
		return [Vector2(to.x, to.z)]
	for flight: Array in down:
		out.append_array([_flat(flight[2]), _flat(flight[1])])
		from = flight[1]
	var end: Vector3 = up[-1][1] if up else to
	var found := _feet.get_point_path(_free_cell(_feet, from), _free_cell(_feet, end), true)
	out.append_array(_straighten(_feet, found))
	up.reverse()
	for flight: Array in up:
		out.append_array([_flat(flight[1]), _flat(flight[2])])
	if up:
		out.append(_flat(to))
	return out


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


## The flights between there and the ground, from the top down.
func _stairs(at: Vector3) -> Array:
	var found: Array = []
	if at.y < UPSTAIRS:
		return found
	var house := house_at(at)
	if house < 0:
		return found
	for level in range(storey_of(at) - 1, -1, -1):
		for flight: Array in _shell.houses[house][2]:
			if flight[0] == level:
				found.append(flight)
				break
	return found


## Only the points where it turns, which also keeps robots from wobbling along.
static func _straighten(grid: AStarGrid2D, found: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var at := 0
	while at < found.size() - 1:
		var next := at + 1
		while next < found.size() - 1 and next - at < 24 and _is_clear(grid, found[at], found[next + 1]):
			next += 1
		out.append(found[next])
		at = next
	return out if out else found


static func _is_clear(grid: AStarGrid2D, from: Vector2, to: Vector2) -> bool:
	var cell := grid.cell_size.x
	var steps := ceili(from.distance_to(to) / cell * 2.5)
	for i in range(1, steps):
		var there := Vector2i((from.lerp(to, float(i) / steps) / cell).round())
		if grid.is_point_solid(there) or grid.get_point_weight_scale(there) > 1.0:
			return false
	return true


## The same on wheels.
func drive(from: Vector3, to: Vector3) -> PackedVector2Array:
	return _straighten(_wheels, _wheels.get_point_path(_free_cell(_wheels, from), _free_cell(_wheels, to), true))


func has_room_for_wheels(at: Vector3) -> bool:
	return not _wheels.is_point_solid(_cell(_wheels, at))

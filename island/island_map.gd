class_name IslandMap
## Where robots can walk on the island, and the way from one place to another.

const CELL := 2.0
const ROOM := 0.75
const DEEPEST := 0.96

var _grid := AStarGrid2D.new()
var _rooms: Array = []


func _init(shell: IslandShell) -> void:
	_rooms = shell.rooms
	var half := Vector2i(ceili(IslandGround.HALF_WIDTH / CELL), ceili(IslandGround.HALF_LENGTH / CELL))
	_grid.region = Rect2i(-half, half * 2 + Vector2i.ONE)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(-half.x, half.x + 1):
		for z in range(-half.y, half.y + 1):
			var at := Vector2(x, z) * CELL
			if IslandGround.shore(at.x, at.y) > DEEPEST or _is_blocked(shell, at):
				_grid.set_point_solid(Vector2i(x, z))


func _is_blocked(shell: IslandShell, at: Vector2) -> bool:
	for thing: Array in shell.blocked:
		var gap: Vector2 = (at - thing[0]).rotated(thing[2]).abs() - thing[1]
		if gap.max(Vector2.ZERO).length() < ROOM:
			return true
	return false


func is_free(at: Vector3) -> bool:
	var cell := _cell(at)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / CELL), roundi(at.z / CELL)).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)


## The free spot closest to there.
func _free_cell(at: Vector3) -> Vector2i:
	var middle := _cell(at)
	for ring in 8:
		var best := Vector2i.MAX
		var closest := INF
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, z)
				if maxi(absi(x), absi(z)) == ring and _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell):
					var gap := Vector2(cell).distance_to(Vector2(at.x, at.z) / CELL)
					if gap < closest:
						closest = gap
						best = cell
		if best != Vector2i.MAX:
			return best
	return middle


## Points on the ground from one place to the other, without the first.
func way(from: Vector3, to: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for room: Array in _rooms:
		var gap: Vector2 = (Vector2(from.x, from.z) - room[0]).rotated(room[2]).abs()
		if gap.x < room[1].x and gap.y < room[1].y and from.y < IslandGround.height(from.x, from.z) + 2.2:
			# By the door, not through the wall.
			out.append_array([room[3], room[4]])
			from = Vector3(room[4].x, from.y, room[4].y)
	var found := _grid.get_point_path(_free_cell(from), _free_cell(to), true)
	out.append_array(found.slice(1) if found.size() > 1 else found)
	return out


## Along one of the two roads, from one base to the other.
static func road(side: float, from_team: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	var end := IslandShell.side_of(from_team)
	for i in range(1, 25):
		var z := lerpf(IslandGround.BASE_AT - 8.0, -IslandGround.BASE_AT + 12.0, i / 24.0) * end
		found.append(Vector2(side * IslandGround.ROAD_BOW * cos(z / IslandGround.BASE_AT * PI / 2.0), z))
	return found

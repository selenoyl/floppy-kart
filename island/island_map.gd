class_name IslandMap
## Where robots can walk on the island, and the way from one place to another, on
## foot, by road or by boat.

const CELL := 2.0
const ROOM := 0.75
const DEEPEST := 0.96
## Swimming through a channel takes longer than walking over the bridge, so that
## is only for those who are far away from it, or when it is gone.
const SWIM_WEIGHT := 5.0
const DECK_HALF := 2.1
## Radians, along the road.
const ROAD_STEP := 0.045
## How far every boat goes first from the middle of the ship.
const OUT_BY := 30.0
const SEA_STEP := 0.16
const CLEAR_OF_LAND := 24.0
const LANDS_BESIDE := 0.13
## How far round the ships are.
const SHIPS_AT := 1.5

var _grid := AStarGrid2D.new()
var _rooms: Array = []


func _init(shell: IslandShell) -> void:
	_rooms = shell.rooms
	var reach := IslandGround.REACH
	_grid.region = Rect2i(Vector2i((reach.position / CELL).floor()), Vector2i((reach.size / CELL).ceil()))
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for z in range(_grid.region.position.y, _grid.region.end.y):
			if IslandGround.coast(x * CELL, z * CELL) > DEEPEST:
				_grid.set_point_solid(Vector2i(x, z))
			elif IslandGround.channel(x * CELL, z * CELL) > DEEPEST and IslandBridge.deck_at(x * CELL, z * CELL) == -INF:
				_grid.set_point_weight_scale(Vector2i(x, z), SWIM_WEIGHT)
	for thing: Array in shell.blocked:
		_block(thing)


## Over it while it is there, and otherwise around what is left of it.
func set_bridge(bridge: IslandBridge) -> void:
	var middle := Vector2(bridge.position.x, bridge.position.z)
	var reach := Vector2.ONE * (IslandBridge.HALF + 2.0)
	var from := Vector2i(((middle - reach) / CELL).floor())
	var to := Vector2i(((middle + reach) / CELL).ceil())
	for x in range(from.x, to.x + 1):
		for z in range(from.y, to.y + 1):
			var there := IslandGround.cut_gap(x * CELL, z * CELL)
			if absf(there.y) > DECK_HALF or absf(there.x) > IslandBridge.HALF:
				continue
			var is_gone := not bridge.is_whole()
			_grid.set_point_solid(Vector2i(x, z), is_gone and absf(there.x) > IslandBridge.GAP - 1.0)
			_grid.set_point_weight_scale(Vector2i(x, z), SWIM_WEIGHT if is_gone else 1.0)


## Everything within reach of something in the way.
func _block(thing: Array) -> void:
	var far: float = (thing[1] as Vector2).length() + ROOM
	var from := Vector2i(((thing[0] - Vector2.ONE * far) / CELL).floor())
	var to := Vector2i(((thing[0] + Vector2.ONE * far) / CELL).ceil())
	for x in range(from.x, to.x + 1):
		for z in range(from.y, to.y + 1):
			var gap: Vector2 = (Vector2(x, z) * CELL - thing[0]).rotated(thing[2]).abs() - thing[1]
			if gap.max(Vector2.ZERO).length() < ROOM and _grid.is_in_bounds(x, z):
				_grid.set_point_solid(Vector2i(x, z))


func is_free(at: Vector3) -> bool:
	var cell := _cell(at)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / CELL), roundi(at.z / CELL)).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)


## The free spot closest to there.
func _free_cell(at: Vector3) -> Vector2i:
	var middle := _cell(at)
	for ring in 10:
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


func free_near(at: Vector3) -> Vector3:
	var cell := Vector2(_free_cell(at)) * CELL
	return IslandGround.on(cell.x, cell.y)


## The closest dry place.
static func ashore(x: float, z: float) -> Vector3:
	var there := IslandGround.round_of(x, z)
	var by := clampf(there.x, -IslandGround.SPAN, IslandGround.SPAN)
	var half := IslandGround.half_width(by) * 0.8
	var at := IslandGround.on_round(by, clampf(there.y, -half, half))
	if IslandGround.channel(at.x, at.z) > 0.8:
		# On this side of the channel.
		var gap := IslandGround.cut_gap(at.x, at.z)
		var bank := IslandGround.beside_cut(at.x, Vector2(13.0 if gap.x > 0.0 else -13.0, gap.y))
		return IslandGround.on(bank.x, bank.y)
	return at


## Points on the ground from one place to the other, without the first.
func way(from: Vector3, to: Vector3) -> PackedVector2Array:
	var down := IslandGround.trench_at(to.x, to.z)
	if down < 0:
		return _way_over_land(from, to)
	# Into a trench by the closer end, and along it.
	var line := IslandGround.TRENCHES[down]
	var here := Vector2(from.x, from.z)
	var there := Vector2(to.x, to.z)
	if IslandGround.trench_at(from.x, from.z) == down and from.y < IslandGround.height(from.x, from.z) - 0.4:
		return IslandTrenches.along(line, here, there)
	var is_end := IslandTrenches.is_end_closer(line, here, there)
	var mouth := IslandTrenches.mouth(line, is_end)
	var out := _way_over_land(from, IslandGround.on(mouth.x, mouth.y))
	var tip := line[-1] if is_end else line[0]
	out.append_array([mouth, tip])
	out.append_array(IslandTrenches.along(line, tip, there))
	return out


func _way_over_land(from: Vector3, to: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	if IslandShip.is_aboard(from):
		return [Vector2(to.x, to.z)]
	for room: Array in _rooms:
		var gap: Vector2 = (Vector2(from.x, from.z) - room[0]).rotated(room[2]).abs()
		if gap.x < room[1].x and gap.y < room[1].y and from.y < IslandGround.height(from.x, from.z) + 2.2:
			# By the door, not through the wall.
			out.append_array([room[3], room[4]])
			from = Vector3(room[4].x, from.y, room[4].y)
	var trench := IslandGround.trench_at(from.x, from.z)
	if trench >= 0 and from.y < IslandGround.height(from.x, from.z) - 0.4:
		# Along it to the closer end, then out.
		var line := IslandGround.TRENCHES[trench]
		var here := Vector2(from.x, from.z)
		var at := 0
		for i in line.size():
			if here.distance_to(line[i]) < here.distance_to(line[at]):
				at = i
		while at > 0 and at < line.size() - 1:
			out.append(line[at])
			at += -1 if at < line.size() / 2 else 1
		out.append(line[at])
		var last := IslandTrenches.mouth(line, at > 0)
		out.append(last)
		from = Vector3(last.x, from.y, last.y)
	var cut := IslandGround.cut_gap(from.x, from.z)
	if from.y < 1.2 and absf(cut.x) < IslandBridge.HALF and absf(cut.y) < IslandBridge.HALF_WIDTH + 1.6:
		# Out from under the bridge first.
		var clear := IslandGround.beside_cut(from.x, Vector2(clampf(cut.x, -3.0, 3.0), 6.5 if cut.y > 0.0 else -6.5))
		out.append(clear)
		from = Vector3(clear.x, from.y, clear.y)
	if IslandGround.coast(from.x, from.z) > DEEPEST:
		# Out swimming.
		from = ashore(from.x, from.z)
		out.append(Vector2(from.x, from.z))
	var found := _grid.get_point_path(_free_cell(from), _free_cell(to), true)
	out.append_array(found.slice(1) if found.size() > 1 else found)
	return out


## Along the road, to where it passes that flag.
static func road(from: Vector3, which: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	var by := clampf(IslandGround.round_of(from.x, from.z).x, IslandGround.POSTS[0].x, IslandGround.POSTS[-1].x)
	var end: float = IslandGround.POSTS[which].x
	while absf(end - by) > ROAD_STEP:
		by = move_toward(by, end, ROAD_STEP)
		found.append(IslandGround.spot(by, 0.0))
	found.append(IslandGround.spot(end, 0.0))
	return found


## Over the sea to the beach closest to that flag: around the outside of the
## island, or through the lagoon from in there.
static func sea_way(from: Vector3, which: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	var ship := IslandShip.ship_at(from)
	if ship >= 0:
		# First away from it, clear of the other boats.
		var place := IslandShip.place(ship)
		var out := place * Vector3((place.affine_inverse() * from).x + 9.0, 0, -OUT_BY)
		found.append(Vector2(out.x, out.z))
	var here := IslandGround.round_of(from.x, from.z)
	var side := 1.0 if here.y > 0.0 else -1.0
	var by := clampf(here.x, -IslandGround.SPAN, IslandGround.SPAN)
	# On the side of the ships, clear of the pier and the cliff.
	var post: float = IslandGround.POSTS[which].x
	var end := move_toward(post, signf(by) * SHIPS_AT, LANDS_BESIDE)
	if post and signf(post) != signf(by):
		end = move_toward(post, signf(post) * SHIPS_AT, LANDS_BESIDE)
	while absf(end - by) > SEA_STEP:
		by = move_toward(by, end, SEA_STEP)
		found.append(IslandGround.spot(by, side * (IslandGround.half_width(by) + CLEAR_OF_LAND)))
	found.append(IslandGround.spot(end, side * (IslandGround.half_width(end) + 14.0)))
	found.append(IslandGround.spot(end, side * IslandGround.half_width(end) * 0.86))
	return found

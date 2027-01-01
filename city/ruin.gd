class_name Ruin
## One building of the city and what the bombs left of it. Made of bays of 3 by 3
## meters, with a wall on each side, floors and stairs, and bites taken out of it.
## Its own corner is at zero, and the front is at the far end of z.

enum Kind { WINDOW, DOOR, SHOP, GATE, BLANK }
enum Face { FRONT, RIGHT, BACK, LEFT }
## What a face is made of, for walls.gdshader.
enum Stuff { CONCRETE, PLASTER, WALLPAPER, PLANKS, BOARDS, BRICK }

const BAY := 3.0
const STOREY := 3.2
const THICK := 0.3
const SLAB := 0.24
## The wall around a flat roof.
const PARAPET := 0.55
## From where to where along a bay each kind is open, and how high.
const OPEN := {Kind.WINDOW: [0.75, 2.25, 0.62, 2.3], Kind.DOOR: [0.55, 2.45, 0.0, 2.6], Kind.SHOP: [0.4, 2.6, 0.5, 2.6], Kind.GATE: [0.12, 2.88, 0.0, 2.9]}
const BROKEN := Color(0.5, 0.45, 0.4)
const SOOT := Color(0.075, 0.07, 0.075)


## The faces of many buildings in one mesh.
class Pile:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()

	func quad(corners: Array, normal: Vector3, color: Color, stuff: Stuff) -> void:
		var from := spots.size()
		var shade := Color(color, stuff / 5.0)
		for corner: Vector3 in corners:
			spots.append(corner)
			normals.append(normal)
			colors.append(shade)
		if (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(normal) > 0.0:
			order.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
		else:
			order.append_array([from, from + 2, from + 1, from, from + 3, from + 2])

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = order
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made


## How many bays wide and deep, and how many storeys.
var bays := Vector2i(6, 3)
var floors := 3
var place := Transform3D.IDENTITY
var paint := Color(0.7, 0.6, 0.45)
var papers: Array[Color] = [Color(0.55, 0.62, 0.5), Color(0.7, 0.5, 0.45), Color(0.5, 0.57, 0.68)]
## Brick rather than plaster.
var is_brick := false
## What is in the walls, by side, bay and storey, where it isn't a window.
var kinds := {}
## Each as the middle, how far it goes and how much is left standing there.
var bites: Array = []
## Each as the storey it starts on, the first of its two cells, and whether it
## goes up towards the right.
var stairs: Array = []
## Storeys without a floor, such as 1 for a hall two storeys high.
var open_floors: Array[int] = []
## Nothing of a side below this height, as another building is there.
var starts_at := {}
var has_rafters := false

## For robots: [side, where along it, half as long] of what can't be walked
## through on the ground.
var barriers: Array = []

var _pile: Pile
var _luck: RandomNumberGenerator
## Top of the walls on every side, at each of their strips.
var _faces := PackedVector3Array()


func size() -> Vector2:
	return Vector2(bays) * BAY


func height() -> float:
	return floors * STOREY + PARAPET


## The top of what is left there, before it gets ragged.
func top_at(x: float, z: float) -> float:
	var top := height()
	for bite: Array in bites:
		top = minf(top, lerpf(bite[2], height(), smoothstep(0.35, 1.0, Vector2(x, z).distance_to(bite[0]) / bite[1])))
	return top


func build(pile: Pile, luck: RandomNumberGenerator) -> void:
	_pile = pile
	_luck = luck
	for side: Face in [Face.FRONT, Face.RIGHT, Face.BACK, Face.LEFT]:
		_build_side(side)
	for level in range(1, floors + 1):
		if level not in open_floors:
			_build_floor(level)
	_cover_ground()
	for flight: Array in stairs:
		_build_stairs(flight)


## For a shape to bump into.
func solid() -> ConcavePolygonShape3D:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_faces)
	return shape


func _quad(corners: Array, normal: Vector3, color: Color, stuff: Stuff, is_solid := true) -> void:
	var there := [place * corners[0], place * corners[1], place * corners[2], place * corners[3]]
	_pile.quad(there, place.basis * normal, color, stuff)
	if is_solid:
		_add_solid(there, place.basis * normal)


func _add_solid(there: Array, normal: Vector3) -> void:
	var is_clockwise: bool = (there[2] - there[0]).cross(there[1] - there[0]).dot(normal) > 0.0
	for i: int in [0, 1, 2, 0, 2, 3] if is_clockwise else [0, 2, 1, 0, 3, 2]:
		_faces.append(there[i])


#region Walls

func length_of(side: Face) -> float:
	return (bays.x if side == Face.FRONT or side == Face.BACK else bays.y) * BAY


static func out_of(side: Face) -> Vector3:
	return [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]


## A place on a wall: so far along it, so high, and so deep into it.
func on_wall(side: Face, along: float, high: float, deep: float) -> Vector3:
	match side:
		Face.FRONT:
			return Vector3(along, high, bays.y * BAY - deep)
		Face.RIGHT:
			return Vector3(bays.x * BAY - deep, high, along)
		Face.BACK:
			return Vector3(along, high, deep)
	return Vector3(deep, high, along)


func kind_of(side: Face, bay: int, storey: int) -> Kind:
	return kinds.get(Vector3i(side, bay, storey), kinds.get(Vector3i(side, -1, storey), Kind.WINDOW))


func _build_side(side: Face) -> void:
	var long := length_of(side)
	# The front and the back own the corners.
	var ends := Vector2(0.0, long) if side == Face.FRONT or side == Face.BACK else Vector2(THICK, long - THICK)
	var bottom: float = starts_at.get(side, 0.0)
	# Cut it into strips that are the same all the way across.
	var cuts: Array[float] = [ends.x, ends.y]
	for bay in roundi(long / BAY):
		var wanted := [0.0]
		for storey in floors:
			var kind := kind_of(side, bay, storey)
			if kind != Kind.BLANK:
				wanted.append_array(OPEN[kind].slice(0, 2))
		if _is_damaged(side, bay):
			wanted.append_array([0.38, 1.12, 1.5, 1.88, 2.62])
		for cut: float in wanted:
			var at := bay * BAY + cut
			if at > ends.x + 0.05 and at < ends.y - 0.05 and not cuts.any(func(other: float) -> bool: return absf(other - at) < 0.1):
				cuts.append(at)
	cuts.sort()
	var tops: Array[float] = []
	for cut in cuts:
		var there := on_wall(side, cut, 0.0, 0.0)
		var top := top_at(there.x, there.z)
		if top < height() - 0.05:
			top += _luck.randf_range(-0.5, 0.5)
		tops.append(0.0 if top < 0.45 else top)
	var strips: Array = []
	for i in cuts.size() - 1:
		strips.append(_strip(side, cuts[i], cuts[i + 1], tops[i], tops[i + 1], bottom))
	_drop_loose(strips, bottom)
	for i in strips.size():
		for piece: Array in strips[i]:
			_build_piece(side, cuts[i], cuts[i + 1], piece)
			_close_end(side, cuts[i], piece, 0, strips[i - 1] if i > 0 else [], ends.x == 0.0 or i > 0, -1.0)
			_close_end(side, cuts[i + 1], piece, 1, strips[i + 1] if i < strips.size() - 1 else [], ends.x == 0.0 or i < strips.size() - 1, 1.0)
	_note_barriers(side, cuts, strips)


func _is_damaged(side: Face, bay: int) -> bool:
	for along: float in [0.0, 1.5, 3.0]:
		var there := on_wall(side, bay * BAY + along, 0.0, 0.0)
		if top_at(there.x, there.z) < height() - 0.05:
			return true
	return false


## What is there of one strip, as [bottom, top left, top right] from below.
func _strip(side: Face, from: float, to: float, top_from: float, top_to: float, bottom: float) -> Array:
	var middle := (from + to) / 2.0
	var bay := int(middle / BAY)
	var along := middle - bay * BAY
	var pieces: Array = []
	var starts := bottom
	for storey in floors:
		var kind := kind_of(side, bay, storey)
		if kind == Kind.BLANK or along < OPEN[kind][0] or along > OPEN[kind][1]:
			continue
		var low: float = storey * STOREY + OPEN[kind][2]
		var high: float = storey * STOREY + OPEN[kind][3]
		if low > starts + 0.01:
			pieces.append([starts, low])
		starts = maxf(starts, high)
	pieces.append([starts, height()])
	var left: Array = []
	for piece: Array in pieces:
		var a := minf(top_from, piece[1])
		var b := minf(top_to, piece[1])
		if maxf(a, b) > piece[0] + 0.12:
			left.append([piece[0], maxf(a, piece[0] + 0.02), maxf(b, piece[0] + 0.02)])
	return left


## Nothing stays up without something next to it or below.
func _drop_loose(strips: Array, bottom: float) -> void:
	var held := {}
	var edge: Array = []
	for i in strips.size():
		for k in strips[i].size():
			if strips[i][k][0] <= bottom + 0.01:
				held[[i, k]] = true
				edge.append([i, k])
	while edge:
		var at: Array = edge.pop_back()
		var mine: Array = strips[at[0]][at[1]]
		for step: int in [-1, 1]:
			var next: int = at[0] + step
			if next < 0 or next >= strips.size():
				continue
			for k in strips[next].size():
				var other: Array = strips[next][k]
				var here := minf(mine[1 if step < 0 else 2], other[2 if step < 0 else 1])
				if [next, k] not in held and here - maxf(mine[0], other[0]) > 0.15:
					held[[next, k]] = true
					edge.append([next, k])
	for i in strips.size():
		var left: Array = []
		for k in strips[i].size():
			if [i, k] in held:
				left.append(strips[i][k])
		strips[i] = left


func _build_piece(side: Face, from: float, to: float, piece: Array) -> void:
	var out := out_of(side)
	var low: float = piece[0]
	var a: float = piece[1]
	var b: float = piece[2]
	_quad([on_wall(side, from, low, 0), on_wall(side, to, low, 0), on_wall(side, to, b, 0), on_wall(side, from, a, 0)], out, paint, Stuff.BRICK if is_brick else Stuff.PLASTER)
	# A different wallpaper on each floor.
	for storey in floors + 1:
		var bottom := maxf(low, storey * STOREY)
		var most := (storey + 1) * STOREY if storey < floors else INF
		if maxf(a, b) <= bottom:
			break
		if low >= most:
			continue
		var c := clampf(a, bottom, most)
		var d := clampf(b, bottom, most)
		_quad([on_wall(side, from, bottom, THICK), on_wall(side, to, bottom, THICK), on_wall(side, to, d, THICK), on_wall(side, from, c, THICK)], -out,
				papers[storey % papers.size()] if storey < floors else BROKEN, Stuff.WALLPAPER if storey < floors else Stuff.BRICK)
	var is_ragged := absf(a - b) > 0.01 or maxf(a, b) < height() and not _is_opening(a)
	_quad([on_wall(side, from, a, 0), on_wall(side, to, b, 0), on_wall(side, to, b, THICK), on_wall(side, from, a, THICK)], Vector3.UP, BROKEN, Stuff.BRICK if is_ragged else Stuff.CONCRETE)
	if low > 0.0:
		_quad([on_wall(side, from, low, 0), on_wall(side, to, low, 0), on_wall(side, to, low, THICK), on_wall(side, from, low, THICK)], Vector3.DOWN, BROKEN, Stuff.CONCRETE)


func _is_opening(high: float) -> bool:
	return is_equal_approx(fposmod(high, STOREY), OPEN[Kind.WINDOW][2]) or is_equal_approx(fposmod(high, STOREY), OPEN[Kind.SHOP][2])


## The end of a piece, except where the next one covers it.
func _close_end(side: Face, at: float, piece: Array, which: int, others: Array, is_seen: bool, way: float) -> void:
	if not is_seen:
		return
	var open: Array = [[piece[0], piece[1 + which]]]
	for other: Array in others:
		var left: Array = []
		for part: Array in open:
			var low: float = maxf(part[0], other[0])
			var high: float = minf(part[1], other[2 - which])
			if high <= low:
				left.append(part)
				continue
			left.append([part[0], low])
			left.append([high, part[1]])
		open = left
	var along := on_wall(side, 1.0, 0, 0) - on_wall(side, 0.0, 0, 0)
	for part: Array in open:
		if part[1] - part[0] > 0.01:
			_quad([on_wall(side, at, part[0], 0), on_wall(side, at, part[1], 0), on_wall(side, at, part[1], THICK), on_wall(side, at, part[0], THICK)], along * way,
					paint if at <= 0.0 or at >= length_of(side) else BROKEN, Stuff.PLASTER if at <= 0.0 or at >= length_of(side) else Stuff.CONCRETE)


func _note_barriers(side: Face, cuts: Array[float], strips: Array) -> void:
	var from := INF
	for i in strips.size() + 1:
		var is_shut: bool = i < strips.size() and strips[i].any(func(piece: Array) -> bool: return piece[0] < 1.7 and maxf(piece[1], piece[2]) > 0.3)
		if is_shut and from == INF:
			from = cuts[i]
		elif not is_shut and from != INF:
			barriers.append([side, (from + cuts[i]) / 2.0, (cuts[i] - from) / 2.0])
			from = INF

#endregion
#region Floors

## Whether there is a floor to stand on, in that cell of that storey.
func has_floor(level: int, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= bays.x or cell.y >= bays.y or level in open_floors:
		return false
	for flight: Array in stairs:
		if level == flight[0] + 1 and cell.y == flight[1].y and (cell.x == flight[1].x or cell.x == flight[1].x + 1):
			return false
	if level == 0:
		return true
	var least := 0.0
	for corner: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var at := Vector2(cell + corner) * BAY
		least += top_at(at.x, at.y) / 4.0
	return least > level * STOREY + 0.25


## The same, without the cells that stairs go up from.
func has_room(level: int, cell: Vector2i) -> bool:
	return has_floor(level, cell) and not stairs.any(func(flight: Array) -> bool: return level == flight[0] and cell.y == flight[1].y and (cell.x == flight[1].x or cell.x == flight[1].x + 1))


func _build_floor(level: int) -> void:
	var y := level * STOREY
	var wide := size()
	for x in bays.x:
		for z in bays.y:
			var cell := Vector2i(x, z)
			if not has_floor(level, cell):
				continue
			var a := Vector3(maxf(x * BAY, THICK), y, maxf(z * BAY, THICK))
			var b := Vector3(minf((x + 1) * BAY, wide.x - THICK), y, minf((z + 1) * BAY, wide.y - THICK))
			var down := Vector3.DOWN * SLAB
			var corners := [a, Vector3(b.x, y, a.z), b, Vector3(a.x, y, b.z)]
			_quad(corners, Vector3.UP, Color(0.42, 0.3, 0.2) if level < floors else Color(0.36, 0.34, 0.33), Stuff.PLANKS if level < floors else Stuff.CONCRETE)
			_quad(corners.map(func(corner: Vector3) -> Vector3: return corner + down), Vector3.DOWN, Color(0.62, 0.58, 0.52), Stuff.CONCRETE)
			for edge in 4:
				var way: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][edge]
				if has_floor(level, cell + way):
					continue
				var from: Vector3 = corners[edge]
				var to: Vector3 = corners[(edge + 1) % 4]
				var out := Vector3(way.x, 0, way.y)
				_quad([from, to, to + down, from + down], out, BROKEN, Stuff.CONCRETE)
				if not _is_hole(level, cell + way) and cell.x + way.x >= 0 and cell.x + way.x < bays.x and cell.y + way.y >= 0 and cell.y + way.y < bays.y:
					_fray(from, to, out)


## Left open for stairs, which is tidier than a bomb.
func _is_hole(level: int, cell: Vector2i) -> bool:
	return stairs.any(func(flight: Array) -> bool: return level == flight[0] + 1 and cell.y == flight[1].y and (cell.x == flight[1].x or cell.x == flight[1].x + 1))


## Pieces that still stick out of a broken floor.
func _fray(from: Vector3, to: Vector3, out: Vector3) -> void:
	var at := 0.1
	while at < 0.85:
		var wide := _luck.randf_range(0.12, 0.3)
		var far := _luck.randf_range(0.15, 0.75)
		var a := from.lerp(to, at)
		var b := from.lerp(to, minf(at + wide, 0.95))
		var c := b.lerp(a, _luck.randf_range(0.1, 0.4)) + out * far
		var d := a.lerp(b, _luck.randf_range(0.1, 0.4)) + out * far
		var high := Vector3.DOWN * 0.03
		var low := Vector3.DOWN * (SLAB - 0.03)
		_quad([a + high, b + high, c + high, d + high], Vector3.UP, BROKEN, Stuff.CONCRETE, false)
		_quad([a + low, b + low, c + low, d + low], Vector3.DOWN, BROKEN, Stuff.CONCRETE, false)
		for edge: Array in [[b, c], [c, d], [d, a]]:
			var flat: Vector3 = (edge[1] - edge[0]).cross(Vector3.UP).normalized()
			if flat.dot((edge[0] + edge[1]) / 2.0 - (a + b + c + d) / 4.0) < 0.0:
				flat = -flat
			_quad([edge[0] + high, edge[1] + high, edge[1] + low, edge[0] + low], flat, BROKEN, Stuff.CONCRETE, false)
		at += wide + _luck.randf_range(0.02, 0.2)


## The tiles downstairs are right on the ground, so that there is no step.
func _cover_ground() -> void:
	var wide := size()
	_quad([Vector3(THICK, 0.02, THICK), Vector3(wide.x - THICK, 0.02, THICK), Vector3(wide.x - THICK, 0.02, wide.y - THICK), Vector3(THICK, 0.02, wide.y - THICK)], Vector3.UP, Color(0.5, 0.44, 0.38), Stuff.CONCRETE, false)


const STEPS := 14

func _build_stairs(flight: Array) -> void:
	var cell: Vector2i = flight[1]
	var y: float = flight[0] * STOREY
	var is_right: bool = flight[2]
	var near := maxf(cell.y * BAY, THICK)
	var far := minf((cell.y + 1) * BAY, size().y - THICK)
	var left := cell.x * BAY
	var long := 2.0 * BAY
	var at := func(share: float) -> float: return left + long * (share if is_right else 1.0 - share)
	var way := Vector3.RIGHT if is_right else Vector3.LEFT
	var paint_of := Color(0.47, 0.34, 0.23)
	var low := y + (0.021 if flight[0] == 0 else 0.0)
	for i in STEPS:
		var from: float = at.call(float(i) / STEPS)
		var to: float = at.call(float(i + 1) / STEPS)
		var before := y + STOREY * i / STEPS
		var after := y + STOREY * (i + 1) / STEPS
		_quad([Vector3(from, maxf(before, low), near), Vector3(from, after, near), Vector3(from, after, far), Vector3(from, maxf(before, low), far)], -way, paint_of.darkened(0.2), Stuff.PLANKS, false)
		_quad([Vector3(from, after, near), Vector3(to, after, near), Vector3(to, after, far), Vector3(from, after, far)], Vector3.UP, paint_of, Stuff.PLANKS, false)
		for z: float in [near, far]:
			if z > THICK and z < size().y - THICK:
				_quad([Vector3(from, low, z), Vector3(from, after, z), Vector3(to, after, z), Vector3(to, low, z)], Vector3.FORWARD if z == near else Vector3.BACK, Color(0.6, 0.55, 0.48), Stuff.CONCRETE, false)
	var end: float = at.call(1.0)
	_quad([Vector3(end, low, near), Vector3(end, y + STOREY - SLAB, near), Vector3(end, y + STOREY - SLAB, far), Vector3(end, low, far)], way, Color(0.6, 0.55, 0.48), Stuff.CONCRETE, false)
	# Feet go up a slope.
	var start: float = at.call(0.0)
	var top := y + STOREY
	_add_solid([place * Vector3(start, y, near), place * Vector3(end, top, near), place * Vector3(end, top, far), place * Vector3(start, y, far)], Vector3.UP)
	_add_solid([place * Vector3(end, y, near), place * Vector3(end, top, near), place * Vector3(end, top, far), place * Vector3(end, y, far)], place.basis * way)
	for z: float in [near, far]:
		_add_solid([place * Vector3(start, y, z), place * Vector3(end, y, z), place * Vector3(end, top, z), place * Vector3(end, top, z)], place.basis * (Vector3.FORWARD if z == near else Vector3.BACK))


## Where a flight starts and where it ends, both on the floor.
func flight_ends(flight: Array) -> Array[Vector3]:
	var cell: Vector2i = flight[1]
	var z := (maxf(cell.y * BAY, THICK) + minf((cell.y + 1) * BAY, size().y - THICK)) / 2.0
	var left := Vector3(cell.x * BAY - 0.9, 0, z)
	var right := Vector3((cell.x + 2) * BAY + 0.9, 0, z)
	var y: float = flight[0] * STOREY
	var is_right: bool = flight[2]
	return [place * ((left if is_right else right) + Vector3.UP * y), place * ((right if is_right else left) + Vector3.UP * (y + STOREY))]


## Windows upstairs that someone who comes up the stairs can walk to in a
## straight line, as [where to stand, which way to look].
func perches(level: int) -> Array:
	var found: Array = []
	for flight: Array in stairs:
		if flight[0] != level - 1:
			continue
		var top: Vector3 = place.affine_inverse() * flight_ends(flight)[1]
		for side: Face in [Face.FRONT, Face.RIGHT, Face.BACK, Face.LEFT]:
			for bay in roundi(length_of(side) / BAY):
				if kind_of(side, bay, level) != Kind.WINDOW or _is_damaged(side, bay):
					continue
				var at := on_wall(side, (bay + 0.5) * BAY, level * STOREY, THICK + 0.5)
				if _is_walkable(level, top, at):
					found.append([place * at, place.basis * out_of(side)])
	return found


func _is_walkable(level: int, from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to) / 0.3)
	for i in steps + 1:
		var at := from.lerp(to, float(i) / maxf(steps, 1))
		for aside: Vector3 in [Vector3.ZERO, Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
			var there := at + aside
			if not has_room(level, Vector2i(floori(there.x / BAY), floori(there.z / BAY))):
				return false
	return true

#endregion

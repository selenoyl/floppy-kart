class_name CityShell
extends Builder
## Wreckingham, or what is left of it. A town square in the middle, two blocks
## of ruins on either side, and the yard each team comes from at the ends. Both
## halves are the same, turned half a round, so that it is fair.

## Half of what there is to walk on, up to the houses all around.
const HALF := Vector2(135.0, 51.0)
const SHOWN := Rect2(-142, -62, 284, 124)
const TILE := 12.0
const POSTS: Array[Vector3] = [Vector3(-54, 0, 24), Vector3(-54, 0, -24), Vector3(0, 0, 0), Vector3(54, 0, -24), Vector3(54, 0, 24)]
const POST_NAMES: Array[String] = ["Last Stop", "Market Hall", "Town Square", "The Bijou", "Firehouse"]
## Which flag each block is closest to, in the half that isn't turned.
enum Spot { LAST_STOP, MARKET, SQUARE, BIJOU, FIREHOUSE }

const PLASTER: Array[Color] = [Color(0.72, 0.65, 0.52), Color(0.62, 0.48, 0.42), Color(0.53, 0.56, 0.5), Color(0.55, 0.58, 0.62), Color(0.76, 0.72, 0.64), Color(0.68, 0.57, 0.42), Color(0.58, 0.52, 0.54)]
const PAPERS: Array[Color] = [Color(0.52, 0.6, 0.48), Color(0.68, 0.48, 0.42), Color(0.47, 0.55, 0.66), Color(0.7, 0.62, 0.42), Color(0.6, 0.48, 0.58), Color(0.42, 0.56, 0.56)]
const CHAR := Color(0.13, 0.11, 0.1)
const STEEL := Color(0.3, 0.31, 0.33)
const CONCRETE := Color(0.52, 0.5, 0.46)
const SACK := Color(0.55, 0.48, 0.34)
const CREAM := Color(0.86, 0.8, 0.66)
## Of craters, in the half that isn't turned, by tile. See _build_ground.
const CRATERS: Array[Vector2i] = [Vector2i(-9, 3), Vector2i(-7, -1), Vector2i(-5, -4), Vector2i(-6, 1), Vector2i(-3, 0), Vector2i(-3, 3), Vector2i(-10, -2), Vector2i(-2, 1), Vector2i(-8, -4), Vector2i(-1, -5)]
const CRATER := 4.6
const CRATER_DEPTH := 0.85


class Perch extends IslandTrenches.Spot:
	pass


## In the way of wheels, but not of feet.
var rough: Array = []
## Every building: [the way it stands, its size, its flights of stairs, the
## Ruin], with each flight as [the storey it is on, its foot, its top].
var houses: Array = []
## Windows upstairs to look out of, for robots.
var perches: Array[IslandTrenches.Spot] = []
## Where people start, for each team.
var starts: Array = [[], []]

var ground: StaticBody3D

var _turn := Transform3D.IDENTITY
## Which half is being built.
var _half := 0
var _piles := {}
static var _shapes := {}


func _init() -> void:
	super()
	_luck.seed = 1944
	_build_ground()
	for half in 2:
		_half = half
		_turn = Transform3D(Basis(Vector3.UP, PI * half), Vector3.ZERO)
		_build_market_block()
		_build_depot_block()
		_build_square()
		_build_base()
		_build_rows()
		_build_streets()
	_turn = Transform3D.IDENTITY
	_build_fountain()
	_build_distance()
	_finish_piles()
	# Not where there is only the wall next door to look at.
	perches = perches.filter(func(perch: Perch) -> bool:
		return not [1.0, 2.5, 4.0].any(func(far: float) -> bool: return _is_in_house(perch.at + perch.out * (far + 1.0))))


func _is_in_house(at: Vector3) -> bool:
	return houses.any(func(house: Array) -> bool:
		var local: Vector3 = (house[0] as Transform3D).affine_inverse() * at
		return local.x > 0.0 and local.z > 0.0 and local.x < house[1].x and local.z < house[1].y)


## In the half that is being built.
func _at(x: float, z: float, yaw := 0.0, y := 0.0) -> Transform3D:
	return _turn * Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


## For Welder. Nothing here moves.
func loose_parts() -> Array[Node3D]:
	return []


func _mine(spot: Transform3D, half: Vector2, only_wheels := false) -> void:
	(rough if only_wheels else blocked).append([Vector2(spot.origin.x, spot.origin.z), half, spot.basis.get_euler().y])

#region The ground

static func height(x: float, z: float) -> float:
	var tile := Vector2i(floori(x / TILE), floori(z / TILE))
	var mirrored := Vector2i(-tile.x - 1, -tile.y - 1)
	if tile not in CRATERS and mirrored not in CRATERS:
		return 0.0
	var middle := (Vector2(tile) + Vector2.ONE * 0.5) * TILE
	var gap := Vector2(x, z) - middle
	var far := gap.length() / (CRATER * (1.0 + 0.06 * sin(gap.angle() * 3.0 + middle.x) + 0.05 * sin(gap.angle() * 5.0)))
	if far < 0.82:
		return 0.16 - (CRATER_DEPTH + 0.16) * (1.0 - pow(far / 0.82, 2.0))
	return 0.16 * smoothstep(1.18, 0.82, far)


## As ground.gdshader has it.
static func is_street(x: float, z: float) -> bool:
	return absf(z) < 7.0 or absf(absf(z) - 46.0) < 5.0 or absf(absf(x) - 30.0) < 6.0 or absf(absf(x) - 84.0) < 5.0 or absf(x) < 24.0 and absf(z) < 20.0


func _build_ground() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for x in range(-14, 14):
		for z in range(-7, 7):
			var tile := Vector2i(x, z)
			var is_hit := tile in CRATERS or Vector2i(-x - 1, -z - 1) in CRATERS
			var parts := 12 if is_hit else 1
			var step := TILE / parts
			for i in parts:
				for k in parts:
					var corners: Array[Vector3] = []
					for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
						var px := x * TILE + (i + corner.x) * step
						var pz := z * TILE + (k + corner.y) * step
						corners.append(Vector3(px, height(px, pz), pz))
					for corner in corners:
						tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	var mesh := tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://city/ground.gdshader")
	paint.set_shader_parameter("specks", preload("res://levels/noise.png"))
	_show(mesh, Transform3D.IDENTITY, paint).name = "Streets"
	# Apart from the rest, as mines only go into this. See CityBattle.
	ground = StaticBody3D.new()
	ground.name = "Ground"
	var holder := CollisionShape3D.new()
	holder.shape = mesh.create_trimesh_shape()
	ground.add_child(holder)
	add_child(ground)
	var around := PlaneMesh.new()
	around.size = Vector2(1400, 1400)
	_show(around, _place(Vector3.DOWN * 1.6), _paint(Color(0.27, 0.25, 0.225), 1.0)).name = "Around"
	for tile in CRATERS:
		for side: float in [1.0, -1.0]:
			var middle := (Vector2(tile) + Vector2.ONE * 0.5) * TILE * side
			rough.append([middle, Vector2.ONE * 2.6, 0.0])

#endregion
#region Houses

func _pile_at(at: Vector3) -> Ruin.Pile:
	var cell := Vector2i(floori(at.x / 62.0 + 0.5), floori(at.z / 62.0 + 0.5))
	if cell not in _piles:
		_piles[cell] = Ruin.Pile.new()
	return _piles[cell]


func _finish_piles() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://city/walls.gdshader")
	paint.set_shader_parameter("specks", preload("res://levels/noise.png"))
	for cell: Vector2i in _piles:
		_show(_piles[cell].mesh(), Transform3D.IDENTITY, paint).name = "Houses%d_%d" % [cell.x, cell.y]


## With its back left corner there. Comes with a robot's view of it.
func _ruin(x: float, z: float, bays: Vector2i, floors: int, paint: Color, more := {}) -> Ruin:
	var ruin := Ruin.new()
	ruin.bays = bays
	ruin.floors = floors
	ruin.place = _at(x, z)
	ruin.paint = paint
	for what: String in more:
		ruin.set(what, more[what])
	var first := _luck.randi() % PAPERS.size()
	ruin.papers = [PAPERS[first], PAPERS[(first + 2) % PAPERS.size()], PAPERS[(first + 3) % PAPERS.size()]]
	# Nothing to look out of next to the stairs.
	for flight: Array in ruin.stairs:
		for i in 2:
			for level in 2:
				if flight[1].y == 0:
					ruin.kinds[Vector3i(Ruin.Face.BACK, flight[1].x + i, flight[0] + level)] = Ruin.Kind.BLANK
				if flight[1].y == bays.y - 1:
					ruin.kinds[Vector3i(Ruin.Face.FRONT, flight[1].x + i, flight[0] + level)] = Ruin.Kind.BLANK
		for side: Array in [[0, Ruin.Face.LEFT], [bays.x - 2, Ruin.Face.RIGHT]]:
			if flight[1].x == side[0]:
				for level in 2:
					ruin.kinds[Vector3i(side[1], flight[1].y, flight[0] + level)] = Ruin.Kind.BLANK
	var middle := ruin.place * Vector3(ruin.size().x / 2.0, 0, ruin.size().y / 2.0)
	ruin.build(_pile_at(middle), _luck)
	_solid(ruin.solid(), Transform3D.IDENTITY)
	var yaw := PI * _half
	for bar: Array in ruin.barriers:
		var at := ruin.place * ruin.on_wall(bar[0], bar[1], 0.0, Ruin.THICK / 2.0)
		var is_across: bool = bar[0] == Ruin.Face.FRONT or bar[0] == Ruin.Face.BACK
		blocked.append([Vector2(at.x, at.z), Vector2(bar[2], Ruin.THICK / 2.0) if is_across else Vector2(Ruin.THICK / 2.0, bar[2]), yaw])
	for flight: Array in ruin.stairs:
		if flight[0] == 0:
			var at := ruin.place * (Vector3(flight[1].x + 1.0, 0, flight[1].y + 0.5) * Ruin.BAY)
			blocked.append([Vector2(at.x, at.z), Vector2(Ruin.BAY, Ruin.BAY / 2.0), yaw])
	rough.append([Vector2(middle.x, middle.z), ruin.size() / 2.0, yaw])
	houses.append([ruin.place, ruin.size(), ruin.stairs.map(func(flight: Array) -> Array: return [flight[0]] + ruin.flight_ends(flight)), ruin])
	for spot: Array in ruin.perches(1):
		var perch := Perch.new()
		perch.at = spot[0]
		perch.out = spot[1]
		perch.trench = _closest_post(perch.at)
		perches.append(perch)
	if ruin.has_rafters:
		_raise_rafters(ruin)
	if more.get("open_floors", []).is_empty():
		for level in mini(floors, 2):
			_furnish(ruin, level)
	return ruin


## What the people who lived there left behind. Never in the way of whoever goes
## up the stairs and to a window.
func _furnish(ruin: Ruin, level: int) -> void:
	var paths: Array = []
	for spot: Array in ruin.perches(level):
		for flight: Array in ruin.stairs:
			if flight[0] == level - 1:
				paths.append([ruin.flight_ends(flight)[1], spot[0]])
	var left := ruin.bays.x * ruin.bays.y / (4 if level else 5)
	for x in ruin.bays.x:
		for z: int in [0, ruin.bays.y - 1]:
			var face := Ruin.Face.BACK if z == 0 else Ruin.Face.FRONT
			if left <= 0 or _luck.randf() < 0.4 or not ruin.has_room(level, Vector2i(x, z)) or ruin.kind_of(face, x, level) != Ruin.Kind.WINDOW:
				continue
			var local := ruin.on_wall(face, (x + 0.5) * Ruin.BAY, level * Ruin.STOREY, Ruin.THICK + 0.62)
			if ruin.top_at(local.x, local.z) < (level + 1) * Ruin.STOREY + 1.0:
				continue
			var here := ruin.place * Transform3D(Basis(Vector3.UP, 0.0 if z == 0 else PI), local)
			if paths.any(func(path: Array) -> bool: return Geometry3D.get_closest_point_to_segment(here.origin, path[0], path[1]).distance_to(here.origin) < 1.75):
				continue
			left -= 1
			_put_furniture(here, _luck.randi() % 4)


## With its back to the wall, which is behind it at -z.
func _put_furniture(here: Transform3D, which: int) -> void:
	var half := Vector2(0.95, 0.45)
	match which:
		0:
			# A bed, made up in a hurry.
			_box(Vector3(1.9, 0.16, 0.95), here.translated_local(Vector3(0, 0.24, 0)), _wood(DARK_WOOD))
			_box(Vector3(1.8, 0.14, 0.87), here.translated_local(Vector3(0, 0.38, 0)), _paint(CREAM))
			_box(Vector3(1.2, 0.06, 0.93), here.translated_local(Vector3(0.28, 0.45, 0)), _paint(Color(0.45, 0.2, 0.18)), false)
			_box(Vector3(0.4, 0.1, 0.62), here.translated_local(Vector3(-0.63, 0.49, 0)), _paint(CREAM.lightened(0.3)), false)
			for side: float in [-1.0, 1.0]:
				_box(Vector3(0.07, 0.62 if side < 0.0 else 0.46, 0.95), here.translated_local(Vector3(side * 0.95, 0.31 if side < 0.0 else 0.23, 0)), _wood(DARK_WOOD), false)
			half = Vector2(1.0, 0.5)
		1:
			# Dinner was never finished.
			_box(Vector3(1.3, 0.06, 0.8), here.translated_local(Vector3(0, 0.55, 0)), _wood(WOOD))
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				_box(Vector3(0.07, 0.52, 0.07), here.translated_local(Vector3(corner.x * 0.57, 0.26, corner.y * 0.32)), _wood(DARK_WOOD), false)
			for side: float in [-1.0, 1.0]:
				_tube(0.13, 0.025, here.translated_local(Vector3(side * 0.35, 0.593, 0.05)), _paint(CREAM.lightened(0.3)), 0.16, 12)
			_tube(0.05, 0.22, here.translated_local(Vector3(0.05, 0.69, -0.15)), _paint(Color(0.1, 0.25, 0.14), 0.3), 0.03, 8)
			half = Vector2(0.65, 0.4)
		2:
			# Two armchairs and something to talk about.
			for side: float in [-1.0, 1.0]:
				var chair := here.translated_local(Vector3(side * 0.62, 0, 0))
				var cloth := _paint(Color(0.24, 0.33, 0.28) if side < 0.0 else Color(0.42, 0.27, 0.17))
				_box(Vector3(0.72, 0.3, 0.7), chair.translated_local(Vector3(0, 0.2, 0.02)), cloth)
				_box(Vector3(0.72, 0.44, 0.16), chair.translated_local(Vector3(0, 0.56, -0.28)), cloth)
				for arm: float in [-1.0, 1.0]:
					_box(Vector3(0.13, 0.16, 0.56), chair.translated_local(Vector3(arm * 0.3, 0.42, 0.07)), cloth, false)
			half = Vector2(1.0, 0.42)
		3:
			# A chest of drawers.
			_box(Vector3(1.1, 0.58, 0.46), here.translated_local(Vector3(0, 0.3, -0.2)), _wood(DARK_WOOD))
			_box(Vector3(1.18, 0.05, 0.52), here.translated_local(Vector3(0, 0.61, -0.19)), _wood(WOOD), false)
			for i in 4:
				var out := 0.1 if i == 2 else 0.0
				_box(Vector3(0.48, 0.23, 0.05 + out), here.translated_local(Vector3(-0.26 if i % 2 else 0.26, 0.17 + 0.26 * (i / 2), 0.05 + out / 2.0)), _wood(WOOD), false)
				_box(Vector3(0.12, 0.03, 0.03), here.translated_local(Vector3(-0.26 if i % 2 else 0.26, 0.19 + 0.26 * (i / 2), 0.085 + out)), _paint(STEEL, 0.4), false)
			half = Vector2(0.6, 0.48)
	if here.origin.y < 1.0:
		_mine(here, half)


static func _closest_post(at: Vector3) -> int:
	var best := 0
	for which in POSTS.size():
		if POSTS[which].distance_to(at) < POSTS[best].distance_to(at):
			best = which
	return best


## What is left of a roof, over the part that still has its walls.
func _raise_rafters(ruin: Ruin) -> void:
	var wide := ruin.size()
	var high := wide.y * 0.42
	var foot := ruin.height() + 0.02
	var wood := _wood(CHAR.lightened(0.05))
	var is_whole := func(x: float) -> bool:
		return ruin.top_at(x, 0.0) > ruin.height() - 0.05 and ruin.top_at(x, wide.y) > ruin.height() - 0.05
	var last := -1.0
	for i in ruin.bays.x * 2 + 1:
		var x := clampf(i * Ruin.BAY / 2.0, 0.12, wide.x - 0.12)
		if not is_whole.call(x):
			last = -1.0
			continue
		for side: float in [0.0, 1.0]:
			var from := Vector3(x, foot, 0.1 if side == 0.0 else wide.y - 0.1)
			var to := Vector3(x, foot + high, wide.y / 2.0)
			# Some have burnt through.
			var share := 1.0 if i % 2 == 0 else _luck.randf_range(0.35, 1.0)
			var end := from.lerp(to, share)
			_beam(ruin.place * from, ruin.place * end, 0.15, wood)
		_beam(ruin.place * Vector3(x, foot + high * 0.45, wide.y * 0.225), ruin.place * Vector3(x, foot + high * 0.45, wide.y * 0.775), 0.1, wood)
		if last >= 0.0:
			_beam(ruin.place * Vector3(last, foot + high, wide.y / 2.0), ruin.place * Vector3(x, foot + high, wide.y / 2.0), 0.17, wood)
			if _luck.randf() < 0.7:
				var side := 0.25 if _luck.randf() < 0.5 else 0.75
				_beam(ruin.place * Vector3(last, foot + high * 0.5 + 0.1, wide.y * side), ruin.place * Vector3(x, foot + high * 0.5 + 0.1, wide.y * side), 0.09, wood)
		last = x


func _beam(from: Vector3, to: Vector3, thick: float, paint: Material) -> void:
	var way := (to - from).normalized()
	var up := Vector3.UP if absf(way.y) < 0.95 else Vector3.BACK
	_box(Vector3(thick, thick, from.distance_to(to) + thick * 0.6), Transform3D(Basis.looking_at(way, up), (from + to) / 2.0), paint, false)


## A row of houses nobody gets into, seen from the street only. It starts at x,
## and the front looks towards +z before it is turned.
func _facade(here: Transform3D, bays: int, floors: int, paint: Color, bites: Array, is_brick := false) -> void:
	var long := bays * Ruin.BAY
	var ruin := Ruin.new()
	ruin.bays = Vector2i(bays, 1)
	ruin.floors = floors
	ruin.paint = paint
	ruin.is_brick = is_brick
	ruin.bites = bites
	ruin.place = here * Transform3D(Basis.IDENTITY, Vector3(0, 0, -Ruin.BAY))
	ruin.papers = [PAPERS[bays % PAPERS.size()]]
	var pile := _pile_at(here * Vector3(long / 2.0, 0, 0))
	for bay in bays:
		ruin.kinds[Vector3i(0, bay, 0)] = Ruin.Kind.DOOR if bay == bays / 2 else Ruin.Kind.SHOP if _luck.randf() < 0.35 else Ruin.Kind.WINDOW
	ruin._pile = pile
	ruin._luck = _luck
	ruin._build_side(Ruin.Face.FRONT)
	# Solid behind that, as high as the walls are there.
	var tops: Array[float] = []
	for bay in bays:
		var least := minf(ruin.top_at(bay * Ruin.BAY, Ruin.BAY), ruin.top_at((bay + 1) * Ruin.BAY, Ruin.BAY))
		tops.append(maxf(least - 1.4, 0.0) if least < ruin.height() - 0.05 else ruin.height() - 0.9)
	var back := -7.0
	var face := Ruin.BAY - Ruin.THICK
	for bay in bays:
		var x := bay * Ruin.BAY
		var top := tops[bay]
		if top <= 0.0:
			continue
		var far := x + Ruin.BAY
		ruin._quad([Vector3(x, 0, face), Vector3(x, top, face), Vector3(far, top, face), Vector3(far, 0, face)], Vector3.BACK, Color(0.045, 0.04, 0.04), Ruin.Stuff.CONCRETE, false)
		ruin._quad([Vector3(x, top, face), Vector3(far, top, face), Vector3(far, top, back), Vector3(x, top, back)], Vector3.UP, Ruin.BROKEN.darkened(0.2), Ruin.Stuff.CONCRETE, false)
		ruin._quad([Vector3(x, 0, back), Vector3(x, top, back), Vector3(far, top, back), Vector3(far, 0, back)], Vector3.FORWARD, Ruin.BROKEN, Ruin.Stuff.BRICK, false)
		for side: Array in [[x, Vector3.LEFT, tops[bay - 1] if bay > 0 else 0.0], [far, Vector3.RIGHT, tops[bay + 1] if bay < bays - 1 else 0.0]]:
			if side[2] < top:
				ruin._quad([Vector3(side[0], side[2], face), Vector3(side[0], top, face), Vector3(side[0], top, back), Vector3(side[0], side[2], back)], side[1], paint.darkened(0.1), Ruin.Stuff.BRICK, false)
	# Downstairs is boarded up, and some of the windows above too.
	for bay in bays:
		for storey in floors:
			if storey > 0 and _luck.randf() > 0.22 or tops[bay] < storey * Ruin.STOREY + 2.6:
				continue
			var open: Array = Ruin.OPEN[ruin.kind_of(Ruin.Face.FRONT, bay, storey)]
			var low: float = storey * Ruin.STOREY + open[2]
			var high: float = storey * Ruin.STOREY + open[3]
			var x := bay * Ruin.BAY
			ruin._quad([Vector3(x + open[0], low, Ruin.BAY - 0.14), Vector3(x + open[0], high, Ruin.BAY - 0.14), Vector3(x + open[1], high, Ruin.BAY - 0.14), Vector3(x + open[1], low, Ruin.BAY - 0.14)], Vector3.BACK, Color(0.4, 0.3, 0.2), Ruin.Stuff.BOARDS, false)
	var shape := BoxShape3D.new()
	shape.size = Vector3(long, 16.0, 2.0)
	_solid(shape, here * Transform3D(Basis.IDENTITY, Vector3(long / 2.0, 8.0, -1.0)))
	var middle := here * Vector3(long / 2.0, 0, -2.0)
	blocked.append([Vector2(middle.x, middle.z), Vector2(long / 2.0, 2.0), here.basis.get_euler().y])

#endregion
#region Blocks

## Two rows of houses with a courtyard between them, and the market.
func _build_market_block() -> void:
	var door := Ruin.Kind.DOOR
	var front := Ruin.Face.FRONT
	var back := Ruin.Face.BACK
	_ruin(-79, -16, Vector2i(6, 3), 3, PLASTER[_half], {stairs = [[0, Vector2i(1, 0), true], [1, Vector2i(3, 2), false]], bites = [[Vector2(0, 9), 6.5, 2.0]], has_rafters = true,
			kinds = {Vector3i(front, 3, 0): door, Vector3i(front, 5, 0): Ruin.Kind.SHOP, Vector3i(back, 4, 0): door, Vector3i(Ruin.Face.RIGHT, 1, 0): door}})
	_ruin(-54, -16, Vector2i(6, 3), 4, PLASTER[3 + _half], {stairs = [[0, Vector2i(3, 0), false]], bites = [[Vector2(18, 0), 10.0, 0.0], [Vector2(11, 9), 5.0, 6.2]],
			kinds = {Vector3i(front, 1, 0): door, Vector3i(back, 0, 0): door, Vector3i(front, 3, 0): Ruin.Kind.SHOP}})
	_ruin(-79, -41, Vector2i(5, 3), 3, PLASTER[5 - _half], {is_brick = true, stairs = [[0, Vector2i(2, 0), false]], bites = [[Vector2(15, 9), 8.0, 0.0]],
			kinds = {Vector3i(back, 0, 0): door, Vector3i(front, 1, 0): door}})
	_ruin(-54, -41, Vector2i(4, 3), 2, PLASTER[4 + _half], {bites = [[Vector2(12, 0), 11.0, 0.0], [Vector2(5, 9), 4.0, 0.0]], kinds = {Vector3i(back, 0, 0): door, Vector3i(front, 1, 0): door}})
	_heap(-79.5, -5.9, 3.0, 1.1)
	_heap(-34.4, -18.4, 4.2, 1.7)
	_heap(-64.5, -32.0, 3.6, 1.3)
	_heap(-41.5, -38.5, 4.6, 1.5)
	if _half == 0:
		_build_market(-78, -30)
	else:
		_build_firehouse(-78, -30)
	# The open side towards the square.
	_bags(-40.5, -27.5, PI / 2.0, 4.2)
	_bags(-54.0, -30.2, 0.0, 3.5)
	_bags(-47.0, -20.0, 1.2, 3.5)
	_crate(-44.3, -24.0, 0.3)
	_crate(-60.5, -18.4, 0.7, 1.0)
	_car(VehicleShapes.sedan, -46.5, -31.2, 1.35)
	_trap(-63.0, -6.0)


func _build_depot_block() -> void:
	var door := Ruin.Kind.DOOR
	var front := Ruin.Face.FRONT
	var back := Ruin.Face.BACK
	_ruin(-79, 7, Vector2i(4, 3), 3, PLASTER[2 + _half], {is_brick = _half == 1, stairs = [[0, Vector2i(1, 2), false]], bites = [[Vector2(12, 0), 7.0, 1.0]],
			kinds = {Vector3i(back, 1, 0): door, Vector3i(front, 0, 0): door, Vector3i(Ruin.Face.LEFT, 1, 0): door}})
	_ruin(-60, 7, Vector2i(8, 3), 3, PLASTER[4 - _half], {stairs = [[0, Vector2i(2, 2), true], [1, Vector2i(5, 2), false]], bites = [[Vector2(0, 0), 5.5, 3.0], [Vector2(24, 9), 6.0, 2.6]], has_rafters = true,
			kinds = {Vector3i(back, 2, 0): door, Vector3i(back, 6, 0): door, Vector3i(front, 1, 0): door, Vector3i(front, 7, 0): door, Vector3i(back, 4, 0): Ruin.Kind.SHOP}})
	_ruin(-79, 32, Vector2i(6, 3), 4, PLASTER[6 - _half], {stairs = [[0, Vector2i(3, 2), false]], bites = [[Vector2(0, 0), 8.0, 0.0], [Vector2(18, 9), 5.0, 7.0]],
			kinds = {Vector3i(front, 1, 0): door, Vector3i(back, 4, 0): door, Vector3i(Ruin.Face.RIGHT, 1, 0): door}})
	_ruin(-54, 32, Vector2i(6, 3), 3, PLASTER[1 + _half], {is_brick = _half == 0, stairs = [[0, Vector2i(1, 2), true]], bites = [[Vector2(18, 0), 9.0, 0.0]],
			kinds = {Vector3i(back, 1, 0): door, Vector3i(front, 4, 0): door, Vector3i(Ruin.Face.LEFT, 1, 0): door}})
	_heap(-66.4, 6.6, 3.0, 1.0)
	_heap(-80.0, 31.0, 4.4, 1.6)
	_heap(-36.5, 30.8, 4.2, 1.6)
	_heap(-35.4, 17.0, 3.2, 1.2)
	if _half == 0:
		_build_depot(-78, 18)
	else:
		_build_bijou(-78, 18)
	_bags(-46.5, 29.8, 0.3, 3.5)
	_bags(-54.0, 18.4, 0.0, 3.5)
	_bags(-43.0, 22.0, PI / 2.0, 4.2)
	_crate(-60.0, 30.0, 0.4)
	_crate(-48.5, 18.6, 0.9, 1.0)
	_car(VehicleShapes.hatch, -40.5, 25.6, 0.5)
	_trap(-62.6, 5.6)


## The town hall on one side, and the hotel across from it.
func _build_square() -> void:
	var door := Ruin.Kind.DOOR
	var front := Ruin.Face.FRONT
	var back := Ruin.Face.BACK
	var paint: Color = CREAM.darkened(0.1) if _half == 0 else Color(0.6, 0.36, 0.3)
	_ruin(-15, -38, Vector2i(10, 5), 3, paint, {stairs = [[0, Vector2i(2, 0), true], [1, Vector2i(6, 0), false], [2, Vector2i(2, 0), true]], bites = [[Vector2(30, 15), 11.0, 0.0], [Vector2(0, 0), 6.0, 3.6]],
			kinds = {Vector3i(front, 4, 0): door, Vector3i(front, 5, 0): door, Vector3i(front, 1, 0): door, Vector3i(back, 1, 0): door, Vector3i(back, 8, 0): door, Vector3i(Ruin.Face.LEFT, 2, 0): door}})
	# Its tower stands in front, and one walks in underneath. From the roof there
	# is a way into it, with a view all around.
	var top := {Vector3i(front, 0, 0): door, Vector3i(front, 1, 0): door, Vector3i(Ruin.Face.LEFT, 0, 0): door, Vector3i(Ruin.Face.RIGHT, 0, 0): door, Vector3i(back, 0, 3): door, Vector3i(back, 1, 3): Ruin.Kind.BLANK}
	for side: int in [front, back, Ruin.Face.LEFT, Ruin.Face.RIGHT]:
		top[Vector3i(side, -1, 4)] = Ruin.Kind.BLANK
	_ruin(-3, -23, Vector2i(2, 2), 5, paint.lightened(0.06), {kinds = top, open_floors = [1, 2], starts_at = {back: 3.0 * Ruin.STOREY + Ruin.PARAPET}, bites = [[Vector2(6, 6), 3.0, 14.4]]})
	if _half == 0:
		_build_clock()
	else:
		_build_hotel_sign()
	_words("TOWN HALL" if _half == 0 else "GRAND HOTEL", _at(-9.0, -22.96, 0.0, 3.0), 0.62, Color(0.16, 0.14, 0.13))
	_heap(15.5, -22.5, 4.8, 1.8)
	_heap(19.5, -31.0, 3.8, 1.5)
	_heap(-16.0, -38.6, 3.0, 1.2)
	_bags(-9.5, -13.5, 0.0, 4.2)
	_bags(9.0, -14.0, 0.25, 4.2)
	_bags(-16.0, -7.5, PI / 2.0 + 0.2, 4.2)
	_trap(-22.0, -9.5)
	_trap(-20.0, -12.0)
	_trap(21.5, -10.2)
	_car(VehicleShapes.van, 16.0, -14.5, 0.9)
	_crate(-12.3, -12.8, 0.3)
	_crate(5.5, -13.2, 0.1, 1.0)
	_weapon_at(Item.Kind.SNIPER, 0.0, -20.0, 45.0, 3.0 * Ruin.STOREY + 0.1)


## Sheds, a truck and sacks of sand, and the way out to the streets.
func _build_base() -> void:
	var door := Ruin.Kind.DOOR
	_ruin(-98, -40, Vector2i(3, 9), 3, PLASTER[6 - _half * 2], {stairs = [], bites = [[Vector2(9, 27), 8.0, 0.0], [Vector2(0, 0), 5.0, 2.5]], kinds = {Vector3i(Ruin.Face.LEFT, 2, 0): door, Vector3i(Ruin.Face.RIGHT, 4, 0): door, Vector3i(Ruin.Face.LEFT, 6, 0): door, Vector3i(Ruin.Face.RIGHT, 1, 0): door}})
	_ruin(-98, 13, Vector2i(3, 9), 3, PLASTER[3 - _half], {is_brick = true, stairs = [], bites = [[Vector2(0, 0), 7.0, 0.0], [Vector2(9, 27), 6.0, 3.0]], kinds = {Vector3i(Ruin.Face.LEFT, 3, 0): door, Vector3i(Ruin.Face.RIGHT, 5, 0): door, Vector3i(Ruin.Face.LEFT, 7, 0): door, Vector3i(Ruin.Face.RIGHT, 2, 0): door}})
	_heap(-90.0, -12.0, 3.6, 1.3)
	_heap(-98.5, 13.0, 3.6, 1.3)
	for z: float in [-27.0, -18.0, 20.0, 29.0]:
		_tent(-127.0, z)
	for spot: Array in [[-112.0, -12.5, 4.2, PI / 2.0], [-112.0, 12.5, 4.2, PI / 2.0], [-105.0, -5.6, 3.5, PI / 2.0], [-105.0, 5.6, 3.5, PI / 2.0], [-112.0, -33.0, 4.2, PI / 2.0], [-112.0, 33.0, 4.2, PI / 2.0]]:
		_bags(spot[0], spot[1], spot[3], spot[2])
	for spot: Array in [[-131.5, -8.5, 0.2, 1.25], [-131.0, -6.9, 0.5, 1.0], [-131.4, 9.6, 0.1, 1.25], [-122.0, 38.0, 0.7, 1.25], [-120.4, 38.6, 0.2, 1.0], [-122.5, -37.5, 0.4, 1.25]]:
		_crate(spot[0], spot[1], spot[2], spot[3])
	parking.append([_at(-118.0, -4.2, -PI / 2.0, 0.95), Level.MOTOR_POOL[0]])
	parking.append([_at(-120.0, 4.4, -PI / 2.0, 0.95), Level.MOTOR_POOL[1]])
	parking.append([_at(-113.0, 22.0, -PI / 2.0, 0.95), null])
	for i in 16:
		var spot := _at(-119.0 - 2.4 * (i % 4), [-15.5, -20.5, 15.5, 25.5][i / 4] - 1.2 * (i % 2), 0.0, 0.1)
		starts[_half].append(spot.origin)


## Ruined houses all around, with their fronts to the last street.
func _build_rows() -> void:
	var x := -147.0
	var i := 0
	while x < 146.0:
		var bays := mini([5, 7, 4, 6, 5, 8, 6][i % 7], roundi((147.0 - x) / Ruin.BAY))
		var floors: int = [3, 4, 4, 3, 5, 3, 4, 4, 5][(i + _half * 4) % 9]
		_facade(_at(x, -HALF.y), bays, floors, PLASTER[(i * 3 + _half) % 7], _some_bites(bays, floors), i % 4 == 1)
		if i % 3 == 2:
			_heap(x + 2.0, -HALF.y + 0.6, _luck.randf_range(2.6, 3.4), _luck.randf_range(0.8, 1.2), true)
		x += bays * Ruin.BAY
		i += 1
	var z := 51.0
	while z > -50.0:
		var bays := mini([6, 7, 5, 8][i % 4], roundi((z + 51.0) / Ruin.BAY))
		_facade(_at(-HALF.x, z, PI / 2.0), bays, [4, 3, 5, 4][i % 4], PLASTER[(i * 2 + _half) % 7], _some_bites(bays, 4), i % 3 == 0)
		z -= bays * Ruin.BAY
		i += 1


func _some_bites(bays: int, floors: int) -> Array:
	var found: Array = []
	for i in _luck.randi() % 3:
		found.append([Vector2(_luck.randf() * bays * Ruin.BAY, Ruin.BAY), _luck.randf_range(4.0, 8.0), _luck.randf_range(3.6, floors * Ruin.STOREY - 1.0)])
	return found

#endregion
#region Landmarks

## Iron posts and half a roof over the stalls.
func _build_market(x: float, z: float) -> void:
	var iron := _paint(Color(0.16, 0.27, 0.24), 0.6)
	var sheet := _paint(Color(0.36, 0.42, 0.4), 0.7)
	for i in 4:
		for k in 3:
			var at := _at(x + i * 4.0, z + k * 6.0)
			_tube(0.13, 4.6, at.translated_local(Vector3.UP * 2.3), iron, -1.0, 8)
			_tube(0.24, 0.3, at.translated_local(Vector3.UP * 0.15), iron, 0.16, 8)
			_mine(at, Vector2.ONE * 0.2)
	for i in 4:
		for side: float in [0.0, 1.0]:
			_beam(_at(x + i * 4.0, z + side * 12.0, 0.0, 4.6).origin, _at(x + i * 4.0, z + 6.0, 0.0, 6.6).origin, 0.14, iron)
		_beam(_at(x + i * 4.0, z, 0.0, 4.6).origin, _at(x + i * 4.0, z + 12.0, 0.0, 4.6).origin, 0.13, iron)
		_beam(_at(x + i * 4.0, z + 6.0, 0.0, 4.6).origin, _at(x + i * 4.0, z + 6.0, 0.0, 6.5).origin, 0.1, iron)
	for k: Array in [[0.0, 4.6], [6.0, 6.6], [12.0, 4.6]]:
		_beam(_at(x, z + k[0], 0.0, k[1]).origin, _at(x + 12.0, z + k[0], 0.0, k[1]).origin, 0.13, iron)
	var tilt := atan2(2.0, 6.0)
	for i in 6:
		for side: float in [-1.0, 1.0]:
			if (i * 2 + int(side > 0.0) * 3) % 7 in [3, 5]:
				continue
			_box(Vector3(1.96, 0.05, 6.5), _at(x + 1.0 + i * 2.0, z + 6.0 + side * 3.05, 0.0, 5.72) * Transform3D(Basis(Vector3.RIGHT, side * tilt), Vector3.ZERO), sheet)
	for stall: Array in [[2.0, 2.6, Color(0.7, 0.2, 0.14)], [6.0, 9.4, Color(0.2, 0.36, 0.55)], [10.0, 2.6, Color(0.8, 0.6, 0.2)]]:
		_stall(x + stall[0], z + stall[1], stall[2])
	_box(Vector3(4.1, 0.72, 0.08), _at(x + 12.11, z + 6.0, PI / 2.0, 5.15), iron, false)
	_words("MARKET HALL", _at(x + 12.155, z + 6.0, PI / 2.0, 5.15), 0.6, Color(0.92, 0.88, 0.76))


func _stall(x: float, z: float, cloth: Color) -> void:
	_box(Vector3(2.6, 0.08, 1.1), _at(x, z, 0.0, 0.92), _wood(WOOD))
	_box(Vector3(2.4, 0.84, 0.06), _at(x, z + 0.45, 0.0, 0.46), _wood(DARK_WOOD))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.08, 2.1, 0.08), _at(x + side * 1.2, z - 0.48, 0.0, 1.05), _wood(DARK_WOOD), false)
		_box(Vector3(0.08, 1.75, 0.08), _at(x + side * 1.2, z + 0.53, 0.0, 0.875), _wood(DARK_WOOD), false)
	for i in 6:
		_box(Vector3(0.48, 0.03, 1.35), _at(x - 1.2 + i * 0.48, z, 0.0, 1.95) * Transform3D(Basis(Vector3.RIGHT, 0.34), Vector3.ZERO), _paint(cloth if i % 2 else CREAM), false)
	for i in 3:
		_box(Vector3(0.6, 0.24, 0.6), _at(x - 0.8 + i * 0.8, z - 0.1, 0.1 * i, 1.08), _wood(WOOD.lightened(0.1)), false)
	_mine(_at(x, z), Vector2(1.3, 0.56))


func _build_firehouse(x: float, z: float) -> void:
	var right := Ruin.Face.RIGHT
	_ruin(x, z, Vector2i(4, 4), 2, Color(0.5, 0.2, 0.15), {is_brick = true, open_floors = [1], bites = [[Vector2(0, 0), 7.0, 2.6]],
			kinds = {Vector3i(right, 1, 0): Ruin.Kind.GATE, Vector3i(right, 2, 0): Ruin.Kind.GATE, Vector3i(Ruin.Face.FRONT, 1, 0): Ruin.Kind.DOOR, Vector3i(Ruin.Face.BACK, 2, 0): Ruin.Kind.DOOR, Vector3i(right, 1, 1): Ruin.Kind.BLANK, Vector3i(right, 2, 1): Ruin.Kind.BLANK}})
	_words("FIREHOUSE", _at(x + 12.03, z + 6.0, PI / 2.0, 4.6), 0.9, CREAM)
	_fire_truck(x + 5.4, z + 4.5)


## Left where it was when the roof came down.
func _fire_truck(x: float, z: float) -> void:
	var red := _paint(Color(0.62, 0.09, 0.06), 0.5)
	var dark := _paint(CHAR, 0.6)
	var here := _at(x, z)
	_box(Vector3(5.6, 0.3, 1.9), here.translated_local(Vector3(0, 0.62, 0)), dark, false)
	_box(Vector3(3.3, 1.1, 2.0), here.translated_local(Vector3(-1.2, 1.32, 0)), red, false)
	_box(Vector3(1.3, 1.5, 1.96), here.translated_local(Vector3(1.25, 1.52, 0)), red, false)
	_box(Vector3(1.1, 0.55, 2.0), here.translated_local(Vector3(1.28, 1.86, 0)), _paint(Color(0.06, 0.08, 0.1), 0.2), false)
	_box(Vector3(0.95, 0.75, 1.7), here.translated_local(Vector3(2.35, 1.14, 0)), red, false)
	_box(Vector3(0.1, 0.5, 1.2), here.translated_local(Vector3(2.85, 1.1, 0)), _paint(Color(0.66, 0.64, 0.58), 0.4), false)
	for side: float in [-1.0, 1.0]:
		for along: float in [-1.9, 2.0]:
			_tube(0.48, 0.3, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(along, 0.48, side * 0.82)), dark, -1.0, 14)
			_tube(0.22, 0.34, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(along, 0.48, side * 0.82)), red, -1.0, 10)
		_box(Vector3(3.9, 0.07, 0.07), here.translated_local(Vector3(-0.9, 1.98, side * 0.3)), _wood(WOOD), false)
	for i in 9:
		_box(Vector3(0.05, 0.05, 0.56), here.translated_local(Vector3(-2.7 + i * 0.44, 1.98, 0)), _wood(WOOD), false)
	for along: float in [-2.3, 0.4]:
		_box(Vector3(0.08, 0.12, 0.8), here.translated_local(Vector3(along, 1.905, 0)), dark, false)
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.7, 1.95, 2.0)
	_solid(shape, here.translated_local(Vector3(0, 0.98, 0)))
	_mine(here, Vector2(2.9, 1.05))


## Where the trams sleep.
func _build_depot(x: float, z: float) -> void:
	var right := Ruin.Face.RIGHT
	_ruin(x, z, Vector2i(4, 4), 2, Color(0.58, 0.52, 0.42), {open_floors = [1, 2], bites = [[Vector2(0, 12), 7.0, 2.0]],
			kinds = {Vector3i(right, 0, 0): Ruin.Kind.GATE, Vector3i(right, 2, 0): Ruin.Kind.GATE, Vector3i(Ruin.Face.FRONT, 2, 0): Ruin.Kind.DOOR, Vector3i(Ruin.Face.BACK, 2, 0): Ruin.Kind.DOOR, Vector3i(Ruin.Face.LEFT, 1, 0): Ruin.Kind.DOOR, Vector3i(right, 1, 1): Ruin.Kind.BLANK, Vector3i(right, 2, 1): Ruin.Kind.BLANK}})
	_words("LAST STOP", _at(x + 12.03, z + 6.0, PI / 2.0, 4.6), 0.9, Color(0.16, 0.14, 0.13))
	_tram(x + 6.0, z + 7.6, 0.0, Color(0.16, 0.36, 0.3))


func _tram(x: float, z: float, yaw: float, color: Color) -> void:
	var here := _at(x, z, yaw)
	var dark := _paint(CHAR, 0.6)
	_box(Vector3(6.6, 0.4, 1.7), here.translated_local(Vector3(0, 0.45, 0)), dark, false)
	_box(Vector3(8.4, 0.95, 2.1), here.translated_local(Vector3(0, 1.1, 0)), _paint(color, 0.6), false)
	_box(Vector3(8.2, 0.93, 1.98), here.translated_local(Vector3(0, 2.02, 0)), _paint(Color(0.06, 0.08, 0.1), 0.25), false)
	for i in 8:
		var along := -4.1 + i * 8.2 / 7.0
		if i % 7:
			_box(Vector3(0.16, 0.95, 2.08), here.translated_local(Vector3(along, 2.02, 0)), _paint(CREAM, 0.6), false)
			continue
		# The driver has to see something too.
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.16, 0.95, 0.2), here.translated_local(Vector3(along, 2.02, side * 0.94)), _paint(CREAM, 0.6), false)
	_box(Vector3(8.44, 0.16, 2.14), here.translated_local(Vector3(0, 1.6, 0)), _paint(CREAM, 0.6), false)
	_box(Vector3(8.5, 0.24, 2.16), here.translated_local(Vector3(0, 2.6, 0)), _paint(CREAM, 0.6), false)
	_box(Vector3(7.2, 0.2, 1.4), here.translated_local(Vector3(0, 2.8, 0)), _paint(color, 0.6), false)
	for end: float in [-1.0, 1.0]:
		_tube(0.16, 0.06, here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(end * 4.22, 1.2, 0)), _paint(Color(0.85, 0.8, 0.6), 0.3), -1.0, 12)
		for side: float in [-1.0, 1.0]:
			_tube(0.36, 0.14, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(end * 2.0, 0.36, side * 0.72)), dark, -1.0, 12)
	var shape := BoxShape3D.new()
	shape.size = Vector3(8.5, 2.9, 2.16)
	_solid(shape, here.translated_local(Vector3(0, 1.46, 0)))
	_mine(here, Vector2(4.3, 1.1))


func _build_bijou(x: float, z: float) -> void:
	var right := Ruin.Face.RIGHT
	var kinds := {Vector3i(right, 1, 0): Ruin.Kind.GATE, Vector3i(right, 2, 0): Ruin.Kind.GATE, Vector3i(Ruin.Face.FRONT, 1, 0): Ruin.Kind.DOOR, Vector3i(Ruin.Face.BACK, 2, 0): Ruin.Kind.DOOR, Vector3i(Ruin.Face.LEFT, -1, 0): Ruin.Kind.BLANK, Vector3i(Ruin.Face.LEFT, -1, 1): Ruin.Kind.BLANK, Vector3i(right, 1, 1): Ruin.Kind.BLANK, Vector3i(right, 2, 1): Ruin.Kind.BLANK}
	_ruin(x, z, Vector2i(4, 4), 2, Color(0.36, 0.17, 0.2), {kinds = kinds, open_floors = [1, 2], bites = [[Vector2(0, 0), 6.0, 3.0]]})
	# The awning with the lights, and what is on.
	var gold := _paint(Color(0.8, 0.58, 0.22), 0.5)
	_box(Vector3(2.2, 0.9, 7.4), _at(x + 13.12, z + 6.0, 0.0, 3.85), gold)
	_box(Vector3(0.06, 0.62, 7.0), _at(x + 14.24, z + 6.0, 0.0, 3.85), _paint(CREAM, 0.7), false)
	for i in 15:
		_tube(0.07, 0.09, _at(x + 14.25, z + 2.5 + i * 0.5, 0.0, 4.2) * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), _paint(Color(1.0, 0.9, 0.6) if i % 4 else Color(0.25, 0.22, 0.2), 0.3), -1.0, 8)
	_words("NO SHOW TODAY", _at(x + 14.28, z + 6.0, PI / 2.0, 3.8), 0.5, Color(0.12, 0.1, 0.1))
	_words("THE BIJOU", _at(x + 12.03, z + 6.0, PI / 2.0, 5.3), 1.0, Color(0.95, 0.72, 0.3))
	# Rows of seats that look at the screen.
	_box(Vector3(0.08, 3.0, 6.4), _at(x + 0.4, z + 6.0, 0.0, 2.4), _paint(Color(0.85, 0.84, 0.8)), false)
	for row in 3:
		for block: float in [-1.0, 1.0]:
			var here := _at(x + 3.4 + row * 1.8, z + 6.0 + block * 2.5)
			_box(Vector3(0.14, 0.75, 2.8), here.translated_local(Vector3(0.25, 0.55, 0)), _paint(Color(0.45, 0.1, 0.12)), true)
			_box(Vector3(0.5, 0.16, 2.8), here.translated_local(Vector3(-0.07, 0.42, 0)), _paint(Color(0.52, 0.13, 0.14)), false)
			for leg: float in [-1.3, 0.0, 1.3]:
				_box(Vector3(0.4, 0.34, 0.08), here.translated_local(Vector3(0.0, 0.17, leg)), _paint(CHAR), false)
			_mine(here, Vector2(0.35, 1.45))


func _build_clock() -> void:
	for turn in 4:
		var face := _at(0.0, -20.0, turn * PI / 2.0, 14.4).translated_local(Vector3(0, 0, 3.0))
		if turn == 2:
			continue
		_tube(1.25, 0.16, face * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.06)), _paint(CHAR.lightened(0.1), 0.6), -1.0, 28)
		_tube(1.1, 0.2, face * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.06)), _paint(Color(0.92, 0.9, 0.82), 0.7), -1.0, 28)
		for hour in 12:
			_box(Vector3(0.07, 0.24, 0.03), face * Transform3D(Basis(Vector3.BACK, hour * TAU / 12.0), Basis(Vector3.BACK, hour * TAU / 12.0) * Vector3(0, 0.92, 0) + Vector3(0, 0, 0.165)), _paint(CHAR), false)
		for hand: Array in [[0.9, 0.08, 1.1], [0.62, 0.11, -0.7]]:
			var spin := Basis(Vector3.BACK, hand[2])
			_box(Vector3(hand[1], hand[0], 0.03), face * Transform3D(spin, spin * Vector3(0, hand[0] / 2.0 - 0.1, 0) + Vector3(0, 0, 0.18 if hand[0] > 0.7 else 0.168)), _paint(CHAR), false)


func _build_hotel_sign() -> void:
	# It hangs on the corner of the tower, one letter on top of the other.
	var here := _at(-3.0, -18.2, 0.0, 0.0)
	_box(Vector3(1.0, 6.2, 0.3), here.translated_local(Vector3(-0.62, 12.4, 0)), _paint(Color(0.13, 0.2, 0.27), 0.6), false)
	for high: float in [9.9, 14.9]:
		_box(Vector3(0.3, 0.1, 0.1), here.translated_local(Vector3(-0.05, high, 0)), _paint(STEEL), false)
	for i in 5:
		for side: float in [0.0, PI]:
			_words("HOTEL"[i], here * Transform3D(Basis(Vector3.UP, side), Vector3(-0.62, 14.75 - i * 1.18, 0.16 * cos(side))), 1.1, Color(0.95, 0.72, 0.3))


func _build_fountain() -> void:
	var stone := _paint(CONCRETE.lightened(0.1))
	for i in 12:
		if i % 3 == 1:
			# Blown away, which makes it easier to get in.
			continue
		var turn := i * TAU / 12.0
		var here := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO).translated_local(Vector3(0, 0.3, 4.6))
		_box(Vector3(2.44, 0.6, 0.44), here, stone)
		_box(Vector3(2.52, 0.12, 0.6), here.translated_local(Vector3(0, 0.34, 0)), _paint(CONCRETE.lightened(0.2)))
		_block(here.origin, Vector2(1.25, 0.32), turn)
	_tube(0.95, 0.5, _place(Vector3(0, 0.25, 0)), stone, 0.85, 12)
	_tube(0.6, 0.24, _place(Vector3(0, 0.62, 0)), _paint(CONCRETE.lightened(0.2)), 0.5, 12)
	var foot := CylinderShape3D.new()
	foot.radius = 0.9
	foot.height = 0.74
	_solid(foot, _place(Vector3.UP * 0.37))
	_block(Vector3.ZERO, Vector2.ONE * 0.9)


func _words(text: String, place: Transform3D, size: float, ink: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = LILITA
	label.font_size = 96
	label.pixel_size = size / 96.0
	label.outline_size = 0
	label.modulate = ink
	label.double_sided = false
	label.transform = place
	add_child(label)

#endregion
#region Smaller things

func _weapon_at(kind: Item.Kind, x: float, z: float, seconds: float, y := 0.1) -> void:
	_weapon(kind, _at(x, z, 0.0, y).origin, seconds)


func _bags(x: float, z: float, yaw: float, length: float, rows := 3) -> void:
	var bag := CapsuleMesh.new()
	bag.radius = 0.2
	bag.height = 0.78
	bag.radial_segments = 8
	bag.rings = 2
	var here := _at(x, z, yaw)
	var count := roundi(length / 0.7)
	for row in rows:
		for i in count - row % 2:
			var along := (i - (count - 1 - row % 2) / 2.0) * 0.7
			var place := here.translated_local(Vector3(along, 0.15 + row * 0.3, 0)) * Transform3D(Basis(Vector3.UP, _luck.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, PI / 2.0).scaled(Vector3(1.0, 1.0, 1.35)), Vector3.ZERO)
			_show(bag, place, _paint(SACK.darkened(0.07 * ((i * 7 + row * 3) % 3))))
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, rows * 0.3 + 0.1, 0.5)
	_solid(shape, here.translated_local(Vector3.UP * (rows * 0.15 + 0.05)))
	_mine(here, Vector2(length / 2.0, 0.3))


func _crate(x: float, z: float, yaw: float, size := 1.25) -> void:
	var here := _at(x, z, yaw, size / 2.0)
	_box(Vector3.ONE * (size - 0.08), here, _wood(WOOD))
	for axis in 3:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
			var half := size / 2.0 - 0.06
			var turn: Basis = [Basis.IDENTITY, Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.BACK, PI / 2.0)][axis]
			_box(Vector3(0.12, size - 0.01 * axis, 0.12), here * Transform3D(turn, turn * Vector3(corner.x * half, 0, corner.y * half)), _wood(DARK_WOOD), false)
	_mine(here, Vector2.ONE * size / 2.0)


## Three beams that touch in the middle and stand on three of their ends, as on
## the beaches of Crash Island.
func _trap(x: float, z: float) -> void:
	var beam := 2.3
	var thick := 0.24
	var paint := _paint(Color(0.33, 0.25, 0.21).lightened(0.07 * (_luck.randi() % 3)), 0.75)
	var turn := _turn.basis * Basis(Vector3.UP, _luck.randf() * TAU) * Basis(Quaternion(Vector3.ONE.normalized(), Vector3.UP))
	var middle := _at(x, z, 0.0, beam / 2.0 / sqrt(3.0) - 0.05).origin
	var half := thick / 2.0
	for part: Array in [[Basis.IDENTITY, Vector3(0, half, -half)], [Basis(Vector3.BACK, PI / 2.0), Vector3(-half, 0, half)], [Basis(Vector3.UP, PI / 2.0), Vector3(half, -half, 0)]]:
		var here := Transform3D(turn * part[0], middle + turn * part[1])
		for edge: float in [-1.0, 1.0]:
			_box(Vector3(beam, 0.03, thick), here.translated_local(Vector3.UP * edge * (half - 0.015)), paint, false)
		_box(Vector3(beam, thick - 0.06, 0.03), here, paint, false)
		var shape := BoxShape3D.new()
		shape.size = Vector3(beam, thick, thick)
		_solid(shape, here)
	_mine(_at(x, z), Vector2.ONE * 0.8)


## Bricks and lumps of wall, in three shapes. Anyone can climb over them, but
## wheels had better not.
func _heap(x: float, z: float, wide: float, high: float, is_low := false) -> void:
	var which := _luck.randi() % 3
	var here := _at(x, z, _luck.randf() * TAU)
	here.basis = here.basis * Basis.from_scale(Vector3(wide, high, wide))
	_show(_heap_mesh(which, false), here, _by_corner())
	var bits := _at(x, z, _luck.randf() * TAU)
	_show(_bits_mesh(which, wide, high), bits, _by_corner())
	_solid(_heap_shape(which, wide, high), Transform3D(here.basis.orthonormalized(), here.origin))
	_mine(_at(x, z), Vector2.ONE * wide * (0.6 if is_low else 0.8), true)


func _by_corner() -> StandardMaterial3D:
	var paint := _paint(Color(1.0, 1.0, 1.0, 0.99), 0.95)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	return paint


static func _heap_height(far: float) -> float:
	return 1.0 - pow(far, 1.25)


static func _heap_spots(which: int) -> Array:
	var luck := RandomNumberGenerator.new()
	luck.seed = 70 + which
	var rings: Array = [[Vector3.UP * 0.98]]
	for ring: float in [0.3, 0.62, 1.0]:
		var spots: Array = []
		for i in 11:
			var turn := (i + luck.randf_range(-0.2, 0.2)) * TAU / 11.0
			var far := ring * luck.randf_range(0.93, 1.07)
			spots.append(Vector3(cos(turn) * far, maxf(_heap_height(minf(far, 1.0)) * luck.randf_range(0.92, 1.08), 0.0) if ring < 1.0 else -0.05, sin(turn) * far))
		rings.append(spots)
	return rings


static func _heap_mesh(which: int, _flat: bool) -> Mesh:
	var key := ["heap", which]
	if key in _shapes:
		return _shapes[key]
	var luck := RandomNumberGenerator.new()
	luck.seed = 90 + which
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := _heap_spots(which)
	for ring in range(1, rings.size()):
		for i in 11:
			var k := (i + 1) % 11
			var faces: Array = [[rings[0][0], rings[1][i], rings[1][k]]] if ring == 1 else [[rings[ring - 1][i], rings[ring][i], rings[ring][k]], [rings[ring - 1][i], rings[ring][k], rings[ring - 1][k]]]
			for face: Array in faces:
				var normal: Vector3 = (face[2] - face[0]).cross(face[1] - face[0]).normalized()
				if normal.y < 0.0:
					normal = -normal
					face = [face[0], face[2], face[1]]
				tool.set_normal(normal)
				tool.set_color(Color(0.3, 0.26, 0.225).lerp(Color(0.34, 0.2, 0.15), luck.randf() * 0.6).darkened(luck.randf() * 0.25))
				for spot: Vector3 in face:
					tool.add_vertex(spot)
	_shapes[key] = tool.commit()
	return _shapes[key]


static func _heap_shape(which: int, wide: float, high: float) -> ConvexPolygonShape3D:
	var shape := ConvexPolygonShape3D.new()
	var spots := PackedVector3Array()
	for ring: Array in _heap_spots(which):
		for spot: Vector3 in ring:
			spots.append(spot * Vector3(wide, high, wide))
	shape.points = spots
	return shape


## The bigger lumps on top, half sunk in.
static func _bits_mesh(which: int, wide: float, high: float) -> Mesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = 120 + which
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 15:
		var far := sqrt(luck.randf()) * 0.95
		var turn := luck.randf() * TAU
		var at := Vector3(cos(turn) * far * wide, _heap_height(far) * high, sin(turn) * far * wide)
		var is_slab := i < 4
		var size := Vector3(luck.randf_range(0.6, 1.1), 0.16, luck.randf_range(0.5, 0.9)) if is_slab else Vector3(0.34, 0.17, 0.2) * luck.randf_range(0.8, 1.5)
		var basis := Basis.from_euler(Vector3(luck.randf_range(-0.35, 0.35), luck.randf() * TAU, luck.randf_range(-0.35, 0.35)))
		FortShell._brick(tool, size, Transform3D(basis, at), Color(0.58, 0.54, 0.48).darkened(luck.randf() * 0.2) if is_slab else Color(0.52, 0.24, 0.16).darkened(luck.randf() * 0.25))
	return tool.commit()


## Burnt out, and standing on its rims.
func _car(make: Callable, x: float, z: float, yaw: float) -> void:
	var mesh: Mesh = make.call()
	var car := MultiMeshInstance3D.new()
	car.multimesh = MultiMesh.new()
	car.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	car.multimesh.use_custom_data = true
	car.multimesh.use_colors = true
	car.multimesh.mesh = mesh
	car.multimesh.instance_count = 1
	car.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	car.multimesh.set_instance_color(0, Color.WHITE)
	car.multimesh.set_instance_custom_data(0, Color([Color(0.13, 0.07, 0.045), Color(0.06, 0.055, 0.05), Color(0.16, 0.09, 0.05)][_luck.randi() % 3], 0))
	if "wreck" not in _shapes:
		_shapes["wreck"] = ShaderMaterial.new()
		_shapes["wreck"].shader = preload("res://city/wreck.gdshader")
		_shapes["wreck"].set_shader_parameter("specks", preload("res://levels/noise.png"))
	car.material_override = _shapes["wreck"]
	car.name = "Wreck%d" % get_child_count()
	# The tires are gone.
	car.transform = _at(x, z, yaw, -0.1)
	add_child(car)
	var box := mesh.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = box.size * Vector3(0.96, 0.62, 0.98)
	_solid(shape, car.transform.translated_local(Vector3(0, shape.size.y / 2.0, box.get_center().z)))
	var cabin := BoxShape3D.new()
	cabin.size = box.size * Vector3(0.8, 0.94, 0.42)
	_solid(cabin, car.transform.translated_local(Vector3(0, cabin.size.y / 2.0, box.get_center().z + box.size.z * 0.06)))
	_mine(car.transform, Vector2(box.size.x, box.size.z) / 2.0)


func _tent(x: float, z: float) -> void:
	var cloth := _paint(Color(0.42, 0.44, 0.3), 0.95)
	var here := _at(x, z)
	var half := 1.9
	var tall := 2.3
	var long := 4.4
	var slope := Vector2(half, tall).length()
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, side * atan2(half, tall))
		_box(Vector3(0.06, slope + 0.1, long), here * Transform3D(Basis(Vector3.BACK, side * atan2(half, tall)), Vector3(side * half / 2.0, tall / 2.0, 0)), cloth)
		_box(Vector3(0.07, tall + 0.1, 0.07), here.translated_local(Vector3(0, tall / 2.0, side * (long / 2.0 - 0.1))), _wood(DARK_WOOD), false)
	# A bed inside.
	_box(Vector3(0.8, 0.1, 1.9), here.translated_local(Vector3(-0.75, 0.32, 0)), _paint(Color(0.5, 0.47, 0.38)), false)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.8, 0.3, 0.06), here.translated_local(Vector3(-0.75, 0.14, side * 0.8)), _wood(DARK_WOOD), false)
	_mine(here, Vector2(half + 0.1, long / 2.0))


## Lamps, wrecks and barricades along the streets of this half.
func _build_streets() -> void:
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var x := -96.0 + i * 20.0 + side * 3.0
			if absf(x + 84.0) > 6.5 and absf(x + 30.0) > 7.5 and x < -25.0:
				_lamp(x, side * 5.9, side, _luck.randf() < 0.35)
	_tram_wreck()
	_car(VehicleShapes.sedan, -72.0, -3.2, 1.2)
	_car(VehicleShapes.hatch, -47.0, 3.4, 2.1)
	_car(VehicleShapes.bus, -84.6, 25.0, 0.22)
	_car(VehicleShapes.pickup, -58.0, 45.4, 1.75)
	_car(VehicleShapes.sedan, -30.5, -33.0, 0.3)
	_car(VehicleShapes.hatch, -93.0, -46.4, 1.4)
	_car(VehicleShapes.van, -8.0, -45.6, 1.75)
	_bags(-57.0, -2.6, PI / 2.0, 4.2)
	_bags(-88.0, 4.4, PI / 2.0, 3.5)
	_bags(-26.0, -24.0, 0.2, 3.5)
	_bags(-33.6, 9.0, PI / 2.0, 3.5)
	_bags(-70.0, 44.0, PI / 2.0, 3.5)
	_bags(-43.0, -44.2, PI / 2.0, 3.5)
	_bags(-16.0, 44.0, PI / 2.0, 3.5)
	for spot: Array in [[-87.0, -2.0], [-88.2, 1.2], [-32.5, 42.6], [-27.6, 46.0], [-32.0, -43.0], [-83.5, -20.0], [-81.5, -22.6]]:
		_trap(spot[0], spot[1])
	_heap(-25.0, -15.5, 3.0, 1.1)
	_heap(-88.5, 33.0, 3.6, 1.3)
	_heap(-20.0, 42.2, 3.2, 1.1)
	_heap(-60.5, -42.0, 3.0, 1.0)
	for at: Array in [[-90.0, -6.1], [-36.6, -5.6], [-69.0, 42.0], [-62.5, -33.0], [-35.4, 41.2]]:
		_barrel(_at(at[0], at[1]).origin)
		_mine(_at(at[0], at[1]), Vector2.ONE * 0.35)
	_weapon_at(Item.Kind.BAZOOKA, -30.0, 24.0, 45.0)
	_weapon_at(Item.Kind.MACHINE_GUN, -84.0, -33.0, 45.0)


## Blown off its rails, across half of the street.
func _tram_wreck() -> void:
	_tram(-20.5, 2.4, 0.32, Color(0.5, 0.17, 0.12))


func _lamp(x: float, z: float, side: float, is_broken: bool) -> void:
	var iron := _paint(Color(0.14, 0.16, 0.16), 0.6)
	var here := _at(x, z, 0.0 if side > 0.0 else PI)
	_tube(0.16, 0.5, here.translated_local(Vector3.UP * 0.25), iron, 0.11, 8)
	var tall := 1.9 if is_broken else 4.6
	_tube(0.075, tall, here.translated_local(Vector3.UP * (0.4 + tall / 2.0)), iron, -1.0, 8)
	if is_broken:
		# The rest hangs down from there.
		var bend := here.translated_local(Vector3(0, 0.4 + tall, 0)) * Transform3D(Basis(Vector3.BACK, 2.35), Vector3.ZERO)
		_tube(0.07, 2.3, bend.translated_local(Vector3.UP * 1.1), iron, -1.0, 8)
		_mine(here.translated_local(Vector3(-0.8, 0, 0)), Vector2(0.85, 0.12))
	else:
		_tube(0.05, 1.3, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 4.9, -0.58)), iron, -1.0, 6)
		_tube(0.26, 0.2, here.translated_local(Vector3(0, 4.84, -1.15)), iron, 0.1, 10)
	_mine(_at(x, z), Vector2.ONE * 0.12)


## The rest of the town, and smoke.
func _build_distance() -> void:
	var dark := _paint(Color(0.3, 0.29, 0.28))
	for i in 46:
		var turn := i * TAU / 46.0
		var far := 1.0 + 0.25 * _luck.randf()
		var at := Vector3(cos(turn) * 225.0 * far, 0, sin(turn) * 150.0 * far)
		var wide := _luck.randf_range(14.0, 30.0)
		var high := _luck.randf_range(9.0, 24.0)
		_box(Vector3(wide, high, 16.0), _place(at + Vector3.UP * (high / 2.0 - 1.6), atan2(-at.x, -at.z)), dark, false)
		if i % 3 == 0:
			_box(Vector3(wide * 0.35, high * 0.5, 15.0), _place(at + Vector3.UP * (high * 1.25 - 1.7), atan2(-at.x, -at.z)).translated_local(Vector3(wide * 0.25, 0, 0)), dark, false)
	# A church that has come through it all.
	_box(Vector3(9, 34, 9), _place(Vector3(70, 15.4, -165)), dark, false)
	_tube(6.4, 24.0, _place(Vector3(70, 44.4, -165), PI / 4.0), dark, 0.05, 4)
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://city/smoke.gdshader")
	smoke.set_shader_parameter("specks", preload("res://levels/noise.png"))
	for spot: Array in [[-150.0, -150.0, 34.0], [20.0, -175.0, 44.0], [185.0, -95.0, 38.0], [-205.0, 70.0, 40.0], [60.0, 170.0, 44.0], [-80.0, 165.0, 34.0]]:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(spot[2], spot[2] * 2.6)
		var cloud := _show(sheet, Transform3D(Basis(Vector3.UP, atan2(-spot[0], -spot[1])), Vector3(spot[0], spot[2] * 1.25, spot[1])), smoke)
		cloud.owner = null
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.name = "Smoke%d" % get_child_count()

#endregion

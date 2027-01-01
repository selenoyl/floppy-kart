class_name IslandShell
extends Node3D
## Builds everything that stands on the island: a place around each of the five
## flags, the ship the attackers come from and a lot of palm trees. Remembers
## what is in the way, for robots to walk around.

const HUT := Vector3(6.4, 2.7, 5.2)
const DOOR := 1.7
const WALL := 0.22
const STAND_HEIGHT := 0.3
const BUNKER := Vector3(9.0, 2.5, 6.5)
## How far nothing grows in front of a parked vehicle.
const WAY_OUT := 13.0
const BUNKER_WALL := 0.5
const RAMP_LENGTH := 7.5
const PALMS := 170
const ROCKS := 30
const BUSHES := 78
## Taller than people, so that nobody sees all the way across the island.
const THICKETS := 195
const TREES := 90
## Only what looks for people notices it: bullets and people go through.
const LEAVES := 128
const SEED := 1943

const WOOD := Color(0.6, 0.4, 0.22)
const DARK_WOOD := Color(0.4, 0.26, 0.15)
const BAMBOO := Color(0.86, 0.74, 0.46)
const STRAW := Color(0.66, 0.47, 0.22)
const CONCRETE := Color(0.62, 0.61, 0.56)
const BAG := Color(0.78, 0.68, 0.48)
const OLIVE := Color(0.38, 0.45, 0.24)
const STEEL := Color(0.32, 0.34, 0.36)
const ROCK := Color(0.5, 0.45, 0.39)
const LEAF := Color(0.24, 0.56, 0.16)
const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const BARREL := preload("res://army/fuel_barrel.tscn")
const BOAT := preload("res://karts/stats/landing_boat.tres")

## What can't be walked through: the middle, half the size, and the turn.
var blocked: Array = []
## For tests: every piece as it was before they were welded together.
static var keeps_records := false
static var records: Array = []
## See Dummy.ladders.
var ladders: Array = []
## Rooms with one door: the middle, half the size, the turn, and a point on
## either side of the door.
var rooms: Array = []
## Where vehicles stand, as [Transform3D, KartStats], and no KartStats for one
## of the karts people make themselves. The boats on the ship come first.
var parking: Array = []
## Where the flags are.
var posts: Array[Vector3] = []
## Next to the radio in the bunker.
var radio_at := Vector3.ZERO
var thatch := STRAW
var cane := BAMBOO
var radio_lamp: MeshInstance3D

var _paints := {}
var _bodies: StaticBody3D
var _leaves: StaticBody3D
var _luck := RandomNumberGenerator.new()


## The place of a flag, with the sea on one side: -z points out of the horseshoe.
static func site(which: int) -> Transform3D:
	var there: Vector2 = IslandGround.land.posts[which]
	return Transform3D(Basis(Vector3.UP, -there.x), IslandGround.on_round(there.x, there.y))


func _init() -> void:
	name = "Shell"
	_bodies = StaticBody3D.new()
	_bodies.name = "Bodies"
	add_child(_bodies)
	_luck.seed = SEED
	add_child(IslandGround.new())
	for team in 2:
		IslandShip.build(self, team)
	for i in IslandGround.land.posts.size():
		var here := site(i)
		posts.append(here.origin + Vector3.UP * STAND_HEIGHT)
		_tube(1.5, STAND_HEIGHT + 0.4, _place(here.origin + Vector3.UP * (STAND_HEIGHT - 0.4) / 2.0), _paint(CONCRETE), 1.35, 18)
		var stand := CylinderShape3D.new()
		stand.radius = 1.4
		stand.height = STAND_HEIGHT + 0.4
		_solid(stand, _place(here.origin + Vector3.UP * (STAND_HEIGHT - 0.4) / 2.0))
		_build_site(i, here)
	_build_cover()
	IslandDefenses.build(self)
	IslandDefenses.scatter(self)
	_grow_things()


## What stands around each flag. Another map has other things, see SnowShell.
func _build_site(which: int, here: Transform3D) -> void:
	[_build_dock, _build_hill, _build_airstrip, _build_village, _build_crash][which].call(here)


## On the ground next to a flag.
func _near(here: Transform3D, x: float, z: float, above := 0.0) -> Vector3:
	var at := here * Vector3(x, 0, z)
	return IslandGround.on(at.x, at.z, above)


func _yaw(here: Transform3D, more := 0.0) -> float:
	return here.basis.get_euler().y + more


func _park(here: Transform3D, x: float, z: float, more: float, stats: KartStats, above := 0.95) -> void:
	parking.append([_place(_near(here, x, z, above), _yaw(here, more)), stats])


## An anti-air gun with bags around its back.
func _flak(here: Transform3D, x: float, z: float) -> void:
	_park(here, x, z, 0.0, Level.MOTOR_POOL[3], 1.0)
	var at := _near(here, x, z)
	for i in 3:
		var turn := (i - 1) * 1.15
		var side := _yaw(here) + turn
		_bags(IslandGround.on(at.x + sin(side) * 3.2, at.z + cos(side) * 3.2), side, 2.8, 2)
	_block(at, Vector2.ONE * 1.7, _yaw(here))


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [radio_lamp]


#region Pieces

func _paint(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var key := [color, roughness]
	if key not in _paints:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = roughness
		_paints[key] = paint
	return _paints[key]


func _wood(color := WOOD, board := 8.0) -> ShaderMaterial:
	var key := [color, board]
	if key not in _paints:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://golf/timber.gdshader")
		paint.set_shader_parameter("wood", color)
		paint.set_shader_parameter("plank_length", board)
		_paints[key] = paint
	return _paints[key]


func _show(mesh: Mesh, place: Transform3D, paint: Material) -> MeshInstance3D:
	if keeps_records:
		records.append([mesh, place])
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.transform = place
	shown.material_override = paint
	add_child(shown)
	# So that it gets welded together with the rest. See Welder.
	shown.owner = self
	return shown


func _solid(shape: Shape3D, place: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = place
	_bodies.add_child(holder)


func _box(size: Vector3, place: Transform3D, paint: Material, is_solid := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_show(mesh, place, paint)
	if is_solid:
		var shape := BoxShape3D.new()
		shape.size = size
		_solid(shape, place)


func _tube(radius: float, length: float, place: Transform3D, paint: Material, top := -1.0, sides := 10) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = top if top >= 0.0 else radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	_show(mesh, place, paint)
	if maxf(radius, top) >= 0.07 and maxf(radius, top) < 0.8 and length > 0.5:
		# Poles and pipes. The big ones have shapes of their own.
		var shape := CylinderShape3D.new()
		shape.radius = maxf(radius, top)
		shape.height = length
		_solid(shape, place)


func _block(at: Vector3, half: Vector2, yaw := 0.0) -> void:
	blocked.append([Vector2(at.x, at.z), half, yaw])


func _place(at: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), at)


func _weapon(kind: Item.Kind, at: Vector3, seconds: float) -> void:
	var spot := WeaponSpot.new()
	spot.kind = kind
	spot.seconds = seconds
	spot.position = at
	add_child(spot)


func _barrel(at: Vector3) -> void:
	var barrel: Node3D = BARREL.instantiate()
	barrel.position = at
	add_child(barrel, true)

#endregion
#region Buildings

## A bamboo hut with its door towards its own -z.
func _hut(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	var wall := _wood(BAMBOO)
	var frame := _wood(DARK_WOOD)
	_box(Vector3(HUT.x + 0.5, 0.5, HUT.z + 0.5), here.translated_local(Vector3(0, -0.13, 0)), _wood(DARK_WOOD, 1.1))
	var floor_at := 0.12
	var middle := floor_at + HUT.y / 2.0
	for side: float in [-1.0, 1.0]:
		var width := (HUT.x - DOOR) / 2.0
		_box(Vector3(width, HUT.y, WALL), here.translated_local(Vector3(side * (DOOR + width) / 2.0, middle, -HUT.z / 2.0)), wall)
		_box(Vector3(WALL, HUT.y - 0.04, HUT.z), here.translated_local(Vector3(side * HUT.x / 2.0, middle - 0.02, 0)), wall)
		# Both sides of the window at the back.
		_box(Vector3(width, HUT.y, WALL), here.translated_local(Vector3(side * (DOOR + width) / 2.0, middle, HUT.z / 2.0)), wall)
		for end: float in [-1.0, 1.0]:
			_tube(0.14, HUT.y + 0.3, here.translated_local(Vector3(side * HUT.x / 2.0, middle, end * HUT.z / 2.0)), frame, -1.0, 8)
	_box(Vector3(DOOR + 0.06, 0.44, WALL - 0.02), here.translated_local(Vector3(0, floor_at + HUT.y - 0.22, -HUT.z / 2.0)), wall)
	_box(Vector3(DOOR + 0.06, 0.44, WALL - 0.02), here.translated_local(Vector3(0, floor_at + HUT.y - 0.22, HUT.z / 2.0)), wall)
	_box(Vector3(DOOR, 1.05, WALL), here.translated_local(Vector3(0, floor_at + 0.52, HUT.z / 2.0)), wall)
	# Three layers of straw.
	for i in 3:
		var share := 1.0 - i * 0.3
		var roof := PrismMesh.new()
		roof.size = Vector3((HUT.x + 1.7) * share, 2.1 * share, HUT.z + 1.5 - i * 0.35)
		var place := here.translated_local(Vector3(0, floor_at + HUT.y - 0.05 + 1.05 * share + i * (0.63 + 0.09), 0))
		_show(roof, place, _paint(STRAW.darkened(0.1 * (2 - i)), 1.0))
		if i == 0:
			_solid(roof.create_convex_shape(), place)
	_tube(0.13, HUT.z + 1.3, here.translated_local(Vector3(0, floor_at + HUT.y + 2.2, 0)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0)), frame, -1.0, 8)
	_block(at, Vector2(HUT.x, HUT.z) / 2.0 + Vector2.ONE * 0.4, yaw)
	var inside := here * Vector3(0, 0, -HUT.z / 2.0 + 1.0)
	var outside := here * Vector3(0, 0, -HUT.z / 2.0 - 1.8)
	rooms.append([Vector2(at.x, at.z), Vector2(HUT.x, HUT.z) / 2.0, yaw, Vector2(inside.x, inside.z), Vector2(outside.x, outside.z)])


## The one so far along, with so many rows on top of it.
func _bag_paint(i: int, _under: int, row: int) -> Material:
	return _paint(BAG.darkened(0.07 * ((i * 7 + row * 3) % 3)))


## Sacks of sand, one row on top of the other.
func _bags(at: Vector3, yaw: float, length: float, rows := 3) -> void:
	var bag := CapsuleMesh.new()
	bag.radius = 0.2
	bag.height = 0.78
	bag.radial_segments = 8
	bag.rings = 2
	var count := roundi(length / 0.7)
	for row in rows:
		for i in count - row % 2:
			var along := (i - (count - 1 - row % 2) / 2.0) * 0.7
			var ground := IslandGround.on(at.x + cos(yaw) * along, at.z - sin(yaw) * along)
			# Lying the way the ground slopes.
			var further := IslandGround.on(ground.x + cos(yaw) * 0.35, ground.z - sin(yaw) * 0.35)
			var place := Transform3D(Basis(Vector3.UP, yaw + _luck.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, PI / 2.0 + atan2(further.y - ground.y, 0.35)).scaled(Vector3(1.0, 1.0, 1.35)), ground + Vector3.UP * (0.14 + row * 0.3))
			_show(bag, place, _bag_paint(i, rows - 1 - row, row))
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, rows * 0.3 + 0.6, 0.5)
	# Up and down with the ground there, as the bags are.
	var half := Vector3(cos(yaw), 0, -sin(yaw)) * length / 2.0
	var low := IslandGround.on(at.x - half.x, at.z - half.z)
	var high := IslandGround.on(at.x + half.x, at.z + half.z)
	var along := (high - low).normalized()
	var out := along.cross(Vector3.UP).normalized()
	_solid(shape, Transform3D(Basis(along, out.cross(along), out), (low + high) / 2.0 + Vector3.UP * (rows * 0.15 - 0.25)))
	_block(at, Vector2(length / 2.0, 0.3), yaw)


func _crate(at: Vector3, yaw: float, size := 1.25) -> void:
	var here := _place(at + Vector3.UP * size / 2.0, yaw)
	_box(Vector3.ONE * (size - 0.08), here, _wood(WOOD))
	var half := size / 2.0 - 0.05
	for way in 3:
		var turn: Basis = [Basis.IDENTITY, Basis(Vector3.BACK, PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0)][way]
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_box(Vector3(0.12, size, 0.12), here * Transform3D(turn, turn * Vector3(corner.x * half, 0, corner.y * half)), _wood(DARK_WOOD), false)
	_block(at, Vector2.ONE * size / 2.0, yaw)


## With slits towards both shores, a door on one side and a way up to the roof on
## the other.
func _build_bunker(at: Vector3, yaw: float) -> void:
	var foot := at + Vector3.UP * 0.1
	var here := _place(foot, yaw)
	var paint := _paint(CONCRETE)
	var dark := _paint(CONCRETE.darkened(0.18))
	_box(Vector3(BUNKER.x + 1.0, 1.0, BUNKER.z + 1.0), here.translated_local(Vector3(0, -0.5, 0)), dark)
	for side: float in [-1.0, 1.0]:
		var z := side * (BUNKER.z - BUNKER_WALL) / 2.0
		_box(Vector3(BUNKER.x, 1.05, BUNKER_WALL), here.translated_local(Vector3(0, 0.525, z)), paint)
		_box(Vector3(BUNKER.x, 0.55, BUNKER_WALL), here.translated_local(Vector3(0, BUNKER.y - 0.275, z)), paint)
		for post: float in [-1.0, 0.0, 1.0]:
			_box(Vector3(1.0, BUNKER.y - 1.6, BUNKER_WALL), here.translated_local(Vector3(post * (BUNKER.x / 2.0 - 0.5), 1.05 + (BUNKER.y - 1.6) / 2.0, z)), paint)
	var inner := BUNKER.z - BUNKER_WALL * 2.0
	_box(Vector3(BUNKER_WALL, BUNKER.y, inner), here.translated_local(Vector3((BUNKER.x - BUNKER_WALL) / 2.0, BUNKER.y / 2.0, 0)), paint)
	for side: float in [-1.0, 1.0]:
		var width := (inner - DOOR) / 2.0
		_box(Vector3(BUNKER_WALL, BUNKER.y, width), here.translated_local(Vector3(-(BUNKER.x - BUNKER_WALL) / 2.0, BUNKER.y / 2.0, side * (DOOR + width) / 2.0)), paint)
	_box(Vector3(BUNKER_WALL, 0.45, DOOR), here.translated_local(Vector3(-(BUNKER.x - BUNKER_WALL) / 2.0, BUNKER.y - 0.225, 0)), paint)
	_box(Vector3(BUNKER.x + 0.7, 0.4, BUNKER.z + 0.7), here.translated_local(Vector3(0, BUNKER.y + 0.2, 0)), dark)
	# Up to the roof.
	var ground := func(x: float, z: float) -> float:
		var there := here * Vector3(x, 0, z)
		return IslandGround.height(there.x, there.z) - foot.y
	var top := Vector3(BUNKER.x / 2.0 + 0.3, BUNKER.y + 0.3, 0)
	var end := Vector3(top.x + RAMP_LENGTH, 0, 0)
	end.y = ground.call(end.x, 0.0) - 0.1
	var slope := (top - end).normalized()
	var turn := Basis(slope, Vector3.BACK.cross(slope), Vector3.BACK).orthonormalized()
	if turn.y.y < 0.0:
		turn = Basis(-turn.x, -turn.y, turn.z)
	_box(Vector3(top.distance_to(end) + 0.4, 0.2, 2.4), here * Transform3D(turn, (top + end) / 2.0), _wood())
	for side: float in [-1.0, 1.0]:
		for share: float in [0.45, 0.9]:
			var foot_at := end.lerp(top, share) + Vector3(0, 0, side * 0.95)
			var low: float = ground.call(foot_at.x, foot_at.z) - 0.2
			_tube(0.1, foot_at.y - low, here.translated_local(Vector3(foot_at.x, (foot_at.y + low) / 2.0 - 0.05, foot_at.z)), _wood(DARK_WOOD), -1.0, 8)
	_block(here * Vector3(RAMP_LENGTH / 2.0, 0, 0), Vector2(BUNKER.x / 2.0 + RAMP_LENGTH / 2.0 + 0.6, BUNKER.z / 2.0 + 0.7), yaw)
	var inside := here * Vector3(-3.0, 0, 0)
	var outside := here * Vector3(-BUNKER.x / 2.0 - 1.8, 0, 0)
	rooms.append([Vector2(at.x, at.z), Vector2(BUNKER.x, BUNKER.z) / 2.0, yaw, Vector2(inside.x, inside.z), Vector2(outside.x, outside.z)])
	_build_radio(here.translated_local(Vector3(3.4, 0, 1.6)))


func _build_radio(here: Transform3D) -> void:
	_box(Vector3(1.0, 0.8, 1.3), here.translated_local(Vector3.UP * 0.4), _wood())
	_box(Vector3(0.5, 0.6, 0.9), here.translated_local(Vector3(0.05, 1.1, 0)), _paint(OLIVE))
	_box(Vector3(0.04, 0.3, 0.42), here.translated_local(Vector3(-0.21, 1.14, -0.16)), _paint(Color(0.1, 0.11, 0.1)), false)
	for i in 3:
		_tube(0.045, 0.05, here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.22, 1.0 + i * 0.14, 0.26)), _paint(BAG), -1.0, 8)
	_tube(0.02, 1.0, here.translated_local(Vector3(0.15, 1.85, 0.3)), _paint(STEEL), -1.0, 6)
	var lamp := SphereMesh.new()
	lamp.radius = 0.07
	lamp.height = 0.14
	lamp.radial_segments = 10
	lamp.rings = 5
	radio_lamp = _show(lamp, here.translated_local(Vector3(0.05, 1.43, -0.25)), StandardMaterial3D.new())
	radio_lamp.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	radio_at = here * Vector3(-1.2, 0.0, 0.0)


## Fuel for everything that drives here, next to a pier for whoever brings it.
func _build_dock(here: Transform3D) -> void:
	var white := _paint(Color(0.86, 0.84, 0.78), 0.6)
	var red := _paint(Color(0.72, 0.24, 0.17), 0.6)
	for i in 3:
		var at := _near(here, -15.0 + (i % 2) * 1.5, -9.0 + i * 9.0)
		_tube(3.5, 0.5, _place(at + Vector3.UP * 0.05), _paint(CONCRETE), -1.0, 20)
		_tube(3.0, 4.6, _place(at + Vector3.UP * 2.5), white, -1.0, 20)
		_tube(3.02, 0.7, _place(at + Vector3.UP * 3.6), red, -1.0, 20)
		_tube(3.0, 0.7, _place(at + Vector3.UP * 5.15), white, 0.5, 20)
		var shape := CylinderShape3D.new()
		shape.radius = 3.02
		shape.height = 5.3
		_solid(shape, _place(at + Vector3.UP * 2.15))
		# The top is a flat cone, to walk on.
		var points := PackedVector3Array()
		for corner in 20:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * corner / 20.0)
			points.append(way * 3.0 + Vector3.UP * 4.8)
			points.append(way * 0.5 + Vector3.UP * 5.5)
		var roof := ConvexPolygonShape3D.new()
		roof.points = points
		_solid(roof, _place(at))
		_block(at, Vector2.ONE * 3.2)
		# A ladder on the side of the flag.
		_build_ladder(_place(at, _yaw(here) + PI / 2.0).translated_local(Vector3(0, 0, 3.14)), 4.85, _paint(STEEL))
	# The pipe from one to the next, and on to the pier.
	_box(Vector3(0.22, 0.22, 17.0), _place(_near(here, -14.4, 0.0, 0.5), _yaw(here)), _paint(STEEL))
	_hut(_near(here, 12.0, 4.0), _yaw(here, PI / 2.0))
	_build_pier(here, 5.0, -14.0)
	_bags(_near(here, 7.5, -8.0), _yaw(here, 0.4), 4.2)
	_bags(_near(here, -4.5, 7.5), _yaw(here), 4.2)
	for spot: Vector2 in [Vector2(-8.5, -3.0), Vector2(-9.3, -2.2), Vector2(-8.6, 4.6), Vector2(9.0, -4.0)]:
		_barrel(_near(here, spot.x, spot.y, 0.02))
	_crate(_near(here, 4.5, -6.2), _yaw(here, 0.3))
	_crate(_near(here, 13.6, -4.4), _yaw(here, 0.8), 1.0)
	_park(here, 4.0, 9.5, PI / 2.0, Level.MOTOR_POOL[0])
	_flak(here, -6.0, 15.0)


## Planks on poles, out over the sea. Starts this far out from the flag.
func _build_pier(here: Transform3D, x: float, from: float) -> void:
	var top := 2.2
	var end := from - 30.0
	var ground := func(z: float) -> float:
		var there := here * Vector3(x, 0, z)
		return IslandGround.height(there.x, there.z)
	# From where the beach goes down.
	while ground.call(from) > top - 0.25:
		from -= 0.25
	var length := from - end
	var middle := here * Vector3(x, 0, from - length / 2.0)
	middle.y = top - 0.1
	_box(Vector3(3.4, 0.2, length), _place(middle, _yaw(here)), _wood())
	_block(middle, Vector2(1.8, length / 2.0 + 2.6), _yaw(here))
	for side: float in [-1.55, 1.55]:
		for i in int((length - 0.6) / 4.5) + 1:
			var at := here * Vector3(x + side, 0, from - 0.6 - i * 4.5)
			_tube(0.16, top + 4.4, _place(Vector3(at.x, (top + 0.7 - 3.7) / 2.0, at.z)), _wood(DARK_WOOD), -1.0, 8)
	# A step up at the start.
	var low := here * Vector3(x, 0, from + 2.4)
	low.y = ground.call(from + 2.4) - 0.04
	var high := here * Vector3(x, 0, from - 0.05)
	high.y = top - 0.01
	var way := high - low
	var turn := Basis.looking_at(way)
	_box(Vector3(3.2, 0.3, way.length()), Transform3D(turn, (low + high) / 2.0 - turn.y * 0.15), _wood())


func _build_hill(here: Transform3D) -> void:
	var at := IslandGround.on_round(IslandGround.land.bunker.x, IslandGround.land.bunker.y)
	_build_bunker(at, _yaw(here))
	_bags(_near(here, -8.0, 1.5), _yaw(here, 0.9), 4.2)
	_bags(_near(here, 8.5, 2.0), _yaw(here, -0.9), 4.2)
	_crate(_near(here, -6.4, -5.0), _yaw(here, 0.2))
	_barrel(_near(here, -9.0, -8.0, 0.02))
	_park(here, -14.0, 3.0, PI / 2.0, Level.MOTOR_POOL[0])
	_flak(here, 15.0, -8.0)
	_park(here, 15.0, 3.5, -PI / 2.0, null, 0.6)


func _build_airstrip(here: Transform3D) -> void:
	for side: float in [-1.0, 1.0]:
		_hangar(_near(here, side * 23.0, 8.0), _yaw(here))
	_build_tower(_near(here, 10.0, 12.0), _yaw(here))
	_bags(_near(here, 0.0, -6.0), _yaw(here), 4.9)
	_bags(_near(here, -8.0, 5.0), _yaw(here, 1.2), 4.2)
	_bags(_near(here, 32.0, -20.0), _yaw(here, 0.5), 4.2)
	_bags(_near(here, -32.0, -20.0), _yaw(here, -0.5), 4.2)
	for spot: Vector2 in [Vector2(-12.0, 13.0), Vector2(-12.9, 12.4), Vector2(33.0, 2.0)]:
		_barrel(_near(here, spot.x, spot.y, 0.02))
	_crate(_near(here, -5.0, 11.0), _yaw(here, 0.3))
	_crate(_near(here, -6.3, 11.8), _yaw(here, 0.7), 1.0)
	_crate(_near(here, 7.0, -4.0), _yaw(here, 0.1))
	# At both ends of the runway, and past each other on the way.
	for side: float in [-1.0, 1.0]:
		var middle := IslandGround.land.runway
		parking.append([_place(IslandGround.on(middle.x + side * 47.0, middle.y + side * 3.2, 1.6), side * PI / 2.0), Level.MOTOR_POOL[4]])
	_park(here, 23.0, 7.0, 0.0, Level.MOTOR_POOL[1], 1.2)
	_park(here, -23.0, 7.0, 0.0, Level.MOTOR_POOL[0])
	_flak(here, 0.0, 17.0)


## Half a barrel of corrugated iron, open at the front, which is its own -z.
func _hangar(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	var radius := 5.4
	var long := 11.0
	var pieces := 12
	_box(Vector3(radius * 2.0 + 0.6, 0.5, long + 0.6), here.translated_local(Vector3(0, -0.17, 0)), _paint(CONCRETE))
	for i in pieces:
		var angle := PI * (i + 0.5) / pieces
		var place := here * Transform3D(Basis(Vector3.BACK, angle - PI / 2.0), Vector3(cos(angle) * radius, sin(angle) * radius, 0))
		_box(Vector3(2.0 * radius * tan(PI / pieces / 2.0) + 0.16, 0.2, long), place, _paint(OLIVE.lightened(0.05 * (i % 2)), 0.6))
	# The wall at the back ends inside the boards of the arch.
	var back := here.translated_local(Vector3(0, 0, long / 2.0 - 0.35))
	_show(_half_disc(radius / cos(PI / pieces / 2.0), pieces, 0.2), back, _paint(OLIVE.darkened(0.12), 0.6))
	for i in 9:
		var x := (i - 4) * radius * 2.0 / 9.0
		var tall := sqrt(radius * radius - x * x) - 0.1
		var slice := BoxShape3D.new()
		slice.size = Vector3(radius * 2.0 / 9.0, tall, 0.2)
		_solid(slice, back.translated_local(Vector3(x, tall / 2.0, 0)))
	for side: float in [-1.0, 1.0]:
		var wall := here * Vector3(side * radius, 0, 0)
		_block(wall, Vector2(0.4, long / 2.0 + 0.2), yaw)
	_block(here * Vector3(0, 0, long / 2.0 - 0.3), Vector2(radius, 0.4), yaw)


## Standing up, with the flat side down. Without a rim, which nobody gets to see.
static func _half_disc(radius: float, pieces: int, thick: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		tool.set_normal(Vector3(0, 0, side))
		for i in pieces:
			var corners: Array[Vector3] = [Vector3.ZERO]
			for k: int in [i, i + 1]:
				var angle := PI * k / pieces
				corners.append(Vector3(cos(angle), sin(angle), 0) * radius)
			if side > 0.0:
				corners.reverse()
			for corner in corners:
				tool.add_vertex(corner + Vector3(0, 0, side * thick / 2.0))
	return tool.commit()


## Away from the wall is towards +z. See Dummy.ladders.
func _build_ladder(here: Transform3D, high: float, paint: Material) -> void:
	for rail: float in [-0.28, 0.28]:
		_box(Vector3(0.07, high, 0.07), here.translated_local(Vector3(rail, high / 2.0, 0)), paint, false)
	for step in floori((high - 0.3) / 0.42):
		_box(Vector3(0.6, 0.05, 0.05), here.translated_local(Vector3(0, 0.4 + step * 0.42, 0)), paint, false)
	ladders.append([here.origin, here.basis.z.normalized(), high + 0.12])


## Someone has to tell the planes when.
func _build_tower(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.5, 1.5]:
			_tube(0.14, 6.4, here.translated_local(Vector3(x, 3.0, z)), _wood(DARK_WOOD), -1.0, 8)
			var post := CylinderShape3D.new()
			post.radius = 0.16
			post.height = 6.0
			_solid(post, here.translated_local(Vector3(x, 3.0, z)))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var tilt := Basis(Vector3.BACK, side * 0.86)
			_box(Vector3(0.12, 4.0, 0.1), here * Transform3D(tilt, Vector3(0, 1.7 + i * 2.6, side * 1.6)), _wood(), false)
	_box(Vector3(4.2, 0.24, 4.2), here.translated_local(Vector3(0, 6.2, 0)), _wood())
	for turn in 4:
		var edge := here * Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO)
		if turn == 1:
			# Where the ladder comes up.
			for side: float in [-1.0, 1.0]:
				_box(Vector3(1.5, 1.0, 0.14), edge.translated_local(Vector3(side * 1.35, 6.8, 2.0)), _wood(cane))
			_build_ladder(edge.translated_local(Vector3(0, 0, 2.2)), 6.4, _wood(DARK_WOOD))
		else:
			_box(Vector3(4.2 if turn % 2 else 3.9, 1.0, 0.14), edge.translated_local(Vector3(0, 6.8, 2.0)), _wood(cane))
		_box(Vector3(0.16, 2.0, 0.16), edge.translated_local(Vector3(1.95, 7.3, 1.95)), _wood(DARK_WOOD), false)
	var roof := CylinderMesh.new()
	roof.top_radius = 0.1
	roof.bottom_radius = 3.5
	roof.height = 1.3
	roof.radial_segments = 4
	roof.rings = 0
	_show(roof, here * Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0, 8.9, 0)), _paint(thatch.darkened(0.1)))
	_solid(roof.create_convex_shape(), here * Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0, 8.9, 0)))
	_block(at, Vector2.ONE * 1.8, yaw)


func _build_village(here: Transform3D) -> void:
	for place: Array in [[-13.0, 7.0, PI / 2.0 + PI], [-14.0, -4.5, PI / 2.0 + PI], [13.0, 6.0, PI / 2.0], [14.0, -5.5, PI / 2.0], [-3.0, 14.5, 0.0], [6.5, 17.0, 0.0]]:
		_hut(_near(here, place[0], place[1]), _yaw(here, place[2]))
	var middle := _near(here, 5.5, 5.0)
	var stone := _paint(ROCK.lightened(0.12))
	for i in 10:
		var turn := Basis(Vector3.UP, i * TAU / 10.0)
		_box(Vector3(0.72, 0.95, 0.35), Transform3D(turn, middle + Vector3.UP * (0.4 - 0.025 * (i % 2)) + turn * Vector3(0, 0, 1.0)), stone if i % 2 else _paint(ROCK))
	_tube(0.95, 0.1, _place(middle + Vector3.UP * 0.62), _paint(Color(0.08, 0.2, 0.26), 0.2), -1.0, 16)
	var shape := CylinderShape3D.new()
	shape.radius = 0.95
	shape.height = 0.66
	_solid(shape, _place(middle + Vector3.UP * 0.33))
	for side: float in [-1.0, 1.0]:
		_tube(0.08, 2.2, _place(middle + Vector3(side * 1.05, 1.1, 0)), _wood(DARK_WOOD), -1.0, 8)
	var roof := PrismMesh.new()
	roof.size = Vector3(1.9, 0.7, 2.7)
	_show(roof, Transform3D(Basis(Vector3.UP, PI / 2.0), middle + Vector3.UP * 2.5), _paint(STRAW))
	_solid(roof.create_convex_shape(), Transform3D(Basis(Vector3.UP, PI / 2.0), middle + Vector3.UP * 2.5))
	_block(middle, Vector2.ONE * 1.4)
	_weapon(Item.Kind.JETPACK, _near(here, -13.0, 7.0, 0.5), 45.0)
	_crate(_near(here, -7.0, -5.5), _yaw(here, 0.3))
	_crate(_near(here, 8.4, -7.0), _yaw(here, -0.3))
	_crate(_near(here, 8.6, 11.6), _yaw(here, 0.5), 1.0)
	_bags(_near(here, 0.0, -7.6), _yaw(here), 4.2)
	_bags(_near(here, -6.0, 9.6), _yaw(here, 0.6), 3.5)
	_barrel(_near(here, -8.6, 1.6, 0.02))
	_park(here, 0.0, -20.5, PI / 2.0, Level.MOTOR_POOL[0])
	_park(here, 21.5, 1.0, 0.0, Level.MOTOR_POOL[1], 1.2)
	_flak(here, 18.0, 18.0)


## Came in a bit low.
func _build_crash(near: Transform3D) -> void:
	var yaw := _yaw(near, 0.5)
	var here := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.12), _near(near, -11.0, -4.0, 0.85))
	var skin := _paint(OLIVE, 0.6)
	var dark := _paint(OLIVE.darkened(0.3), 0.6)
	var along := Basis(Vector3.RIGHT, PI / 2.0)
	_tube(1.25, 7.0, here * Transform3D(along, Vector3(0, 0, 0)), skin, 1.25, 16)
	_tube(1.25, 1.7, here * Transform3D(along, Vector3(0, 0, 4.35)), dark, 0.8, 16)
	# Broken off behind the wings.
	_tube(1.05, 4.4, here * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.12) * along, Vector3(-1.4, -0.1, -6.6)), skin, 0.55, 16)
	_box(Vector3(0.18, 2.0, 1.5), here * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-2.1, 1.1, -8.2)), dark)
	_box(Vector3(4.2, 0.16, 1.2), here * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-2.1, 0.25, -8.2)), dark)
	_box(Vector3(6.4, 0.26, 2.2), here * Transform3D(Basis(Vector3.BACK, -0.08), Vector3(4.0, -0.2, 0.9)), skin)
	_box(Vector3(3.0, 0.26, 2.2), here * Transform3D(Basis(Vector3.BACK, 0.1), Vector3(-2.4, -0.3, 0.9)), skin)
	var lost := _near(near, -8.0, 7.5, 0.35)
	_box(Vector3(3.6, 0.26, 2.2), Transform3D(Basis(Vector3.UP, _yaw(near, -0.7)) * Basis(Vector3.BACK, 0.12), lost), skin)
	_block(lost, Vector2(1.9, 1.2), _yaw(near, -0.7))
	var glass := SphereMesh.new()
	glass.radius = 0.75
	glass.height = 1.5
	glass.radial_segments = 14
	glass.rings = 7
	_show(glass, here * Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 1.0, 1.6)), Vector3(0, 0.95, 1.6)), _paint(Color(0.35, 0.55, 0.6), 0.1))
	_tube(0.3, 0.5, here * Transform3D(along, Vector3(0, 0, 5.3)), _paint(Color(0.9, 0.7, 0.15)), 0.1, 12)
	for i in 3:
		var turn := Basis(Vector3.BACK, i * TAU / 3.0 + 0.4)
		_box(Vector3(0.24, 1.7, 0.08), here * Transform3D(turn, Vector3(0, 0, 5.3) + turn * Vector3(0, 0.9, 0)), _paint(Color(0.15, 0.15, 0.16)))
	for wing: float in [-1.0, 1.0]:
		var star := _show(CylinderMesh.new(), here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(wing * 0.02, 0.1, -1.8)), _paint(Color(0.95, 0.94, 0.88)))
		star.mesh.top_radius = 0.6
		star.mesh.bottom_radius = 0.6
		star.mesh.height = 2.5
		star.mesh.radial_segments = 20
		star.mesh.rings = 1
	var body := BoxShape3D.new()
	body.size = Vector3(2.2, 2.2, 8.6)
	_solid(body, here.translated_local(Vector3(0, 0, 0.8)))
	var tail := BoxShape3D.new()
	tail.size = Vector3(1.5, 1.5, 4.4)
	_solid(tail, here * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-1.4, -0.1, -6.6)))
	_block(here * Vector3(0.6, 0, 0.9), Vector2(6.4, 1.8), yaw)
	_block(here * Vector3(-0.6, 0, -1.5), Vector2(1.8, 8.2), yaw)
	_weapon(Item.Kind.JETPACK, _near(near, -5.5, -11.5, 0.45), 45.0)
	_hut(_near(near, 13.5, -5.0), _yaw(near, PI / 2.0))
	_bags(_near(near, 6.5, -7.0), _yaw(near, -0.5), 4.2)
	_bags(_near(near, 7.5, 6.5), _yaw(near, 0.7), 4.2)
	_crate(_near(near, 3.8, -8.4), _yaw(near, 0.2))
	_crate(_near(near, 14.0, 3.5), _yaw(near, 0.4))
	_barrel(_near(near, 9.4, 4.4, 0.02))
	_barrel(_near(near, 10.2, 3.6, 0.02))
	_park(near, 1.0, 9.5, -PI / 2.0, Level.MOTOR_POOL[0])
	_park(near, 18.0, 4.0, 0.0, null, 0.6)
	_flak(near, 12.0, 12.0)


## Something to hide behind on the way from one flag to the next.
func _build_cover() -> void:
	for i in IslandGround.land.posts.size() - 1:
		for share: float in [0.36, 0.64]:
			var by: float = lerpf(IslandGround.land.posts[i].x, IslandGround.land.posts[i + 1].x, share)
			if absf(absf(by) - IslandGround.land.cut) < 0.16:
				# Clear of the channel.
				by += 0.03 * signf(absf(by) - IslandGround.land.cut) * signf(by)
			var side := 1.0 if share < 0.5 else -1.0
			for spot: Vector2 in [Vector2(0.0, 8.0), Vector2(0.035, -9.0), Vector2(-0.05, 19.0), Vector2(0.06, -21.0)]:
				var at := IslandGround.on_round(by + spot.x, spot.y * side)
				_bags(at, IslandGround.along(by) + _luck.randf_range(-0.4, 0.4), 3.5 + 0.7 * (_luck.randi() % 2))
			_crate(IslandGround.on_round(by - 0.03, -6.6 * side), IslandGround.along(by) + 0.3)
			_crate(IslandGround.on_round(by - 0.037, -7.6 * side), IslandGround.along(by) + 0.9, 1.0)
		_barrel(IslandGround.on_round(lerpf(IslandGround.land.posts[i].x, IslandGround.land.posts[i + 1].x, 0.5 if i in [1, 2] else 0.36), 5.4, 0.02))

#endregion
#region Plants and rocks

func _is_free(place: Vector2, room: float) -> bool:
	if IslandGround.road_gap(place.x, place.y) < IslandGround.ROAD_HALF + 0.6 + room or IslandGround.runway_gap(place.x, place.y) < 3.0 + room or IslandGround.land.is_bare(place.x, place.y, room):
		return false
	for post in posts:
		if place.distance_to(Vector2(post.x, post.z)) < 9.0:
			return false
	# Nor in the way of what parks there.
	for stand: Array in parking:
		if place.distance_to(Vector2(stand[0].origin.x, stand[0].origin.z)) < 3.5 + room:
			return false
		# Or in front of it, where it has to drive off.
		var off: Vector3 = stand[0].affine_inverse() * Vector3(place.x, stand[0].origin.y, place.y)
		if absf(off.x) < 2.0 + room and off.z < 0.0 and off.z > -WAY_OUT - room:
			return false
	for door in rooms:
		if place.distance_to(door[4]) < 1.6 + room:
			return false
	for thing: Array in blocked:
		var gap: Vector2 = (place - thing[0]).rotated(thing[2]).abs() - thing[1]
		if gap.max(Vector2.ZERO).length() < room + 0.7:
			return false
	return true


## Between those edges, see IslandGround.shore, and no further out on the tips.
func _scatter(count: int, room: float, edges: Vector2, grow: Callable, past := Vector2(-INF, 0.0)) -> void:
	var left := count
	for attempt in count * 30:
		var place := IslandGround.land.any_place(_luck)
		var out := IslandGround.shore(place.x, place.y)
		if out < edges.x or out > edges.y or not _is_free(place, room):
			continue
		var beyond := IslandGround.past_tip(place.x, place.y)
		if beyond < past.x or beyond > past.y or out > 0.8 and IslandDefenses.is_lane(place):
			continue
		grow.call(IslandGround.on(place.x, place.y))
		left -= 1
		if left == 0:
			return


func _grow_things() -> void:
	var palms: Array[Mesh] = []
	for i in 3:
		palms.append(palm_mesh(4.8 + i * 1.1, 0.7 + i * 0.5))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.85
	_scatter(ROCKS, 1.5, Vector2(0.1, 0.93), _grow_rock, Vector2(-INF, INF))
	var grow := func(at: Vector3) -> void:
		var turn := _luck.randf() * TAU
		_show(palms[_luck.randi() % 3], Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * _luck.randf_range(0.9, 1.2)), at + Vector3.DOWN * 0.15), paint)
		var trunk := CylinderShape3D.new()
		trunk.radius = 0.22
		trunk.height = 3.0
		_solid(trunk, _place(at + Vector3.UP * 1.4 + Basis(Vector3.UP, turn) * Vector3(0.12, 0, 0)))
		_block(at, Vector2.ONE * 0.25)
	_scatter(PALMS, 0.9, Vector2(0.1, 0.925), grow, Vector2(-INF, 9.0))
	_scatter(BUSHES, 0.6, Vector2(0.1, 0.82), _grow_bush)
	_leaves = StaticBody3D.new()
	_leaves.name = "Leaves"
	_leaves.collision_layer = LEAVES
	_leaves.collision_mask = 0
	add_child(_leaves)
	var trees: Array[Mesh] = [tree_mesh(1), tree_mesh(2)]
	_scatter(TREES, 1.0, Vector2(0.08, 0.8), func(at: Vector3) -> void: _grow_tree(at, trees[_luck.randi() % 2], paint))
	var thickets: Array[Mesh] = [thicket_mesh(3), thicket_mesh(4)]
	_scatter(THICKETS, 1.3, Vector2(0.08, 0.88), func(at: Vector3) -> void: _grow_thicket(at, thickets[_luck.randi() % 2], paint))


func _grow_rock(at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 7
	mesh.rings = 4
	var size := _luck.randf_range(1.0, 1.9)
	for i in 2:
		var part := size * (1.0 - 0.45 * i)
		var turn := _luck.randf() * TAU
		var place := at + Vector3(i * size * 0.9, 0, i * size * 0.4)
		place.y = IslandGround.height(place.x, place.z) + part * 0.25
		var shape := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.3).scaled(Vector3(part * 1.2, part, part * 0.9))
		_show(mesh, Transform3D(shape, place), _paint(ROCK.lightened(0.08 * i)))
		var ball := SphereShape3D.new()
		ball.radius = part * 0.95
		_solid(ball, _place(place))
	_block(at, Vector2.ONE * size)


func _grow_bush(at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 0.9
	mesh.radial_segments = 8
	mesh.rings = 4
	for i in 3:
		var place := at + Basis(Vector3.UP, i * 2.1 + _luck.randf()) * Vector3(0.42, 0.2, 0)
		_show(mesh, Transform3D(Basis(Vector3.UP, _luck.randf() * TAU).scaled(Vector3.ONE * _luck.randf_range(0.8, 1.25)), place), _paint(LEAF.darkened(0.12 * i)))


func _hide(radius: float, at: Vector3) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = SphereShape3D.new()
	holder.shape.radius = radius
	holder.position = at
	_leaves.add_child(holder)


func _grow_tree(at: Vector3, mesh: Mesh, paint: Material) -> void:
	var size := _luck.randf_range(0.85, 1.2)
	_show(mesh, Transform3D(Basis(Vector3.UP, _luck.randf() * TAU).scaled(Vector3.ONE * size), at + Vector3.DOWN * 0.2), paint)
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.3
	trunk.height = 4.0
	_solid(trunk, _place(at + Vector3.UP * 1.9))
	_hide(1.9 * size, at + Vector3.UP * 4.6 * size)
	_block(at, Vector2.ONE * 0.35)


func _grow_thicket(at: Vector3, mesh: Mesh, paint: Material) -> void:
	var size := _luck.randf_range(0.85, 1.25)
	var turn := _luck.randf() * TAU
	var leaning := lean(at) * Basis(Vector3.UP, turn)
	_show(mesh, Transform3D(leaning.scaled(Vector3.ONE * size), at), paint)
	for x: float in [-0.95, 0.0, 0.95]:
		_hide(0.85 * size, at + leaning * Vector3(x, 0.75, 0) * size)


## Along the slope there, so that no side of what stands on it hangs in the air.
static func lean(at: Vector3) -> Basis:
	var up := (IslandGround.on(at.x, at.z + 1.0) - IslandGround.on(at.x, at.z - 1.0)).cross(IslandGround.on(at.x + 1.0, at.z) - IslandGround.on(at.x - 1.0, at.z)).normalized()
	return Basis(Quaternion(Vector3.UP, up))


## Adds a rough ball of leaves, darker below.
static func _tuft(tool: SurfaceTool, at: Vector3, size: Vector3, color: Color, luck: RandomNumberGenerator) -> void:
	var sides := 7
	var rings := 4
	var points: Array[Vector3] = []
	for ring in rings + 1:
		for side in sides:
			var tilt := PI * ring / rings
			var turn := (side + 0.5 * (ring % 2)) * TAU / sides
			var rough := luck.randf_range(0.86, 1.14) if ring % rings else 1.0
			points.append(Vector3(sin(tilt) * cos(turn), cos(tilt), sin(tilt) * sin(turn)) * rough)
	for ring in rings:
		for side in sides:
			var next := (side + 1) % sides
			var a := ring * sides + side
			var b := ring * sides + next
			var c := a + sides
			var d := b + sides
			for corners: Array in ([[a, b, c], [b, d, c]] if ring % 2 == 0 else [[a, d, c], [a, b, d]]):
				if ring == 0 and corners[0] < sides and corners[1] < sides or ring == rings - 1 and corners[1] >= rings * sides and corners[2] >= rings * sides:
					continue
				for corner: int in corners:
					var point := points[corner]
					tool.set_color(color.darkened(0.3 * smoothstep(0.5, -0.8, point.y)).lightened(0.1 * smoothstep(0.3, 1.0, point.y)))
					tool.set_normal(point.normalized())
					tool.add_vertex(at + point * size)


## A trunk with a crown in one mesh.
static func tree_mesh(number: int) -> ArrayMesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	for part in 2:
		for side in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var turn := (side + corner.x) * TAU / sides
				var out := Vector3(cos(turn), 0, sin(turn))
				var share := part + corner.y
				tool.set_color(DARK_WOOD.lightened(0.08 * share))
				tool.set_normal(out)
				tool.add_vertex(out * [0.42, 0.26, 0.2][share] + Vector3(0.1 * share, [0.0, 0.8, 4.4][share], 0))
	for tuft: Array in [[Vector3(0.2, 4.7, 0), Vector3(1.9, 1.35, 1.9)], [Vector3(1.4, 4.1, 0.8), Vector3(1.25, 0.9, 1.25)], [Vector3(-1.1, 4.2, 0.9), Vector3(1.3, 0.95, 1.2)], [Vector3(0, 4.2, -1.3), Vector3(1.35, 1.0, 1.2)]]:
		_tuft(tool, tuft[0], tuft[1], LEAF.darkened(luck.randf_range(0.05, 0.25)), luck)
	tool.index()
	return tool.commit()


## Three big bushes that have grown into one another, with long leaves.
static func thicket_mesh(number: int) -> ArrayMesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tuft: Array in [[Vector3(0, 0.75, 0), Vector3(1.1, 1.15, 0.95)], [Vector3(-1.0, 0.55, 0.2), Vector3(0.9, 0.9, 0.85)], [Vector3(1.05, 0.5, -0.15), Vector3(0.95, 0.85, 0.85)]]:
		_tuft(tool, tuft[0], tuft[1], LEAF.darkened(luck.randf_range(0.0, 0.22)), luck)
	for leaf in 11:
		var turn := Basis(Vector3.UP, leaf * TAU / 11 + luck.randf() * 0.4)
		var from := Vector3(luck.randf_range(-0.8, 0.8), 0.9, luck.randf_range(-0.25, 0.25))
		var reach := luck.randf_range(0.9, 1.35)
		var bones: Array[Vector3] = [Vector3.ZERO, Vector3(0.45, 0.75, 0) * reach, Vector3(1.05, 0.85, 0) * reach]
		for i in 2:
			for half: float in [-0.2, 0.2]:
				var tip: bool = i == 1
				var corners: Array[Vector3] = [bones[i], bones[i + 1], bones[i] + Vector3(0, -0.05, half * (1.0 if tip else 0.35)), bones[i + 1] + Vector3(0, -0.05, 0.0 if tip else half)]
				for corner: int in ([0, 1, 2] if tip else [0, 1, 2, 1, 3, 2]):
					tool.set_color(LEAF.lightened(0.14 if half > 0.0 else 0.04))
					tool.set_normal(turn * Vector3(-0.3, 0.95, 0))
					tool.add_vertex(from + turn * corners[corner])
	tool.index()
	return tool.commit()


## Trunk, leaves and coconuts in one mesh.
static func palm_mesh(tall: float, bend: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 7
	var sides := 7
	var middle := func(share: float) -> Vector3: return Vector3(bend * share * share, tall * share, 0)
	for ring in rings:
		for i in sides:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var angle := (i + corner.x) * TAU / sides
				# Each ring a bit wider at the top, as palm trunks are.
				var radius := lerpf(0.24, 0.13, (ring + corner.y) / float(rings)) * (1.12 if corner.y else 0.94)
				var out := Vector3(cos(angle), 0, sin(angle))
				tool.set_color(Color(0.56, 0.42, 0.27).darkened(0.18 * (ring % 2)))
				tool.set_normal(out)
				tool.add_vertex(middle.call((ring + corner.y) / float(rings)) + out * radius)
	var top: Vector3 = middle.call(1.0)
	var leaves := 9
	for leaf in leaves:
		var turn := Basis(Vector3.UP, leaf * TAU / leaves + 0.3 * (leaf % 2))
		var droop := 1.0 + 0.45 * (leaf % 3)
		var steps := 6
		for i in steps:
			for half: float in [-1.0, 1.0]:
				var corners: Array[Vector3] = []
				for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
					var share := (i + corner.x) / steps
					var wide := 0.52 * pow(sin(PI * clampf(share * 0.92 + 0.08, 0.0, 1.0)), 0.7) * corner.y
					# Ragged edges.
					wide *= 0.72 if (i + int(corner.x)) % 2 else 1.0
					corners.append(top + turn * Vector3(share * 2.7, 0.75 * sin(share * 2.4) - droop * share * share * 1.5 - wide * 0.42, half * wide))
				var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
				normal = normal if normal.y > 0.0 else -normal
				for number: int in [0, 1, 2, 1, 3, 2]:
					tool.set_color(LEAF.lightened(0.1 * (leaf % 3)).darkened(0.12 if half > 0.0 else 0.0))
					tool.set_normal(normal)
					tool.add_vertex(corners[number])
	var nut := SphereMesh.new()
	nut.radius = 0.15
	nut.height = 0.3
	nut.radial_segments = 5
	nut.rings = 2
	var nut_arrays := nut.surface_get_arrays(0)
	for i in 3:
		var at := top + Basis(Vector3.UP, i * TAU / 3.0) * Vector3(0.19, -0.16, 0)
		for number: int in nut_arrays[Mesh.ARRAY_INDEX]:
			tool.set_color(Color(0.36, 0.22, 0.12))
			tool.set_normal(nut_arrays[Mesh.ARRAY_NORMAL][number])
			tool.add_vertex(at + nut_arrays[Mesh.ARRAY_VERTEX][number])
	tool.index()
	return tool.commit()

#endregion

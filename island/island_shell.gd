class_name IslandShell
extends Node3D
## Builds everything that stands on the island: two bases, a bunker on the hill,
## a village, a crashed plane and a lot of palm trees. Remembers what is in the
## way, for robots to walk around.

const HUT := Vector3(6.4, 2.7, 5.2)
const DOOR := 1.7
const WALL := 0.22
const STAND_HEIGHT := 0.35
const BUNKER := Vector3(9.0, 2.5, 6.5)
const BUNKER_WALL := 0.5
const RAMP_LENGTH := 7.5
const PALMS := 44
const ROCKS := 11
const BUSHES := 26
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

## What can't be walked through: the middle, half the size, and the turn.
var blocked: Array = []
## Rooms with one door: the middle, half the size, the turn, and a point on
## either side of the door.
var rooms: Array = []
## Where vehicles stand, as [Transform3D, KartStats].
var parking: Array = []
## Next to the radio in the bunker.
var radio_at := Vector3.ZERO
var radio_lamp: MeshInstance3D

var _paints := {}
var _bodies: StaticBody3D
var _luck := RandomNumberGenerator.new()


## Which end of the island a team lives at: 1 or -1 along z.
static func side_of(team: int) -> float:
	return 1.0 if team == 0 else -1.0


static func stand_of(team: int) -> Vector3:
	return IslandGround.on(0.0, IslandGround.BASE_AT * side_of(team), STAND_HEIGHT)


func _init() -> void:
	name = "Shell"
	_bodies = StaticBody3D.new()
	_bodies.name = "Bodies"
	add_child(_bodies)
	_luck.seed = SEED
	add_child(IslandGround.new())
	_build_bunker()
	_build_village()
	_build_wreck()
	for team in 2:
		_build_base(team)
	for side: float in [1.0, -1.0]:
		_build_cover(side)
	_grow_things()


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


func _wood(color := WOOD) -> ShaderMaterial:
	if color not in _paints:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://golf/timber.gdshader")
		paint.set_shader_parameter("wood", color)
		_paints[color] = paint
	return _paints[color]


func _show(mesh: Mesh, place: Transform3D, paint: Material) -> MeshInstance3D:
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
	_box(Vector3(HUT.x + 0.5, 0.5, HUT.z + 0.5), here.translated_local(Vector3(0, -0.13, 0)), frame)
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
			var place := Transform3D(Basis(Vector3.UP, yaw + _luck.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, PI / 2.0).scaled(Vector3(1.0, 1.0, 1.35)), ground + Vector3.UP * (0.14 + row * 0.3))
			_show(bag, place, _paint(BAG.darkened(0.07 * ((i * 7 + row * 3) % 3))))
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, rows * 0.3 + 0.6, 0.5)
	_solid(shape, _place(IslandGround.on(at.x, at.z, rows * 0.15 - 0.25), yaw))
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


## On top of the hill, with slits towards both bases, a door on one side and a
## way up to the roof on the other.
func _build_bunker() -> void:
	var foot := IslandGround.on(0, 0, 0.1)
	var here := _place(foot)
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
	var top := foot + Vector3(BUNKER.x / 2.0 + 0.3, BUNKER.y + 0.3, 0)
	var end := IslandGround.on(top.x + RAMP_LENGTH, 0, -0.1)
	var slope := (top - end).normalized()
	var turn := Basis(slope, slope.cross(Vector3.FORWARD).normalized() * -1.0, Vector3.BACK).orthonormalized()
	if turn.y.y < 0.0:
		turn = Basis(-turn.x, -turn.y, turn.z)
	_box(Vector3(top.distance_to(end) + 0.4, 0.2, 2.4), Transform3D(turn, (top + end) / 2.0), _wood())
	for side: float in [-1.0, 1.0]:
		for share: float in [0.45, 0.9]:
			var foot_at := end.lerp(top, share) + Vector3(0, 0, side * 0.95)
			var ground := IslandGround.height(foot_at.x, foot_at.z) - 0.2
			_tube(0.1, foot_at.y - ground, _place(Vector3(foot_at.x, (foot_at.y + ground) / 2.0 - 0.05, foot_at.z)), _wood(DARK_WOOD), -1.0, 8)
	_block(Vector3(RAMP_LENGTH / 2.0, 0, 0), Vector2(BUNKER.x / 2.0 + RAMP_LENGTH / 2.0 + 0.6, BUNKER.z / 2.0 + 0.7))
	rooms.append([Vector2.ZERO, Vector2(BUNKER.x, BUNKER.z) / 2.0, 0.0, Vector2(-3.0, 0), Vector2(-BUNKER.x / 2.0 - 1.8, 0)])
	var roof := foot + Vector3.UP * (BUNKER.y + 0.4)
	_weapon(Item.Kind.SNIPER, roof + Vector3(-2.5, 0.35, 0), 25.0)
	_weapon(Item.Kind.BAZOOKA, foot + Vector3(1.6, 0.35, 0), 30.0)
	_build_radio(foot + Vector3(3.4, 0, 1.6))


func _build_radio(at: Vector3) -> void:
	_box(Vector3(1.0, 0.8, 1.3), _place(at + Vector3.UP * 0.4), _wood())
	_box(Vector3(0.5, 0.6, 0.9), _place(at + Vector3(0.05, 1.1, 0)), _paint(OLIVE), false)
	_box(Vector3(0.04, 0.3, 0.42), _place(at + Vector3(-0.21, 1.14, -0.16)), _paint(Color(0.1, 0.11, 0.1)), false)
	for i in 3:
		_tube(0.045, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(-0.22, 1.0 + i * 0.14, 0.26)), _paint(BAG), -1.0, 8)
	_tube(0.02, 1.0, _place(at + Vector3(0.15, 1.85, 0.3)), _paint(STEEL), -1.0, 6)
	var lamp := SphereMesh.new()
	lamp.radius = 0.07
	lamp.height = 0.14
	lamp.radial_segments = 10
	lamp.rings = 5
	radio_lamp = _show(lamp, _place(at + Vector3(0.05, 1.43, -0.25)), StandardMaterial3D.new())
	radio_lamp.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	radio_at = at + Vector3(-1.2, 0.0, 0.0)


func _build_village() -> void:
	var middle := IslandGround.on(IslandGround.VILLAGE.x, 0.0)
	for side: float in [1.0, -1.0]:
		_hut(IslandGround.on(middle.x - 7.0, side * 7.0), PI / 2.0 + PI)
		_hut(IslandGround.on(middle.x + 4.0, side * 10.0), 0.0 if side > 0.0 else PI)
	_weapon(Item.Kind.BLUNDERBUSS, IslandGround.on(middle.x - 7.0, 7.0, 0.5), 15.0)
	_weapon(Item.Kind.BLUNDERBUSS, IslandGround.on(middle.x - 7.0, -7.0, 0.5), 15.0)
	# A well with something better than water.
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
	_block(middle, Vector2.ONE * 1.4)
	_weapon(Item.Kind.JETPACK, middle + Vector3(2.4, 0.4, 0), 35.0)
	_crate(IslandGround.on(middle.x - 1.0, 13.0), 0.3)
	_crate(IslandGround.on(middle.x - 1.0, -13.0), -0.3)


## Came in a bit low.
func _build_wreck() -> void:
	var here := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.12), IslandGround.on(43.0, 0.0, 0.85))
	var skin := _paint(OLIVE, 0.6)
	var dark := _paint(OLIVE.darkened(0.3), 0.6)
	var along := Basis(Vector3.RIGHT, PI / 2.0)
	_tube(1.25, 7.0, here * Transform3D(along, Vector3(0, 0, 0)), skin, 1.25, 16)
	_tube(1.25, 1.7, here * Transform3D(along, Vector3(0, 0, 4.35)), dark, 0.8, 16)
	# Broken off behind the wings.
	_tube(1.05, 4.4, here * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.12) * along, Vector3(-1.4, -0.1, -6.6)), skin, 0.55, 16)
	_box(Vector3(0.18, 2.0, 1.5), here * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-2.1, 1.1, -8.2)), dark, false)
	_box(Vector3(4.2, 0.16, 1.2), here * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-2.1, 0.25, -8.2)), dark, false)
	_box(Vector3(6.4, 0.26, 2.2), here * Transform3D(Basis(Vector3.BACK, -0.08), Vector3(4.0, -0.2, 0.9)), skin)
	_box(Vector3(3.0, 0.26, 2.2), here * Transform3D(Basis(Vector3.BACK, 0.1), Vector3(-2.4, -0.3, 0.9)), skin)
	var lost := IslandGround.on(35.5, 5.0, 0.35)
	_box(Vector3(3.6, 0.26, 2.2), Transform3D(Basis(Vector3.UP, -0.7) * Basis(Vector3.BACK, 0.12), lost), skin)
	_block(lost, Vector2(1.9, 1.2), -0.7)
	var glass := SphereMesh.new()
	glass.radius = 0.75
	glass.height = 1.5
	glass.radial_segments = 14
	glass.rings = 7
	_show(glass, here * Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 1.0, 1.6)), Vector3(0, 0.95, 1.6)), _paint(Color(0.35, 0.55, 0.6), 0.1))
	_tube(0.3, 0.5, here * Transform3D(along, Vector3(0, 0, 5.3)), _paint(Color(0.9, 0.7, 0.15)), 0.1, 12)
	for i in 3:
		var turn := Basis(Vector3.BACK, i * TAU / 3.0 + 0.4)
		_box(Vector3(0.24, 1.7, 0.08), here * Transform3D(turn, Vector3(0, 0, 5.3) + turn * Vector3(0, 0.9, 0)), _paint(Color(0.15, 0.15, 0.16)), false)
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
	_block(here * Vector3(0.6, 0, 0.9), Vector2(6.4, 1.8), 0.5)
	_block(here * Vector3(-0.6, 0, -1.5), Vector2(1.8, 8.2), 0.5)
	_weapon(Item.Kind.JETPACK, IslandGround.on(37.5, 9.5, 0.35), 30.0)
	_weapon(Item.Kind.JETPACK, IslandGround.on(37.5, -9.5, 0.35), 30.0)


func _build_base(team: int) -> void:
	var side := side_of(team)
	var end := IslandGround.BASE_AT * side
	var to_middle := 0.0 if side > 0.0 else PI
	var color := SoccerMatch.COLORS[team]
	var foot := IslandGround.on(0, end)
	_tube(3.0, STAND_HEIGHT + 0.3, _place(foot + Vector3.UP * (STAND_HEIGHT - 0.3) / 2.0), _paint(CONCRETE), -1.0, 24)
	_tube(2.4, 0.03, _place(foot + Vector3.UP * (STAND_HEIGHT + 0.012)), _paint(color), -1.0, 24)
	_tube(1.9, 0.03, _place(foot + Vector3.UP * (STAND_HEIGHT + 0.024)), _paint(CONCRETE.lightened(0.15)), -1.0, 24)
	var stand := CylinderShape3D.new()
	stand.radius = 3.0
	stand.height = STAND_HEIGHT + 0.3
	_solid(stand, _place(foot + Vector3.UP * (STAND_HEIGHT - 0.3) / 2.0))
	for wing: float in [-1.0, 1.0]:
		_hut(IslandGround.on(wing * 14.0, end + side * 13.0), to_middle)
		# Clear of the roads, and of what parks here.
		_bags(Vector3(wing * 17.5, 0, end - side * 8.0), -wing * side * 0.75, 4.2)
		_crate(IslandGround.on(wing * 8.6, end + side * 6.0), wing * 0.2)
		_crate(IslandGround.on(wing * 9.9, end + side * 6.9), wing * 0.5, 1.0)
		_barrel(IslandGround.on(wing * 18.6, end + side * 9.0, 0.02))
		_barrel(IslandGround.on(wing * 19.5, end + side * 9.6, 0.02))
		_weapon(Item.Kind.SNIPER if wing > 0.0 else Item.Kind.BAZOOKA, IslandGround.on(wing * 14.0, end + side * 13.4, 0.5), 25.0)
		parking.append([_place(IslandGround.on(wing * 12.5, end + side * 1.0, 0.95), to_middle), Level.MOTOR_POOL[0]])
		parking.append([_place(IslandGround.on(wing * 6.4, end - side * 5.0, 0.6), to_middle), null])
	parking.append([_place(IslandGround.on(0, end + side * 9.0, 1.2), to_middle), Level.MOTOR_POOL[1]])
	_bags(Vector3(0, 0, end - side * 14.5), 0.0, 4.2)
	_build_sign(IslandGround.on(0, end + side * 16.0), to_middle, SoccerMatch.TEAMS[team], color)


func _build_sign(at: Vector3, yaw: float, words: String, color: Color) -> void:
	var here := _place(at, yaw)
	for side: float in [-1.0, 1.0]:
		_tube(0.13, 4.2, here.translated_local(Vector3(side * 2.9, 1.9, 0.12)), _wood(DARK_WOOD), -1.0, 8)
	_box(Vector3(6.6, 1.7, 0.16), here.translated_local(Vector3(0, 3.3, 0)), _paint(color.darkened(0.1)))
	_box(Vector3(6.9, 2.0, 0.1), here.translated_local(Vector3(0, 3.3, 0.06)), _wood(DARK_WOOD), false)
	var text := Label3D.new()
	text.text = words
	text.font = LILITA
	text.font_size = 160
	text.pixel_size = 0.0075
	text.outline_size = 0
	text.modulate = Color(1.0, 0.96, 0.86)
	text.shaded = true
	text.double_sided = false
	text.transform = here.translated_local(Vector3(0, 3.32, -0.09)) * Transform3D(Basis(Vector3.UP, PI))
	add_child(text)
	_block(at, Vector2(3.4, 0.4), yaw)


## Half-way between a base and the middle.
func _build_cover(side: float) -> void:
	_bags(Vector3(-2.2, 0, side * 41.5), 0.0, 3.6)
	_bags(Vector3(2.6, 0, side * 42.6), 0.15 * side, 3.6)
	for x: float in [-1.0, 1.0]:
		_bags(Vector3(x * 9.5, 0, side * 15.0), x * side * 0.5, 4.2)
		_bags(Vector3(x * 13.5, 0, side * 27.0), 0.0, 3.5)
		_bags(Vector3(x * 33.0, 0, side * 26.0), x * side * 0.2, 4.2)
		_crate(IslandGround.on(x * 32.0, side * 40.0), x * 0.4)
		_crate(IslandGround.on(x * 5.0, side * 55.0), x * 0.2)
	_barrel(IslandGround.on(14.5, side * 33.0, 0.02))
	_barrel(IslandGround.on(-3.6, side * 55.6, 0.02))
	_crate(IslandGround.on(33.2, side * 41.2), 0.9, 1.0)

#endregion
#region Plants and rocks

func _is_free(place: Vector2, room: float) -> bool:
	if IslandGround.road_gap(place.x, place.y) < IslandGround.ROAD_HALF + 0.6 + room:
		return false
	if Vector2(place.x, absf(place.y)).distance_to(Vector2(0, IslandGround.BASE_AT)) < 13.0:
		return false
	for thing: Array in blocked:
		var gap: Vector2 = (place - thing[0]).rotated(thing[2]).abs() - thing[1]
		if gap.max(Vector2.ZERO).length() < room + 0.7:
			return false
	return true


## The same on both sides of the middle.
func _scatter(count: int, room: float, edges: Vector2, grow: Callable) -> void:
	var left := count
	for attempt in count * 40:
		var place := Vector2(_luck.randf_range(-60.0, 60.0), _luck.randf_range(4.0, 103.0))
		var out := IslandGround.shore(place.x, place.y)
		if out < edges.x or out > edges.y or not _is_free(place, room):
			continue
		var state := _luck.state
		for side: float in [1.0, -1.0]:
			_luck.state = state
			grow.call(IslandGround.on(place.x, place.y * side))
		left -= 1
		if left == 0:
			return


func _grow_things() -> void:
	var palms: Array[Mesh] = []
	for i in 3:
		palms.append(_palm(4.8 + i * 1.1, 0.7 + i * 0.5))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.85
	_scatter(ROCKS, 1.5, Vector2(0.2, 0.93), _grow_rock)
	var grow := func(at: Vector3) -> void:
		var turn := _luck.randf() * TAU
		_show(palms[_luck.randi() % 3], Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * _luck.randf_range(0.9, 1.2)), at + Vector3.DOWN * 0.15), paint)
		var trunk := CylinderShape3D.new()
		trunk.radius = 0.22
		trunk.height = 3.0
		_solid(trunk, _place(at + Vector3.UP * 1.4 + Basis(Vector3.UP, turn) * Vector3(0.12, 0, 0)))
		_block(at, Vector2.ONE * 0.25)
	_scatter(PALMS, 0.9, Vector2(0.25, 0.925), grow)
	_scatter(BUSHES, 0.6, Vector2(0.2, 0.82), _grow_bush)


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


## Trunk, leaves and coconuts in one mesh.
func _palm(tall: float, bend: float) -> ArrayMesh:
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
	nut.radial_segments = 7
	nut.rings = 4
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

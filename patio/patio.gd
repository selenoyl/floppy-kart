class_name Patio
extends Node3D
## Behind the Break Room: what is left of a country club. Looks after the light,
## which goes from lamps to sunset on the way out, and only draws what can be
## seen through the doorway from where the camera is.

## The wall between the two, from inside to outside, and the way through it.
const WALL := 11.5
const DOOR_X := 11.0
const DOOR_WIDE := 3.0
const DOOR_HIGH := 2.8
const BEFORE_PORCH := 4.2
const POND_HOLE := 3
const POND := Rect2(0.8, 30.3, 4.6, 7.0)
## Round things to walk around, as x, z and how wide.
const IN_THE_WAY: Array[Vector3] = [
	Vector3(15.75, 32.3, 1.25), Vector3(-10.2, 20.95, 1.7), Vector3(3.1, 33.8, 4.1), Vector3(15.3, 19.4, 1.1),
	Vector3(4.4, 24.6, 0.8), Vector3(-14.8, 39.6, 0.8), Vector3(22.6, 37.6, 0.8), Vector3(9.4, 40.4, 0.8), Vector3(-4.6, 29.0, 0.8),
	Vector3(14.9, 54.5, 1.4), Vector3(-1.1, 47.0, 3.0), Vector3(21.6, 48.6, 1.7), Vector3(-1.7, 21.4, 1.5),
]
const LAWN := AABB(Vector3(-18.0, -2.0, 11.0), Vector3(44.0, 24.0, 49.5))
const BACK_AT := Vector3(11.0, 0.1, 15.0)
## The light changes while the camera goes from here to there.
const LIGHT_FROM := 10.8
const LIGHT_TO := 13.8
const SUN_TURN := Vector3(-15.0, -20.0, 0.0)
const SUN_COLOR := Color(1.0, 0.63, 0.34)
const SUN_ENERGY := 1.5
const DUSK_COLOR := Color(0.62, 0.56, 0.78)
const DUSK_ENERGY := 0.8
const SECONDS_BETWEEN_LOOKS := 0.08
## Anything this near the edge of the view through the door counts as seen.
const SPARE := 0.5
## From further off than this, the doorway only glows.
const GLOWS_FROM := 28.0
const GLOW_FADES := 4.0
const QUIET := -60.0
const LOUD := -17.0

var _level: BreakRoom
var _until_look := 0.0
var _out := -1.0
var _statics := []
var _is_ready := false
var _lamps: DirectionalLight3D
var _fill: DirectionalLight3D
var _world: Environment
var _indoors := {}
var _shade: Array[MeshInstance3D] = []
var _glow := MeshInstance3D.new()
var _glow_paint := StandardMaterial3D.new()
## Through the doorway: the eye and which way is in, for each of its edges.
var _eye := Vector3.ZERO
var _edges: Array[Vector3] = []
var _is_door_seen := false
var _is_eye_out := false

@onready var _crickets: AudioStreamPlayer = $Crickets


static func is_outside(point: Vector3) -> bool:
	return point.z > WALL


## Straight there, or to the doorway first when it is on the other side of the
## wall.
static func by_the_door(from: Vector3, to: Vector3) -> Vector3:
	if is_outside(from) == is_outside(to):
		return to
	var side := 1.0 if is_outside(from) else -1.0
	# In front of the porch first, or its columns are in the way.
	var before := BEFORE_PORCH if side > 0.0 else 1.6
	if absf(from.x - DOOR_X) < DOOR_WIDE * 0.28 and absf(from.z - WALL) < before + 0.6:
		return Vector3(clampf(to.x, DOOR_X - 0.8, DOOR_X + 0.8), from.y, WALL - side * 1.2)
	return Vector3(DOOR_X, from.y, WALL + side * before)


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _ready() -> void:
	_level = get_parent()
	_make_glow()
	_crickets.volume_db = QUIET


func _start() -> void:
	_is_ready = true
	_lamps = _level.get_node("Lamps")
	_fill = _level.get_node("Fill")
	_world = _level.get_node("Environment").environment
	_indoors = {turn = _lamps.quaternion, color = _lamps.light_color, energy = _lamps.light_energy, fill = _fill.light_energy, dusk = _world.ambient_light_color, dusk_energy = _world.ambient_light_energy}
	for i: String in ["ShadeWest", "ShadeEast", "ShadeOver"]:
		_shade.append(get_node(i))
	var moving := get_tree().get_nodes_in_group("dummies") + get_tree().get_nodes_in_group("props")
	for thing: GeometryInstance3D in _level.find_children("*", "GeometryInstance3D", true, false):
		if thing == _glow or thing.get_parent() == self and thing.name.begins_with("Shade") or _level.items.is_ancestor_of(thing) or _level.coins.is_ancestor_of(thing):
			continue
		if thing is MultiMeshInstance3D and not is_ancestor_of(thing) or moving.any(func(top: Node) -> bool: return top.is_ancestor_of(thing)):
			continue
		var room := thing.global_transform * thing.get_aabb()
		if thing.name == "Sky":
			# Its shader puts it all around the camera.
			room = room.grow(500.0)
		_statics.append([thing, room, is_ancestor_of(thing), true])


func _process(delta: float) -> void:
	if not _is_ready:
		_start()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var out := clampf((camera.global_position.z - LIGHT_FROM) / (LIGHT_TO - LIGHT_FROM), 0.0, 1.0)
	if out != _out:
		_out = out
		_set_light()
	_until_look -= delta
	if _until_look <= 0.0 or is_outside(camera.global_position) != _is_eye_out:
		_until_look = SECONDS_BETWEEN_LOOKS
		_look(camera)


## One light does for both the lamps and the sun, and turns while it is off.
func _set_light() -> void:
	var is_sun := _out > 0.5
	var share := absf(_out - 0.5) * 2.0
	_lamps.quaternion = Quaternion.from_euler(SUN_TURN * PI / 180.0) if is_sun else _indoors.turn
	_lamps.light_color = SUN_COLOR if is_sun else _indoors.color
	_lamps.light_energy = (SUN_ENERGY if is_sun else _indoors.energy) * share
	_fill.light_energy = lerpf(_indoors.fill, _indoors.fill * 0.7, _out)
	_world.ambient_light_color = _indoors.dusk.lerp(DUSK_COLOR, _out)
	_world.ambient_light_energy = lerpf(_indoors.dusk_energy, DUSK_ENERGY, _out)
	for wall in _shade:
		wall.visible = is_sun
	_crickets.volume_db = lerpf(QUIET, LOUD, sqrt(_out)) if not _level.is_show and not WarmUp.is_looking else -80.0
	if _out > 0.0 != _crickets.playing:
		_crickets.playing = _out > 0.0


func _look(camera: Camera3D) -> void:
	_eye = camera.global_position
	_is_eye_out = is_outside(_eye)
	var far := _eye.distance_to(Vector3(DOOR_X, 1.4, WALL))
	_find_edges(camera, far)
	var glow := clampf((far - GLOWS_FROM + GLOW_FADES) / GLOW_FADES, 0.0, 1.0) if _is_eye_out else 0.0
	_glow.visible = glow > 0.0 and _is_door_seen
	_glow_paint.albedo_color.a = glow
	if _is_eye_out and glow >= 1.0:
		_is_door_seen = false
	for thing: Array in _statics:
		if not is_instance_valid(thing[0]):
			continue
		var is_seen: bool = thing[2] == _is_eye_out or _is_door_seen and _is_through(thing[1])
		if is_seen != thing[3]:
			thing[3] = is_seen
			RenderingServer.instance_set_visible(thing[0].get_instance(), is_seen and thing[0].is_visible_in_tree())
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		# Never the player, whom the camera follows: Godot says a hidden body is
		# somewhere it is not.
		dummy.get_node("Parts").visible = dummy == _level.player or _sees(dummy.torso.global_position, 1.4)
	for prop: Node3D in get_tree().get_nodes_in_group("props"):
		prop.visible = _sees(prop.global_position, 0.6)
	for thing in _level.items.get_children():
		if thing is Node3D:
			thing.visible = _sees(thing.global_position, 1.5)


func _sees(point: Vector3, size: float) -> bool:
	return is_outside(point) == _is_eye_out or absf(point.z - WALL) < size or _is_door_seen and _is_through(AABB(point - Vector3.ONE * size, Vector3.ONE * size * 2.0))


## The four planes through the eye and the edges of the doorway.
func _find_edges(camera: Camera3D, far: float) -> void:
	_edges.clear()
	var left := DOOR_X - DOOR_WIDE / 2.0 - SPARE
	var right := DOOR_X + DOOR_WIDE / 2.0 + SPARE
	var corners: Array[Vector3] = [Vector3(left, -SPARE, WALL), Vector3(right, -SPARE, WALL), Vector3(right, DOOR_HIGH + SPARE, WALL), Vector3(left, DOOR_HIGH + SPARE, WALL)]
	_is_door_seen = far < 4.0
	for i in 5:
		for j in 5:
			_is_door_seen = _is_door_seen or camera.is_position_in_frustum(Vector3(lerpf(left, right, i / 4.0), lerpf(-SPARE, DOOR_HIGH + SPARE, j / 4.0), WALL))
	if absf(_eye.z - WALL) < 1.0:
		return
	var middle := (corners[0] + corners[2]) / 2.0 - _eye
	for i in 4:
		var edge := (corners[i] - _eye).cross(corners[(i + 1) % 4] - _eye).normalized()
		_edges.append(edge if edge.dot(middle) > 0.0 else -edge)


func _is_through(box: AABB) -> bool:
	for edge in _edges:
		var nearest := box.position + box.size * Vector3(float(edge.x > 0.0), float(edge.y > 0.0), float(edge.z > 0.0))
		if edge.dot(nearest - _eye) < 0.0:
			return false
	return true


## What the room looks like from the far end of the lawn.
func _make_glow() -> void:
	_glow_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_paint.albedo_color = Color(0.62, 0.27, 0.12)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(DOOR_WIDE, DOOR_HIGH)
	sheet.material = _glow_paint
	_glow.mesh = sheet
	_glow.position = Vector3(DOOR_X, DOOR_HIGH / 2.0, WALL + 0.2)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_glow.hide()


## Nobody gets away. There are walls to stop them, but some things here fly.
func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var at := dummy.torso.global_position
		if at.z > WALL + 1.0 and not LAWN.has_point(at) and not dummy.is_carried:
			dummy.place_at(BACK_AT, PI)

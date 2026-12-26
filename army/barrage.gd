class_name Barrage
extends Node3D
## Mortar practice, on the road. Every PC works out the same shells from the
## clock, with a ring on the ground before each lands. Only the host's hurt.

const EVERY := 26.0
const FIRST_AT := 9.0
const SHELLS := 10
const BETWEEN_SHELLS := 0.42
const WARNING_SECONDS := 2.1
const FALL_SECONDS := 0.75
const FALL_FROM := 60.0
const RADIUS := 4.2
const WIDEST := 5.5
const POWER := 0.75
## When the base is after the racers. Each player gets one this often, and each
## robot less so.
const HUNT_SECONDS := 3.2
const ROBOT_SECONDS := 7.0
const LEAST_BETWEEN := 0.16
## How far off they are: a share of the way someone will go, and to the side.
const MISSES := Vector2(0.16, 3.5)
const RINGS := 30

@export var road: TrackRoad
## Stretches of road, from and to. Each round picks the next.
@export var zones: Array[Vector2] = []
@export var ring: Material

var _hunt_left := 0.0
var _until_shell := 0.0
var _next_target := 0
## Shells for racers, as where they land and when, by the level's clock.
var _aimed: Array[Vector4] = []
var _rings: Array[MeshInstance3D] = []
var _shells: Array[MeshInstance3D] = []
var _whistles: Array[AudioStreamPlayer3D] = []
var _last_time := 0.0
var _whistled := {}

@onready var _level: RaceTrack = owner


func _ready() -> void:
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * RADIUS * 2.0
	disc.material = ring
	for i in RINGS:
		_rings.append(_piece(disc))
		_shells.append(_piece(shell_mesh()))
	for i in 4:
		var whistle := AudioStreamPlayer3D.new()
		whistle.stream = preload("res://sounds/incoming.wav")
		whistle.unit_size = 14.0
		whistle.max_distance = 110.0
		whistle.volume_db = -4.0
		add_child(whistle)
		_whistles.append(whistle)


static func shell_mesh() -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 1.7
	mesh.radial_segments = 10
	mesh.rings = 6
	mesh.material = StandardMaterial3D.new()
	mesh.material.albedo_color = Color(0.2, 0.23, 0.15)
	return mesh


func _piece(mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	piece.visible = false
	add_child(piece)
	return piece


## Host only: goes after the racers for this long.
func hunt(seconds: float) -> void:
	_hunt_left = seconds
	_until_shell = 1.0


func stop() -> void:
	_hunt_left = 0.0


func _hunt(delta: float) -> void:
	_hunt_left -= delta
	_until_shell -= delta
	if _until_shell > 0.0:
		return
	var prey: Array[Dummy] = []
	var share := 0.0
	for racer in _level._race.racers:
		if racer.finished_at < 0.0 and is_instance_valid(racer.dummy):
			prey.append(racer.dummy)
			share += 1.0 / (HUNT_SECONDS if racer.id > 0 else ROBOT_SECONDS)
	if prey.is_empty():
		prey.append(_level.player)
		share = 1.0 / HUNT_SECONDS
	_until_shell = maxf(randf_range(0.7, 1.3) / share, LEAST_BETWEEN)
	# Players come up more often, by the same shares.
	var pick := randf() * share
	for dummy in prey:
		pick -= 1.0 / (ROBOT_SECONDS if dummy.has_node("Brain") else HUNT_SECONDS)
		if pick <= 0.0:
			_aim_at(dummy)
			return


## Where they will be if they carry on like this.
func _aim_at(dummy: Dummy) -> void:
	var speed := dummy.kart.linear_velocity if dummy.kart else dummy.velocity
	var from := dummy.torso.global_position
	var goal := from + speed * WARNING_SECONDS
	if road.has_on_it(from):
		var along := road.distance_along(from)
		var here := road.place_on(along)
		var pace := -speed.dot(here.basis.z) * WARNING_SECONDS
		along += pace * (1.0 + randf_range(-MISSES.x, MISSES.x))
		if road.is_near_jump(fposmod(along, road.length), 5.0) or road.is_in_stunt(along):
			return
		goal = road.place_on(along, clampf((here.affine_inverse() * from).x + randf_range(-MISSES.y, MISSES.y), -WIDEST, WIDEST)).origin
	var ray := PhysicsRayQueryParameters3D.create(goal + Vector3.UP * 6.0, goal + Vector3.DOWN * 30.0, Dummy.WORLD)
	var ground := get_world_3d().direct_space_state.intersect_ray(ray)
	if ground.is_empty():
		return
	var shell: Vector3 = ground.position
	_send_shell(shell)
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				_send_shell.rpc_id(id, shell)


@rpc("authority", "reliable")
func _send_shell(place: Vector3) -> void:
	_aimed.append(Vector4(place.x, place.y, place.z, _level.time + WARNING_SECONDS))


func _physics_process(delta: float) -> void:
	var time := _level.time
	var shown := 0
	var round_ := floori((time - FIRST_AT) / EVERY)
	if round_ >= 0 and zones:
		var since := time - FIRST_AT - round_ * EVERY
		var before := _last_time - FIRST_AT - round_ * EVERY
		var zone := zones[round_ % zones.size()]
		for i in SHELLS:
			var luck := _luck(round_ * 31 + i)
			var at := lerpf(zone.x, zone.y, (i + 0.5) / SHELLS)
			shown = _run_shell([round_, i], road.place_on(at, (luck * 2.0 - 1.0) * WIDEST, 0.06), WARNING_SECONDS + i * BETWEEN_SHELLS, since, before, shown)
	if _hunt_left > 0.0:
		_hunt(delta)
	for shell: Vector4 in _aimed.duplicate():
		shown = _run_shell([shell], _flat_on(Vector3(shell.x, shell.y, shell.z)), shell.w, time, _last_time, shown)
		if time > shell.w:
			_aimed.erase(shell)
	for i in range(shown, RINGS):
		_rings[i].hide()
		_shells[i].hide()
	_last_time = time


## Lying on whatever is there, at the road's slope if that is it.
func _flat_on(place: Vector3) -> Transform3D:
	var basis_ := Basis.IDENTITY
	if road.has_on_it(place):
		basis_ = road.place_on(road.distance_along(place)).basis
	return Transform3D(basis_, place + basis_.y * 0.06)


static func _luck(number: int) -> float:
	return fposmod(sin(number * 12.9898) * 43758.5453, 1.0)


## Shows one shell and its ring, and sets it off the moment it lands. Returns
## how many are showing.
func _run_shell(which: Array, place: Transform3D, lands_at: float, since: float, before: float, shown: int) -> int:
	var left := lands_at - since
	if left > WARNING_SECONDS or left < -0.2:
		return shown
	if left <= 0.0:
		_whistled.erase(which)
		if before < lands_at and multiplayer.is_server():
			_level.items.explode(place.origin + Vector3.UP * 0.4, null, POWER, Items.Event.KABOOM)
		return shown
	if shown >= RINGS:
		return shown
	_rings[shown].global_transform = place
	_rings[shown].set_instance_shader_parameter("closing", 1.0 - left / WARNING_SECONDS)
	_rings[shown].show()
	_shells[shown].visible = left < FALL_SECONDS
	_shells[shown].global_transform = Transform3D(Basis.IDENTITY, place.origin + Vector3.UP * FALL_FROM * left / FALL_SECONDS)
	if left < 1.5 and which not in _whistled:
		_whistled[which] = true
		for whistle in _whistles:
			if not whistle.playing:
				whistle.global_position = place.origin
				whistle.pitch_scale = randf_range(0.9, 1.15)
				whistle.play()
				break
	return shown + 1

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
## For a drill everywhere at once.
const RAID_SHELLS := 64
const RAID_SECONDS := 7.0
const RINGS := 30

@export var road: TrackRoad
## Stretches of road, from and to. Each round picks the next.
@export var zones: Array[Vector2] = []
@export var ring: Material

var _raid_time := -1.0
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


## A malfunction: everything they have, everywhere.
func raid() -> void:
	_raid_time = 0.0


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
			shown = _run_shell([round_, i], at, (luck * 2.0 - 1.0) * WIDEST, WARNING_SECONDS + i * BETWEEN_SHELLS, since, before, shown)
	if _raid_time >= 0.0:
		var before := _raid_time
		_raid_time += delta
		for i in RAID_SHELLS:
			var at := road.length * (i + 0.5) / RAID_SHELLS
			if not road.is_near_jump(at, 5.0):
				shown = _run_shell([-1, i], at, (_luck(i) * 2.0 - 1.0) * WIDEST, WARNING_SECONDS + RAID_SECONDS * _luck(i * 7 + 3), _raid_time, before, shown)
		if _raid_time > WARNING_SECONDS + RAID_SECONDS + 1.0:
			_raid_time = -1.0
	for i in range(shown, RINGS):
		_rings[i].hide()
		_shells[i].hide()
	_last_time = time


static func _luck(number: int) -> float:
	return fposmod(sin(number * 12.9898) * 43758.5453, 1.0)


## Shows one shell and its ring, and sets it off the moment it lands. Returns
## how many are showing.
func _run_shell(which: Array, along: float, side: float, lands_at: float, since: float, before: float, shown: int) -> int:
	var left := lands_at - since
	if left > WARNING_SECONDS or left < -0.2:
		return shown
	var place := road.place_on(along, side, 0.06)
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

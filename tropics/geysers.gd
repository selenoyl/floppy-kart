class_name Geysers
extends SpaceHazard
## Holes in the road that hot water shoots out of, one after another. Whoever is
## on top of one goes up with it.

const PERIOD := 6.0
const SPOUTS := 1.4
## Steams this long before.
const WARNING := 1.3
const REACH := 2.0
const TALL := 8.5
const LIFT := 13.5
const HOLE := 1.35

@export var road: TrackRoad
## Meters along the road and to the right of its middle.
@export var places: Array[Vector2] = []
@export var stone: Material

var _spouts: Array[MeshInstance3D] = []
var _steams: Array[CPUParticles3D] = []
var _sounds: Array[AudioStreamPlayer3D] = []
var _was_up: Array[bool] = []


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	parts.assign(_spouts)
	return parts


func _ready() -> void:
	var water := ShaderMaterial.new()
	water.shader = preload("res://tropics/falls.gdshader")
	water.set_shader_parameter("noise", preload("res://levels/noise.png"))
	water.set_shader_parameter("speed", -4.0)
	water.set_shader_parameter("thin", 0.8)
	water.set_shader_parameter("crest", 0.3)
	var column := CapsuleMesh.new()
	column.radius = 0.95
	column.height = TALL
	column.radial_segments = 14
	column.rings = 4
	var pit := StandardMaterial3D.new()
	pit.albedo_color = Color(0.05, 0.2, 0.24)
	pit.roughness = 0.2
	var rim := TorusMesh.new()
	rim.inner_radius = HOLE - 0.1
	rim.outer_radius = HOLE + 0.4
	rim.rings = 18
	rim.ring_segments = 6
	for i in places.size():
		var place := road.place_on(places[i].x, places[i].y)
		# Robots go around.
		road.nuisances.append(Vector3(places[i].x, places[i].y, HOLE + 0.5))
		var there := Node3D.new()
		there.name = "Geyser%d" % i
		there.transform = global_transform.affine_inverse() * place
		add_child(there)
		var hole := MeshInstance3D.new()
		hole.name = "Hole"
		hole.mesh = BayShapes.tube(HOLE, HOLE, 0.1, 18)
		hole.material_override = pit
		there.add_child(hole)
		var ring := MeshInstance3D.new()
		ring.name = "Rim"
		ring.mesh = rim
		ring.scale.y = 0.45
		ring.material_override = stone
		there.add_child(ring)
		var spout := MeshInstance3D.new()
		spout.name = "Spout"
		spout.mesh = column
		spout.material_override = water
		spout.visible = false
		spout.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		there.add_child(spout)
		_spouts.append(spout)
		var steam: CPUParticles3D = $Steam.duplicate()
		steam.position = Vector3.UP * 0.2
		there.add_child(steam)
		_steams.append(steam)
		var sound := AudioStreamPlayer3D.new()
		sound.stream = preload("res://sounds/whoosh.wav")
		sound.volume_db = 2.0
		sound.unit_size = 14.0
		sound.max_distance = 110.0
		there.add_child(sound)
		_sounds.append(sound)
		_was_up.append(false)


## How long one has been going, below 0 before it starts.
func _since(i: int, time: float) -> float:
	var passed := fposmod(time + i * PERIOD * 0.62, PERIOD)
	return passed if passed < PERIOD - WARNING else passed - PERIOD


static func _power(since: float) -> float:
	return smoothstep(0.0, 0.18, since) * smoothstep(SPOUTS, SPOUTS - 0.45, since)


func _process(_delta: float) -> void:
	var time := _time_drawn()
	for i in _spouts.size():
		var since := _since(i, time)
		var power := _power(since)
		_spouts[i].visible = power > 0.02
		# Its foot stays in the hole.
		_spouts[i].transform = Transform3D(Basis.from_scale(Vector3(0.55 + 0.45 * power, maxf(power, 0.02), 0.55 + 0.45 * power)), Vector3.UP * (TALL * 0.5 * power - 0.9 * power))
		_steams[i].emitting = since > -WARNING and since < SPOUTS and since != 0.0 and (since < 0.0 or power > 0.0)
		if _spouts[i].visible and not _was_up[i]:
			_sounds[i].play()
		_was_up[i] = _spouts[i].visible


func _hurt() -> void:
	for i in places.size():
		if _power(_since(i, _level.time)) < 0.6:
			continue
		var place := road.place_on(places[i].x, places[i].y)
		for kart in _karts_to_hit():
			if _is_over(kart.global_position, place):
				_remember(kart)
				_level.items.happen(Items.Event.SPROING, kart.global_position)
				_level.items.shove(kart, Vector3.UP * (LIFT - maxf(kart.linear_velocity.y, 0.0)))
				if kart.driver:
					get_tree().call_group("feats", "credit", kart.driver, "geysers")
		for dummy in _people_to_hit():
			if _is_over(dummy.torso.global_position, place):
				_remember(dummy)
				dummy.knock_out(Vector3.UP * LIFT)


static func _is_over(at: Vector3, place: Transform3D) -> bool:
	var gap := place.affine_inverse() * at
	return Vector2(gap.x, gap.z).length() < REACH and gap.y < 3.5 and gap.y > -1.0

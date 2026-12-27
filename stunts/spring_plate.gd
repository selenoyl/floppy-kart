class_name SpringPlate
extends Area3D
## A plate in the floor that throws whoever drives or walks over it up high.

const UP_SPEED := 21.0
const WALKER_SPEED := 17.0
const RADIUS := 2.4
const SPRING_BACK_SECONDS := 0.8

var _plate: MeshInstance3D
var _up := 0.0
var _since := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 | 4
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = RADIUS - 0.2
	shape.shape.height = 1.0
	shape.position.y = 0.5
	add_child(shape)
	_add_disc(RADIUS + 0.35, 0.06, 0.03, Color(0.16, 0.17, 0.2))
	_plate = _add_disc(RADIUS, 0.1, 0.07, Color(1.0, 0.36, 0.55))
	for i in 3:
		var ring := _add_disc(RADIUS * (0.72 - 0.24 * i), 0.02, 0.055 + 0.012 * i, Color.WHITE if i % 2 == 0 else Color(1.0, 0.36, 0.55))
		remove_child(ring)
		_plate.add_child(ring)
	var sound := AudioStreamPlayer3D.new()
	sound.name = "Sound"
	sound.stream = preload("res://sounds/boing.wav")
	sound.unit_size = 14.0
	add_child(sound)
	body_entered.connect(_on_body_entered)


func _add_disc(radius: float, height: float, at: float, color: Color) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	disc.mesh = CylinderMesh.new()
	disc.mesh.top_radius = radius
	disc.mesh.bottom_radius = radius
	disc.mesh.height = height
	disc.mesh.radial_segments = 32
	disc.mesh.rings = 1
	disc.mesh.material = StandardMaterial3D.new()
	disc.mesh.material.albedo_color = color
	disc.position.y = at
	add_child(disc)
	return disc


func _process(delta: float) -> void:
	_up = maxf(_up - delta / SPRING_BACK_SECONDS, 0.0)
	_plate.position.y = 0.07 + 0.9 * absf(cos(_up * 9.0)) * _up * _up
	for body: Variant in _since.keys():
		_since[body] += delta
		if _since[body] > 0.6:
			_since.erase(body)


func _on_body_entered(body: Node3D) -> void:
	if body in _since:
		return
	_since[body] = 0.0
	_up = 1.0
	$Sound.play()
	var kart := body as Kart
	if kart:
		if not kart.is_puppet:
			kart.wish_for_trick()
			kart.shift(Vector3.UP * 0.2, Quaternion.IDENTITY, Vector3.UP * (UP_SPEED - kart.linear_velocity.y))
		return
	var dummy := body as Dummy
	if dummy and not dummy.is_puppet and not dummy.obeys_host and dummy.state == Dummy.State.ON_FOOT:
		dummy.go_limp(dummy.velocity + Vector3.UP * WALKER_SPEED)

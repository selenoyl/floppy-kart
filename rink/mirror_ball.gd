class_name MirrorBall
extends RigidBody3D
## Hangs in the middle of the hall until it comes loose. Then it rolls about,
## which the host decides on, and in the end it is pulled back up.

enum { HANGING, LOOSE, GOING_UP }

const RADIUS := 2.6
const HOME := Vector3(0, 17.0, 0)
const ROLL_SPEED := 13.0
const PUSH := 9.0
const LIFT_SPEED := 7.0
const HITS_FROM := 4.0
const SECONDS_BETWEEN_TARGETS := 3.0
const SECONDS_BETWEEN_HITS := 1.2

var rink: RollerRink
var state := HANGING

var _until_target := 0.0
var _target: Dummy
var _hits := {}
var _cable: MeshInstance3D


func _init() -> void:
	name = "MirrorBall"
	add_to_group("props")
	collision_layer = 32
	collision_mask = 63
	mass = 420.0
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	position = HOME
	var bounce := PhysicsMaterial.new()
	bounce.bounce = 0.3
	bounce.friction = 0.5
	physics_material_override = bounce
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = RADIUS
	add_child(shape)
	var ball := MeshInstance3D.new()
	ball.name = "Ball"
	ball.mesh = SphereMesh.new()
	ball.mesh.radius = RADIUS
	ball.mesh.height = RADIUS * 2.0
	ball.mesh.radial_segments = 40
	ball.mesh.rings = 20
	ball.material_override = ShaderMaterial.new()
	ball.material_override.shader = preload("res://rink/ball.gdshader")
	add_child(ball)
	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	cap.mesh = CylinderMesh.new()
	cap.mesh.top_radius = 0.28
	cap.mesh.bottom_radius = 0.45
	cap.mesh.height = 0.5
	cap.material_override = StandardMaterial3D.new()
	cap.material_override.albedo_color = Color(0.3, 0.3, 0.36)
	cap.position.y = RADIUS + 0.12
	add_child(cap)
	_cable = MeshInstance3D.new()
	_cable.name = "Cable"
	_cable.top_level = true
	_cable.mesh = CylinderMesh.new()
	_cable.mesh.top_radius = 0.07
	_cable.mesh.bottom_radius = 0.07
	_cable.mesh.height = 1.0
	_cable.mesh.radial_segments = 8
	_cable.mesh.rings = 0
	_cable.material_override = cap.material_override
	add_child(_cable)


func _ready() -> void:
	_show_cable()


func drop() -> void:
	state = LOOSE
	_until_target = 1.2
	if multiplayer.is_server():
		freeze = false
		gravity_scale = 1.0
		sleeping = false


func pull_up() -> void:
	if state == LOOSE:
		state = GOING_UP
		gravity_scale = 0.0


func _process(delta: float) -> void:
	if state == HANGING and freeze:
		rotate_y(delta * 0.35)
	_show_cable()


## From the ceiling to the ball, or only a torn end of it.
func _show_cable() -> void:
	var from := Vector3(0, RinkShell.CEILING, 0)
	var to := from + Vector3.DOWN * 1.8
	if state != LOOSE:
		to = global_transform * Vector3(0, RADIUS + 0.3, 0)
	var way := from - to
	var side := way.cross(Vector3.RIGHT).normalized()
	_cable.global_transform = Transform3D(Basis(way.cross(side).normalized(), way, side), (from + to) / 2.0)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		if state == GOING_UP and global_position.distance_to(HOME) < 0.6:
			state = HANGING
		return
	match state:
		LOOSE:
			_roll(delta)
			_hit_people(delta)
		GOING_UP:
			var way := HOME - global_position
			linear_velocity = linear_velocity.lerp(way.limit_length(1.0) * LIFT_SPEED, 0.12)
			var tilt := global_basis.y.cross(Vector3.UP)
			angular_velocity = angular_velocity.lerp(tilt * 3.0, 0.1)
			if way.length() < 0.15:
				state = HANGING
				freeze = true
				global_transform = Transform3D(Basis.IDENTITY, HOME)


## After one driver, then after another.
func _roll(delta: float) -> void:
	_until_target -= delta
	if _until_target <= 0.0 or not is_instance_valid(_target):
		_until_target = SECONDS_BETWEEN_TARGETS
		var all := get_tree().get_nodes_in_group("dummies").filter(func(dummy: Dummy) -> bool: return dummy.global_position.y < 6.0)
		_target = all.pick_random() if all else null
	if _target == null or global_position.y > RADIUS + 5.0:
		return
	var way := (_target.torso.global_position - global_position).slide(Vector3.UP).normalized()
	var speed := linear_velocity.slide(Vector3.UP)
	apply_central_force((way * ROLL_SPEED - speed).limit_length(PUSH) * mass)


func _hit_people(delta: float) -> void:
	for victim: Variant in _hits.keys():
		_hits[victim] -= delta
		if _hits[victim] <= 0.0:
			_hits.erase(victim)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy in _hits or dummy.state == Dummy.State.LIMP:
			continue
		var gap := dummy.torso.global_position - global_position
		if gap.length() > RADIUS + (1.6 if dummy.kart else 0.7):
			continue
		var speed := dummy.kart.linear_velocity if dummy.kart else dummy.velocity
		var way := gap.normalized()
		if linear_velocity.dot(way) < HITS_FROM and (linear_velocity - speed).dot(way) < HITS_FROM * 2.5:
			continue
		_hits[dummy] = SECONDS_BETWEEN_HITS
		var push := way.slide(Vector3.UP).normalized() * 9.0 + linear_velocity.slide(Vector3.UP) * 0.7 + Vector3.UP * 6.0
		if dummy.kart:
			dummy.kart.shift(Vector3.ZERO, Quaternion.IDENTITY, push * 0.6)
		dummy.knock_out(push)
		rink.items.happen(Items.Event.BOWLED, dummy.torso.global_position + Vector3.UP)

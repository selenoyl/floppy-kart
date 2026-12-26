class_name BallCrossing
extends Node3D
## Giant golf balls roll out of one hut, over the road and into the other. Its x
## runs across the road. Only the host decides who gets flattened.

const RADIUS := 2.1
const SPEED := 10.5
const SECONDS_BETWEEN := 3.6
const KART_REACH := 1.0
const PERSON_REACH := 0.4
const LIFT := 5.5
const DENT := 0.6
const SECONDS_BETWEEN_HITS := 1.0

## How far out the huts are.
@export var reach := 26.0
## 1 to roll to the right, -1 to the left.
@export var way := 1.0
## Seconds later than the others.
@export var delay := 0.0
@export var ball_mesh: Mesh

var _balls: Array[MeshInstance3D] = []
var _hit_lately := {}

@onready var _level: GolfTrack = owner


func _ready() -> void:
	for i in ceili(2.0 * reach / SPEED / SECONDS_BETWEEN) + 1:
		var ball := MeshInstance3D.new()
		ball.mesh = ball_mesh
		ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(ball)
		_balls.append(ball)


func _process(_delta: float) -> void:
	var time := _level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	for i in _balls.size():
		var x := _x_of(i, time)
		_balls[i].visible = absf(x) < reach
		_balls[i].transform = Transform3D(Basis(Vector3.BACK, -x / RADIUS) * Basis(Vector3.UP, i * 1.3), Vector3(x, RADIUS, 0.0))


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	for i in _balls.size():
		var x := _x_of(i, _level.time)
		if absf(x) < reach:
			_flatten(global_transform * Vector3(x, RADIUS, 0.0))


## Where this ball is. Outside its reach there is none.
func _x_of(i: int, time: float) -> float:
	var loop := SECONDS_BETWEEN * _balls.size()
	return way * (fposmod(time - delay - i * SECONDS_BETWEEN, loop) * SPEED - reach)


func _flatten(at: Vector3) -> void:
	var speed := global_basis.x * way * SPEED
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart in _hit_lately or kart.global_position.distance_to(at) > RADIUS + KART_REACH:
			continue
		_hit_lately[kart] = SECONDS_BETWEEN_HITS
		_level.items.happen(Items.Event.FORE, kart.global_position + Vector3.UP)
		var aside := (kart.global_position - at).slide(Vector3.UP).normalized() * 9.0
		var push := speed + aside + Vector3.UP * LIFT - kart.linear_velocity * 0.6
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "fores")
			if kart.linear_velocity.length() > 12.0:
				kart.driver.knock_out(kart.linear_velocity * 0.5 + push * 0.6)
		kart.dent(DENT)
		_level.items.shove(kart, push)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in _hit_lately or dummy.torso.global_position.distance_to(at) > RADIUS + PERSON_REACH:
			continue
		_hit_lately[dummy] = SECONDS_BETWEEN_HITS
		_level.items.happen(Items.Event.FORE, dummy.torso.global_position + Vector3.UP)
		dummy.knock_out(speed * 1.3 + (dummy.torso.global_position - at).normalized() * 5.0 + Vector3.UP * 5.0)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if prop.global_position.distance_to(at) < RADIUS + PERSON_REACH:
			prop.sleeping = false
			prop.linear_velocity = speed * 1.2 + Vector3.UP * 3.0

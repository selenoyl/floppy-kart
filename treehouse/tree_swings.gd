class_name TreeSwings
extends Node3D
## Tractor tires on ropes, swinging across the road. Only the host decides who
## gets hit.

const ROPE := 17.0
const WIDEST := 0.62
const PACE := 1.35
const PHASE := 2.2
## The tire itself, which is solid.
const TIRE := 2.0
const HALF_WIDTH := 0.55
## How close to its rim and its sides a kart gets hit.
const REACH := 1.1
const REACH_ALONG := 1.6
const PERSON_REACH := 0.5
const LIFT := 4.5
const SHOVE := 0.95
const SECONDS_BETWEEN := 1.2

## One child of `Tires` for each, hanging from its own knot, with x across.
@onready var _tires: Array[Node] = $Tires.get_children()
@onready var _level: TreehouseTrack = owner

var _hit_lately := {}
var _bodies: Array[AnimatableBody3D] = []


func _ready() -> void:
	for tire in _tires:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.top_level = true
		var shape := CollisionShape3D.new()
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = TIRE
		shape.shape.height = HALF_WIDTH * 2.0
		shape.rotation.x = PI / 2.0
		body.add_child(shape)
		add_child(body)
		_bodies.append(body)


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	parts.assign($Tires.get_children())
	return parts


func _angle(i: int, time: float) -> float:
	return sin(time * PACE + i * PHASE) * WIDEST * minf(_level.sway, 1.35)


func _process(_delta: float) -> void:
	for i in _tires.size():
		_tires[i].rotation.z = _angle(i, _level.drawn_time())


func _physics_process(delta: float) -> void:
	for i in _tires.size():
		var hanging := _frame(i) * Transform3D(Basis(Vector3.BACK, _angle(i, _level.time)), Vector3.ZERO)
		_bodies[i].global_transform = hanging.translated_local(Vector3.DOWN * ROPE)
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	for i in _tires.size():
		var angle := _angle(i, _level.time)
		var speed := (angle - _angle(i, _level.time - 0.05)) / 0.05 * ROPE
		var frame := _frame(i)
		_swat(_bodies[i].global_transform, frame.basis.x * cos(angle) * speed)


## Where the rope of this one is tied, with x across the road.
func _frame(i: int) -> Transform3D:
	var knot: Node3D = _tires[i]
	return Transform3D(knot.get_parent().global_basis * Basis.from_euler(Vector3(0, knot.rotation.y, 0)), knot.global_position)


func _is_near(tire: Transform3D, spot: Vector3, reach: float, reach_along: float) -> bool:
	var there := tire.affine_inverse() * spot
	return Vector2(there.x, there.y).length() < TIRE + reach and absf(there.z) < HALF_WIDTH + reach_along


func _swat(at: Transform3D, speed: Vector3) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart in _hit_lately or not _is_near(at, kart.global_position + kart.up * 0.4, REACH, REACH_ALONG):
			continue
		_hit_lately[kart] = SECONDS_BETWEEN
		_level.items.happen(Items.Event.BONK, kart.global_position + Vector3.UP)
		kart.dent(0.35)
		_level.items.shove(kart, speed * SHOVE + Vector3.UP * LIFT - kart.linear_velocity * 0.45)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in _hit_lately or not _is_near(at, dummy.torso.global_position, PERSON_REACH, PERSON_REACH):
			continue
		_hit_lately[dummy] = SECONDS_BETWEEN
		_level.items.happen(Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
		dummy.knock_out(speed * 1.1 + Vector3.UP * LIFT)

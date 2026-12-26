class_name TreeSwings
extends Node3D
## Tractor tires on ropes, swinging across the road. Only the host decides who
## gets hit.

const ROPE := 17.0
const WIDEST := 0.62
const PACE := 1.35
const PHASE := 2.2
const REACH := 2.5
const PERSON_REACH := 2.0
const LIFT := 4.5
const SHOVE := 0.95
const SECONDS_BETWEEN := 1.2

## One child of `Tires` for each, hanging from its own knot, with x across.
@onready var _tires: Array[Node] = $Tires.get_children()
@onready var _level: TreehouseTrack = owner

var _hit_lately := {}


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
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	for i in _tires.size():
		var angle := _angle(i, _level.time)
		var speed := (angle - _angle(i, _level.time - 0.05)) / 0.05 * ROPE
		var knot: Node3D = _tires[i]
		var frame := Transform3D(knot.get_parent().global_basis * Basis.from_euler(Vector3(0, knot.rotation.y, 0)), knot.global_position)
		var at := frame * Vector3(sin(angle) * ROPE, -cos(angle) * ROPE, 0.0)
		_swat(at, frame.basis.x * cos(angle) * speed)


func _swat(at: Vector3, speed: Vector3) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart in _hit_lately or kart.global_position.distance_to(at) > REACH:
			continue
		_hit_lately[kart] = SECONDS_BETWEEN
		_level.items.happen(Items.Event.BONK, kart.global_position + Vector3.UP)
		kart.dent(0.35)
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "swings")
		_level.items.shove(kart, speed * SHOVE + Vector3.UP * LIFT - kart.linear_velocity * 0.45)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in _hit_lately or dummy.torso.global_position.distance_to(at) > PERSON_REACH:
			continue
		_hit_lately[dummy] = SECONDS_BETWEEN
		_level.items.happen(Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
		dummy.knock_out(speed * 1.1 + Vector3.UP * LIFT)

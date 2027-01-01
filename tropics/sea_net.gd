class_name SeaNet
extends BounceNet
## The sea and the lava. Neither wants anyone in it, so whoever falls in gets
## spat back out onto the road, close to where they left it.

const LOOKS_EVERY := 0.4
## Off the road by this much before going up past it.
const CLEAR := 5.0
const SPARE := 9.0
## Flailing about costs people some of the height.
const FLOPPY := 1.5

@export var is_lava := false
## What drivers falling in adds to. See Feats.
@export var counts_as := ""
## Up from here instead, if set.
@export var middle := Vector3.INF

var _until_look := 0.0


func loose_parts() -> Array[Node3D]:
	return []


func _wobble_net(dip: float) -> void:
	if is_lava:
		_net.set_instance_shader_parameter("dip", dip)


func _is_from_below(_body: Node3D) -> bool:
	return false


func _on_body_entered(body: Node3D) -> void:
	# Out in front of the pier it takes less than from the lava.
	var gravity := _gravity()
	var climb := maxf(_goal(body).y + CLEAR_OF_RAMP - body.global_position.y, 3.0) * (1.0 if body is Kart else FLOPPY)
	_up_speed = sqrt(2.0 * gravity * climb + SPARE * SPARE)
	super(body)
	if is_lava and multiplayer.is_server():
		var kart := body as Kart
		if kart and kart in _flying and _flying[kart][0] == 0.0:
			kart.dent(0.5)
			if counts_as and kart.driver:
				get_tree().call_group("feats", "credit", kart.driver, counts_as)


## Whoever is still in there, because something kept them from flying.
func _physics_process(delta: float) -> void:
	super(delta)
	for who: Node3D in _flying.keys():
		# People stop where they come down, instead of rolling right back in.
		var dummy := who as Dummy
		if dummy and _flying[who][1] and dummy.torso.linear_velocity.y < 0.0 and dummy.torso.global_position.y < _goal(who).y + 1.3:
			_throw(who, dummy.torso.linear_velocity * 0.15)
			_let_go(who)
	_until_look -= delta
	if _until_look > 0.0:
		return
	_until_look = LOOKS_EVERY
	for body in get_overlapping_bodies():
		var who: Node3D = body if body is Kart else body.owner as Dummy if body is RigidBody3D else body as Dummy
		if who and who in _flying and _flying[who][0] > 1.5:
			_let_go(who)
		if who and who not in _flying:
			_on_body_entered(body)


func _lip(who: Node3D) -> float:
	return _goal(who).y


func _goal(who: Node3D) -> Vector3:
	return road.place_on(road.before_stunts(road.distance_along(who.global_position))).origin


## They know their way around.
func _way_out(who: Node3D) -> Vector3:
	return _to_middle(who)


func _aside(who: Node3D) -> Vector3:
	return _to_middle(who)


func _rise(who: Node3D) -> float:
	return _velocity_of(who).y


## It throws them harder instead. See FLOPPY.
func _lift_dummy(_who: Dummy) -> void:
	pass


func _steer_dummy(who: Dummy) -> void:
	if _flying[who][0] > 3.0:
		_let_go(who)


## Straight up, but not into the pier.
func _to_middle(who: Node3D) -> Vector3:
	if middle.is_finite():
		return ((middle - who.global_position).slide(Vector3.UP) * 1.5).limit_length(8.0)
	var place := road.place_on(road.distance_along(who.global_position))
	var side := (who.global_position - place.origin).dot(place.basis.x)
	var short := road.edge + CLEAR - absf(side)
	return place.basis.x.slide(Vector3.UP).normalized() * (1.0 if side > 0.0 else -1.0) * clampf(short * 2.0, 0.0, 9.0)

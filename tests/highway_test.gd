extends "res://tests/kart_test.gd"
## The highway: traffic that hits, near misses that pay, the missing bridge, the
## car carrier, the toll gates, and drivers falling asleep.
## Run: godot --headless --fixed-fps 60 --path . -s tests/highway_test.gd

const RACING := 2
const ONCOMING_CAR_WIDTH := 1.0

var _road: Node
var _traffic: Node


func _run() -> void:
	seed(3)
	_box = load("res://highway/highway_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_traffic = _box.get_node("Traffic")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart
	for input in _player.find_children("*", "PlayerInput", true, false):
		input.process_mode = Node.PROCESS_MODE_DISABLED
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	_test_clear_road()
	_box._race.start([_box._racer(1, 0, _player)] as Array[Race.Racer])
	_box._race._go_to(RACING)
	await _test_hit()
	await _test_near_miss()
	await _test_jump(23.0, true)
	await _test_jump(9.0, false)
	await _test_carrier()
	await _test_tolls()
	await _test_asleep()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _put(distance: float, side: float, speed := 0.0) -> void:
	var place: Transform3D = _road.place_on(distance, side, 0.6)
	_kart.fix()
	_kart.place_at(place.origin, place.basis.get_euler().y)
	if _player.kart != _kart:
		_player.place_at(place.origin + place.basis.x * 1.5, 0.0)
		await _wait(0.2)
		_player.get_in(_kart)
		await _wait(1.0)
		_kart.place_at(place.origin, place.basis.get_euler().y)
	_player.set_process(false)
	_kart.throttle = 0.0
	_kart.steer = 0.0
	_kart.linear_velocity = -place.basis.z * speed
	_kart._last_velocity = _kart.linear_velocity


## Keeps to that far right of the middle.
func _steer(side: float, throttle := 1.0) -> void:
	_kart.throttle = throttle
	var target: Vector3 = _road.place_on(_road.distance_along(_kart.global_position) + 12.0, side, 0.0).origin
	var at: Vector3 = _kart.to_local(target)
	_kart.steer = clampf(-at.x * 0.25, -1.0, 1.0)


## Where a car in that lane will be some seconds from now, on flat and open road.
func _meeting(lane: int, seconds: float) -> float:
	for one in _traffic._lanes[lane]:
		var along: float = _traffic.along_of(one, _traffic._clock + seconds)
		if one.size.y <= ONCOMING_CAR_WIDTH and along > 850.0 and along < 1000.0:
			return along
	return -1.0


func _wait_for_car(lane: int, seconds: float) -> float:
	for i in 1800:
		var along := _meeting(lane, seconds)
		if along > 0.0:
			return along
		await physics_frame
	return -1.0


func _test_clear_road() -> void:
	var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
	var in_way := {}
	for distance in range(0, int(_road.length), 4):
		if _road.is_over_gap(distance) if _road.has_method("is_over_gap") else (distance > _road.jump_from - 30.0 and distance < _road.jump_to + 4.0):
			continue
		for side: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = SphereShape3D.new()
			query.shape.radius = 0.7
			query.transform = _road.place_on(distance, side, 1.4)
			query.collision_mask = 1
			for found in space.intersect_shape(query, 1):
				if not found.collider is AnimatableBody3D:
					in_way[found.collider.name] = distance
	_check("nothing stands in the lanes %s" % in_way, in_way.is_empty())


func _test_hit() -> void:
	var along := await _wait_for_car(1, 0.8)
	await _put(along, _traffic.LANES[1])
	var highest := 0.0
	var from: float = _kart.global_position.y
	for i in 100:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y - from)
	_check("a car knocks a kart into the air (%.1f m)" % highest, highest > 0.8)
	_check("and dents it", _kart in _traffic._hit_lately)
	await _wait(3.4)


func _test_near_miss() -> void:
	_traffic._close_lately.clear()
	var along := await _wait_for_car(0, 0.6)
	# On the shoulder, where there is nobody else to meet.
	var side: float = _traffic.LANES[0] - 2.5
	await _put(along - 25.0 * 0.6, side, 25.0)
	for i in 60:
		await physics_frame
		_steer(side)
	_check("squeezing past counts", _kart in _traffic._close_lately)
	_check("and isn't a hit", _kart not in _traffic._hit_lately)


func _test_jump(speed: float, makes_it: bool) -> void:
	_traffic.set_physics_process(false)
	await _put(_road.jump_from - 22.0, 6.0, speed)
	for i in 240:
		_steer(6.0, 1.0 if makes_it else 0.0)
		await physics_frame
		if i == 130 or not makes_it and _kart.global_position.y < 4.0:
			break
	var is_over: bool = _road.distance_along(_kart.global_position) > _road.jump_to - 1.0 and _kart.global_position.y > 5.0
	_check("at %d m/s the bridge is %s" % [speed, "cleared" if makes_it else "too short"], is_over == makes_it)
	_traffic.set_physics_process(true)


func _test_carrier() -> void:
	var carriers := _box.find_children("*", "AnimatableBody3D", true, false).filter(func(node: Node) -> bool: return node is CarCarrier)
	_check("there are car carriers", not carriers.is_empty())
	# From right behind it, with a run-up, where the road is straight.
	var one: Node = null
	for i in 9000:
		for carrier in carriers:
			var along: float = _road.distance_along(carrier.global_position)
			if carrier.visible and along > 885.0 and along < 930.0:
				one = carrier
		if one:
			break
		await physics_frame
	if one == null:
		_check("one comes by", false)
		return
	var behind: float = _road.distance_along(one.global_position) - 30.0
	await _put(behind, 8.0, 27.0)
	var highest := 0.0
	var ground: float = _kart.global_position.y
	for i in 200:
		_steer(8.0)
		await physics_frame
		highest = maxf(highest, _kart.global_position.y - ground)
	_check("driving up a car carrier makes a jump (%.1f m)" % highest, highest > 2.5)


func _test_tolls() -> void:
	var gates: Node = _box.get_node("Toll")
	_traffic.set_physics_process(false)
	await _put(gates.along - 16.0, 0.0, 24.0)
	var arm: Node3D = gates.get_node("Arms").get_child(2)
	var most := 0.0
	for i in 90:
		_steer(0.0)
		await physics_frame
		most = maxf(most, absf(arm.rotation.z))
	_check("a toll gate flies open (%.0f degrees)" % rad_to_deg(most), most > 0.7)
	_check("without stopping the kart", _road.distance_along(_kart.global_position) > gates.along + 8.0)
	_traffic.set_physics_process(true)


func _test_asleep() -> void:
	var lane: Array = _traffic._lanes[1]
	_traffic.nod_off(6.0)
	await _wait(2.5)
	var furthest := 0.0
	for one in lane:
		furthest = maxf(furthest, absf(_traffic.side_of(one, _traffic._clock) - _traffic.LANES[1]))
	_check("sleeping drivers wander (%.1f m)" % furthest, furthest > 1.5)
	await _wait(6.0)
	furthest = 0.0
	for one in lane:
		furthest = maxf(furthest, absf(_traffic.side_of(one, _traffic._clock) - _traffic.LANES[1]))
	_check("and wake up again", furthest < 0.2)

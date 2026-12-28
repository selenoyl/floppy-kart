extends "res://tests/kart_test.gd"
## Whiplash Bay: the big wave, the crabs, the geysers, the coconuts, the jump over
## the lava, the short cut, the sea, and the volcano.
## Run: godot --headless --fixed-fps 60 --path . -s tests/bay_test.gd

const RACING := 2

var _road: Node


func _run() -> void:
	seed(3)
	_box = load("res://tropics/tropic_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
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
	await _test_jump(22.0, true)
	var usual: Resource = _kart.stats
	_kart.stats = load("res://karts/stats/shopping_trolley.tres")
	await _test_jump(18.0, true)
	_kart.stats = usual
	await _test_jump(8.0, false)
	await _test_sea()
	await _test_wave()
	await _test_crab()
	await _test_geyser()
	await _test_coconut()
	await _test_short_cut()
	await _test_ball()
	await _test_volcano()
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
	_go_for(_road.place_on(_road.distance_along(_kart.global_position) + 12.0, side, 0.0).origin)


func _go_for(target: Vector3) -> void:
	_kart.steer = clampf(-_kart.to_local(target).x * 0.25, -1.0, 1.0)


func _test_clear_road() -> void:
	var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
	var in_way := {}
	var no_floor := []
	for distance in range(0, int(_road.length), 3):
		if distance > _road.jump_from - 24.0 and distance < _road.jump_to + 4.0:
			continue
		for side: float in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = SphereShape3D.new()
			query.shape.radius = 0.7
			query.transform = _road.place_on(distance, side, 1.5)
			query.collision_mask = 1
			for found in space.intersect_shape(query, 1):
				if "Ramp" not in str(found.collider.get_path()):
					in_way[str(found.collider.name)] = [distance, side]
			var ray := PhysicsRayQueryParameters3D.create(query.transform.origin + Vector3.UP * 0.6, query.transform.origin + Vector3.DOWN * 2.6, 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				no_floor.append([distance, side])
	_check("nothing stands on the road %s" % in_way, in_way.is_empty())
	_check("and it is there everywhere %s" % [no_floor.slice(0, 5)], no_floor.is_empty())


func _test_jump(speed: float, makes_it: bool) -> void:
	# The slow one starts beyond the boost pads.
	await _put(_road.jump_from - (45.0 if makes_it else 22.0), 0.0, speed)
	var lowest := INF
	for i in 330:
		_steer(0.0, 1.0 if makes_it else 0.25)
		await physics_frame
		if _road.distance_along(_kart.global_position) < _road.jump_to + 8.0:
			lowest = minf(lowest, _kart.global_position.y)
		if not makes_it and lowest < 19.0:
			break
	var along: float = _road.distance_along(_kart.global_position)
	if makes_it:
		_check("at full speed the lava is cleared in a kart that does %d (lowest %.1f, at %d m)" % [_kart.stats.top_speed, lowest, along], along > _road.jump_to and lowest > 21.0)
		return
	_check("too slow is too short (%.1f)" % lowest, lowest < 19.0)
	await _wait(4.0)
	var at: Vector3 = _kart.global_position
	_check("and the lava throws you back onto the road (%.1f m up, at %d m)" % [at.y, _road.distance_along(at)], at.distance_to(_road.place_on(_road.distance_along(at)).origin) < 10.0 and _road.distance_along(at) < _road.jump_from)


func _test_sea() -> void:
	for spot: Array in [[80.0, -52.0], [368.0, -18.0], [340.0, 18.0], [460.0, -18.0], [1505.0, -48.0]]:
		await _put(spot[0], 0.0)
		var place: Transform3D = _road.place_on(spot[0], spot[1], 1.0)
		_kart.place_at(place.origin, 0.0)
		_kart.linear_velocity = Vector3.ZERO
		await _wait(5.0)
		var at: Vector3 = _kart.global_position
		var side: float = absf((at - _road.place_on(_road.distance_along(at)).origin).dot(_road.place_on(_road.distance_along(at)).basis.x))
		_check("the sea at %d m gives a kart back (%.1f m off the middle, %.1f m up)" % [spot[0], side, at.y], side < 12.0 and at.y > 0.5)


func _test_wave() -> void:
	await _put(150.0, 0.0)
	var from: Vector3 = _kart.global_position
	var furthest := 0.0
	for i in 60 * 24:
		await physics_frame
		if i % 20 == 0 and BigWave.since(_box.time) > BigWave.TRAVEL + 1.0 and i > 60 * 9 and furthest > 2.0:
			break
		furthest = maxf(furthest, _kart.global_position.distance_to(from))
	_check("the wave moves a parked kart (%.1f m)" % furthest, furthest > 4.0)
	await _wait(2.0)
	_check("and leaves it on dry land %s" % _kart.global_position, _kart.global_position.y > 0.3)


func _test_crab() -> void:
	var crabs: Node = _box.get_node("Crabs")
	await _put(1484.0, 0.0)
	var highest := 0.0
	var from: float = _kart.global_position.y
	for i in 60 * 10:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y - from)
	_check("a crab throws a kart (%.1f m)" % highest, highest > 0.8 and not crabs._snapped.is_empty())


func _test_geyser() -> void:
	var geysers: Node = _box.get_node("Geysers")
	var spot: Vector2 = geysers.places[1]
	await _put(spot.x, spot.y)
	var highest := 0.0
	var from: float = _kart.global_position.y
	for i in 60 * 7:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y - from)
	_check("a geyser shoots a kart up (%.1f m)" % highest, highest > 3.0)


func _test_coconut() -> void:
	var monkey: Node = _box.get_node("Coconuts")
	var hits := 0
	for i in 4:
		# Parked where one is about to come down.
		var number := floori(_box.time / monkey.EVERY) + 2
		while posmod(number, monkey.REST) == monkey.REST - 1:
			number += 1
		var goal: Vector2 = monkey._goal(number)
		await _put(goal.x, goal.y)
		var speed := 0.0
		for tick in 60 * 6:
			await physics_frame
			speed = maxf(speed, _kart.linear_velocity.length())
		hits += int(speed > 3.0)
	_check("coconuts hit parked karts (%d of 4)" % hits, hits > 2)


func _test_short_cut() -> void:
	# Off the upper road, down the slope, and onto the lower one.
	await _put(1068.0, -4.0, 14.0)
	var top: float = _road.distance_along(_kart.global_position)
	var goals: Array[Vector3] = [_road.place_on(1086.0, -9.0).origin, _road.place_on(1086.0, -20.0).origin, _road.place_on(1262.0, -20.0).origin, _road.place_on(1264.0, -4.0).origin, _road.place_on(1290.0, 0.0).origin]
	var next := 0
	for i in 60 * 14:
		await physics_frame
		_kart.throttle = 0.75 if _kart.linear_velocity.length() < 13.0 else 0.0
		_go_for(goals[next])
		if _kart.global_position.slide(Vector3.UP).distance_to(goals[next].slide(Vector3.UP)) < 5.0:
			next += 1
			if next == goals.size():
				break
	_check("the short cut can be driven (%d of %d, from %d m)" % [next, goals.size(), top], next == goals.size())


func _test_ball() -> void:
	var ball: RigidBody3D = _box.get_node("Props").get_child(0)
	ball.global_position = Vector3(-20, 2, 226)
	ball.linear_velocity = Vector3.ZERO
	ball.sleeping = false
	await _wait(6.0)
	_check("beach balls float (%.1f)" % ball.global_position.y, absf(ball.global_position.y) < 1.2)


func _test_volcano() -> void:
	await _put(1010.0, 0.0)
	var malfunction: Script = load("res://levels/malfunction.gd")
	malfunction.start(_box)
	await _wait(3.0)
	_check("the volcano throws rocks", not _box.find_children("*", "Eruption", true, false).is_empty() and _box._fountain.emitting)
	await _wait(13.5)
	_check("and calms down", _box.find_children("*", "Eruption", true, false).is_empty() and not _box._fountain.emitting)

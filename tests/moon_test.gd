extends "res://tests/kart_test.gd"
## Lunar Impact: the low gravity, the jump over the fondue, the saucers, the
## mice, the golfer, going for a drive far off the road, driving off the edge of
## the moon, and the abduction.
## Run: godot --headless --fixed-fps 60 --path . -s tests/moon_test.gd

const RACING := 2

var _road: Node


func _run() -> void:
	seed(3)
	_box = load("res://moon/moon_track.tscn").instantiate()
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
	await _test_gravity()
	var usual: Resource = _kart.stats
	for kind: String in ["shopping_trolley", "whistle", "dentissimo"]:
		_kart.stats = load("res://karts/stats/%s.tres" % kind)
		await _test_jump(minf(_kart.stats.top_speed * 0.8, 19.0), true)
	_kart.stats = usual
	await _test_jump(7.0, false)
	await _test_saucer()
	await _test_mouse()
	await _test_golfer()
	await _test_wide_land()
	await _test_edge()
	await _test_abduction()
	_box.free()
	_check("and gravity is normal again after it (%.1f)" % _gravity(), is_equal_approx(_gravity(), 18.0))
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _gravity() -> float:
	return PhysicsServer3D.area_get_param(root.world_3d.space, PhysicsServer3D.AREA_PARAM_GRAVITY)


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


func _test_gravity() -> void:
	_check("things weigh a third (%.1f)" % _gravity(), is_equal_approx(_gravity(), 6.0))


func _test_jump(speed: float, makes_it: bool) -> void:
	await _put(_road.jump_from - 17.0, 0.0, speed)
	var lowest := INF
	for i in 420:
		_steer(0.0, 1.0 if makes_it else 0.2)
		await physics_frame
		if _road.distance_along(_kart.global_position) < _road.jump_to + 4.0:
			lowest = minf(lowest, _kart.global_position.y)
		if not makes_it and lowest < 12.0:
			break
	var along: float = _road.distance_along(_kart.global_position)
	if makes_it:
		_check("a kart that does %d clears the fondue (lowest %.1f, at %d m)" % [_kart.stats.top_speed, lowest, along], along > _road.jump_to and lowest > 20.0)
		return
	_check("too slow is too short (%.1f)" % lowest, lowest < 12.0)
	await _wait(9.0)
	var at: Vector3 = _kart.global_position
	_check("and the fondue throws you back onto the road (%.1f m up, at %d m)" % [at.y, _road.distance_along(at)], at.distance_to(_road.place_on(_road.distance_along(at)).origin) < 11.0 and _road.distance_along(at) < _road.jump_from)


func _test_saucer() -> void:
	var saucers: Node = _box.get_node("Saucers")
	while saucers._light(0, _box.time) < 1.0 or saucers._light(0, _box.time + 2.0) < 1.0:
		await physics_frame
	var spot: Vector3 = saucers._spot(0, _box.time + 0.2)
	await _put(spot.x, spot.y)
	var from: Vector3 = _kart.global_position
	var highest: float = from.y
	for i in 300:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y)
	var went := from.distance_to(_kart.global_position)
	_check("a saucer lifts a kart (%.1f m) and drops it elsewhere (%.0f m)" % [highest - from.y, went], highest - from.y > 3.5 and went > 8.0 and went < 70.0)


func _test_mouse() -> void:
	var mice: Node = _box.get_node("Mice")
	await _put(mice.places[1], 0.0)
	var fastest := 0.0
	for i in 660:
		await physics_frame
		fastest = maxf(fastest, _kart.linear_velocity.length())
	var there: Transform3D = _road.place_on(_road.distance_along(_kart.global_position))
	_check("a mouse throws a kart (%.1f m/s)" % fastest, fastest > 5.0)
	_check("and it stays in the mine (%.1f m from the middle)" % there.origin.distance_to(_kart.global_position), there.origin.distance_to(_kart.global_position) < 12.0)


func _test_golfer() -> void:
	var golfer: Node = _box.get_node("Golfer")
	var hits := 0
	for number in range(int(_box.time / 1.9) + 2, int(_box.time / 1.9) + 20):
		if number % 6 == 5 or hits == 1:
			continue
		var goal: Vector2 = golfer._goal(number)
		while _box.time < number * 1.9 + 1.0:
			await physics_frame
		await _put(goal.x, goal.y)
		for i in 90:
			await physics_frame
			if _kart.linear_velocity.y > 3.0:
				hits = 1
				break
	_check("golf balls come down on the road", hits == 1)


## Nobody should get to the end of the moon by just missing a bend.
func _test_wide_land() -> void:
	var land: MoonOutskirts = _box.get_node("Ground/Outskirts")
	var all := Rect2(land.from, Vector2(land.columns - 1, land.rows - 1) * land.step)
	var narrowest := INF
	for distance in range(0, int(_road.length), 10):
		var at: Vector3 = _road.place_on(distance).origin
		narrowest = minf(narrowest, minf(minf(at.x - all.position.x, all.end.x - at.x), minf(at.z - all.position.y, all.end.y - at.z)))
	_check("there are %d m of moon beside the road at least" % narrowest, narrowest > 250.0)
	# Off to the left at the start, and back up out of the biggest craters.
	for drive: Array in [["left at the start", Vector2(58, 188), PI, 100.0], ["left of the first bend", Vector2(-125, 178), PI * 0.7, 100.0],
		["a crater", Vector2(-60, 372), PI, 62.0], ["another one", Vector2(330, -170), 0.6, 66.0], ["and another", Vector2(-372, -150), -1.0, 62.0]]:
		await _put(20.0, 0.0)
		var from := Vector3(drive[1].x, _box.get_node("Ground").height(drive[1].x, drive[1].y) + 0.7, drive[1].y)
		_kart.place_at(from, drive[2])
		var lowest := INF
		for i in 540:
			_kart.throttle = 1.0
			await physics_frame
			lowest = minf(lowest, _kart.global_position.y - _box.get_node("Ground").height(_kart.global_position.x, _kart.global_position.z))
			if _player.kart != _kart or from.distance_to(_kart.global_position) > drive[3]:
				break
		var went := from.distance_to(_kart.global_position)
		_check("a kart drives off from %s (%.0f m, %.1f m over the ground at least)" % [drive[0], went, lowest], went > drive[3] and lowest > -0.3)


func _test_edge() -> void:
	var ground: Node = _box.get_node("Ground")
	for spot: Vector2 in [Vector2(-250, 60), Vector2(0, -225), Vector2(250, 240), Vector2(-240, 240)]:
		var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
		var gaps := 0
		for i in 60:
			var at := spot * (0.9 + i * 0.035)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 90, at.y), Vector3(at.x, -90, at.y), 1)
			gaps += 1 if space.intersect_ray(ray).is_empty() else 0
		_check("the moon goes on past its edge at %s (%d gaps)" % [spot, gaps], gaps == 0)
	_check("and the ground is where it should be", absf(ground.height(-20.0, 128.0) - 6.0) < 6.0)
	await _put(100.0, 0.0)
	_kart.place_at(Vector3(-1000, -45, 200), 0.0)
	await _wait(16.0)
	var at: Vector3 = _kart.global_position
	_check("whoever drives off the moon comes back (%s)" % at.round(), at.distance_to(_road.place_on(_road.distance_along(at)).origin) < 30.0)


func _test_abduction() -> void:
	await _put(500.0, 0.0)
	_box.items.happen(Items.Event.MALFUNCTION, _kart.global_position)
	await _wait(3.0)
	var fleets := _box.find_children("Fleet", "Saucers", true, false)
	_check("the whole family comes", fleets.size() == 1 and fleets[0]._saucers.size() == 9)
	var fleet: Node = fleets[0]
	var highest: float = _kart.global_position.y
	for i in 9 * 60:
		if i % 120 == 0:
			var spot: Vector3 = fleet._spot(4, fleet._age + 0.6)
			await _put(spot.x, spot.y)
			highest = _kart.global_position.y
		await physics_frame
		if _kart.global_position.y > highest + 3.0:
			break
	_check("and they lift karts (%.1f m)" % (_kart.global_position.y - highest), _kart.global_position.y > highest + 3.0)
	await _wait(10.0)
	_check("then they leave", _box.find_children("Fleet", "Saucers", true, false).is_empty())

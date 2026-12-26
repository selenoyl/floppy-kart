extends "res://tests/race_test.gd"
## A full grid: seven robots against a player who also drives well.
## The number after "--" picks the random seed.
## Run: godot --headless --fixed-fps 60 --path . -s tests/robot_race_test.gd -- 1

const DRIVING := 2


func _init() -> void:
	_has_robots = true


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) if args else 0)
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.starts_by_itself = false
	root.add_child(_box)
	_race = _box.get_node("Race")
	_race.tour_seconds = 0.0
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(1.0)
	_kart = _player.kart
	print("== Seed ", args)
	await _test_full_race()
	await _test_recovery()
	await _test_robbery()
	await _test_stuck()
	await _test_revenge()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_full_race() -> void:
	_check("everyone is on the grid", _racers().all(func(dummy: Node) -> bool: return dummy.state == DRIVING) and _racers().size() == 8)
	_race.laps = 1
	_press("start_race")
	await _wait(3.3)
	var waits := []
	var used := {}
	var had := {}
	var falls := 0
	var was_limp := {}
	var slowest := 0.0
	var off_foot := {}
	var off_road := 0
	var ticks := 0
	var passes := 0
	var last_place := 0
	var last_at := {}
	var furthest_jump := 0.0
	while _race.phase == RACING and ticks < 60 * 170:
		var began := Time.get_ticks_usec()
		await physics_frame
		slowest += (Time.get_ticks_usec() - began) / 1000.0
		ticks += 1
		for dummy in _racers():
			var is_limp: bool = dummy.state == LIMP
			falls += int(is_limp and not was_limp.get(dummy, false))
			was_limp[dummy] = is_limp
			if dummy != _player:
				if dummy in last_at:
					furthest_jump = maxf(furthest_jump, last_at[dummy].distance_to(dummy.global_position))
				last_at[dummy] = dummy.global_position
			if had.get(dummy, 0) != 0 and dummy.item == 0 and not is_limp:
				used[had[dummy]] = used.get(had[dummy], 0) + 1
			had[dummy] = dummy.item
			if dummy.kart and off_foot.get(dummy, 0) > 0 and dummy != _player:
				waits.append(snappedf(off_foot[dummy] / 60.0, 0.1))
			off_foot[dummy] = 0 if dummy.kart else off_foot.get(dummy, 0) + 1
			if off_foot[dummy] > 60 * 30 and dummy != _player:
				_check("robots get back in", false, "%s has been on foot for 30 s" % dummy.name)
				off_foot[dummy] = 0
		var place: int = _race.racer_for(_player).place
		passes += int(place != last_place)
		last_place = place
		if _player.kart:
			Autopilot.drive(_player.kart, _road)
			# It can't find its way back after falling off the corkscrew.
			off_road = 0 if _road.has_on_it(_player.global_position) else off_road + 1
			if off_road > 60 * 6:
				off_road = 0
				_box.give_kart(_player)
		elif _player.state == 0:
			_player.get_in(_player.nearest_kart(INF))
	_release()
	_check("race finishes", _race.phase == RESULTS, "%.1f s" % (ticks / 60.0))
	var times: Array = _race.racers.map(func(racer: Object) -> String: return "%s %.1f" % [racer.dummy.name, racer.finished_at])
	_check("everyone gets a time", _race.racers.size() == 8 and _race.racers.all(func(racer: Object) -> bool: return racer.finished_at > 0.0), str(times))
	_check("robots use every item", used.size() >= 9, str(used))
	_check("robots keep up", _race.racers[4].finished_at < _race.racers[0].finished_at * 1.4)
	_check("somebody falls out, but not constantly", falls >= 1 and falls < 60, "%d falls, player changed place %d times" % [falls, passes])
	_check("robots are soon back in a kart", waits.is_empty() or waits.max() < 30.0, "seconds out of a kart: %s" % [waits])
	_check("robots never teleport", furthest_jump < 2.5, "biggest step %.2f m" % furthest_jump)
	_check("runs fast enough", slowest / ticks < 14.0, "%.1f ms a step" % (slowest / ticks))


## Throws a robot out and sees that it gets going again.
func _test_recovery() -> void:
	_race.laps = 3
	_press("start_race")
	await _wait(6.0)
	var robot: Node = _box.get_node("Robot3")
	var before: float = _race.racer_for(robot).progress
	robot.go_limp(Vector3(3, 6, 0))
	var ticks := 0
	while robot.state != DRIVING and ticks < 60 * 30:
		await physics_frame
		ticks += 1
	_check("thrown robot finds a kart", robot.state == DRIVING, "%.1f s" % (ticks / 60.0))
	await _wait(6.0)
	_check("and carries on racing", _race.racer_for(robot).progress > before, "%.1f to %.1f" % [before, _race.racer_for(robot).progress])


## A robot on foot next to the player's kart, with nothing else nearby.
func _test_robbery() -> void:
	# Or the player's kart would go on driving itself.
	_race.racers.erase(_race.racer_for(_player))
	var robot: Node = _box.get_node("Robot3")
	for i in 8:
		var other: Node = _box.get_node_or_null("Robot%d" % i)
		if other and other != robot:
			other.get_node("Brain").set_physics_process(false)
			if other.kart:
				other.kart.release_controls()
	var kart: Node = _player.kart
	if kart == null:
		kart = _player.nearest_kart(INF)
		_player.get_in(kart)
	for other in get_nodes_in_group("karts"):
		if other != kart:
			other.place_at(Vector3(100, 1, 100) + Vector3.RIGHT * 4.0 * randf(), 0.0)
	var place: Transform3D = _road.place_on(200.0, 0.0, 0.8)
	kart.place_at(place.origin, place.basis.get_euler().y)
	await _wait(3.5)
	robot.place_at((place * Vector3(3.5, -0.6, 0)), 0.0)
	var ticks := 0
	while robot.kart != kart and ticks < 60 * 8:
		await physics_frame
		ticks += 1
	_check("robot steals the player's kart", robot.kart == kart and _player.kart == null, "%.1f s" % (ticks / 60.0))


## A robot in its kart on the lab floor, with no way back up.
func _test_stuck() -> void:
	var robot: Node = _box.get_node("Robot3")
	var kart: Node = robot.kart
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	var racer: Object = _race.racer_for(robot)
	racer.part = _race._part_at(300.0)
	racer.finished_at = -1.0
	var place: Transform3D = _road.place_on(300.0, 22.0, 0.0)
	kart.place_at(Vector3(place.origin.x, 0.8, place.origin.z), place.basis.get_euler().y)
	var ticks := 0
	var last: Vector3 = kart.global_position
	var furthest := 0.0
	await _wait(0.5)
	while (not _road.has_on_it(kart.global_position) or kart.wheels_on_ground < 3) and ticks < 60 * 20:
		await physics_frame
		ticks += 1
		furthest = maxf(furthest, last.distance_to(kart.global_position)) if ticks > 1 else 0.0
		last = kart.global_position
	_check("a stuck robot blasts itself back onto the road", ticks < 60 * 20 and furthest < 1.5, "%.1f s, biggest step %.2f m" % [ticks / 60.0, furthest])


## Knock a robot about, then stand near it on foot.
func _test_revenge() -> void:
	_race.racers.append(_box._racer(1, 0, _player))
	var robot: Node = _box.get_node("Robot3")
	var place: Transform3D = _road.place_on(200.0, 0.0, 0.1)
	robot.kart.place_at(Vector3(100, 1, 120), 0.0)
	robot.place_at(place.origin, 0.0)
	_player.place_at((place * Vector3(3, 0, 4)), 0.0)
	_box.get_node("Robot3/Brain")._foot_time = 0.0
	robot.wronged.emit(_player)
	var was_carried := false
	var fastest := 0.0
	for i in 60 * 22:
		if was_carried and fastest > 8.0:
			break
		await physics_frame
		was_carried = was_carried or _player.is_carried and robot.held == _player.torso
		if was_carried and not _player.is_carried:
			fastest = maxf(fastest, _player.torso.linear_velocity.slide(Vector3.UP).length())
	_check("a robot you were rough with picks you up and throws you", was_carried and fastest > 8.0, "%.1f m/s" % fastest)


func _racers() -> Array:
	return get_nodes_in_group("dummies").filter(func(dummy: Node) -> bool: return not dummy.is_in_group("pedestrians"))

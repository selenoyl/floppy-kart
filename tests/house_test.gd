extends "res://tests/kart_test.gd"
## The Big House: a clear road, the bounce over the bed, the toaster, the sink, the cat, and robots going round.
## Run: godot --headless --fixed-fps 60 --path . -s tests/house_test.gd
## With "-- quick" the robots don't race.

const Autopilot := preload("res://tests/autopilot.gd")
const RESULTS := 3
const LONGEST_RACE := 260.0

var _road: Node
var _race: Node


func _run() -> void:
	seed(5)
	_open(false)
	await _wait(0.5)
	_kart = _player.kart
	_test_road()
	_test_nothing_floats()
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	for stats: Resource in _box.garage:
		_kart.stats = stats
		for side: float in [-5.0, 0.0, 5.0]:
			await _test_leap(stats.resource_path.get_file(), side)
	await _test_launch("ToastPopper", Vector3(204, 40, 206), 14.0)
	await _test_launch("Sink", Vector3(122, 26, 190), 14.0)
	await _test_on_the_floor()
	await _test_cat()
	if "quick" not in OS.get_cmdline_user_args():
		_box.free()
		await _wait(0.2)
		_open(true)
		await _wait(0.5)
		await _test_robots()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _open(has_robots: bool) -> void:
	_box = load("res://house/house_track.tscn").instantiate()
	_box.has_robots = has_robots
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_race = _box.get_node("Race")
	_race.tour_seconds = 0.0
	_player = _box.get_node("Player")


## Pushes a box as big as a kart along the whole road, to see whether anything is in it.
func _test_road() -> void:
	var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
	var box := PhysicsShapeQueryParameters3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(1.6, 1.4, 2.0)
	box.collision_mask = 1
	var blocked := {}
	var holes := []
	var distance := 0.0
	while distance < _road.length:
		if not _road.is_near_jump(distance, 0.0):
			for side: float in [-6.5, -3.0, 0.0, 3.0, 6.5]:
				box.transform = _road.place_on(distance, side, 1.0)
				for hit in space.intersect_shape(box, 4):
					blocked[hit.collider.get_path()] = [distance, side]
				var up: Vector3 = _road.place_on(distance, side, 1.0).origin
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(up, up + Vector3.DOWN * 2.0, 1)).is_empty():
					holes.append([distance, side])
		distance += 2.0
	_check("nothing sticks into the road", blocked.is_empty(), str(blocked))
	var flights: Array = _box.get_node("RaceCamera").flights
	_check("the intro flies through the house", flights.size() == 3, str(flights.size()))
	_check("the road has no holes", holes.is_empty(), str(holes))


## Everything that stands somewhere has something right under it.
func _test_nothing_floats() -> void:
	var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
	var floating := []
	for holder: String in ["Props", "Crowd", "BoostPads"]:
		for thing: Node3D in _box.get_node(holder).get_children():
			var from := thing.global_position + Vector3(-0.25, 0.6, 0.0)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, 1 | 32, [thing.get_rid()] if thing is CollisionObject3D else [])).is_empty():
				floating.append([thing.name, thing.global_position])
	_check("nothing floats", floating.is_empty(), str(floating))


func _put(point: Vector3, yaw: float) -> void:
	if _player.kart != _kart:
		_player.place_at(point + Vector3.UP * 3.0, 0.0)
	_kart.fix()
	_kart.place_at(point, yaw)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	await _wait(0.2)


func _test_leap(who: String, side: float) -> void:
	var start: Transform3D = _road.place_on(_road.jump_from - 60.0, side, 0.6)
	await _put(start.origin, start.basis.get_euler().y)
	var highest := 0.0
	var landed := -1.0
	for i in 60 * 14:
		Autopilot.drive(_kart, _road)
		await physics_frame
		var distance: float = _road.distance_along(_kart.global_position)
		if distance > _road.jump_from + 25.0 and distance < _road.jump_to:
			highest = maxf(highest, _kart.global_position.y)
		if distance > _road.jump_to and _road.has_on_it(_kart.global_position) and _kart.wheels_on_ground > 2:
			landed = distance - _road.jump_to
			break
	await _wait(1.0)
	Input.action_release("accelerate")
	_check("%s at %.0f bounces off the bed onto the dresser" % [who, side], landed > 0.0 and landed < 50.0 and highest > 36.0 and _road.has_on_it(_kart.global_position), "up to %.1f, down after %.1f m, driver %s" % [highest, landed, "in" if _kart.driver else "out"])


func _test_launch(what: String, from: Vector3, near: float) -> void:
	await _put(from, 0.0)
	var goal: Vector3 = _box.get_node(what).goal
	var closest := INF
	for i in 60 * 7:
		await physics_frame
		closest = minf(closest, _kart.global_position.distance_to(goal))
	_check("%s throws karts where it should" % what, closest < near and _road.has_on_it(_kart.global_position), "%.1f m off" % closest)


## Off the window sill, down to the living room. There is a way back.
func _test_on_the_floor() -> void:
	await _put(Vector3(-140, 34, 180), 0.0)
	await _wait(3.0)
	_check("falling off the sill ends on the floor", _kart.global_position.y < 2.0, str(_kart.global_position))
	var began: float = _road.distance_along(_kart.global_position)
	for i in 60 * 45:
		Autopilot.drive(_kart, _road)
		await physics_frame
		if _kart.global_position.y > 12.0:
			break
	Input.action_release("accelerate")
	_check("and you can drive back up", _kart.global_position.y > 12.0, "from %.0f to %.0f" % [began, _road.distance_along(_kart.global_position)])
	_box.crowd.process_mode = Node.PROCESS_MODE_INHERIT


## The paw has to get someone on the floor, under the bed and up on the shelf.
func _test_cat() -> void:
	var malfunction: GDScript = load("res://levels/malfunction.gd")
	for distance: float in [60.0, 1600.0, 2040.0]:
		var place: Transform3D = _road.place_on(distance, 0.0, 0.6)
		await _put(place.origin, place.basis.get_euler().y)
		await _wait(1.0)
		malfunction.start(_box)
		var furthest := 0.0
		for i in 60 * 6:
			await physics_frame
			furthest = maxf(furthest, _kart.global_position.distance_to(place.origin))
		_check("the cat finds a kart at %.0f" % distance, furthest > 3.0, "thrown %.1f m" % furthest)
		malfunction.stop(_box)
	_check("the cat leaves again", not malfunction.is_on(_box))


func _test_robots() -> void:
	_race.laps = 1
	_box._start_race()
	var ticks := 0
	while _race.phase != RESULTS and ticks < 60 * LONGEST_RACE:
		await physics_frame
		ticks += 1
		if _player.kart:
			Autopilot.drive(_player.kart, _road)
		elif _player.state == 0:
			_player.get_in(_player.nearest_kart(INF))
	Input.action_release("accelerate")
	# Those who are late get a guess, which is later than the end.
	var times: Array = _race.racers.map(func(racer: Object) -> String: return "%s %.0f" % [racer.dummy.name, racer.finished_at])
	var in_time: int = _race.racers.filter(func(racer: Object) -> bool: return racer.finished_at > 0.0 and racer.finished_at <= ticks / 60.0 - 3.0).size()
	_check("most racers get round by themselves", in_time >= 6, "%d of %d: %s" % [in_time, _race.racers.size(), times])

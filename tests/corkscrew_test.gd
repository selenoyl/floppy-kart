extends "res://tests/race_test.gd"
## The corkscrew, for every kart: normal, boosting, off to the side and too slow.
## Then races with fewer robots.
## Run: godot --headless --fixed-fps 60 --path . -s tests/corkscrew_test.gd

const DRIVING := 2
const SODA_SECONDS := 2.2


func _run() -> void:
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart
	_box.items.clear()
	for stats: Resource in _box.garage:
		print("== ", stats.display_name)
		_kart.stats = stats
		await _drive_through("drives through", 0.0, 0.8, false)
		await _drive_through("boosts through", 0.0, 1.0, true)
		await _drive_through("drives through on the left", -5.0, 1.0, false)
		await _drive_through("drives through on the right", 5.0, 1.0, false)
	await _test_stopping()
	_box.free()
	await _test_fewer_robots()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _drive_through(what: String, side: float, share: float, boosting: bool) -> void:
	_put_before(side, share)
	var was_upside_down := false
	var ticks := 0
	var distance: float = _road.distance_along(_kart.global_position)
	while distance < _road.corkscrew_to + 28.0 and _player.state == DRIVING and ticks < 60 * 12:
		Autopilot.drive(_kart, _road)
		if boosting and ticks < SODA_SECONDS * 60.0:
			_kart.boost_left = 1.0
		await physics_frame
		ticks += 1
		distance = _road.distance_along(_kart.global_position)
		was_upside_down = was_upside_down or _kart.global_basis.y.y < -0.8
	_release()
	var arrived: bool = distance > _road.corkscrew_to + 27.0 and _road.has_on_it(_kart.global_position)
	_check(what, arrived and was_upside_down and _player.state == DRIVING, "got to %d m, %.1f s" % [distance, ticks / 60.0])


func _put_before(side: float, share: float) -> void:
	if _player.kart == null:
		_player.get_in(_kart)
	var place: Transform3D = _road.place_on(_road.corkscrew_from - 32.0, side, 0.5)
	_kart.place_at(place.origin, place.basis.get_euler().y)
	_kart.linear_velocity = -place.basis.z * _kart.stats.top_speed * share
	_kart._last_velocity = _kart.linear_velocity


func _test_stopping() -> void:
	_put_before(0.0, 1.0)
	while _kart.global_basis.y.y > -0.9 and _player.state == DRIVING:
		Autopilot.drive(_kart, _road)
		await physics_frame
	_release()
	Input.action_press("brake")
	await _wait(1.6)
	_release()
	_check("stopping upside down drops you", _kart.global_position.y < 5.0, "%.1f m up" % _kart.global_position.y)
	await _wait(4.0)
	_check("and the kart ends up on its wheels", _kart.global_basis.y.y > 0.8 and _kart.global_position.y > -1.0)


func _test_fewer_robots() -> void:
	for count: int in [2, 0]:
		Settings.robots = count
		_box = load("res://levels/lab_track.tscn").instantiate()
		root.add_child(_box)
		await _wait(2.5)
		var race: Node = _box.get_node("Race")
		_check("%d robots race" % count, race.racers.size() == count + 1 and race.phase != 0)
		var road: Node = _box.get_node("Road")
		var spares: Array = _box._karts.filter(func(kart: Node) -> bool: return kart.driver == null)
		_check("spare karts are out of the way", spares.size() == 7 - count and spares.all(func(kart: Node) -> bool: return not road.has_on_it(kart.global_position) and kart.global_position.y > -0.6))
		_box.free()
	Settings.robots = Settings.MOST_ROBOTS

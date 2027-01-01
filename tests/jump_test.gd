extends "res://tests/kart_test.gd"
## The big jump, for every kart: with the boost pads, too slow, and on foot.
## Run: godot --headless --fixed-fps 60 --path . -s tests/jump_test.gd

const RACING := 2

var _road: Node


func _run() -> void:
	seed(5)
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	for stats: Resource in _box.garage:
		_kart.stats = stats
		# The third miss in a row would get it across. See net_test.
		_box.get_node("BounceNet")._misses.clear()
		print("\n== ", stats.resource_name if stats.resource_name else stats.resource_path.get_file())
		await _test_leap("over the boost pads", 0.9, 1.9, true)
		await _test_leap("flat out with stacked boosts", 1.0, 1.9, true, 2)
		await _test_leap("too slow", 0.6, 5.5, false)
	await _test_road_below()
	await _test_on_foot()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


## Drives at the jump from the run-up and sees where the kart ends up.
func _test_leap(what: String, throttle: float, side: float, makes_it: bool, extra_boosts := 0) -> void:
	var from: float = _road.jump_from
	var start: Transform3D = _road.place_on(from - 60.0, side, 0.6)
	_kart.place_at(start.origin, start.basis.get_euler().y)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	await _wait(0.4)
	var highest := 0.0
	var landed_at := -1.0
	var thrown_to := -1.0
	var lowest := INF
	var is_boosted := false
	var was_past := false
	var stayed_in := true
	for i in 60 * 11:
		var distance: float = _road.distance_along(_kart.global_position)
		_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0)
		_kart.throttle = throttle if thrown_to < 0.0 else 0.0
		if extra_boosts and not is_boosted and distance > from - 25.0:
			is_boosted = true
			for kind in extra_boosts:
				_kart.boost(2 + kind, 1.2)
		await physics_frame
		stayed_in = stayed_in and _player.kart == _kart
		var is_down: bool = _kart.wheels_on_ground > 2
		lowest = minf(lowest, _kart.global_position.y)
		highest = maxf(highest, _kart.global_position.y)
		was_past = was_past or distance > from - 2.0
		if was_past and is_down and distance > _road.jump_to and landed_at < 0.0:
			landed_at = distance - _road.jump_to
			break
		if was_past and is_down and distance < from - 20.0 and thrown_to < 0.0:
			thrown_to = from - distance
			await _wait(1.0)
			break
	if makes_it:
		_check("%s: makes it" % what, landed_at >= 0.0 and landed_at < 38.0, "landed %.1f m past the gap, highest %.1f, now %s" % [landed_at, highest, _kart.global_position.snappedf(0.1)])
	else:
		_check("%s: gets thrown back" % what, thrown_to > 25.0 and thrown_to < 75.0, "%.1f m before the ramp's end, lowest %.1f, highest %.1f" % [thrown_to, lowest, highest])
		_check("and lands on its wheels on the road", _kart.global_basis.y.y > 0.8 and _road.has_on_it(_kart.global_position), "%s" % _kart.global_position.snappedf(0.1))
	_check("driver stays in", stayed_in)


## The road underneath is still open.
func _test_road_below() -> void:
	var middle: Vector3 = _road.place_on((_road.jump_from + _road.jump_to) / 2.0).origin
	var below: float = _road.distance_along(middle + Vector3.DOWN * 8.2)
	var start: Transform3D = _road.place_on(below - 30.0, 0.0, 0.6)
	_kart.place_at(start.origin, start.basis.get_euler().y)
	var highest := 0.0
	for i in 60 * 5:
		_kart.steer = clampf(_road.turn_needed(_kart, 0.0) * 2.5, -1.0, 1.0)
		_kart.throttle = 1.0
		await physics_frame
		highest = maxf(highest, _kart.global_position.y)
	_check("karts can pass underneath", _road.distance_along(_kart.global_position) > below + 25.0 and highest < 3.0, "highest %.1f" % highest)


func _test_on_foot() -> void:
	_player.set_process(true)
	var middle: Vector3 = _road.place_on((_road.jump_from + _road.jump_to) / 2.0, 2.0).origin
	_player.place_at(middle, 0.0)
	var highest := 0.0
	for i in 60 * 6:
		await physics_frame
		highest = maxf(highest, _player.global_position.y)
	var short: float = _road.jump_from - _road.distance_along(_player.global_position)
	_check("people bounce back too", highest > 14.0 and short > 15.0 and short < 90.0, "%.1f m before it, highest %.1f" % [short, highest])

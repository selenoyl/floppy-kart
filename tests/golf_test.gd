extends "res://tests/kart_test.gd"
## Everything on the mini golf course that gets in the way: the loop, sand,
## holes, the windmill, rolling balls, the pond and the ball machine. Also which
## tracks are open.
## Run: godot --headless --fixed-fps 60 --path . -s tests/golf_test.gd

const Autopilot := preload("res://tests/autopilot.gd")
const DRIVING := 2

var _road: Node


func _run() -> void:
	seed(7)
	_test_opening()
	_box = load("res://golf/golf_track.tscn").instantiate()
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
		await _test_loop(stats.resource_path.get_file())
	_kart.stats = _box.garage[0]
	await _test_sand()
	await _test_holes()
	await _test_windmill()
	await _test_balls()
	await _test_pond()
	await _test_rain()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_opening() -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	var tracks: GDScript = load("res://menu/tracks.gd")
	feats.counts = {}
	_check("mini golf starts out closed", not tracks.is_open(1) and tracks.is_open(0) and tracks.step(0, 1) == tracks.TEST_AREA and tracks.step(tracks.TEST_AREA, -1) == 0)
	feats.counts = {"races": 3.0, "golf_races": 3.0}
	_check("racing there as someone's guest doesn't open it", not tracks.is_open(1))
	feats.counts = {"races": 1.0}
	_check("a race on Crash Lab does", tracks.is_open(1) and tracks.step(0, 1) == 1 and not tracks.is_open(tracks.WEST))


## Puts the kart on the road with its driver in it, already moving.
func _put(distance: float, side: float, speed := 0.0) -> void:
	var place: Transform3D = _road.place_on(distance, side, 0.6)
	if _player.kart != _kart:
		_player.place_at(place.origin + Vector3.UP * 3.0, 0.0)
	_kart.fix()
	_kart.place_at(place.origin, place.basis.get_euler().y)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	_kart.linear_velocity = -place.basis.z * speed


func _drive_to(distance: float, side: float, seconds: float) -> bool:
	for i in int(seconds * 60):
		_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0)
		_kart.throttle = 1.0
		await physics_frame
		if _road.distance_along(_kart.global_position) > distance and _road.has_on_it(_kart.global_position):
			return true
	return false


func _test_loop(what: String) -> void:
	_put(_road.loop_from - 60.0, 0.0)
	await _wait(0.3)
	var highest := 0.0
	var is_done := false
	for i in 60 * 14:
		_kart.steer = clampf(_road.turn_needed(_kart, 0.0) * 2.5, -1.0, 1.0)
		_kart.throttle = 1.0
		await physics_frame
		highest = maxf(highest, _kart.global_position.y)
		is_done = _road.distance_along(_kart.global_position) > _road.loop_to + 30.0
		if is_done:
			break
	_check("%s goes round the loop" % what, is_done and highest > 35.0 and _player.kart == _kart, "top %.1f m" % highest)


func _test_sand() -> void:
	var trap: Node = _box.get_node("SandTraps/Trap0")
	_put(trap.along - 6.0, trap.side, 24.0)
	await _drive_to(trap.along + 4.0, trap.side, 3.0)
	var speed: float = _kart.linear_velocity.length()
	_check("sand slows a kart down", _kart.is_in_sand and speed < 19.0, "%.1f m/s" % speed)
	_put(trap.along - 6.0, trap.side, 24.0)
	_kart.boost(1, 2.0)
	await _drive_to(trap.along + 4.0, trap.side, 3.0)
	speed = _kart.linear_velocity.length()
	_check("but not with a boost", speed > 22.0, "%.1f m/s" % speed)


func _test_holes() -> void:
	var cups: Node = _box.get_node("Cups")
	for is_good: bool in [true, false]:
		var which: int = cups.good_cup() if is_good else 1 - cups.good_cup()
		_box.time = floorf(_box.time / 22.0) * 22.0 + 1.0 + 11.0 * cups.good_cup()
		var cup: Node3D = cups.cups[which]
		var from: float = _road.distance_along(cup.global_position)
		var side: float = -4.1 if which == 0 else 4.1
		_put(from - 14.0, side, 15.0)
		var gone_to := from
		for i in 60 * 5:
			_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0)
			_kart.throttle = 0.6
			await physics_frame
			gone_to = _road.distance_along(_kart.global_position)
			if absf(gone_to - from) > 60.0 and _kart.wheels_on_ground > 2:
				break
		_check("the %s hole leads %s" % (["green", "ahead"] if is_good else ["red", "back"]), (gone_to - from > 150.0) if is_good else (gone_to - from < -80.0), "%.0f m" % (gone_to - from))
		_check("and onto the road, still driving", _road.has_on_it(_kart.global_position) and _player.kart == _kart and _kart.global_basis.y.y > 0.8)


func _test_windmill() -> void:
	var mill: Node3D = _box.get_node("Windmill")
	var from: float = _road.distance_along(mill.global_position)
	_put(from - 4.6, 0.0)
	var fastest := 0.0
	for i in 60 * 4:
		_kart.throttle = 0.0
		await physics_frame
		fastest = maxf(fastest, _kart.linear_velocity.length())
	_check("waiting under the windmill is a mistake", fastest > 12.0, "%.1f m/s" % fastest)


func _test_balls() -> void:
	var crossing: Node3D = _box.get_node("Balls/Crossing0")
	_put(_road.distance_along(crossing.global_position), 0.0)
	var fastest := 0.0
	for i in 60 * 6:
		_kart.throttle = 0.0
		await physics_frame
		fastest = maxf(fastest, _kart.linear_velocity.length())
	_check("a giant ball rolls right over a parked kart", fastest > 10.0, "%.1f m/s" % fastest)


func _test_pond() -> void:
	_put(_road.jump_from - 40.0, 5.5)
	var was_low := false
	var thrown_to := -1.0
	for i in 60 * 14:
		var distance: float = _road.distance_along(_kart.global_position)
		_kart.steer = clampf(_road.turn_needed(_kart, 5.5) * 2.5, -1.0, 1.0)
		_kart.throttle = 0.45 if not was_low else 0.0
		await physics_frame
		was_low = was_low or _kart.global_position.y < 3.0
		if was_low and _kart.wheels_on_ground > 2 and _road.has_on_it(_kart.global_position):
			thrown_to = distance - _road.jump_from
			break
	_check("the pond throws karts back to the run-up", was_low and thrown_to < -20.0 and thrown_to > -90.0, "%.0f m from the ramp" % thrown_to)


func _test_rain() -> void:
	_put(1000.0, 0.0)
	await _wait(0.5)
	var before: int = _box.get_child_count()
	load("res://levels/malfunction.gd").start(_box)
	var malfunction: Node = _box.get_node("Malfunction")
	_check("the ball machine overflows", malfunction._kind == 2 and _box.get_child_count() > before)
	await _wait(9.5)
	_check("and gets mopped up", not is_instance_valid(malfunction))

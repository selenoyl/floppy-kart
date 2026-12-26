extends "res://tests/kart_test.gd"
## Boomtown: the bridge that blows up, the giant jump, the river, the train, the
## saloon and the stampede.
## Run: godot --headless --fixed-fps 60 --path . -s tests/west_test.gd

const Autopilot := preload("res://tests/autopilot.gd")
const DRIVING := 2
const RACING := 2

var _road: Node
var _race: Node
var _bridge: Node


func _run() -> void:
	seed(7)
	_test_opening()
	_box = load("res://west/west_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_race = _box.get_node("Race")
	_bridge = _box.get_node("Bridge")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	await _test_bridge()
	for stats: Resource in _box.garage:
		_kart.stats = stats
		for side: float in [0.0, 6.0]:
			await _test_leap(stats.resource_path.get_file(), 1.0, side, 0, true)
	_kart.stats = _box.garage[1]
	await _test_leap("with two wheels off", 0.7, -6.0, 2, true)
	await _test_leap("much too slow", 0.3, 0.0, 0, false)
	await _test_leap("slow at the edge", 0.3, 8.0, 0, false)
	await _test_on_foot()
	await _test_overboard()
	await _test_new_race()
	_kart.stats = _box.garage[0]
	await _test_train()
	await _test_saloon()
	await _test_stampede()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_opening() -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	var tracks: GDScript = load("res://menu/tracks.gd")
	feats.counts = {"races": 3.0, "west_races": 1.0}
	_check("Boomtown is closed until a race on mini golf", not tracks.is_open(tracks.WEST))
	feats.counts = {"races": 3.0, "golf_races": 1.0}
	_check("and then opens", tracks.is_open(tracks.WEST))


func _put(distance: float, side: float) -> void:
	var place: Transform3D = _road.place_on(distance, side, 0.6)
	_put_at(place.origin, place.basis.get_euler().y)


func _put_at(point: Vector3, yaw: float) -> void:
	if _player.kart != _kart:
		_player.place_at(point + Vector3.UP * 3.0, 0.0)
	_kart.fix()
	_kart.place_at(point, yaw)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	await _wait(0.4)


func _test_bridge() -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	_race.start([_box._racer(1, 0, _player)] as Array[Race.Racer])
	_race._go_to(RACING)
	await _put(_road.jump_from - 50.0, 0.0)
	var lit_at := -1.0
	var blew_at := -1.0
	var highest := 0.0
	for i in 60 * 8:
		var distance: float = _road.distance_along(_kart.global_position)
		_kart.steer = clampf(_road.turn_needed(_kart, 0.0) * 2.5, -1.0, 1.0)
		_kart.throttle = 0.45
		await physics_frame
		if _race.flags & 1 and lit_at < 0.0:
			lit_at = distance - _road.jump_from
		if _bridge.is_blown and blew_at < 0.0:
			blew_at = distance - _road.jump_from
			_check("the bridge holds until it blows", _kart.wheels_on_ground > 2 and absf(_kart.global_position.y - _road.place_on(distance).origin.y) < 1.5)
		if blew_at >= 0.0:
			highest = maxf(highest, _kart.global_position.y)
	_check("the first one on lights the fuse", lit_at > 10.0 and lit_at < 20.0, "%.0f m on" % lit_at)
	_check("and it blows with a slow kart still on it", blew_at > 0.0 and blew_at < 70.0, "%.0f m on" % blew_at)
	_check("which goes flying", highest > 32.0, "up to %.0f m" % highest)
	_check("and counts", feats.counts.get("bridges", 0.0) == 1.0 and feats.counts.get("bridge_blasts", 0.0) == 1.0)


func _test_leap(what: String, throttle: float, side: float, wheels_off: int, makes_it: bool) -> void:
	# Past the boost pads, so the slow one stays slow.
	await _put(_road.jump_from - (60.0 if makes_it else 16.0), side)
	for i in wheels_off:
		_kart.pop_wheel()
	var highest := 0.0
	var landed_at := -1.0
	var thrown_to := -1.0
	var lowest := INF
	for i in 60 * 14:
		var distance: float = _road.distance_along(_kart.global_position)
		_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0) if _kart.is_on_ground() else 0.0
		_kart.throttle = throttle
		await physics_frame
		lowest = minf(lowest, _kart.global_position.y)
		highest = maxf(highest, _kart.global_position.y)
		var is_down: bool = _kart.wheels_on_ground > 1 and _road.has_on_it(_kart.global_position)
		if is_down and distance > _road.jump_to and distance < _road.jump_to + 60.0:
			landed_at = distance - _road.jump_to
			break
		if is_down and lowest < 10.0:
			thrown_to = distance - _road.jump_from
			break
	if makes_it:
		_check("giant jump, %s, %.0f m to the side" % [what, side], landed_at > 0.0 and lowest > 15.0, "landed %.0f m past the edge, %.0f m up, lowest %.0f" % [landed_at, highest - 22.0, lowest])
		await _wait(1.0)
		_check("and drives on", _player.state == DRIVING and _kart.global_basis.y.y > 0.7 and _road.has_on_it(_kart.global_position))
	else:
		_check("giant jump, %s: into the river and back" % what, thrown_to < -20.0 and thrown_to > -100.0 and lowest < 5.0, "%.0f m from the edge" % thrown_to)


func _test_on_foot() -> void:
	var place: Transform3D = _road.place_on(_road.jump_from - 5.0, 0.0, 2.2)
	_player.place_at(place.origin, place.basis.get_euler().y)
	_player.set_process(false)
	var lowest := INF
	var is_back := false
	for i in 60 * 12:
		await physics_frame
		lowest = minf(lowest, _player.torso.global_position.y)
		is_back = lowest < 5.0 and _player.torso.global_position.y > 20.0
		if is_back:
			break
		if i == 20:
			_player.go_limp(-place.basis.z * 12.0 + Vector3.UP * 6.0)
	_check("falling in on foot gets you thrown back", is_back, "lowest %.0f" % lowest)
	await _wait(3.0)


## A robot that wins a fight near the broken bridge throws the player in.
func _test_overboard() -> void:
	var robot: Node = load("res://dummies/dummy.tscn").instantiate()
	_box.add_child(robot)
	var place: Transform3D = _road.place_on(_road.jump_from - 24.0, 0.0, 0.3)
	robot.place_at(place.origin, place.basis.get_euler().y)
	_player.place_at(place * Vector3(0, 0, -1.0), 0.0)
	_player.set_process(false)
	_player.kart = null
	var fighter: RefCounted = load("res://dummies/brawler.gd").new(robot)
	await _wait(0.5)
	_player.go_limp(Vector3.UP)
	var lowest := INF
	var is_gone := false
	for i in 60 * 14:
		if not is_gone:
			_player._limp_seconds = 2.0
			if robot.held:
				fighter._load = robot.held
				is_gone = fighter.haul(_road, 1.0 / 60.0)
			else:
				var way: Vector3 = (_player.torso.global_position - robot.global_position).slide(Vector3.UP)
				robot.move_input = way.limit_length() if not _player.is_gripped else Vector3.ZERO
				robot.grab_held = way.length() < 1.6
		await physics_frame
		if is_gone:
			lowest = minf(lowest, _player.torso.global_position.y)
	_check("a fight by the broken bridge ends in the river", is_gone and lowest < 5.0, "lowest %.0f" % lowest)
	robot.queue_free()
	await _wait(1.0)


func _test_new_race() -> void:
	_race.start([_box._racer(1, 0, _player)] as Array[Race.Racer])
	await _wait(0.2)
	_check("the next race has a new bridge", not _bridge.is_blown and _race.flags == 0 and _bridge._whole.visible)
	_race._go_to(RACING)


func _test_train() -> void:
	var train: Node = _box.get_node("Train")
	var place: Transform3D = _road.place_on(317.0, 0.0, 0.6)
	await _put(317.0, 0.0)
	var was_hit_at := -1.0
	var top := 0.0
	for i in 60 * 27:
		await physics_frame
		top = maxf(top, _kart.linear_velocity.length())
		if was_hit_at < 0.0 and _kart.global_position.distance_to(place.origin) > 3.0:
			was_hit_at = train.front_at(_box.time) - place.origin.x
			await _wait(0.5)
			break
	_check("the train doesn't stop for a parked kart", was_hit_at > -3.0 and was_hit_at < 12.0 and top > 15.0, "front %.1f m past it, %.0f m/s" % [was_hit_at, top])


func _test_saloon() -> void:
	var saloon: Node3D = _box.get_node("Saloon")
	var feats: GDScript = load("res://feats/feats.gd")
	var before: float = feats.counts.get("saloons", 0.0)
	await _put_at(saloon.to_global(Vector3(0, 0.6, 46)), saloon.global_rotation.y)
	var widest := 0.0
	var is_through := false
	for i in 60 * 9:
		var local: Vector3 = saloon.to_local(_kart.global_position)
		var way: Vector3 = saloon.global_basis.inverse() * -_kart.global_basis.z
		_kart.steer = clampf((atan2(way.x, -way.z) + local.x * 0.05) * 2.0, -1.0, 1.0)
		_kart.throttle = 0.8
		await physics_frame
		widest = maxf(widest, absf(saloon._swing[0]))
		if local.z < -48.0:
			is_through = true
			break
	_check("karts can drive through the saloon", is_through and _player.state == DRIVING, "stopped at %s" % saloon.to_local(_kart.global_position).snappedf(0.1))
	_check("its doors swing", widest > 1.2, "%.1f" % widest)
	_check("and it counts", feats.counts.get("saloons", 0.0) == before + 1.0)


func _test_stampede() -> void:
	await _put(1200.0, 0.0)
	load("res://levels/malfunction.gd").start(_box)
	var malfunction: Node = _box.get_node("Malfunction")
	var top := 0.0
	for i in 60 * 9:
		await physics_frame
		top = maxf(top, _kart.linear_velocity.length())
	_check("giant chickens trample a parked kart", top > 5.0, "%.0f m/s" % top)
	await _wait(1.0)
	_check("and go home", not is_instance_valid(malfunction))

extends "res://tests/kart_test.gd"
## Nowhere Rock: weak gravity that is put back afterwards, the launcher, drifting
## off into space, the hazards, the hiccups, and robots getting round.
## Run: godot --headless --fixed-fps 60 --path . -s tests/space_test.gd

const DRIVING := 2
const RACING := 2
## With falls and fights a lap takes robots 100 to 150 seconds.
const LAP_SECONDS := 200

var _road: Node
var _race: Node


func _run() -> void:
	seed(7)
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 5
	_open(false)
	await _wait(0.5)
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	_kart = _player.kart
	_test_road()
	_check("things weigh half here", is_equal_approx(_gravity(), 9.0))
	_race.start([_box._racer(1, 0, _player)] as Array[Race.Racer])
	_race._go_to(RACING)
	for stats: Resource in _box.garage:
		_kart.stats = stats
		for side: float in [0.0, 5.0]:
			await _test_leap(stats.resource_path.get_file(), side)
	_kart.stats = _box.garage[0]
	await _test_drifting()
	await _test_drifting_on_foot()
	await _test_ditch()
	await _test_laser()
	await _test_drill()
	await _test_hiccups()
	_box.free()
	_check("gravity is back to normal afterwards", is_equal_approx(_gravity(), 18.0), "%.1f" % _gravity())
	await _test_lap()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _open(has_robots: bool) -> void:
	_box = load("res://space/space_track.tscn").instantiate()
	_box.has_robots = has_robots
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_race = _box.get_node("Race")
	_player = _box.get_node("Player")


func _gravity() -> float:
	return PhysicsServer3D.area_get_param(root.world_3d.space, PhysicsServer3D.AREA_PARAM_GRAVITY)


func _put(distance: float, side: float) -> void:
	var place: Transform3D = _road.place_on(distance, side, 0.6)
	if _player.kart != _kart:
		_player.place_at(place.origin + Vector3.UP * 3.0, 0.0)
	_kart.fix()
	_kart.place_at(place.origin, place.basis.get_euler().y)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	_kart.throttle = 0.0
	_kart.steer = 0.0
	await _wait(0.4)
	# Stopping dead throws the driver out.
	if _player.state != DRIVING:
		_player.place_at(place.origin + Vector3.UP * 3.0, 0.0)
		_player.get_in(_kart)
		await _wait(1.2)


## Nothing solid may stick up out of the road, and the road may not run into itself.
func _test_road() -> void:
	var blocked := PackedInt32Array()
	var space := root.world_3d.direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(13.0, 2.4, 0.5)
	for distance in range(0, int(_road.length), 4):
		if _road.is_in_stunt(distance) or _road.is_near_jump(distance, 1.0):
			continue
		if _road.nuisances.any(func(nuisance: Vector3) -> bool: return absf(nuisance.x - distance) < 5.0):
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = box
		query.transform = _road.place_on(distance, 0.0, 1.9)
		query.collision_mask = 1
		for hit in space.intersect_shape(query):
			if hit.collider is StaticBody3D and not "/Bumps/" in str(hit.collider.get_path()):
				blocked.append(distance)
				print("  at %d m: %s" % [distance, hit.collider.get_path()])
				break
	_check("nothing sticks out of the road", blocked.is_empty(), str(blocked))


func _test_leap(what: String, side: float) -> void:
	await _put(_road.jump_from - 90.0, side)
	var landed_at := -1.0
	for i in 60 * 14:
		var distance: float = _road.distance_along(_kart.global_position)
		_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0) if _kart.is_on_ground() else 0.0
		_kart.throttle = 0.7
		await physics_frame
		if _kart.wheels_on_ground > 1 and distance > _road.jump_to and distance < _road.jump_to + 60.0:
			landed_at = distance - _road.jump_to
			break
	_check("the launcher throws a %s across, %.0f m to the side" % [what, side], landed_at > 3.0 and landed_at < 40.0, "landed %.0f m past the edge" % landed_at)
	await _wait(1.0)
	_check("and it drives on", _player.state == DRIVING and _road.has_on_it(_kart.global_position))


func _test_drifting() -> void:
	await _put(190.0, -4.0)
	_kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -_road.place_on(190.0).basis.x * 20.0 + Vector3.UP * 4.0)
	var farthest := 0.0
	var is_out := false
	var back_after := -1.0
	for i in 60 * 14:
		await physics_frame
		is_out = is_out or _box.get_node("Adrift").is_out(_kart)
		farthest = maxf(farthest, _kart.global_position.distance_to(_road.place_on(190.0).origin))
		if is_out and not _box.get_node("Adrift").is_out(_kart):
			back_after = i / 60.0
			break
	_check("driving off the edge sends you into space", is_out and farthest > 45.0, "%.0f m away" % farthest)
	await _wait(1.5)
	_check("and then you are back on the road", back_after > 3.0 and _road.has_on_it(_kart.global_position) and _player.state == DRIVING, "after %.1f s, at %s, state %d" % [back_after, _road.place_on(_road.distance_along(_kart.global_position)).affine_inverse() * _kart.global_position, _player.state])


func _test_drifting_on_foot() -> void:
	var place: Transform3D = _road.place_on(190.0, -9.0, 1.5)
	_player.place_at(place.origin, 0.0)
	await _wait(0.1)
	_player.go_limp(-place.basis.x * 9.0 + Vector3.UP * 4.0)
	var was_out := false
	for i in 60 * 14:
		await physics_frame
		was_out = was_out or _box.get_node("Adrift").is_out(_player)
		if was_out and not _box.get_node("Adrift").is_out(_player):
			break
	await _wait(1.5)
	_check("the same on foot", was_out and _road.has_on_it(_player.torso.global_position), "%s, was out %s" % [_player.torso.global_position, was_out])


## Beside the drill the rock is lower than the road. Farther back it is a pit.
func _test_ditch() -> void:
	for spot: Array in [[1230.0, -1.0], [1320.0, -1.0], [1330.0, 1.0], [1355.0, 1.0], [1385.0, 1.0]]:
		await _put(spot[0], spot[1] * 12.6)
		var way: Vector3 = -_road.place_on(spot[0]).basis.x * spot[1] - _road.place_on(spot[0]).basis.z * 0.6
		_kart.place_at(_kart.global_position, atan2(-way.x, -way.z))
		var took := -1.0
		for i in 60 * 4:
			_kart.throttle = 1.0
			await physics_frame
			if _road.has_on_it(_kart.global_position) and absf(_side_of(_kart)) < 9.0:
				took = i / 60.0
				break
		_check("a kart drives back up from the rock at %d" % spot[0], took >= 0.0, "after %.1f s" % took)
	for spot: Array in [[1055.0, 14.0], [1012.0, 12.6]]:
		await _put(spot[0], spot[1])
		await _wait(6.5)
		_check("nobody stays in the pit at %d" % spot[0], _road.has_on_it(_kart.global_position) and absf(_side_of(_kart)) < 9.0, "%.1f m to the side" % _side_of(_kart))


func _side_of(kart: Node3D) -> float:
	return (_road.place_on(_road.distance_along(kart.global_position)).affine_inverse() * kart.global_position).x


func _test_laser() -> void:
	var laser: Node = _box.get_node("Laser0")
	await _put(_road.distance_along(laser.global_position), 0.0)
	var highest := 0.0
	for i in 60 * 5:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y - laser.global_position.y)
	_check("the laser throws up whoever is in it", highest > 1.5, "%.1f m" % highest)


func _test_drill() -> void:
	var drill: Node = _box.get_node("Drill")
	# Or it may hit while the kart is still being put down: not before it is on its way back from the far side.
	while drill.side_at(_box.time) > -5.0:
		await physics_frame
	await _put(drill.along, 4.0)
	var start: Vector3 = _kart.global_position
	var farthest := 0.0
	for i in 60 * 7:
		await physics_frame
		farthest = maxf(farthest, _kart.global_position.distance_to(start))
	_check("the drill sweeps karts away", farthest > 3.0, "%.1f m" % farthest)


func _test_hiccups() -> void:
	await _put(60.0, 0.0)
	var ground: float = _kart.global_position.y
	Malfunction.start(_box)
	var highest := 0.0
	var heaviest := 0.0
	for i in int(_box.malfunction_seconds() * 60.0):
		await physics_frame
		highest = maxf(highest, _kart.global_position.y - ground)
		heaviest = maxf(heaviest, _gravity())
	Malfunction.stop(_box)
	await _wait(0.2)
	_check("the hiccups lift karts and slam them down", highest > 1.0 and heaviest > 20.0, "%.1f m up" % highest)
	_check("and leave no trace", is_equal_approx(_gravity(), 9.0))


func _test_lap() -> void:
	_open(true)
	await _wait(0.2)
	_race.tour_seconds = 0.0
	_box._start_race()
	var round_ := 0
	var seconds := 0
	while seconds < LAP_SECONDS and round_ < 4:
		await _wait(1.0)
		seconds += 1
		round_ = _race.racers.filter(func(racer: Race.Racer) -> bool: return racer.dummy != _player and racer.lap > 1).size()
	_check("robots get round", round_ >= 4, "%d of 5 after %d s" % [round_, seconds])

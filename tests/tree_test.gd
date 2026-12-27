extends "res://tests/kart_test.gd"
## The treehouse: the giant branch that flings everyone, falling out and coming
## back, the bees, the owl, the chainsaw, and robots getting round.
## Run: godot --headless --fixed-fps 60 --path . -s tests/tree_test.gd

const Autopilot := preload("res://tests/autopilot.gd")
const RACING := 2
const WAY_DOWN := 40.0
## Above one of the limbs that carry the first bend.
const LIMB_BELOW := Vector3(162.0, 82.0, 4.0)

var _road: Node
var _race: Node


func _run() -> void:
	seed(3)
	_box = load("res://treehouse/treehouse_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_race = _box.get_node("Race")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	_test_clear_road()
	_race.start([_box._racer(1, 0, _player)] as Array[Race.Racer])
	_race._go_to(RACING)
	for stats: Resource in _box.garage:
		_kart.stats = stats
		for side: float in [0.0, 6.0, -6.0]:
			await _test_fling(stats.resource_path.get_file(), 1.0, side)
	await _test_fling("slowly", 0.35, 0.0)
	await _test_fall()
	await _test_ledge()
	await _test_wrong_road()
	await _test_bridges()
	await _test_bees()
	await _test_owl()
	await _test_chainsaw()
	_box.free()
	if not OS.get_cmdline_user_args():
		await _test_race()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _put(distance: float, side: float) -> void:
	var place: Transform3D = _road.place_on(distance, side, 0.6)
	_kart.fix()
	_kart.place_at(place.origin, place.basis.get_euler().y)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	_kart.throttle = 0.0
	_kart.steer = 0.0
	await _wait(0.4)


func _follow(throttle: float, side := 0.0) -> void:
	_kart.throttle = throttle
	_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0) if _kart.is_on_ground() else 0.0


## Nothing solid on the road that isn't meant to be.
func _test_clear_road() -> void:
	var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
	var found := {}
	for distance in range(0, int(_road.length), 2):
		if _road.is_near_jump(distance, 0.0):
			continue
		for side: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
			for height: float in [0.6, 1.2, 2.6]:
				var ray := PhysicsRayQueryParameters3D.create(_road.place_on(distance, side, height).origin, _road.place_on(distance + 2.05, side, height).origin, 1)
				ray.hit_from_inside = true
				var hit := space.intersect_ray(ray)
				if hit:
					var what := str(_box.get_path_to(hit.collider))
					if ["Bumps", "RopeBridge", "Swings"].all(func(solid: String) -> bool: return not what.begins_with(solid)):
						found[what] = distance
	_check("nothing sticks through the road", found.is_empty(), str(found))


func _test_fling(what: String, throttle: float, side: float) -> void:
	await _put(_road.jump_from - (50.0 if throttle > 0.5 else 14.0), side)
	var highest := 0.0
	var landed := -1.0
	for i in 60 * 14:
		_follow(throttle, side)
		await physics_frame
		highest = maxf(highest, _kart.global_position.y)
		var distance: float = _road.distance_along(_kart.global_position)
		if distance > _road.jump_to and _kart.wheels_on_ground > 1 and _road.has_on_it(_kart.global_position):
			landed = distance - _road.jump_to
			break
	_check("flung, %s, %.0f m to the side" % [what, side], landed > 3.0 and landed < 45.0, "landed %.0f m on, up to %.0f m" % [landed, highest])
	await _wait(1.0)
	_check("and drives on", _player.kart == _kart and _kart.global_basis.y.y > 0.7 and _kart.global_position.y > 100.0)


## Over the edge, all the way down, and back to about the same place.
func _test_fall() -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	var before: float = feats.counts.get("tree_falls", 0.0)
	await _put(1200.0, -5.0)
	await _wait(0.3)
	_kart.place_at(_road.place_on(1200.0, -13.0, 1.0).origin, 0.0)
	var lowest := INF
	var seconds := 0.0
	var was_filmed := false
	while seconds < 14.0 and not (lowest < 0.0 and _kart.global_position.y > 60.0):
		await physics_frame
		seconds += 1.0 / 60.0
		lowest = minf(lowest, _kart.global_position.y)
		was_filmed = was_filmed or _box._fall_camera.current
	await _wait(1.0)
	var distance: float = _road.distance_along(_kart.global_position)
	_check("falls a long way", lowest < 0.0 and seconds > 2.5, "%.1f s, down to %.0f m" % [seconds, lowest])
	_check("is watched falling, and not any more", was_filmed and not _box._fall_camera.current)
	_check("comes back where it fell", absf(distance - 1200.0) < 40.0 and _player.kart == _kart and _road.has_on_it(_kart.global_position), "at %.0f m" % distance)
	_check("and it counts", feats.counts.get("tree_falls", 0.0) == before + 1.0)


## Lying on a limb below the road, with no way back up.
func _test_ledge() -> void:
	await _put(300.0, 0.0)
	var limb := PhysicsRayQueryParameters3D.create(LIMB_BELOW, LIMB_BELOW + Vector3.DOWN * 60.0, 1)
	var hit: Dictionary = _box.get_world_3d().direct_space_state.intersect_ray(limb)
	_check("there is a limb to land on", not hit.is_empty())
	_kart.place_at(hit.get("position", LIMB_BELOW) + Vector3.UP, 0.0)
	await _wait(9.0)
	_check("nobody is left behind on a limb", _road.has_on_it(_kart.global_position), str(_kart.global_position))


## Landing on the road far below is no shortcut.
func _test_wrong_road() -> void:
	await _put(1000.0, 0.0)
	await _wait(0.5)
	# As if it had fallen: a little at a time.
	var goal: Vector3 = _road.place_on(2230.0, 0.0, 1.0).origin
	_kart.set_physics_process(true)
	_box._last_on[_kart] = 1000.0
	_kart.place_at(goal, 0.0)
	_box._seen_at[_kart] = goal
	await _wait(1.0)
	var distance: float = _road.distance_along(_kart.global_position)
	_check("no big shortcuts by falling", absf(distance - 1000.0) < 40.0, "at %.0f m" % distance)


func _test_bridges() -> void:
	for bridge: Vector2 in _road.bridges:
		await _put(bridge.x - 12.0, 0.0)
		var worst := 0.0
		for i in 60 * 14:
			_follow(1.0)
			await physics_frame
			var distance: float = _road.distance_along(_kart.global_position)
			worst = maxf(worst, absf(_kart.global_position.y - _road.place_on(distance).origin.y))
			if distance > bridge.y + 8.0:
				break
		_check("gets over the rope bridge", _road.distance_along(_kart.global_position) > bridge.y and worst < 3.0, "%.1f m off the floor at most" % worst)


func _test_bees() -> void:
	var hive: Node = _box.get_node("Hive")
	await _put(640.0, -5.2)
	for i in 60 * 3:
		_follow(0.7, -5.2)
		await physics_frame
		if not hive._victims.is_empty():
			break
	_check("the bees come along", _kart in hive._victims)
	await _wait(9.0)
	_check("and go home again", hive._victims.is_empty())


func _test_owl() -> void:
	var owl: Node = _box.get_node("Owl")
	var lowest := INF
	var is_home: bool = owl.place_at(3.0).distance_to(owl.place_at(owl.EVERY - 0.2)) < 1.0
	for i in 200:
		var at: Vector3 = owl.place_at(owl.SITS + i / 200.0 * (owl.SWOOP + owl.GOES_BACK))
		lowest = minf(lowest, at.y - _road.place_on(_road.distance_along(at)).origin.y)
	_check("the owl comes down to the road and goes home", is_home and lowest > 1.0 and lowest < 5.0, "%.1f m above it" % lowest)


func _test_chainsaw() -> void:
	await _put(1000.0, 0.0)
	var giant: Node3D = _box.get_node("Lumberjack")
	Malfunction.start(_box)
	var left := 0.0
	var right := 0.0
	var highest := -INF
	var most_sway := 0.0
	for i in 60 * 13:
		await physics_frame
		var speed: float = _kart.linear_velocity.x
		left = minf(left, speed)
		right = maxf(right, speed)
		highest = maxf(highest, giant.position.y)
		most_sway = maxf(most_sway, _box.sway)
	_check("the lumberjack comes up", giant.visible and highest > -3.0, "%.0f m" % highest)
	_check("the tree throws karts about", right - left > 2.0 and most_sway > 2.0, "%.1f to %.1f m/s, sways %.1f times as much" % [left, right, most_sway])
	await _wait(3.0)
	_check("and then it is over", not Malfunction.is_on(_box) and not giant.visible and _box.sway == 1.0)


func _test_race() -> void:
	var settings: GDScript = load("res://menu/settings.gd")
	settings.robots = 5
	_box = load("res://treehouse/treehouse_track.tscn").instantiate()
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_race = _box.get_node("Race")
	_race.tour_seconds = 0.0
	_player = _box.get_node("Player")
	await _wait(0.5)
	_race.laps = 1
	_box._start_race()
	await _wait(3.3)
	var ticks := 0
	var falls := 0
	var was_down := {}
	while _race.phase == RACING and ticks < 60 * 200:
		await physics_frame
		ticks += 1
		for racer: Object in _race.racers:
			var is_down: bool = racer.dummy.torso.global_position.y < WAY_DOWN
			falls += int(is_down and not was_down.get(racer, false))
			was_down[racer] = is_down
		if _player.kart:
			Autopilot.drive(_player.kart, _road)
		elif _player.state == 0 and _player.nearest_kart(INF):
			_player.get_in(_player.nearest_kart(INF))
	_release()
	var times: Array = _race.racers.map(func(racer: Object) -> float: return snappedf(racer.finished_at, 0.1))
	times.sort()
	_check("everyone gets round", _race.phase != RACING and times.size() == 6 and times[0] > 0.0, str(times))
	_check("in decent time", times[2] > 60.0 and times[2] < 135.0)
	_check("without falling out all the time", falls <= 15, "%d falls" % falls)

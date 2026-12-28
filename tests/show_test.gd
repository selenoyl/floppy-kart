extends "res://tests/race_test.gd"
## What surrounds a race: the tour, rocket starts, watching others after
## finishing, and points.
## Run: godot --headless --fixed-fps 60 --path . -s tests/show_test.gd

const Mode := {OFF = 0, TOUR = 1, SPECTATE = 2, WINNERS = 3}

var _camera: Node


func _init() -> void:
	_has_robots = true


func _run() -> void:
	seed(2)
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.starts_by_itself = false
	root.add_child(_box)
	_race = _box.get_node("Race")
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	_camera = _box.get_node("RaceCamera")
	await _wait(0.5)
	_kart = _player.kart
	await _test_tour()
	await _test_rocket_start()
	await _test_finish()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_tour() -> void:
	_race.laps = 1
	_press("start_race")
	await _wait(1.0)
	var start: Vector3 = _kart.global_position
	Input.action_press("accelerate")
	_check("the race opens with a tour", _camera.mode == Mode.TOUR and _camera.current)
	await _wait(8.6)
	_check("which ends behind the player", _camera.global_position.distance_to(_box.get_node("FollowCamera").global_position) < 2.0, "%.1f m off" % _camera.global_position.distance_to(_box.get_node("FollowCamera").global_position))
	await _wait(1.4)
	_check("the player has the camera back before GO", _race.phase == COUNTDOWN and _box.get_node("FollowCamera").current)
	_check("nobody moves until then", start.distance_to(_kart.global_position) < 0.3)
	Input.action_release("accelerate")
	_press("start_race")
	await _wait(0.1)
	_check("the countdown itself can't be skipped", _race.phase == COUNTDOWN)
	await _wait(2.0)


func _test_rocket_start() -> void:
	var went := {}
	var is_choking := false
	# Pressed this long into the countdown, so 3.0 is GO.
	for wait: float in [0.0, 1.3, 2.2, 3.1, 3.6]:
		_race._go_to(RESULTS)
		_press("start_race")
		await _wait(0.5)
		_press("start_race")
		await _wait(0.1)
		if wait == 0.0:
			_check("the tour can be skipped", not _race.is_touring() and _race.phase == COUNTDOWN)
		while (3.0 - _race.clock if _race.phase == COUNTDOWN else 3.0 + _race.clock) < wait:
			await physics_frame
		var start: Vector3 = _kart.global_position
		Input.action_press("accelerate")
		while _race.phase == COUNTDOWN:
			await physics_frame
		await _wait(0.8)
		went[wait] = start.distance_to(_kart.global_position)
		if wait == 0.0:
			is_choking = _box.get_node("RocketStart").is_choking(_kart)
		Input.action_release("accelerate")
	_check("good timing gives a rocket start", went[2.2] > went[1.3] * 1.3 and went[3.1] > went[1.3] * 1.3, "just before %.1f m, right on GO %.1f m, neither %.1f m" % [went[2.2], went[3.1], went[1.3]])
	_check("being slow off the line doesn't", went[3.6] < went[3.1] * 0.75, "%.1f m" % went[3.6])
	# Whoever is behind may still bump it along.
	_check("too early chokes the engine", is_choking and went[0.0] < went[1.3], "%.1f m" % went[0.0])


func _test_finish() -> void:
	var mine: Object = _race.racer_for(_player)
	# Robots halfway round, and the player nearly home.
	for racer in _race.racers:
		var distance: float = _road.length - 40.0 if racer == mine else _road.length * 0.5 - racer.slot * 6.0
		var place: Transform3D = _road.place_on(distance, 0.0, 0.7)
		if racer.dummy.kart == null:
			_box.give_kart(racer.dummy)
		racer.dummy.kart.place_at(place.origin, place.basis.get_euler().y)
	# The move takes a step, and must not count as cutting the course.
	await _wait(0.1)
	for racer in _race.racers:
		racer.lap = 1
		racer.part = _race._part_at(_road.length - 40.0 if racer == mine else _road.length * 0.5 - racer.slot * 6.0)
		racer.finished_at = -1.0
	Input.action_press("accelerate")
	for i in 60 * 10:
		await physics_frame
		if mine.finished_at >= 0.0:
			break
	Input.action_release("accelerate")
	await _wait(1.0)
	_check("finishing starts the film", mine.finished_at > 0.0 and _camera.mode == Mode.SPECTATE and _camera.target == _player)
	var most_lost := 0.0
	var shots := {}
	for i in 60 * 12:
		await physics_frame
		if _camera.target != _player:
			shots[_camera._shot] = true
			var to_target: Vector3 = _camera.target.torso.global_position - _camera.global_position
			most_lost = maxf(most_lost, rad_to_deg((-_camera.global_basis.z).angle_to(to_target)))
	# Not in the middle of a jump.
	for i in 90:
		if _road.has_on_it(_kart.global_position):
			break
		await physics_frame
	print("  at ", _kart.global_position, " ", _kart.linear_velocity.length(), " m/s, wheels on the road ", _kart.wheels_on_ground)
	_check("the player's kart drives itself on", _road.has_on_it(_kart.global_position) and _road.distance_along(_kart.global_position) > 60.0, "%d m past the line" % _road.distance_along(_kart.global_position))
	var target: Node = _camera.target
	_check("then it follows someone still racing", target != _player and _race.racer_for(target).finished_at < 0.0)
	_check("and keeps them in the picture", most_lost < 25.0, "%.0f degrees off at worst, %d kinds of shot" % [most_lost, shots.size()])
	_press("steer_right")
	await _wait(0.2)
	_check("steering picks someone else", _camera.target != target and _camera.target != _player)
	_press("start_race")
	await _wait(0.2)
	_check("robots don't hold up the results", _race.phase == RESULTS and _camera.mode == Mode.WINNERS)
	_check("points go by place", _race.racers.map(func(racer: Object) -> int: return racer.points) == [15, 12, 10, 8, 6, 4, 2, 1])
	_press("start_race")
	await _wait(0.2)
	_check("and carry over to the next race", _race.racer_for(_player).points == 15 and _race.racer_for(_player).points_won == 0)

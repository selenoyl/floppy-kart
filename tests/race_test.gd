extends "res://tests/kart_test.gd"
## Races a robot driver around the Lab track.
## Run: godot --headless --fixed-fps 60 --path . -s tests/race_test.gd

const Autopilot := preload("res://tests/autopilot.gd")
const WAITING := 0
const COUNTDOWN := 1
const RACING := 2
const RESULTS := 3
const LIMP := 4

var _has_robots := false
var _race: Node
var _road: Node


func _run() -> void:
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.has_robots = _has_robots
	_box.starts_by_itself = false
	root.add_child(_box)
	_race = _box.get_node("Race")
	_race.tour_seconds = 0.0
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(1.0)
	_kart = _player.kart
	var only := OS.get_cmdline_user_args()
	for stats in (_box.garage if only.is_empty() else [_box.garage[int(only[0])]]):
		print("== ", stats.display_name)
		_kart.stats = stats
		await _test_kart(stats)
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_kart(_stats: Resource) -> void:
	_race.laps = 1
	_press("start_race")
	await _wait(0.5)
	var start: Vector3 = _kart.global_position
	await _wait(1.2)
	Input.action_press("accelerate")
	await _wait(0.3)
	_check("held during the countdown", _race.phase == COUNTDOWN and start.distance_to(_kart.global_position) < 0.3)
	await _wait(1.5)
	_check("then the race starts", _race.phase == RACING)
	var racer: Object = _race.racer_for(_player)

	# Skipping ahead must not count.
	await _wait(1.0)
	var place: Transform3D = _road.place_on(600.0, 0.0, 1.0)
	_kart.place_at(place.origin, place.basis.get_euler().y)
	await _wait(0.5)
	_check("cutting the course counts", racer.part > 9 and racer.lap == 1, "part %d" % racer.part)
	place = _road.place_on(_road.length - 60.0, 0.0, 1.0)
	_kart.place_at(place.origin, place.basis.get_euler().y)
	await _wait(0.5)
	_check("but not by going backwards over the line", racer.part < 13 and racer.lap == 1, "part %d" % racer.part)
	racer.part = 0
	place = _road.place_on(30.0, 0.0, 1.0)
	_kart.place_at(place.origin, place.basis.get_euler().y)
	await _wait(0.5)
	_check("back at the start", racer.lap == 1 and racer.part < 2, "part %d" % racer.part)

	var falls := 0
	var was_limp := false
	var stuck := 0
	var resets := 0
	var off_road := 0
	var ticks := 0
	var lap_ends := []
	var lap := 1
	while _race.phase == RACING and ticks < 60 * 150:
		await physics_frame
		ticks += 1
		var is_limp: bool = _player.state == LIMP
		falls += int(is_limp and not was_limp)
		was_limp = is_limp
		if racer.lap > lap:
			lap = racer.lap
			lap_ends.append(_race.clock)
		if _player.kart == null:
			if _player.state == 0:
				_player.get_in(_kart)
			continue
		off_road += int(not _road.has_on_it(_kart.global_position))
		Autopilot.drive(_kart, _road)
		stuck = stuck + 1 if _kart.linear_velocity.length() < 1.0 else 0
		if stuck > 90:
			stuck = 0
			resets += 1
			_get_kart_back()
	_release()
	_check("finishes the race", _race.phase == RESULTS and racer.finished_at > 0.0, "%.1f s, laps ended at %s" % [racer.finished_at, lap_ends])
	_check("without trouble", falls <= 1 and resets == 0, "%d falls, stuck %d times" % [falls, resets])
	_check("never leaves the road", off_road == 0, "%d steps off it" % off_road)
	await _wait(0.5)

	_kart.place_at(Vector3(110, 0.5, 60), 0.0)
	await _wait(0.5)
	_check("notices being off the track", not _road.has_on_it(_kart.global_position))
	await _test_way_back()
	_press("start_race")
	await _wait(1.0)
	_check("can race again", _race.phase == COUNTDOWN and _player.kart == _kart and _road.has_on_it(_kart.global_position) and _race.racer_for(_player).lap == 0)
	await _wait(3.0)
	_race._go_to(WAITING)


func _get_kart_back() -> void:
	var place: Transform3D = _road.place_on(_road.distance_along(_kart.global_position), 0.0, 1.0)
	_kart.place_at(place.origin, place.basis.get_euler().y)


## Karts on the lab floor can drive up the bank and over the wall.
func _test_way_back() -> void:
	for side: float in [-1.0, 1.0]:
		var place: Transform3D = _road.place_on(100.0, side * 25.0)
		place.origin.y = 0.5
		_kart.place_at(place.origin, place.basis.get_euler().y + side * PI / 2.0)
		Input.action_press("accelerate", 0.6)
		var ticks := 0
		while not _road.has_on_it(_kart.global_position) and ticks < 60 * 6:
			await physics_frame
			ticks += 1
		await _wait(0.4)
		_release()
		_check("can drive back onto the track", _road.has_on_it(_kart.global_position) and _player.kart == _kart, "%.1f s" % (ticks / 60.0))
		await _wait(1.5)

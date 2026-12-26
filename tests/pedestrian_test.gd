extends "res://tests/race_test.gd"
## The people beside the track: crossing, getting launched, and getting even.
## Run: godot --headless --fixed-fps 60 --path . -s tests/pedestrian_test.gd

const ON_FOOT := 0
const DRIVING := 2

var _people: Array


func _run() -> void:
	seed(4)
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_race = _box.get_node("Race")
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(1.0)
	_kart = _player.kart
	_people = _box.crowd.people
	await _test_wandering()
	await _test_noticing_karts()
	await _test_launching()
	await _test_grudge()
	await _test_subject_zero()
	await _test_going_home()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_wandering() -> void:
	_put(_kart, 45.0)
	var most := {}
	var least := {}
	for i in 60 * 25:
		await physics_frame
		for person in _people.slice(0, 4):
			var across: float = person.get_node("Brain")._across()
			most[person] = maxf(most.get(person, -INF), across)
			least[person] = minf(least.get(person, INF), across)
	var crossed := most.keys().filter(func(person: Node) -> bool: return most[person] > 7.5 and least[person] < -7.5)
	_check("people cross the road", crossed.size() >= 2, "%d of 4 in 25 s" % crossed.size())
	_check("nobody trips on the way", _people.all(func(person: Node) -> bool: return person.state == ON_FOOT))
	var awake := _people.filter(_box.crowd.is_awake)
	_check("only those nearby are awake", awake.size() >= 4 and awake.size() < 12, "%d of %d" % [awake.size(), _people.size()])


func _test_noticing_karts() -> void:
	_check("they know about every kart", _box.crowd.karts.size() == get_nodes_in_group("karts").size() and _box.crowd.karts.size() > 0)
	var dived := 0
	var hit := 0
	for go in 12:
		var person: Node = _people[go % 2]
		var brain: Node = person.get_node("Brain")
		await _until_state(person, ON_FOOT, 8.0)
		person.place_at(_road.place_on(brain.home, 0.0, 0.1).origin, 0.0)
		brain.go_home()
		person.place_at(_road.place_on(brain.home, 0.0, 0.1).origin, 0.0)
		brain._wait = 5.0
		var place: Transform3D = _road.place_on(brain.home - 14.0, 0.0, 0.7)
		_kart.place_at(place.origin, place.basis.get_euler().y)
		_kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -place.basis.z * 18.0)
		for i in 60:
			await physics_frame
			if person.state == LIMP:
				if person.global_position.distance_to(_kart.global_position) > 3.0:
					dived += 1
				else:
					hit += 1
				break
	_put(_kart, 45.0)
	for person in _people.slice(0, 2):
		await _until_state(person, ON_FOOT, 8.0)
		person.get_node("Brain")._hits.clear()
		person.get_node("Brain")._fuming = 0.0
		person.grudge = null
		person.get_node("Brain").go_home()
	_check("some dive out of the way and some don't", dived >= 2 and hit >= 2, "%d dived, %d hit" % [dived, hit])


func _test_launching() -> void:
	_race.racers.assign([_box._racer(1, 0, _player)])
	_race.phase = RACING
	var person: Node = _people[0]
	await _hit(person, 18.0)
	_check("a kart launches them", person.state == LIMP)
	_check("the driver stays in and keeps going", _player.state == DRIVING and _kart.linear_velocity.length() > 12.0, "%.1f m/s" % _kart.linear_velocity.length())
	_check("it counts", _race.racer_for(_player).launched == 1, str(_race.racer_for(_player).launched))
	_put(_kart, 25.0)
	await _until_state(person, ON_FOOT, 8.0)
	await _wait(0.3)
	_check("they get up angry", person.state == ON_FOOT and person.is_angry)
	await _wait(4.0)
	_check("then calm down", not person.is_angry and person.grudge == null)


func _test_grudge() -> void:
	var person: Node = _people[0]
	for i in 2:
		await _hit(person, 18.0)
		await _wait(1.2)
	_check("three hits make a grudge", person.grudge == _player)
	await _until_state(person, ON_FOOT, 8.0)
	var place: Transform3D = _road.place_on(_road.distance_along(person.global_position) - 7.0, 0.0, 0.7)
	_kart.place_at(place.origin, place.basis.get_euler().y)
	var seconds := 0.0
	while person.kart != _kart and seconds < 14.0:
		await _wait(0.1)
		seconds += 0.1
	_check("they take the kart", person.kart == _kart and _player.kart == null, "after %.1f s" % seconds)
	await _wait(9.0)
	_check("and give it up after a joyride", person.kart == null and person.grudge == null and _kart.driver == null)


func _test_subject_zero() -> void:
	var zero: Node = _people[-1]
	_player.place_at(_road.place_on(2000.0, 0.0, 0.2).origin, 0.0)
	_player.get_in(_kart)
	_put(_kart, 2050.0)
	await _wait(3.2)
	zero.place_at(_road.place_on(2085.0, 0.0, 0.1).origin, 0.0)
	zero.get_node("Brain").set_physics_process(false)
	zero.move_input = Vector3.ZERO
	var before: Vector3 = zero.global_position
	await _hit(zero, 20.0, false)
	await _wait(0.3)
	zero.get_node("Brain").set_physics_process(true)
	_check("she's fine", zero.state == ON_FOOT and zero.global_position.distance_to(before) < 1.0)
	_check("the driver isn't", _player.state == LIMP)
	_check("and it's on their record", _race.racer_for(_player).stopped == 1)


func _test_going_home() -> void:
	_box.crowd.go_home()
	await _wait(0.5)
	_check("everyone goes home", _people.all(func(person: Node) -> bool:
		return person.state == ON_FOOT and absf(person.get_node("Brain")._along()) < 3.0 and _road.has_on_it(person.global_position)))


## Runs into someone standing in the middle of the road.
func _hit(person: Node, speed: float, moves_them := true) -> void:
	var distance: float = person.get_node("Brain").home
	if moves_them:
		person.place_at(_road.place_on(distance, 0.0, 0.1).origin, 0.0)
		# Too stunned to dive out of the way.
		person.get_node("Brain")._danger = _kart
		person.get_node("Brain")._is_diver = false
		person.get_node("Brain")._is_freezer = true
	var place: Transform3D = _road.place_on(distance - 10.0, 0.0, 0.7)
	_kart.place_at(place.origin, place.basis.get_euler().y)
	_kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -place.basis.z * speed)
	for i in 60:
		await physics_frame
		if person.state == LIMP or _player.state == LIMP:
			return


func _put(kart: Node, distance: float) -> void:
	var place: Transform3D = _road.place_on(distance, 0.0, 0.7)
	kart.place_at(place.origin, place.basis.get_euler().y)


func _until_state(person: Node, state: int, seconds: float) -> void:
	for i in int(seconds * 60):
		if person.state == state:
			return
		await physics_frame

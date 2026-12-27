extends "res://tests/online_test.gd"
## Two copies of the game on the highway: both see the same traffic in the same
## place, and it hits the guest too. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/online_highway_test.gd

const RACING := 2

var _link: Node


func _level() -> int:
	return Tracks.HIGHWAY


func _first_port() -> int:
	return 29060 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 2


func _test_codes() -> void:
	pass


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(_me: Node, guest: Node) -> void:
	var race: Node = _game._level.get_node("Race")
	var traffic: Node = _game._level.get_node("Traffic")
	var road: Node = _game._level.get_node("Road")
	await _wait(1.0)
	race.tour_seconds = 0.0
	_press("start_race")
	await _until(func() -> bool: return race.phase == RACING, 12.0)
	await _wait(3.0)
	_link.take_turn.rpc(1)
	await _until(func() -> bool: return _link.notes.has("clock"), 5.0)
	var notes: Dictionary = _link.notes
	# The guest's was a moment ago, by the same clock.
	var apart := 0.0
	var number := 0
	for lane: Array in traffic._lanes:
		for one: Object in lane:
			apart = maxf(apart, absf(wrapf(traffic.along_of(one, notes.clock) - notes.places[number], -road.length / 2.0, road.length / 2.0)))
			number += 1
	_check("both have the same traffic", number == notes.places.size() and apart < 0.5, "%d of them, up to %.2f m apart" % [number, apart])
	_check("and the same clock", absf(notes.clock - notes.race_clock) < 0.4, "%.2f s apart" % absf(notes.clock - notes.race_clock))

	# In the way of the next car.
	var hits := 0
	var highest := -INF
	var along := 940.0
	var place: Transform3D = road.place_on(along, traffic.LANES[1], 0.6)
	var seat: float = guest.global_position.y - road.place_on(road.distance_along(guest.global_position)).origin.y
	guest.kart.place_at(place.origin, place.basis.get_euler().y)
	_link.take_turn.rpc(2)
	var until := Time.get_ticks_msec() + 16000
	while Time.get_ticks_msec() < until and not _link.notes.has("height"):
		await physics_frame
		highest = maxf(highest, guest.global_position.y - seat - place.origin.y + 0.6)
		hits = maxi(hits, int(traffic._hit_lately.size() > 0))
	await _until(func() -> bool: return _link.notes.has("height"), 5.0)
	_check("traffic hits the guest", hits > 0 and highest > 0.6, "up %.1f m" % highest)
	_check("and the guest feels it", _link.notes.get("height", 0.0) > 0.6, "up %.1f m" % _link.notes.get("height", 0.0))
	_check("and it counts", _link.notes.get("roadkills", 0.0) >= 1.0)
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	await _until(func() -> bool: return _link.turn == 1, 30.0)
	var traffic: Node = _game._level.get_node("Traffic")
	var places := []
	for lane: Array in traffic._lanes:
		for one: Object in lane:
			places.append(traffic.along_of(one, traffic._clock))
	_link.report.rpc_id(1, {clock = traffic._clock, race_clock = _game._level._race.clock, places = places})
	await _until(func() -> bool: return _link.turn == 2, 10.0)
	await _wait(0.5)
	var from: float = me.global_position.y
	var highest := 0.0
	for i in 60 * 13:
		await physics_frame
		highest = maxf(highest, me.global_position.y - from)
		if highest > 0.6 and me.global_position.y - from < 0.3:
			break
	await _wait(0.5)
	_link.report.rpc_id(1, {height = highest, roadkills = load("res://feats/feats.gd").counts.get("roadkills", 0.0)})
	while _game._level:
		await _wait(0.1)

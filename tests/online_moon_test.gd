extends "res://tests/online_test.gd"
## Two copies of the game at Lunar Impact: both see the same saucers
## and mice, and they get the guest too. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/online_moon_test.gd

const RACING := 2

var _link: Node


func _level() -> int:
	return Tracks.MOON


func _first_port() -> int:
	return 29360 + 200 * int(OS.get_environment("N"))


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
	var level: Node = _game._level
	var race: Node = level.get_node("Race")
	var road: Node = level.get_node("Road")
	await _wait(1.0)
	race.tour_seconds = 0.0
	_press("start_race")
	await _until(func() -> bool: return race.phase == RACING, 12.0)
	await _wait(3.0)
	_link.take_turn.rpc(1)
	await _until(func() -> bool: return _link.notes.has("clock"), 5.0)
	var clock: float = _link.notes.clock
	_check("both have the same clock", absf(clock - level.time) < 0.4, "%.2f s apart" % absf(clock - level.time))
	var saucers: Node = level.get_node("Saucers")
	await _until(func() -> bool: return saucers._light(0, level.time) == 1.0 and saucers._light(0, level.time + 2.0) == 1.0, 12.0)
	var spot: Vector3 = saucers._spot(0, level.time + 0.4)
	var highest := await _put_and_watch(guest, road.place_on(spot.x, spot.y, 0.6), 5.0)
	_check("a saucer gets the guest", highest > 2.5, "up %.1f m" % highest)
	highest = await _put_and_watch(guest, Transform3D(Basis.IDENTITY, Vector3(140, 8, -58)), 9.0)
	_check("the fondue gives the guest back", absf(road.curve.get_closest_point(guest.global_position).distance_to(guest.global_position)) < 13.0, str(guest.global_position))
	_link.take_turn.rpc(2)
	await _until(func() -> bool: return _link.notes.has("abductions"), 5.0)
	_check("and it counts for the guest", _link.notes.get("abductions", 0.0) >= 1.0)
	level.items.happen(Items.Event.MALFUNCTION, guest.global_position)
	await _wait(3.0)
	_link.take_turn.rpc(3)
	await _until(func() -> bool: return _link.notes.has("fleet"), 5.0)
	_check("the saucers come for both", _link.notes.get("fleet", 0) == 1 and level.find_children("Fleet", "Saucers", true, false).size() == 1)
	_game.back_to_menu()


func _put_and_watch(guest: Node, place: Transform3D, seconds: float) -> float:
	guest.kart.place_at(place.origin, place.basis.get_euler().y)
	var highest := 0.0
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		await physics_frame
		highest = maxf(highest, guest.global_position.y - place.origin.y)
	return highest


func _guest_plays(_me: Node, _host: Node, _sync: Node) -> void:
	var level: Node = _game._level
	await _until(func() -> bool: return _link.turn == 1, 30.0)
	_link.report.rpc_id(1, {clock = level.time})
	await _until(func() -> bool: return _link.turn == 2, 30.0)
	_link.report.rpc_id(1, {abductions = load("res://feats/feats.gd").counts.get("abductions", 0.0)})
	await _until(func() -> bool: return _link.turn == 3, 20.0)
	_link.report.rpc_id(1, {fleet = level.find_children("Fleet", "Saucers", true, false).size()})
	while _game._level:
		await _wait(0.1)

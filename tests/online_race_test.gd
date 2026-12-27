extends "res://tests/online_test.gd"
## Two copies of the game race a lap of the Lab track against each other, each
## with a robot driver. Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_race_test.gd

const Autopilot := preload("res://tests/autopilot.gd")
const ON_FOOT := 0
const DRIVING := 2
const SODA := 3
const RACING := 2
const RESULTS := 3

var _link: Node


func _level() -> int:
	return int(OS.get_environment("LEVEL"))


func _first_port() -> int:
	return 24900 + 40 * int(OS.get_environment("N"))


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


## For a full grid, run it with ROBOTS=18.
func _robots() -> int:
	return int(OS.get_environment("ROBOTS")) if OS.has_environment("ROBOTS") else 6


func _test_codes() -> void:
	pass


func _host_plays(me: Node, guest: Node) -> void:
	var race: Node = _game._level.get_node("Race")
	await _wait(1.0)
	_check("guest starts in a kart", guest.state == DRIVING and guest.kart != null and guest.kart != me.kart)
	race.laps = 1
	race.tour_seconds = 0.0
	_press("start_race")
	await _wait(0.5)
	_skip_ahead(race)
	_check("two players and all the robots", race.racers.size() == 2 + _robots() and _players().size() == 2)
	await _race_along(race, me)
	_check("race ends", race.phase == RESULTS)
	var times := {}
	for racer in race.racers:
		times[racer.id] = [racer.finished_at, racer.points, racer.launched]
	_check("both finish", times.values().all(func(row: Array) -> bool: return row[0] > 0.0), str(times.values()))
	await _until(func() -> bool: return _link.notes.has("reports"), 10.0)
	var notes: Dictionary = _link.notes
	_check("guest sees the same results", notes.get("times", {}) == times and notes.order == race.racers.map(func(racer: Object) -> int: return racer.id))
	_check("guest shows every robot but runs none", notes.dummies == 2 + _robots() + _game._level.crowd.people.size() and notes.brains == 0)
	_check("guest picks items up and sees everyone's", notes.items > 0 and notes.crates > 0 and notes.things > 0, "%d loose things at once" % notes.things)
	_check("guest sees people beside the track", notes.crowd > 0, "%d at once" % notes.crowd)
	print("  guest watched others after finishing: ", notes.watched)
	print("  put back on the road: %d, driving %d of %d steps, old corrections on foot %d" % [notes.put_back, notes.driven, notes.steps, notes.on_foot])
	_check("guest races smoothly", notes.roughest < 0.6, "roughest step %.3f m" % notes.roughest)
	# Hits from items only reach the guest after a moment, so there are some.
	_check("guest is rarely corrected", notes.corrections < 0.12, "off by over 1 m %.1f%% of the time" % (notes.corrections * 100.0))
	_check("guest sees the host's kart move smoothly", notes.host_roughest < 0.6, "roughest step %.3f m" % notes.host_roughest)
	_game.back_to_menu()


func _guest_plays(me: Node, host: Node, sync: Node) -> void:
	var race: Node = _game._level.get_node("Race")
	await _until(func() -> bool: return race.phase == RACING, 20.0)
	var notes := {items = 0, crates = 0, things = 0, roughest = 0.0, host_roughest = 0.0, corrections = 0.0, put_back = 0, driven = 0, on_foot = 0.0, watched = false, crowd = 0}
	var last := [me.global_position, host.global_position]
	var moves := [Vector3.ZERO, Vector3.ZERO]
	var driving := [0, 0]
	var steps := 0
	while race.phase == RACING and steps < 60 * 85:
		if me.state == DRIVING:
			Autopilot.drive(me.kart, _game._level.get_node("Road"))
		await physics_frame
		steps += 1
		notes.items = maxi(notes.items, me.item)
		notes.crates += int(_game._level.items._crates.any(func(crate: Node) -> bool: return not crate.is_here))
		notes.things = maxi(notes.things, _game._level.items._things.size())
		notes.watched = notes.watched or _game._level.get_node("RaceCamera").mode == 2 and _game._level.get_node("RaceCamera").target != me
		notes.crowd = maxi(notes.crowd, _game._level.crowd.people.filter(_game._level.crowd.is_awake).size())
		if steps % 120 == 0:
			_press("use_item")
		# On foot, the last one from the kart is still there and does nothing.
		if me.state == DRIVING:
			notes.corrections += float(sync._kart_correction.length() > 1.0)
			notes.driven += 1
		else:
			notes.on_foot += float(sync._kart_correction.length() > 1.0)
		var at := [me.global_position, host.global_position]
		for i in 2:
			var move: Vector3 = at[i] - last[i]
			# Getting put back in a kart is a jump, and meant to be.
			driving[i] = driving[i] + 1 if [me, host][i].state == DRIVING else 0
			# So is getting put back after falling out of the world, which no
			# kart could drive.
			if move.length() > 20.0:
				driving[i] = 0
				notes.put_back += 1
			if driving[i] > 30:
				var key: String = ["roughest", "host_roughest"][i]
				notes[key] = maxf(notes[key], move.distance_to(moves[i]))
				if i == 0 and move.distance_to(moves[0]) > 0.5 and me.kart:
					print("  note: guest jumped %.1f m at %d m, correction %.1f m, %d wheels down, up %s, speed %s" % [move.distance_to(moves[0]), _game._level.get_node("Road").distance_along(at[0]), sync._kart_correction.length(), me.kart.wheels_on_ground, me.kart.up.snappedf(0.1), me.kart.linear_velocity.snappedf(0.1)])
			moves[i] = move
			last[i] = at[i]
	_stop()
	notes.corrections /= maxi(notes.driven, 1)
	notes.steps = steps
	notes.times = {}
	notes.order = []
	for racer in race.racers:
		notes.times[racer.id] = [racer.finished_at, racer.points, racer.launched]
		notes.order.append(racer.id)
	notes.dummies = get_nodes_in_group("dummies").size()
	notes.brains = get_nodes_in_group("dummies").filter(func(dummy: Node) -> bool: return dummy.has_node("Brain")).size()
	_link.report.rpc_id(1, notes)
	await _until(func() -> bool: return _game._level == null, 10.0)


func _race_along(race: Node, me: Node) -> void:
	await _until(func() -> bool: return race.phase == RACING, 6.0)
	# Give the guest a head start, so they don't fight for the same line.
	await _wait(1.5)
	var steps := 0
	while race.phase == RACING and steps < 60 * 85:
		if me.state == DRIVING:
			Autopilot.drive(me.kart, _game._level.get_node("Road"))
		# Items knock people out, and these drivers can't climb back in.
		for id in _game._level.sync.people():
			var dummy: Node = _game._level.sync.players[id].dummy
			if dummy.state == ON_FOOT:
				_game._level.give_kart(dummy)
		if race.best_player_progress() < 0.0 and race.clock > race._players_done_at + 5.0:
			race.skip_ahead()
		if steps == 60:
			me.item = SODA
			_game._level.items.use(me, true)
		await physics_frame
		steps += 1
	_stop()


func _stop() -> void:
	for action in ["accelerate", "steer_left", "steer_right"]:
		Input.action_release(action)


## Moves the whole grid to just before the corkscrew, so the test is shorter.
func _skip_ahead(race: Node) -> void:
	const SHARE := 0.45
	for racer in race.racers:
		var distance: float = race.road.length * SHARE - racer.slot * 4.0
		var place: Transform3D = race.road.place_on(distance, 3.0 if racer.slot % 2 else -3.0, 0.65)
		racer.dummy.kart.place_at(place.origin, place.basis.get_euler().y)
		racer.lap = 1
		racer.part = race._part_at(distance)

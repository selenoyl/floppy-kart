extends "res://tests/online_kart_test.gd"
## Two copies of the game at Camp Crumple with the base after them.
## Run: godot --headless --path . -s tests/online_alert_test.gd


func _level() -> int:
	return Tracks.ARMY


func _first_port() -> int:
	return 25800 + 40 * int(OS.get_environment("N"))


func _host_plays(_me: Node, _guest: Node) -> void:
	var level: Node = _game._level
	await _until(func() -> bool: return level._race.phase == 2, 25.0)
	level.items.happen(level.items.Event.MALFUNCTION, Vector3.ZERO)
	await _wait(0.5)
	_check("the base is on alert", level.has_node("Malfunction"))
	await _guest_turn(1)
	var notes: Dictionary = _link.notes
	_check("the guest hears of it", notes.on)
	_check("sees shells aimed at racers", notes.shells > 3, "%d" % notes.shells)
	_check("soldiers with guns", notes.armed > 0, "%d" % notes.armed)
	_check("and shots", notes.shots > 5, "%d" % notes.shots)
	load("res://levels/malfunction.gd").stop(level)
	await _wait(0.2)
	_check("it can be called off", level.crowd.people.all(func(person: Node) -> bool: return person.get_node("Brain").orders == null))


func _guest_plays(_me: Node, _host: Node, _sync: Node) -> void:
	await _turn(1)
	var level: Node = _game._level
	var shells := {}
	var shots := {}
	var armed := 0
	var is_on: bool = level.has_node("Malfunction")
	for i in 60 * 12:
		await physics_frame
		for shell: Vector4 in level.get_node("Barrage")._aimed:
			shells[shell] = true
		for shot: Object in level.items._shots:
			shots[shot.get_instance_id()] = true
		armed = maxi(armed, level.crowd.people.filter(func(person: Node) -> bool: return level.crowd.is_awake(person) and person.item != 0).size())
	_link.report.rpc({on = is_on, shells = shells.size(), shots = shots.size(), armed = armed})

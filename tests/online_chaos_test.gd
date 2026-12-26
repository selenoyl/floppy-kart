extends "res://tests/online_kart_test.gd"
## Two copies of the game with a jetpack, superglue, a kart gun and a malfunction.
## Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_chaos_test.gd

const GLUE := 13
const MALFUNCTION := 14
const TENNIS := 19
const JETPACK := 21


func _first_port() -> int:
	return 25300 + 40 * int(OS.get_environment("N"))


func _host_plays(me: Node, guest: Node) -> void:
	_box("People").process_mode = Node.PROCESS_MODE_DISABLED
	var items: Node = _game._level.items
	items._spots.clear()
	for kart: Node in get_nodes_in_group("karts"):
		kart.place_at(Vector3(-55, 0.7, kart.get_index() * 5.0), 0.0)
	var mine: Node = _box("ParkedKarts/Extra1")
	var theirs: Node = _box("ParkedKarts/Extra2")
	mine.place_at(Vector3(5, 0.7, 25), 0.0)
	theirs.place_at(Vector3(5, 0.7, 34), 0.0)
	me.get_in(mine)
	guest.get_in(theirs)
	await _wait(1.0)

	guest.item = TENNIS
	await _guest_turn(1)
	_check("the guest shoots from a kart", items._ammo.get(guest, 99) < 35, "%d balls left" % items._ammo.get(guest, 99))
	_check("and sees the balls", _link.notes.most_balls > 3, "%d" % _link.notes.most_balls)
	_check("looking about doesn't steer", _link.notes.turned < 0.1, "%.2f" % _link.notes.turned)

	var counted: float = _link.notes.balls_counted
	_check("which count for the guest's achievements, and not the host's", counted > 0.0 and load("res://feats/feats.gd").counts.get("kart_balls", 0.0) == 0.0, "%d hits" % counted)

	guest.item = GLUE
	await _guest_turn(2)
	_check("both see the glue", items._ropes.size() == 1 and items._ropes[0].other != null and _link.notes.glued)
	Input.action_press("accelerate")
	await _wait(3.0)
	Input.action_release("accelerate")
	_check("the guest is dragged along", mine.global_position.distance_to(theirs.global_position) < 6.0, "%.1f m" % mine.global_position.distance_to(theirs.global_position))
	await _wait(1.0)
	items.clear()
	await _wait(0.5)
	theirs.place_at(Vector3(5, 0.7, 34), 0.0)
	await _wait(1.0)

	guest.item = JETPACK
	await _guest_turn(3)
	_check("a jetpack pulls the guest out of the kart", _link.notes.highest > 3.0 and guest.kart == null, "%.1f m" % _link.notes.highest)
	_check("and is rarely corrected", _link.notes.correction < (2.5 if _lag else 1.0), "most %.2f m" % _link.notes.correction)

	guest.is_jetting = false
	await _until(func() -> bool: return guest.state == 0, 5.0)
	await _wait(1.0)
	guest.place_at(Vector3(5, 0.1, 40), 0.0)
	guest.item = JETPACK
	await _guest_turn(4)
	_check("the guest flies on foot", _link.notes.highest_foot > 3.0, "%.1f m" % _link.notes.highest_foot)
	_check("smoothly", _link.notes.roughest_foot < (0.6 if _lag else 0.35), "roughest step %.2f m" % _link.notes.roughest_foot)

	me.item = MALFUNCTION
	_link.take_turn.rpc(5)
	await _wait(0.3)
	_press("use_item")
	await _until(func() -> bool: return _link.notes.has("malfunction"), 8.0)
	_check("the guest's floor thumps too", _link.notes.get("malfunction", false))


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	var items: Node = _game._level.items
	await _turn(1)
	await _wait(0.6)
	var facing: float = me.kart.global_rotation.y
	Input.action_press("look_left")
	Input.action_press("use_item")
	_press("use_item")
	var most := 0
	for i in 150:
		await physics_frame
		most = maxi(most, items._shots.size())
		if i == 20:
			Input.action_release("look_left")
			# And back onto the kart in front.
			Input.action_press("look_right")
		if i == 41:
			Input.action_release("look_right")
	Input.action_release("use_item")
	_link.report.rpc({balls_counted = load("res://feats/feats.gd").counts.get("kart_balls", 0.0), most_balls = most, turned = absf(angle_difference(facing, me.kart.global_rotation.y))})

	await _turn(2)
	await _wait(0.6)
	_press("use_item")
	await _wait(1.0)
	_link.report.rpc({glued = items._ropes.size() == 1 and items._ropes[0].other != null and items._ropes[0].node != null})

	await _turn(3)
	await _wait(0.6)
	_press("use_item")
	var highest := 0.0
	var correction := 0.0
	await _until(func() -> bool: return me.kart == null, 2.0)
	var last: Vector3 = me.global_position
	for i in 110:
		await physics_frame
		if me.state != 0:
			break
		highest = maxf(highest, me.global_position.y)
		correction = maxf(correction, (me.global_position - last - me.velocity / 60.0).length())
		last = me.global_position
	_link.report.rpc({highest = highest, correction = correction})

	await _turn(4)
	await _wait(0.6)
	_press("use_item")
	highest = 0.0
	var roughest := 0.0
	last = me.global_position
	var step := Vector3.ZERO
	for i in 150:
		await physics_frame
		if me.state != 0:
			break
		var now: Vector3 = me.global_position - last
		if i > 5:
			roughest = maxf(roughest, now.distance_to(step))
		step = now
		last = me.global_position
		highest = maxf(highest, me.global_position.y)
	_link.report.rpc({highest_foot = highest, roughest_foot = roughest})

	await _turn(5)
	await _until(func() -> bool: return _game._level.has_node("Malfunction"), 5.0)
	_link.report.rpc({malfunction = _game._level.has_node("Malfunction")})
	await _wait(2.0)

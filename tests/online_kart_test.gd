extends "res://tests/online_test.gd"
## Two copies of the game driving, stealing karts and throwing things.
## Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_kart_test.gd

const DRIVING := 2

var _link: Node


func _first_port() -> int:
	return 24620 + 40 * int(OS.get_environment("N"))


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _test_codes() -> void:
	pass


func _host_plays(me: Node, guest: Node) -> void:
	var kart: Node = _box("ParkedKarts/Extra1")
	_box("People").process_mode = Node.PROCESS_MODE_DISABLED
	# Somewhere with nothing to hit.
	kart.place_at(Vector3(5, 0.7, 25), 0.0)
	_box("ParkedKarts/RovingKart").place_at(Vector3(-50, 0.7, 50), 0.0)
	await _wait(0.8)

	guest.place_at(kart.global_position + Vector3(1.6, -0.5, 0), 0.0)
	await _guest_turn(1)
	var notes: Dictionary = _link.notes
	_check("guest gets in", guest.kart == kart and guest.state == DRIVING)
	_check("getting in feels quick", notes.wait_to_climb < (0.45 if _lag else 0.2), "%.2f s" % notes.wait_to_climb)
	_check("guest's kart responds at once", notes.response_steps <= 3, "%d steps" % notes.response_steps)
	_check("guest drives somewhere", notes.distance > 25.0, "%.0f m" % notes.distance)
	_check("guest's kart moves smoothly", notes.roughest < 0.12, "roughest step %.3f m" % notes.roughest)
	_check("guest is rarely corrected while driving", notes.correction < (1.0 if _lag else 0.5), "most %.2f m" % notes.correction)
	_check("guest's parked kart sits still", notes.parked_speed < 0.1, "up to %.2f m/s" % notes.parked_speed)
	_check("both agree where the guest parked", notes.parked.distance_to(kart.global_position) < 0.15, "%.3f m apart" % notes.parked.distance_to(kart.global_position))

	# The host drags the guest out and drives off.
	me.place_at(kart.global_transform * Vector3(1.7, 0, 0) + Vector3.DOWN * 0.4, kart.global_rotation.y + PI / 2.0)
	await _wait(0.3)
	Input.action_press("grab")
	_link.take_turn.rpc(2)
	await _until(func() -> bool: return me.kart == kart and me.state == DRIVING, 5.0)
	Input.action_release("grab")
	_check("host steals the guest's kart", me.kart == kart and guest.kart == null)
	Input.action_press("accelerate")
	await _wait(1.2)
	Input.action_release("accelerate")
	Input.action_press("brake")
	await _until(func() -> bool: return kart.forward_speed() < 0.5, 4.0)
	Input.action_release("brake")
	await _wait(1.0)
	await _until(func() -> bool: return _link.notes.reports == 2, 10.0)
	_check("guest sees itself thrown out", notes.was_limp and notes.no_kart)
	_check("guest sees the thief drive off smoothly", notes.thief_moved > 6.0 and notes.thief_roughest < 0.15, "%.0f m, roughest step %.3f m" % [notes.thief_moved, notes.thief_roughest])
	_check("both agree where the stolen kart is", notes.stolen_at.distance_to(kart.global_position) < 0.1, "%.3f m apart" % notes.stolen_at.distance_to(kart.global_position))

	# The guest steals it back.
	await _until(func() -> bool: return guest.state == 0, 8.0)
	guest.place_at(kart.global_transform * Vector3(1.7, 0, 0) + Vector3.DOWN * 0.4, kart.global_rotation.y + PI / 2.0)
	await _guest_turn(3)
	_check("guest steals the host's kart", guest.kart == kart and me.kart == null)
	_check("guest sees how far the pulling is", notes.most_progress > 0.5)

	# The guest crashes hard into a wall.
	await _wait(3.0)
	kart.place_at(Vector3(50, 0.6, -30), -PI / 2.0)
	kart.linear_velocity = Vector3(20, 0, 0)
	await _guest_turn(4)
	_check("guest is thrown out by a crash", notes.crashed_out)

	# The guest picks up a cone and throws it.
	for name: String in ["Vehicle0", "Vehicle1"]:
		_box("ParkedKarts/" + name).place_at(Vector3(-20 - 8 * int(name.right(1)), 1.0, 20), 0.0)
	await _until(func() -> bool: return guest.state == 0, 8.0)
	var cone: Node3D = _box("Cones/Slalom0")
	guest.place_at(Vector3(-20, 0.1, 40), 0.0)
	cone.global_transform = Transform3D(Basis(), Vector3(-20, 0.1, 39.2))
	cone.linear_velocity = Vector3.ZERO
	await _wait(0.5)
	await _guest_turn(5)
	_check("guest sees itself holding a cone", notes.held_cone)
	_check("guest throws it", cone.global_position.distance_to(Vector3(-20, 0, 40)) > 6.0, "%.1f m" % cone.global_position.distance_to(Vector3(-20, 0, 40)))
	_check("both agree where it landed", notes.cone_at.distance_to(cone.global_position) < 0.15, "%.3f m apart" % notes.cone_at.distance_to(cone.global_position))

	# They have a fight. First the guest swings, then the host.
	_face_off(me, guest)
	await _guest_turn(6)
	_check("guest charges a haymaker at once", notes.charge > 0.9 and notes.bar > 0.9, "%.2f" % notes.charge)
	_check("guest knocks the host out", notes.host_was_limp)
	await _until(func() -> bool: return me.state == 0, 10.0)
	_face_off(guest, me)
	_box("FollowCamera").yaw = 0.0
	_link.take_turn.rpc(7)
	await _wait(1.5)
	Input.action_press("use_item")
	_press("use_item")
	await _wait(1.4)
	Input.action_release("use_item")
	await _until(func() -> bool: return _link.notes.reports == 7, 10.0)
	_check("guest sees the host winding up", notes.saw_charge > 0.8, "%.2f" % notes.saw_charge)
	_check("host knocks the guest out", notes.was_limp)
	await _until(func() -> bool: return guest.state == 0, 10.0)
	_face_off(me, guest)
	await _guest_turn(8)
	_check("guest lifts the host overhead", notes.most_progress > 0.5 and notes.lifted_host, "%.2f" % notes.most_progress)

	# A jab, then one too many.
	await _until(func() -> bool: return me.state == 0, 10.0)
	_face_off(guest, me)
	_link.take_turn.rpc(9)
	await _wait(1.5)
	guest._hurt = 0.0
	me.fists._try_to_hit()
	await _wait(1.5)
	var reeled_to: Vector3 = guest.global_position
	me.place_at(reeled_to + Vector3(0, 0, 1.05), 0.0)
	await _wait(0.3)
	guest._hurt = 7.4
	me.fists._try_to_hit()
	await _wait(0.1)
	_check("one whack too many and the guest comes apart", guest.is_in_pieces)
	await _until(func() -> bool: return _link.notes.reports == 9, 12.0)
	_check("guest feels the jab at once", notes.reel_speed > 4.0 and notes.reel_lean > 0.25, "%.1f m/s, leaning %.2f" % [notes.reel_speed, notes.reel_lean])
	_check("both agree where that left them", notes.reeled_to.distance_to(reeled_to) < 0.1, "%.3f m apart" % notes.reeled_to.distance_to(reeled_to))
	_check("guest sees itself in pieces, then whole again", notes.spread > 1.5 and notes.is_whole, "%.1f m" % notes.spread)
	_game.back_to_menu()


## Stands one in front of the other, who faces them.
func _face_off(front: Node, back: Node) -> void:
	back.place_at(Vector3(-20, 0.1, 40), 0.0)
	front.place_at(Vector3(-20, 0.1, 38.95), PI)


func _guest_plays(me: Node, host: Node, sync: Node) -> void:
	var notes := {}
	await _turn(1)
	await _wait(0.6)
	_press("interact")
	var steps := await _count(func() -> bool: return me.kart != null, 3.0)
	notes.wait_to_climb = steps / 60.0
	await _until(func() -> bool: return me.state == DRIVING, 3.0)
	if me.kart == null:
		return
	var kart: Node = me.kart
	await _wait(0.5)
	var start: Vector3 = kart.global_position
	Input.action_press("accelerate")
	notes.response_steps = await _count(func() -> bool: return kart.forward_speed() > 0.1, 2.0)
	notes.correction = 0.0
	notes.roughest = 0.0
	var last: Vector3 = kart.global_position
	var last_move := Vector3.ZERO
	for i in 260:
		if i == 70:
			Input.action_press("steer_left")
		if i == 110:
			Input.action_press("drift")
		if i == 170:
			Input.action_release("drift")
			Input.action_release("steer_left")
		if i == 210:
			Input.action_release("accelerate")
			Input.action_press("brake")
		await physics_frame
		var move: Vector3 = kart.global_position - last
		if i > 0:
			notes.roughest = maxf(notes.roughest, move.distance_to(last_move))
		last = kart.global_position
		last_move = move
		notes.correction = maxf(notes.correction, sync._kart_correction.length())
		if kart.forward_speed() < 1.0 and i > 210:
			Input.action_release("brake")
	Input.action_release("brake")
	notes.distance = start.distance_to(kart.global_position)
	await _wait(2.0)
	notes.parked = kart.global_position
	notes.parked_speed = 0.0
	for i in 60:
		await physics_frame
		notes.parked_speed = maxf(notes.parked_speed, kart.linear_velocity.length())
	_link.report.rpc_id(1, notes)

	notes = {was_limp = false, no_kart = false, thief_roughest = 0.0, thief_moved = 0.0}
	await _turn(2)
	await _until(func() -> bool: return me.state == LIMP, 6.0)
	notes.was_limp = me.state == LIMP
	notes.no_kart = me.kart == null
	await _until(func() -> bool: return host.kart == kart and host.state == DRIVING, 4.0)
	start = kart.global_position
	last = start
	last_move = Vector3.ZERO
	for i in 200:
		await physics_frame
		var move: Vector3 = kart.global_position - last
		if i > 0:
			notes.thief_roughest = maxf(notes.thief_roughest, move.distance_to(last_move))
		last = kart.global_position
		last_move = move
	notes.thief_moved = start.distance_to(kart.global_position)
	await _wait(1.0)
	notes.stolen_at = kart.global_position
	_link.report.rpc_id(1, notes)

	await _turn(3)
	notes = {most_progress = 0.0}
	await _wait(0.6)
	Input.action_press("grab")
	for i in 300:
		await physics_frame
		notes.most_progress = maxf(notes.most_progress, me.pull_progress)
		if me.kart and me.state == DRIVING:
			break
	Input.action_release("grab")
	_link.report.rpc_id(1, notes)

	await _turn(4)
	await _until(func() -> bool: return me.state == LIMP, 4.0)
	notes = {crashed_out = me.state == LIMP and me.kart == null}
	_link.report.rpc_id(1, notes)

	await _turn(5)
	await _wait(0.8)
	# Arms reach for where you look.
	_box("FollowCamera").yaw = 0.0
	await _wait(0.3)
	Input.action_press("grab")
	await _wait(0.4)
	Input.action_release("grab")
	await _wait(1.0)
	notes = {held_cone = me.is_holding}
	_press("use_item")
	await _wait(3.5)
	notes.cone_at = _box("Cones/Slalom0").global_position
	_link.report.rpc_id(1, notes)

	await _turn(6)
	notes = {charge = 0.0, bar = 0.0, host_was_limp = false}
	_box("FollowCamera").yaw = 0.0
	await _wait(1.0)
	Input.action_press("use_item")
	_press("use_item")
	for i in 90:
		await physics_frame
		notes.charge = maxf(notes.charge, me.fists.charge)
		notes.bar = maxf(notes.bar, _box("HUD/Progress").value)
	Input.action_release("use_item")
	await _until(func() -> bool: return host.state == LIMP, 2.0)
	notes.host_was_limp = host.state == LIMP
	_link.report.rpc_id(1, notes)

	await _turn(7)
	notes = {saw_charge = 0.0, was_limp = false}
	await _count(func() -> bool:
		notes.saw_charge = maxf(notes.saw_charge, host.fists.charge)
		return me.state == LIMP, 6.0)
	notes.was_limp = me.state == LIMP
	_link.report.rpc_id(1, notes)

	await _turn(8)
	notes = {most_progress = 0.0, lifted_host = false}
	await _wait(1.0)
	Input.action_press("grab")
	await _count(func() -> bool:
		notes.most_progress = maxf(notes.most_progress, me.pull_progress)
		notes.lifted_host = host.is_carried
		return host.is_carried, 4.0)
	Input.action_release("grab")
	_link.report.rpc_id(1, notes)

	await _turn(9)
	notes = {reel_speed = 0.0, reel_lean = 0.0, spread = 0.0, is_whole = false}
	await _count(func() -> bool:
		if me.state == 0:
			notes.reel_speed = maxf(notes.reel_speed, me.velocity.length())
			notes.reel_lean = maxf(notes.reel_lean, absf(me._bendy.pose().Torso.x))
			notes.reeled_to = me.global_position
		return me.is_in_pieces, 8.0)
	await _count(func() -> bool:
		for part: Node3D in me.get_node("Parts").get_children():
			notes.spread = maxf(notes.spread, part.global_position.distance_to(me.torso.global_position))
		return me.state == 0, 8.0)
	notes.is_whole = me.state == 0 and not me.is_in_pieces
	_link.report.rpc_id(1, notes)
	await _until(func() -> bool: return _game._level == null, 10.0)


func _box(path: String) -> Node:
	return _game._level.get_node(path)


func _turn(number: int) -> void:
	await _until(func() -> bool: return _link.turn >= number, 40.0)


## Has the guest do its next bit, and waits for it to report back.
func _guest_turn(number: int) -> void:
	_link.take_turn.rpc(number)
	await _until(func() -> bool: return _link.notes.get("reports", 0) >= number, 20.0)


func _count(done: Callable, seconds: float) -> int:
	var steps := 0
	while not done.call() and steps < seconds * 60.0:
		await physics_frame
		steps += 1
	return steps

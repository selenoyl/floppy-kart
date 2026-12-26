extends SceneTree
## Checks the Break Room: weapons, blocking, guns, regulars and the doors.
## Run: godot --headless --path . -s tests/break_room_test.gd

const Kinds := {"club": 15, "lid": 16, "chicken": 17, "blunderbuss": 18, "tennis": 19}

var _failures := 0
var _room: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	_room = load("res://breakroom/break_room.tscn").instantiate()
	root.add_child(_room)
	await _wait(2.0)
	var me: Node = _room.player
	var patrons := _room.get_node("Patrons").get_children()
	_check("player starts on foot", me.state == 0 and me.global_position.y < 0.3, str(me.global_position))
	var sitting := patrons.filter(func(p: Node) -> bool: return p.is_sitting()).size()
	_check("regulars sit at the bar", sitting == patrons.size(), "%d of %d" % [sitting, patrons.size()])
	_check("every weapon is out", _room.items._things.size() == _room.get_node("Weapons").get_child_count(), str(_room.items._things.size()))

	# From here on the regulars mind their own business, except the one hit.
	var foe: Node = patrons[0]
	for patron in patrons:
		patron.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
		patron.move_input = Vector3.ZERO
	await _face(me, foe)
	me.item = Kinds.club
	await _swing(me, 1.2)
	var from: Vector3 = foe.torso.global_position
	await _wait(0.7)
	foe.lost = 0
	_check("a charged club sends someone flying", foe.state == 4 and foe.torso.global_position.distance_to(from) > 4.0, "%.1f m" % foe.torso.global_position.distance_to(from))
	_check("the club stays in hand", me.item == Kinds.club)

	await _face(me, foe)
	foe.item = Kinds.lid
	await _swing(me, 1.2)
	await _wait(0.3)
	_check("a lid blocks it", foe.state == 0)
	foe.item = 0

	await _face(me, foe)
	me.item = Kinds.chicken
	await _swing(me, 0.05)
	await _wait(0.2)
	_check("the chicken only slaps", foe.state == 0 and foe._hurt > 0.0, "%.1f" % foe._hurt)

	await _face(me, foe, 3.0)
	me.item = Kinds.tennis
	# From over the shoulder, where the crosshair is.
	me.aim = (foe.torso.global_position - load("res://items/aiming.gd").eye(me)).normalized()
	me.swing_held = true
	await _wait(1.6)
	me.swing_held = false
	_check("enough tennis balls knock someone over", foe.state == 4)

	await _face(me, foe, 3.0)
	me.item = Kinds.blunderbuss
	_room.items.use(me)
	await _wait(0.2)
	_check("the blunderbuss launches people", foe.state == 4)
	_check("and kicks", me.velocity.length() > 2.0 or me.state == 4, "%.1f" % me.velocity.length())

	# Now they may fight back.
	me.item = 0
	for patron in patrons:
		patron.get_node("Brain").process_mode = Node.PROCESS_MODE_INHERIT
	var fallen := {}
	var armed := {}
	patrons[2].get_node("Brain")._start_on(patrons[3])
	patrons[3].get_node("Brain")._start_on(patrons[2])
	patrons[4].get_node("Brain")._start_on(patrons[3])
	me.global_position = Vector3(12, 0.1, 9)
	for i in 1200:
		await physics_frame
		for patron in patrons:
			if patron.state == 4:
				fallen[patron] = true
			if patron.item != 0:
				armed[patron] = true
	_check("a brawl gets going", fallen.size() >= 1, "%d fell, %d armed" % [fallen.size(), armed.size()])
	# Twice, as a last punch on its way starts it all over again.
	for i in 2:
		for patron in patrons:
			patron.get_node("Brain")._calm_down()
			patron.get_node("Brain")._calm_for = -100.0
		await _wait(1.5)
	await _wait(12.0)
	sitting = patrons.filter(func(p: Node) -> bool: return p.is_sitting()).size()
	for p: Node in patrons:
		if not p.is_sitting():
			print("      not sitting: state %d, lost %d, %.2f m off, on floor %s, height %.2f" % [p.state, p.lost, p.global_position.distance_to(p.stool), p.is_on_floor(), p.global_position.y])
	_check("they sit back down", sitting >= patrons.size() - 1, "%d" % sitting)

	var taken := []
	_room.door_taken.connect(func(which: int) -> void: taken.append(which))
	await _stand(me)
	var input: Node = me.get_node("PlayerInput")
	input.process_mode = Node.PROCESS_MODE_DISABLED
	me.place_at(_room.get_node("Doors/LabTrack").global_position + Vector3(-1.0, 0, 0), -PI / 2)
	await _wait(1.0)
	_check("standing in front of a door only opens it", taken == [] and _room.get_node("Doors/LabTrack/Shutter").position.y > 2.0, str(taken))
	me.move_input = Vector3.RIGHT
	await _wait(1.5)
	_check("walking through it picks that race", taken == [0], "%s at %.1f" % [taken, me.global_position.x])
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


## Stands the two in the open, face to face.
func _face(me: Node, foe: Node, gap := 1.0) -> void:
	await _stand(me)
	await _stand(foe)
	me.place_at(Vector3(9, 0.05, -4), PI / 2)
	foe.place_at(Vector3(9 - gap, 0.05, -4), -PI / 2)
	await _wait(0.9)
	me.place_at(Vector3(9, 0.05, -4), PI / 2)
	foe.place_at(Vector3(9 - gap, 0.05, -4), -PI / 2)
	me.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	me.aim = Vector3(-1, -0.25, 0).normalized()
	await physics_frame


func _stand(dummy: Node) -> void:
	for i in 900:
		if dummy.state == 0:
			return
		await physics_frame


func _swing(dummy: Node, seconds: float) -> void:
	dummy.swing_held = true
	_room.press(dummy, 8)
	await _wait(seconds)
	dummy.swing_held = false
	await _wait(0.25)


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await physics_frame


func _check(what: String, is_good: bool, detail := "") -> void:
	print("ok    " if is_good else "FAIL  ", what, "  ", detail)
	if not is_good:
		_failures += 1

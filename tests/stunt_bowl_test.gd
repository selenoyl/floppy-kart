extends SceneTree
## A kart through every loop, over the buses and up the wall, and what that is
## worth. Run: godot --headless --fixed-fps 60 --path . -s tests/stunt_bowl_test.gd

var _failures := 0
## Typed as little as possible: named here, the scripts load in an order that
## does not work.
var _bowl: Node3D
var _score: Node
var _shell: Script


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Script = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 0
	seed(4)
	_bowl = load("res://stunts/stunt_bowl.tscn").instantiate()
	root.add_child(_bowl)
	_score = _bowl.get_node("StuntScore")
	_shell = _bowl.shell.get_script()
	await physics_frame
	for wanted: Array in [["Big loop", 14.0], ["Double loop", 10.0], ["Corkscrew", 7.5]]:
		await _drive_through(wanted[0], wanted[1])
	await _jump_the_buses()
	await _go_up_the_wall()
	await _drift_about()
	_test_springs_and_pins()
	_bowl.free()
	settings.robots = 19
	await _test_opening()
	settings.robots = 5
	await _test_robots()
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


## The film before setting off. It must not go through anything, and nobody
## drives before it is over.
func _test_opening() -> void:
	_bowl = load("res://stunts/stunt_bowl.tscn").instantiate()
	_bowl.has_opening = true
	root.add_child(_bowl)
	var flight: Camera3D = _bowl.opening
	_check("the film has the view from the first frame", flight.current and _bowl.is_opening())
	await physics_frame
	var space := _bowl.get_world_3d().direct_space_state
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.35
	ball.collision_mask = 1
	var stuck := []
	for i in ceili(flight.seconds() * 30.0):
		ball.transform.origin = flight.place_at(i / 30.0)[0]
		if not space.intersect_shape(ball, 1).is_empty():
			stuck.append("%.1f s" % (i / 30.0))
	_check("it flies through nothing", stuck.is_empty(), str(stuck))
	var kart: RigidBody3D = _bowl.player.kart
	var start := kart.global_position
	Input.action_press("accelerate")
	var took := 0
	while _bowl.is_opening() and took < 1200:
		await physics_frame
		took += 1
	var is_line_full: bool = range(11, 20).all(func(slot: int) -> bool: return _bowl.all_karts()[slot].global_position.distance_to(_bowl.spot(slot)) < 2.0)
	var is_front_gone: bool = range(1, 10).all(func(slot: int) -> bool: return _bowl.all_karts()[slot].global_position.distance_to(_bowl.spot(slot)) > 2.0)
	_check("the front row is out driving, the back row waits", is_line_full and is_front_gone)
	_check("it ends by itself", absf(took / 60.0 - flight.seconds()) < 0.3, "%.1f s" % (took / 60.0))
	_check("nobody has moved until then", kart.global_position.distance_to(start) < 1.0 and _bowl.player.kart == kart, "%.2f m" % kart.global_position.distance_to(start))
	for i in 90:
		await physics_frame
	Input.action_release("accelerate")
	_check("then off it goes, with the usual view", kart.global_position.distance_to(start) > 5.0 and _bowl.get_node("FollowCamera").current and _bowl.get_node("HUD").visible and not is_instance_valid(flight))
	_bowl.free()
	_bowl = load("res://stunts/stunt_bowl.tscn").instantiate()
	_bowl.has_opening = true
	root.add_child(_bowl)
	for i in 40:
		await physics_frame
	var press := InputEventAction.new()
	press.action = "start_race"
	press.pressed = true
	root.push_input(press)
	for i in 3:
		await physics_frame
	_check("Enter skips it", not _bowl.is_opening())
	for i in 70:
		await physics_frame
	_check("and the usual view is back within a second or so", _bowl.get_node("FollowCamera").current)
	_bowl.free()


func _drive_through(called: String, height: float) -> void:
	var kart: RigidBody3D = _bowl.player.kart
	var stunt: RefCounted = _bowl.shell.stunts.filter(func(one: RefCounted) -> bool: return one.name == called)[0]
	var ahead: Vector3 = -stunt.frames[0].basis.z
	var from: Vector3 = stunt.frames[0].origin - ahead * 14.0
	_forget()
	kart.place_at(Vector3(from.x, 0.6, from.z), atan2(-ahead.x, -ahead.z))
	var highest := 0.0
	var next := 0
	for i in 480:
		while next < stunt.frames.size() - 1 and kart.global_position.distance_to(stunt.frames[next].origin) < 4.0:
			next += 1
		var here: Vector3 = kart.global_transform.affine_inverse() * stunt.frames[next].origin
		kart.steer = clampf(atan2(-here.x, -here.z) * 3.0, -1.0, 1.0)
		kart.throttle = 1.0
		await physics_frame
		highest = maxf(highest, kart.global_position.y)
		if called in _score.names and next >= stunt.frames.size() - 2:
			break
	_check("%s: all the way round, still in the kart" % called, highest > height and _bowl.player.kart == kart and called in _score.names, "%.1f m, %s" % [highest, _score.names])


func _jump_the_buses() -> void:
	var kart: RigidBody3D = _bowl.player.kart
	_forget()
	kart.place_at(Vector3(42, 0.6, 70), 0.0)
	for i in 300:
		_straight(kart, 1.0)
		await physics_frame
		if "Bus jump" in _score.names:
			break
	_check("the pad in front of the ramp is enough to clear the buses", "Bus jump" in _score.names and "Hoop" in _score.names, str(_score.names))
	var worth: int = _score.total()
	_check("two stunts in a row multiply", worth > _score.points * 2.0 - 10.0)
	var paid := [0]
	_score.banked.connect(func(points: int) -> void: paid[0] = points, CONNECT_ONE_SHOT)
	for i in 400:
		kart.throttle = 0.0
		kart.steer = 0.0
		await physics_frame
		if paid[0]:
			break
	_check("landing it for good pays out", paid[0] >= worth, "%d of %d" % [paid[0], worth])


func _go_up_the_wall() -> void:
	var kart: RigidBody3D = _bowl.player.kart
	_forget()
	kart.place_at(Vector3(30, 0.6, -35), -PI / 2.0)
	var is_on_deck := false
	for i in 420:
		kart.throttle = 1.0 if kart.global_position.x < 60.0 else 0.0
		kart.steer = 0.0
		await physics_frame
		is_on_deck = is_on_deck or kart.wheels_on_ground > 2 and kart.up.y > 0.9 and kart.global_position.y > _shell.deck_height() - 0.2
	_check("driving at a wall ends up on the deck above it", is_on_deck, str(kart.global_position))


## What a slide of each length is worth, without the ramps getting in the way.
func _drift_about() -> void:
	var kart: RigidBody3D = _bowl.player.kart
	var worth := []
	_score.set_physics_process(false)
	for seconds: float in [0.4, 1.5, 4.0]:
		_forget()
		for i in roundi(seconds * 60.0) + 40:
			kart.is_sliding = i < seconds * 60.0
			_score._watch_drift(kart, 1.0 / 60.0)
		worth.append(_score.points)
	_score.set_physics_process(true)
	_check("drifts count, but not the tiniest", worth[0] == 0.0 and worth[1] > 50.0, str(worth))
	_check("a longer one is worth more for each second", worth[2] / 4.0 > worth[1] / 1.5 * 1.3)


func _test_springs_and_pins() -> void:
	_check("ten pins, all standing", _bowl.pins.size() == 10 and _bowl.pins_down() == 0)
	_check("coins lie about", _bowl.coin_spots().size() > 100)
	var is_inside: bool = range(20).all(func(slot: int) -> bool: return _bowl.shell.outside_by(_bowl.spot(slot)) < -12.0)
	_check("room for twenty to start", is_inside)


func _test_robots() -> void:
	_bowl = load("res://stunts/stunt_bowl.tscn").instantiate()
	root.add_child(_bowl)
	var spots := {}
	var is_out := false
	for i in 60 * 25:
		await physics_frame
		for slot: int in _bowl._robots:
			var at: Vector3 = _bowl._robots[slot][1].torso.global_position
			spots[[slot, (at / 12.0).round()]] = true
			is_out = is_out or _bowl.shell.outside_by(at) > _shell.DECK_WIDTH + 2.0 or at.y < -1.0
	_check("robots get about", spots.size() > 5 * 8, str(spots.size()))
	_check("and stay in the bowl", not is_out)


func _straight(kart: RigidBody3D, throttle: float) -> void:
	kart.throttle = throttle
	kart.steer = clampf(angle_difference(kart.global_rotation.y, 0.0) * 2.0, -1.0, 1.0)


func _forget() -> void:
	_score.names.clear()
	_score.points = 0.0
	_bowl.player.kart.fix()
	_bowl.player.kart.stop_boosting()


func _check(what: String, passed: bool, detail := "") -> void:
	print("%s  %s%s" % ["ok  " if passed else "FAIL", what, "  (%s)" % detail if detail else ""])
	if not passed:
		_failures += 1

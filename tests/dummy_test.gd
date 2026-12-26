extends "res://tests/kart_test.gd"
## Walking, jumping, going limp, getting up, and getting in and out of karts.
## Run: godot --headless --fixed-fps 60 --path . -s tests/dummy_test.gd


func _init() -> void:
	_empty_box = false


func _test_kart(stats: Resource) -> void:
	await _test_in_and_out()
	await _test_stays_out_of_the_seat()
	await _test_looking()
	await _test_bail_out()
	await _test_wall(stats)
	await _test_run_over(stats)
	await _test_solid_kart()
	await _test_running_into_kart()
	await _test_limp_run_over()


func _test_in_and_out() -> void:
	await _restart(Vector3(0, 1, 10))
	_check("starts in the kart", _player.kart == _kart)
	var hip: Vector3 = _kart.to_local(_player.torso.global_position)
	_check("sits in the seat", hip.distance_to(_kart.stats.seat) < 0.5, str(hip.snappedf(0.01)))
	_press("interact")
	await _wait(0.25)
	_check("climbs out", _player.state == _player.State.GETTING_OUT and _player.torso.global_position.y > 0.9)
	await _wait(0.75)
	_check("gets out on foot", _player.kart == null and _player.state == _player.State.ON_FOOT and _player.is_on_floor())
	_press("interact")
	var last: Vector3 = _player.torso.global_position
	var biggest_step := 0.0
	for i in 60:
		await physics_frame
		biggest_step = maxf(biggest_step, last.distance_to(_player.torso.global_position))
		last = _player.torso.global_position
	_check("climbs back in smoothly", _player.state == _player.State.DRIVING and biggest_step < 0.15, "biggest step %.2f m" % biggest_step)


## Running into a parked kart stops you, but doesn't knock you over.
func _test_running_into_kart() -> void:
	await _restart(Vector3(0, 1, 10))
	var fell := false
	for i in 4:
		var turn := i * PI / 2.0
		_player.place_at(_kart.global_position + Vector3(0, -0.4, 4).rotated(Vector3.UP, turn), turn)
		await _wait(0.8)
		_box.get_node("FollowCamera").yaw = turn
		Input.action_press("move_forward")
		for j in 60:
			await physics_frame
			fell = fell or _player.state == _player.State.LIMP
		Input.action_release("move_forward")
	_check("running into a parked kart doesn't knock you over", not fell)


## The head follows the camera, and the body comes along when it has to.
func _test_looking() -> void:
	await _restart(Vector3(0, 1, 10))
	_player.item = 0
	_player.place_at(Vector3(5, 0.1, 10), 0.0)
	var camera: Node = _box.get_node("FollowCamera")
	camera.yaw = 0.0
	# The view takes a moment to glide over from the kart.
	await _wait(0.8)
	_player.global_rotation.y = 0.0
	var head: Node3D = _player.get_node("Parts/Head")
	camera.yaw = 0.7
	camera._pitch = 0.2
	await _wait(0.8)
	var way := -head.global_basis.z
	_check("the head turns to where you look", absf(atan2(-way.x, -way.z) - 0.7) < 0.1 and absf(_player.global_rotation.y) < 0.05, "%.2f, body %.2f" % [atan2(-way.x, -way.z), _player.global_rotation.y])
	_check("and up", way.y > 0.3, "%.2f" % way.y)
	camera.yaw = -2.6
	await _wait(1.2)
	way = -head.global_basis.z
	_check("the body comes along to look behind", absf(angle_difference(atan2(-way.x, -way.z), -2.6)) < 0.15 and absf(angle_difference(_player.global_rotation.y, -2.6)) < 1.2, "%.2f, body %.2f" % [atan2(-way.x, -way.z), _player.global_rotation.y])
	camera._pitch = -0.3
	camera.yaw = 0.0


## Floors it, brakes and drifts, checking the driver never sinks into the kart.
func _test_stays_out_of_the_seat() -> void:
	await _restart(Vector3(0, 1, 45))
	var deepest := 0.0
	for actions: Array in [["accelerate"], ["accelerate", "drift", "steer_left"], ["accelerate"], ["accelerate", "steer_right"], ["brake"]]:
		_release()
		for action in actions:
			Input.action_press(action)
		for i in 50:
			# Measured as drawn; mid-step, the driver is a tick behind the kart.
			await process_frame
			if _player.kart:
				deepest = maxf(deepest, maxf(_overlap(_player.torso), _overlap(_player.get_node("Parts/Head"))))
	_release()
	_check("driver stays in the kart", _player.kart == _kart)
	_check("head and body stay out of the seat", deepest < 0.03, "deepest %.2f m" % deepest)


## How far a round part pokes into the kart's back, sides or front.
func _overlap(part: Node3D) -> float:
	var shape: CollisionShape3D = part.get_node("Shape")
	var points: Array[Vector3] = [part.global_position]
	if shape.shape is CapsuleShape3D:
		points.append(part.to_global(Vector3(0, 0.12, 0)))
	var deepest := 0.0
	for solid: CollisionShape3D in _kart.shell.get_children():
		if not solid.shape is BoxShape3D or solid.name.contains("Floor") or solid.name.contains("Seat"):
			continue
		for point in points:
			var local := solid.global_transform.affine_inverse() * point
			var half: Vector3 = solid.shape.size * 0.5
			var gap := local.distance_to(local.clamp(-half, half))
			deepest = maxf(deepest, shape.shape.radius - gap)
	return deepest


func _test_bail_out() -> void:
	await _restart(Vector3(0, 1, 40))
	await _hold(["accelerate"], 1.5)
	_press("interact")
	await _wait(0.2)
	_check("bails out limp at speed", _player.kart == null and _player.state == _player.State.LIMP)
	await _check_gets_up("bailing out")
	await _wait(2.0)
	_check("empty kart rolls to a stop", _kart.linear_velocity.length() < 0.5)


func _test_wall(stats: Resource) -> void:
	await _restart(Vector3(0, 1, 10))
	await _wait(2.0)
	Input.action_press("accelerate")
	var ticks := 0
	while _player.kart and ticks < 360:
		await physics_frame
		ticks += 1
	_check("wall throws the driver out", _player.kart == null, "kart at z %.1f" % _kart.global_position.z)
	_release()
	await _check_gets_up("the wall", stats.top_speed * 1.6)


func _test_run_over(stats: Resource) -> void:
	var victim: Node = _box.get_node("People/Person0")
	victim.place_at(Vector3(0, 0.1, 10), 0.0)
	await _restart(Vector3(0, 1, 45))
	Input.action_press("accelerate")
	var speed := 0.0
	var ticks := 0
	while victim.state != victim.State.LIMP and ticks < 300:
		ticks += 1
		speed = _kart.linear_velocity.length()
		await physics_frame
	_check("launches a pedestrian", victim.state == victim.State.LIMP)
	await _wait(0.15)
	var after: float = _kart.linear_velocity.length()
	_check("driver stays in", _player.kart == _kart)
	_check("costs some speed", after < speed * 0.95 and after > speed * 0.4, "%.1f to %.1f m/s" % [speed, after])
	_release()
	await _check_gets_up("being run over", stats.top_speed * 1.8, victim)


## Drops people on a parked kart from all around and checks nothing sinks in.
func _test_solid_kart() -> void:
	await _restart(Vector3(0, 1, 10))
	_press("interact")
	await _wait(1.0)
	_player.place_at(Vector3(30, 0.1, 50), 0.0)
	var victim: Node = _box.get_node("People/Person0")
	var deepest := 0.0
	for i in 6:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0)
		victim.place_at(_kart.global_position + way * 2.6 + Vector3.UP * 0.3, 0.0)
		victim.go_limp(-way * 8.0 + Vector3.UP * 2.0)
		for tick in 80:
			await physics_frame
			if tick > 5:
				deepest = maxf(deepest, _depth_in_kart(victim))
	_check("bodies don't sink into karts", deepest < 0.12, "deepest %.2f m" % deepest)


## Drives over someone who is already down.
func _test_limp_run_over() -> void:
	var victim: Node = _box.get_node("People/Person0")
	victim.place_at(Vector3(0, 0.1, 5), 0.0)
	await _restart(Vector3(0, 1, 45))
	victim.go_limp(Vector3.ZERO)
	Input.action_press("accelerate")
	var launched := 0.0
	for i in 300:
		await physics_frame
		# Keeps them down until the kart arrives.
		victim.limp_held = _kart.global_position.z > 8.0
		if _kart.global_position.z < -5.0:
			break
		launched = maxf(launched, victim.torso.linear_velocity.length() if victim.state == victim.State.LIMP else 0.0)
	_check("launches someone already down", launched > 8.0, "%.1f m/s" % launched)
	_release()
	await _check_gets_up("a second hit", 60.0, victim)


## How far any part's centre line is inside the kart's solid shapes.
func _depth_in_kart(who: Node) -> float:
	var deepest := 0.0
	for part in who.get_node("Parts").get_children():
		for shape: CollisionShape3D in _kart.shell.get_children():
			if shape.shape is BoxShape3D:
				var local: Vector3 = (shape.global_transform.affine_inverse() * part.global_position).abs()
				var inside: Vector3 = shape.shape.size * 0.5 - local
				deepest = maxf(deepest, minf(inside.x, minf(inside.y, inside.z)))
	return deepest


## Watches a limp dummy for stretched joints, silly speeds and escapes, then
## checks it stands up again.
func _check_gets_up(after: String, speed_limit := 45.0, who: Node = _player) -> void:
	var fastest := 0.0
	var stretched_ticks := 0
	var longest_stretch := 0
	var highest := 0.0
	var ticks := 0
	while who.state != who.State.ON_FOOT and ticks < 600:
		await physics_frame
		ticks += 1
		highest = maxf(highest, who.torso.global_position.y)
		if who.state == who.State.LIMP:
			var head: Node3D = who.get_node("Parts/Head")
			var stretch := absf(head.global_position.distance_to(who.torso.to_global(Vector3(0, 0.32, 0))) - 0.19)
			stretched_ticks = stretched_ticks + 1 if stretch > 0.12 else 0
			longest_stretch = maxi(longest_stretch, stretched_ticks)
			for part in who.get_node("Parts").get_children():
				fastest = maxf(fastest, part.linear_velocity.length())
	_check("gets up after " + after, who.state == who.State.ON_FOOT and who.global_basis.y.y > 0.99,
			"%.1f s, up to %.1f m high" % [ticks / 60.0, highest])
	_check("body holds together", fastest < speed_limit and longest_stretch < 4, "fastest part %.1f m/s, neck stretched for %d ticks" % [fastest, longest_stretch])
	var at: Vector3 = who.global_position
	_check("still in the box", absf(at.x) < 60.0 and absf(at.z) < 60.0 and at.y > -0.5, str(at.snappedf(0.1)))


func _test_once() -> void:
	await _test_people_are_solid()
	_player.place_at(Vector3(-32, 0.1, 30), 0.0)
	_box.get_node("FollowCamera").yaw = 0.0
	await _wait(0.3)
	var from: Vector3 = _player.global_position
	Input.action_press("move_forward")
	await _wait(2.0)
	Input.action_release("move_forward")
	var moved: Vector3 = _player.global_position - from
	_check("runs away from the camera", moved.z < -10.0 and absf(moved.x) < 0.5, str(moved.snappedf(0.1)))
	await _wait(0.6)
	_check("stops", _player.velocity.length() < 0.1)
	_press("jump")
	var highest := 0.0
	for i in 60:
		await physics_frame
		highest = maxf(highest, _player.global_position.y)
	_check("jumps", highest > 1.0 and _player.is_on_floor(), "%.2f m" % highest)
	_player.place_at(Vector3(-20, 9, 10), 0.0)
	await _wait(1.3)
	_check("long fall knocks it down", _player.state == _player.State.LIMP)
	await _check_gets_up("a long fall")


func _test_people_are_solid() -> void:
	var person: Node = _box.get_node("People/Person1")
	person.place_at(Vector3(-20, 0.1, 25), 0.0)
	_player.place_at(Vector3(-20, 0.1, 28), 0.0)
	_box.get_node("FollowCamera").yaw = 0.0
	await _wait(0.3)
	Input.action_press("move_forward")
	var closest := 99.0
	for i in 60:
		await physics_frame
		closest = minf(closest, _player.global_position.distance_to(person.global_position))
	Input.action_release("move_forward")
	_check("can't walk through people", closest > 0.45, "closest %.2f m" % closest)
	_check("shoves them a little", person.global_position.z < 24.9, "moved %.1f m" % (25.0 - person.global_position.z))
	person.place_at(Vector3(-20, 0.1, 25), 0.0)
	_player.place_at(Vector3(-20, 0.1, 27.5), 0.0)
	await _wait(0.2)
	_player.go_limp(Vector3(0, 2, -12))
	await _wait(0.8)
	_check("flying bodies bowl people over", person.state == person.State.LIMP)
	person.place_at(Vector3(-40, 0.1, 45), 0.0)
	await _test_leaving_the_world()
	await _test_flop()
	await _test_no_steering_while_limp()
	await _test_carry_and_throw(person)
	await _test_hang_on()


func _test_leaving_the_world() -> void:
	_player.place_at(Vector3(75, 1, 0), 0.0)
	await _wait(0.2)
	_player.go_limp(Vector3(5, 3, 0))
	await _wait(2.5)
	var at: Vector3 = _player.global_position
	_check("comes back after falling out of the world", absf(at.x) < 60.0 and at.y > -0.5 and _player.state == _player.State.ON_FOOT, str(at.snappedf(0.1)))


func _test_flop() -> void:
	_player.place_at(Vector3(-20, 0.1, 40), 0.0)
	await _wait(0.2)
	Input.action_press("move_forward")
	await _wait(0.7)
	_press("jump")
	await _wait(0.1)
	Input.action_press("go_limp")
	_press("go_limp")
	await _wait(0.1)
	_check("flops with its momentum", _player.state == _player.State.LIMP and _player.torso.linear_velocity.z < -4.0,
			"%.1f m/s" % _player.torso.linear_velocity.length())
	Input.action_release("move_forward")
	await _wait(3.0)
	_check("stays limp while held", _player.state == _player.State.LIMP)
	Input.action_release("go_limp")
	await _wait(1.2)
	_check("gets up on release", _player.state == _player.State.ON_FOOT)


func _test_no_steering_while_limp() -> void:
	_player.place_at(Vector3(0, 0.1, 30), 0.0)
	await _wait(0.3)
	_player.go_limp(Vector3.ZERO)
	_player._limp_seconds = 6.0
	await _wait(3.0)
	var start: Vector3 = _player.torso.global_position
	Input.action_press("move_forward")
	var most := 0.0
	for i in 90:
		await physics_frame
		if _player.state != _player.State.LIMP:
			break
		most = maxf(most, (_player.torso.global_position - start).slide(Vector3.UP).length())
	Input.action_release("move_forward")
	_check("a limp body can't be steered", most < 0.1, "slid %.2f m" % most)
	await _wait(1.5)


func _test_carry_and_throw(person: Node) -> void:
	var cone: RigidBody3D = _box.get_node("Cones/Slalom0")
	for thing: Node3D in [cone, person]:
		var what := "a cone" if thing == cone else "a person"
		_player.place_at(Vector3(-20, 0.1, 40), 0.0)
		if thing == cone:
			cone.global_position = Vector3(-20, 0.1, 39.2)
		else:
			person.place_at(Vector3(-20, 0.1, 39.2), 0.0)
		await _wait(0.2)
		Input.action_press("grab")
		# People take longer.
		await _wait(0.8 if thing == cone else 2.0)
		var body: RigidBody3D = cone if thing == cone else person.torso
		_check("picks up " + what, _player.held == body and body.global_position.y > 1.4, "%.1f m up" % body.global_position.y)
		Input.action_press("move_forward")
		await _wait(1.0)
		_check("carries " + what, _player.held == body and body.global_position.distance_to(_player.global_position) < 2.5
				and _player.velocity.length() > 3.0, "%.1f m/s" % _player.velocity.length())
		Input.action_release("move_forward")
		var from: Vector3 = _player.global_position
		if thing == person:
			# No need to keep the button down while carrying.
			Input.action_release("grab")
			await _wait(1.5)
			_check("keeps hold of " + what, _player.held == body)
		_press("use_item")
		await _wait(1.0)
		_check("throws " + what, _player.held == null and body.global_position.z < from.z - 5.0, "%.1f m" % (from.z - body.global_position.z))
		Input.action_release("grab")
	_cone_to_drop()
	await _wait(0.2)
	Input.action_press("grab")
	await _wait(0.4)
	Input.action_release("grab")
	await _wait(0.3)
	_check("picks up with a quick press", _player.held != null)
	Input.action_press("grab")
	await _wait(0.6)
	_check("a second press drops it", _player.held == null)
	Input.action_release("grab")


func _cone_to_drop() -> void:
	var cone: Node3D = _box.get_node("Cones/Slalom0")
	_player.place_at(Vector3(-40, 0.1, 50), 0.0)
	cone.linear_velocity = Vector3.ZERO
	cone.global_transform = Transform3D(Basis(), Vector3(-40, 0.1, 49.2))


func _test_hang_on() -> void:
	_kart.stats = _box.garage[0]
	_kart.place_at(Vector3(0, 1, 45), 0.0)
	await _wait(1.0)
	_player.place_at(Vector3(0, 0.1, 47), 0.0)
	await _wait(0.2)
	Input.action_press("grab")
	await _wait(0.3)
	_check("grabs a kart", _player.hanging_on == _kart)
	_kart.throttle = 1.0
	await _wait(2.0)
	_check("gets dragged along", _player.hanging_on == _kart and _player.torso.global_position.distance_to(_kart.global_position) < 3.0,
			"kart at %.1f m/s" % _kart.linear_velocity.length())
	_check("slows the kart but doesn't stop it", _kart.linear_velocity.length() > 12.0)
	_kart.throttle = 0.0
	Input.action_release("grab")
	await _check_gets_up("letting go")

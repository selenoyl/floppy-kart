extends "res://tests/kart_test.gd"
## Crumple Mine: the drop and the whoopee cushion, carts, stamps, belts, the
## bridge on the rails, the power cut, and a lap with a full grid.
## Run: godot --headless --fixed-fps 60 --path . -s tests/mine_test.gd
## With "-- drop", "-- things", "-- lap" or "-- race" it only does that part.

const Autopilot := preload("res://tests/autopilot.gd")
const DRIVING := 2
const LIMP := 4
const RACING := 2

var _road: Node
var _race: Node
var _drop: Node


func _run() -> void:
	seed(7)
	var only := OS.get_cmdline_user_args()
	if only != PackedStringArray(["race"]):
		await _open(false)
		for person in _box.crowd.people:
			person.process_mode = Node.PROCESS_MODE_DISABLED
		if only.is_empty() or "drop" in only:
			_test_shape()
			for stats: Resource in _box.garage:
				_kart.stats = stats
				for side: float in [0.0, 6.0]:
					await _test_drop(stats.resource_path.get_file(), 1.0, side, 0)
			_kart.stats = _box.garage[1]
			await _test_drop("with two wheels off", 0.7, -6.0, 2)
			await _test_drop("very slow", 0.25, 0.0, 0)
			await _test_drop("slow at the edge", 0.3, 8.5, 0)
			await _test_many_drops()
			await _test_on_foot()
			await _test_cheating()
			await _test_overboard()
		if only.is_empty() or "things" in only:
			_kart.stats = _box.garage[0]
			await _test_carts()
			await _test_stamps()
			await _test_belts()
			await _test_bridge()
			await _test_blackout()
		if only.is_empty() or "lap" in only:
			_kart.stats = _box.garage[0]
			await _test_lap()
		_box.free()
		await _wait(0.5)
	if only.is_empty() or "race" in only:
		await _open(true)
		await _test_race()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _open(has_robots: bool) -> void:
	_box = load("res://mine/mine_track.tscn").instantiate()
	_box.has_robots = has_robots
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_race = _box.get_node("Race")
	_race.tour_seconds = 0.0
	_drop = _box.get_node("Shaft")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart


func _test_shape() -> void:
	var length: float = _road.length
	_check("about as long as the others", length > 2000.0 and length < 2600.0, "%.0f m" % length)
	var farthest := 0.0
	var steepest := 0.0
	var tightest := INF
	var blocked := []
	var crossed := []
	var space: PhysicsDirectSpaceState3D = _box.get_world_3d().direct_space_state
	var distance := 0.0
	while distance < length:
		var here: Transform3D = _road.place_on(distance)
		if distance < _road.jump_from - 6.0 or distance > _road.jump_to + 6.0:
			var ahead: Transform3D = _road.place_on(distance + 5.0)
			farthest = maxf(farthest, maxf(absf(here.origin.x), absf(here.origin.z)))
			steepest = maxf(steepest, absf(ahead.origin.y - here.origin.y) / 5.0)
			tightest = minf(tightest, 5.0 / maxf((-here.basis.z).angle_to(-ahead.basis.z), 0.001))
			# Nothing but air where karts and their camera go.
			for side: float in [-6.0, 0.0, 6.0]:
				var from: Vector3 = _road.place_on(distance, side, 1.2).origin
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, _road.place_on(distance + 5.0, side, 1.2).origin, 1))
				if hit and not str(hit.collider.name).begins_with("Ramp"):
					blocked.append("%s at %.0f" % [hit.collider.name, distance])
				hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 4.0, 1))
				if hit:
					crossed.append("%s at %.0f" % [hit.collider.name, distance])
		distance += 5.0
	_check("stays within reach", farthest < 310.0, "%.0f m out" % farthest)
	_check("is not too steep", steepest < 0.12, "%.1f%%" % (steepest * 100.0))
	_check("has no bend too tight", tightest > 24.0, "%.0f m" % tightest)
	_check("nothing stands in the road", blocked.is_empty(), str(blocked.slice(0, 8)))
	_check("nothing hangs low over it", crossed.is_empty(), str(crossed.slice(0, 8)))


## Starts a race of one, who has got as far as that.
func _start_at(part: int) -> void:
	_race.start([_box._racer(1, 0, _player)] as Array[Race.Racer])
	_race._go_to(RACING)
	_race.racer_for(_player).part = part


func _put(distance: float, side: float) -> void:
	var place: Transform3D = _road.place_on(distance, side, 0.6)
	await _put_at(place.origin, place.basis.get_euler().y)


func _put_at(point: Vector3, yaw: float) -> void:
	if _player.kart != _kart:
		_player.place_at(point + Vector3.UP * 3.0, 0.0)
	_kart.fix()
	_kart.place_at(point, yaw)
	if _player.kart != _kart:
		_player.get_in(_kart)
	_player.set_process(false)
	await _wait(0.4)


func _part_at(distance: float) -> int:
	return floori(distance / _road.length * Race.PARTS)


func _test_drop(what: String, throttle: float, side: float, wheels_off: int) -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	var before: float = feats.counts.get("shafts", 0.0)
	_start_at(_part_at(_road.jump_from - 60.0))
	await _put(_road.jump_from - (60.0 if throttle > 0.5 else 16.0), side)
	for i in wheels_off:
		_kart.pop_wheel()
	var top: float = _road.place_on(_road.jump_from).origin.y
	var left_at := -1
	var down_at := -1
	var fastest := 0.0
	var turned := 0.0
	for i in 60 * 22:
		var distance: float = _road.distance_along(_kart.global_position)
		_kart.steer = clampf(_road.turn_needed(_kart, side) * 2.5, -1.0, 1.0) if _kart.is_on_ground() else 0.0
		_kart.throttle = throttle
		await physics_frame
		fastest = maxf(fastest, -_kart.linear_velocity.y)
		turned = maxf(turned, 1.0 - _kart.global_basis.y.y)
		if left_at < 0 and _kart.global_position.y < top - 2.0:
			left_at = i
		if left_at >= 0 and _kart.wheels_on_ground > 1 and _road.has_on_it(_kart.global_position) and distance > _road.jump_to:
			down_at = i
			break
	var name := "the drop, %s, %.0f m to the side" % [what, side]
	var landed: float = _road.distance_along(_kart.global_position) - _road.jump_to
	_check(name, down_at >= 0 and landed < 45.0, "%.1f s in the air, up to %.0f m/s, lands %.0f m along" % [(down_at - left_at) / 60.0, fastest, landed] if down_at >= 0 else "is at %s" % _kart.global_position)
	_check("  tumbling on the way", turned > 1.2, "%.1f" % turned)
	for i in 90:
		_kart.steer = clampf(_road.turn_needed(_kart, 0.0) * 2.5, -1.0, 1.0)
		_kart.throttle = 1.0
		await physics_frame
	_check("  and drives on", _player.state == DRIVING and _kart.global_basis.y.y > 0.7 and _road.has_on_it(_kart.global_position) and _kart.linear_velocity.length() > 8.0, "%.0f m/s, state %d, up %.1f, at %s" % [_kart.linear_velocity.length(), _player.state, _kart.global_basis.y.y, _kart.global_position.snappedf(0.1)])
	_check("  and it counts", feats.counts.get("shafts", 0.0) == before + 1.0)


## Over the edge every which way, to see that hardly anyone gets hurt.
func _test_many_drops() -> void:
	var thrown := 0
	var lost := 0
	for i in 40:
		_kart.stats = _box.garage[i % 3]
		_start_at(_part_at(_road.jump_from - 30.0))
		await _put(_road.jump_from - 14.0, randf_range(-9.0, 9.0))
		var way: Transform3D = _road.place_on(_road.jump_from - 10.0)
		_kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -way.basis.z * randf_range(6.0, 34.0) + way.basis.x * randf_range(-3.0, 3.0))
		_kart.angular_velocity = Vector3(0.0, randf_range(-2.0, 2.0), 0.0)
		_kart.throttle = 1.0
		_kart.steer = 0.0
		for j in 60 * 9:
			_kart.throttle = 1.0
			await physics_frame
			if _kart.wheels_on_ground > 1 and _kart.global_position.z > 60.0 and _kart.global_position.y < 5.0:
				break
		await _wait(0.8)
		thrown += int(_player.state != DRIVING)
		var is_lost: bool = not _road.has_on_it(_kart.global_position) or _kart.global_position.z < 60.0 or _kart.global_basis.y.y < 0.7
		lost += int(is_lost)
		if is_lost:
			print("       at %s, up %.1f, %.1f m/s" % [_kart.global_position.snappedf(0.1), _kart.global_basis.y.y, _kart.linear_velocity.length()])
	_check("forty drops at random, all of them make it", lost == 0, "%d didn't" % lost)
	_check("  and hardly anyone is thrown out", thrown <= 2, "%d were" % thrown)


func _test_on_foot() -> void:
	_start_at(_part_at(_road.jump_from - 30.0))
	var place: Transform3D = _road.place_on(_road.jump_from - 3.0, 0.0, 0.3)
	_player.place_at(place.origin, place.basis.get_euler().y)
	_player.set_process(false)
	var is_down := false
	for i in 60 * 16:
		_player.move_input = -place.basis.z if i < 60 else Vector3.ZERO
		await physics_frame
		is_down = _player.torso.global_position.y < 3.5 and _road.has_on_it(_player.torso.global_position) and _road.distance_along(_player.torso.global_position) > _road.jump_to
		if is_down:
			break
	_check("the drop on foot", is_down, "at %s" % _player.torso.global_position.snappedf(0.1))
	await _wait(4.0)
	_check("  and gets up", _player.state != LIMP, "state %d" % _player.state)


## Off the bridge or a trestle, straight onto the cushion.
func _test_cheating() -> void:
	_start_at(_part_at(470.0))
	_race.racer_for(_player).progress = 470.0 / _road.length
	await _put_at(Vector3(2.0, 30.0, 4.0), 0.0)
	var farthest := 0.0
	for i in 60 * 8:
		await physics_frame
		var distance: float = _road.distance_along(_kart.global_position)
		if _road.has_on_it(_kart.global_position):
			farthest = distance
			if i > 60:
				break
	_check("falling in early gets you nowhere", farthest > 380.0 and farthest < 520.0, "back at %.0f m" % farthest)
	_check("  and still in the kart", _player.state == DRIVING)


## Off the side of a trestle.
func _test_overboard() -> void:
	for spot: Array in [[560.0, -16.0], [1500.0, -17.0], [1650.0, 18.0], [900.0, 26.0], [1900.0, 24.0], [2090.0, 14.0]]:
		_start_at(_part_at(spot[0]))
		_race.racer_for(_player).progress = spot[0] / _road.length
		var place: Transform3D = _road.place_on(spot[0], spot[1], 1.0)
		await _put_at(place.origin, place.basis.get_euler().y)
		var is_back := false
		var seconds := 0.0
		for i in 60 * 14:
			await physics_frame
			seconds += 1.0 / 60.0
			if _road.has_on_it(_kart.global_position) and _kart.is_on_ground():
				is_back = true
				break
		var distance: float = _road.distance_along(_kart.global_position)
		_check("off the road at %.0f, %.0f to the side" % spot, is_back and distance < spot[0] + 60.0 and distance > spot[0] - 130.0, "after %.1f s at %.0f m, %s" % [seconds, distance, _kart.global_position.snappedf(1.0)])


func _test_carts() -> void:
	for crossing: float in [709.0, 460.5, 1000.0]:
		_start_at(_part_at(crossing))
		await _put(crossing, 0.0)
		var start: Vector3 = _kart.global_position
		var top := 0.0
		for i in 60 * 14:
			await physics_frame
			top = maxf(top, _kart.linear_velocity.length())
			if _kart.global_position.distance_to(start) > 5.0:
				break
		_check("a cart hits a kart parked on the rails at %.0f" % crossing, top > 8.0, "%.0f m/s" % top)
		await _wait(2.0)


func _test_stamps() -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	var stamps: Node3D = _box.get_node("Stamps")
	var before: float = feats.counts.get("stamped", 0.0)
	_start_at(_part_at(884.0))
	await _put(_road.distance_along(stamps.global_position), 0.0)
	await _wait(5.0)
	_check("the stamps flatten whoever parks there", feats.counts.get("stamped", 0.0) > before)
	var lowest := INF
	var highest := 0.0
	for i in 300:
		lowest = minf(lowest, stamps.height_at(1, i / 60.0))
		highest = maxf(highest, stamps.height_at(1, i / 60.0))
	_check("and go right up again", lowest < 0.1 and highest > 5.0, "%.1f to %.1f m" % [lowest, highest])


func _test_belts() -> void:
	for belt: Node in _box.get_node("Belts").get_children():
		_start_at(_part_at(belt.from))
		var from: float = lerpf(belt.from, belt.to, 0.3 if belt.speed > 0.0 else 0.7)
		await _put(from, belt.side)
		_kart.throttle = 0.0
		_kart.steer = 0.0
		var began: float = _road.distance_along(_kart.global_position)
		await _wait(1.0)
		var moved: float = _road.distance_along(_kart.global_position) - began
		_check("%s carries karts along" % belt.name, moved * belt.speed > 0.0 and absf(moved) > 4.0, "%.1f m in a second" % moved)


## The shortcut: over the shaft on the rails, against the carts.
func _test_bridge() -> void:
	var feats: GDScript = load("res://feats/feats.gd")
	var before: float = feats.counts.get("rail_rides", 0.0)
	var carts: Node = _box.get_node("Runaways")
	_start_at(_part_at(455.0))
	var points: PackedVector3Array = carts.points
	var way := (points[2] - points[3]).normalized()
	# Without the carts, to see that the road itself will do.
	carts.set_physics_process(false)
	await _put_at(points[3] - way * 1.0 + Vector3.UP, atan2(-way.x, -way.z))
	var lowest := INF
	var is_over := false
	for i in 60 * 14:
		var side: float = (_kart.global_position - points[3]).dot(way.cross(Vector3.UP).normalized())
		var nose: float = way.signed_angle_to((-_kart.global_basis.z).slide(Vector3.UP), Vector3.UP)
		_kart.steer = clampf(side * 0.2 - nose * 2.0, -1.0, 1.0)
		_kart.throttle = 0.8
		await physics_frame
		lowest = minf(lowest, _kart.global_position.y)
		if _road.has_on_it(_kart.global_position) and _road.distance_along(_kart.global_position) > 680.0:
			is_over = true
			break
	carts.set_physics_process(true)
	_check("the rails over the shaft are a shortcut", is_over, "at %s, lowest %.0f" % [_kart.global_position.snappedf(1.0), lowest])
	_check("  and it counts", feats.counts.get("rail_rides", 0.0) == before + 1.0)


func _test_blackout() -> void:
	_start_at(_part_at(1500.0))
	await _put(1500.0, 0.0)
	var malfunctions: GDScript = load("res://levels/malfunction.gd")
	malfunctions.start(_box)
	var malfunction: Node = _box.get_node("Malfunction")
	var hit := 0
	var darkest := 1.0
	var is_moving := false
	for i in 60 * 13 - 30:
		await physics_frame
		darkest = minf(darkest, _box.power)
		var speed: float = _kart.linear_velocity.length()
		if speed > 6.0 and not is_moving:
			hit += 1
		is_moving = speed > 3.0
	_check("in a power cut it gets dark", darkest < 0.05, "%.2f" % darkest)
	_check("and loose carts hit a parked kart", hit > 0, "%d times" % hit)
	await _wait(2.0)
	_check("and then it is over", not is_instance_valid(malfunction) and _box.power == 1.0, "%.2f" % _box.power)


## Somebody alone, who drives well and hits nothing on purpose.
func _test_lap() -> void:
	_start_at(0)
	await _put(5.0, 0.0)
	var ticks := 0
	var was := 0
	var line := []
	var last := 0
	while ticks < 60 * 200:
		if _player.kart != _kart and _player.state != LIMP:
			_player.get_in(_kart)
		Autopilot.drive(_kart, _road)
		_kart.throttle = 1.0
		_kart.steer = clampf(_road.turn_needed(_kart, 0.0) * 2.5, -1.0, 1.0) if _kart.is_on_ground() else 0.0
		await physics_frame
		ticks += 1
		var part := floori(_road.distance_along(_kart.global_position) / 100.0)
		if part > was and part - was < 4:
			line.append("%d: %.1f" % [was * 100, (ticks - last) / 60.0])
			last = ticks
			was = part
		# Without robots their empty karts still stand on the grid.
		if was >= 24 and _road.distance_along(_kart.global_position) > 2440.0:
			break
	_check("a lap alone takes about a minute and a half", ticks < 60 * 115 and ticks > 60 * 75, "%.1f s, ends at %.0f after %d00, %s" % [ticks / 60.0, _road.distance_along(_kart.global_position), was, line.slice(-6)])


func _racers() -> Array:
	return _race.racers.map(func(racer: Object) -> Node: return racer.dummy)


## Seven robots and nobody else worth mentioning.
func _test_race() -> void:
	_race.laps = 1
	_box._start_race()
	await _wait(3.5)
	var ticks := 0
	var spent := 0.0
	var lost := {}
	var worst := {}
	var stuck_at := {}
	var falls := 0
	var fell_at := []
	var was_limp := {}
	var over := {}
	var slow := {}
	while _race.phase <= RACING and ticks < 60 * 240:
		var began := Time.get_ticks_usec()
		await physics_frame
		spent += (Time.get_ticks_usec() - began) / 1000.0
		ticks += 1
		for dummy: Node in _racers():
			if dummy == _player:
				continue
			if dummy.state == LIMP and not was_limp.get(dummy, false):
				fell_at.append(roundi(_road.distance_along(dummy.torso.global_position)))
			var part := floori(_road.distance_along(dummy.torso.global_position) / 100.0) * 100
			slow[part] = slow.get(part, 0.0) + 1.0 / 60.0 / 7.0
			falls += int(dummy.state == LIMP and not was_limp.get(dummy, false))
			was_limp[dummy] = dummy.state == LIMP
			var at: Vector3 = dummy.torso.global_position
			if at.y < 95.0 and at.y > 20.0 and _drop.is_busy_with(dummy.kart if dummy.kart else dummy):
				over[dummy] = true
			lost[dummy] = 0 if _road.has_on_it(at) or _drop.is_busy_with(dummy.kart if dummy.kart else dummy) else lost.get(dummy, 0) + 1
			if lost[dummy] > worst.get(dummy, 0):
				worst[dummy] = lost[dummy]
				stuck_at[dummy] = "%s at %.0f" % [at.snappedf(1.0), _road.distance_along(at)]
	var times: Array = _race.racers.map(func(racer: Object) -> String: return "%s %.1f" % [racer.dummy.name, racer.finished_at])
	var robots: Array = _race.racers.filter(func(racer: Object) -> bool: return racer.dummy != _player)
	_check("robots get round", robots.size() == 7 and robots.all(func(racer: Object) -> bool: return racer.finished_at > 0.0), str(times))
	_check("in a decent time", robots.all(func(racer: Object) -> bool: return racer.finished_at < 170.0))
	_check("all of them down the shaft", over.size() == 7, "%d" % over.size())
	var long: Array = worst.keys().filter(func(who: Node) -> bool: return worst[who] > 60 * 12)
	_check("nobody is off the road for long", long.is_empty(), str(long.map(func(who: Node) -> String: return "%s %.0f s, %s" % [who.name, worst[who] / 60.0, stuck_at[who]])))
	_check("not too many fall out", falls < 60, "%d falls, at %s" % [falls, fell_at])
	print("       seconds in each 100 m: ", slow.keys().map(func(part: int) -> String: return "%d: %.1f" % [part, slow[part]]))
	_check("fast enough", spent / ticks < 14.0, "%.1f ms a step" % (spent / ticks))

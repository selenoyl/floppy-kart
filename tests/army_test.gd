extends "res://tests/kart_test.gd"
## Camp Crumple: humvees, tanks, guns, fuel barrels and mortars.
## Run: godot --headless --fixed-fps 60 --path . -s tests/army_test.gd

const RACING := 2
const LIMP := 4
const DRIVING := 2
const Autopilot := preload("res://tests/autopilot.gd")

var _road: Node
var _items: Node
var _victim: Node
var _other: Node


func _run() -> void:
	seed(5)
	_box = load("res://army/army_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_road = _box.get_node("Road")
	_items = _box.items
	_player = _box.get_node("Player")
	await _wait(1.0)
	_kart = _player.kart
	for person in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	# Somebody to shoot at, who isn't a robot.
	_victim = load("res://dummies/dummy.tscn").instantiate()
	_box.add_child(_victim)
	_other = _box._karts[1]
	_player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	_player.follows_aim = true
	_test_parking()
	for vehicle: Node in [_vehicle("humvee"), _vehicle("tank")]:
		await _test_vehicle(vehicle)
	await _test_guns()
	await _test_barrels()
	await _test_mortars()
	await _test_jump()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _vehicle(kind: String) -> Node:
	return _box._vehicles.filter(func(kart: Node) -> bool: return kart.stats.resource_path.contains(kind))[0]


func _test_parking() -> void:
	var is_upright: bool = _box._vehicles.all(func(kart: Node) -> bool: return kart.global_basis.y.y > 0.9 and kart.wheels_on_ground == 4)
	_check("humvees and tanks stand on their wheels in their spots", is_upright and _box._vehicles.size() == 11)


## Puts the victim in a kart on the road, some way ahead of a spot on it.
func _set_up(distance: float, gap: float) -> void:
	_items.clear()
	var place: Transform3D = _road.place_on(distance + gap, 0.0, 0.6)
	_victim.place_at(place.origin + Vector3.UP * 2.0, 0.0)
	_other.place_at(place.origin, place.basis.get_euler().y + PI / 2.0)
	_other.fix()
	_victim.get_in(_other)
	await _wait(3.5)


func _aim_at(point: Vector3) -> void:
	var aiming: GDScript = load("res://items/aiming.gd")
	for i in 3:
		_player.aim = (point - aiming.eye(_player)).normalized() if _player.aim.length() > 0.1 else point - _player.global_position


func _test_vehicle(vehicle: Node) -> void:
	var name_: String = vehicle.stats.display_name
	await _set_up(20.0, 34.0)
	var place: Transform3D = _road.place_on(20.0, 0.0, 1.0)
	vehicle.place_at(place.origin, place.basis.get_euler().y)
	_player.place_at(place.origin + place.basis.x * 2.9, 0.0)
	await _wait(0.5)
	_player.interact()
	await _wait(1.2)
	_check("walks up to a %s and gets in" % name_, _player.state == DRIVING and _player.kart == vehicle)
	var shots := 0
	_player.swing_held = true
	while _victim.state == DRIVING and shots < 60 * 8:
		_aim_at(_victim.torso.global_position)
		await physics_frame
		shots += 1
	_player.swing_held = false
	print("   %s threw them out after %.1f s" % [name_, shots / 60.0])
	_check("its gun throws a driver out", _victim.state == LIMP or _victim.kart == null)
	# Off the road through a gap in the wall, and across the field.
	place = _road.place_on(80.0, 0.0, 1.0)
	vehicle.place_at(place.origin, place.basis.get_euler().y + 0.9)
	vehicle.throttle = 1.0
	var fastest := 0.0
	# Tanks take their time.
	for i in 60 * (4 if name_ == "Tank" else 2):
		await physics_frame
		fastest = maxf(fastest, vehicle.linear_velocity.length())
	vehicle.throttle = 0.0
	var off: float = (_road.place_on(_road.distance_along(vehicle.global_position)).affine_inverse() * vehicle.global_position).x
	print("   %s: %.1f m/s, %.1f m off the road, tilt %.2f" % [name_, fastest, off, vehicle.global_basis.y.y])
	_check("drives off the road onto the grass", off < -12.0 and vehicle.global_basis.y.y > 0.8)
	_player.place_at(_road.place_on(20.0, 0.0, 0.2).origin, 0.0)


func _test_guns() -> void:
	var item: Dictionary = load("res://items/item.gd").get_script_constant_map().Kind
	for test: Array in [[item.SNIPER, 110.0, 4.0], [item.RIFLE, 25.0, 7.0], [item.BAZOOKA, 30.0, 4.0]]:
		await _set_up(20.0, test[1])
		var place: Transform3D = _road.place_on(20.0, 0.0, 0.2)
		_player.place_at(place.origin, place.basis.get_euler().y)
		_player.item = test[0]
		_player.grab_held = true
		await _wait(0.3)
		var frames := 0
		while _victim.state == DRIVING and frames < test[2] * 60:
			_aim_at(_victim.torso.global_position + Vector3.UP * 0.2)
			_player.swing_held = true
			if frames % 90 == 10:
				_items.use(_player)
			await physics_frame
			frames += 1
			if _player.item == 0:
				_player.item = test[0]
		_player.swing_held = false
		_player.grab_held = false
		print("   gun %d threw them out after %.1f s" % [test[0], frames / 60.0])
		_check("gun %d gets a driver out of a kart at %d m" % [test[0], test[1]], _victim.state == LIMP)
		_player.item = 0


func _test_barrels() -> void:
	var barrels: Array = _box.get_node("Props").get_children().filter(func(prop: Node) -> bool: return prop.has_method("go_off"))
	var first: Node3D = barrels[0]
	var home := first.global_position
	first.go_off(null)
	await _wait(1.0)
	var gone := barrels.filter(func(barrel: Node3D) -> bool: return barrel.global_position.y < -20.0).size()
	_check("a fuel barrel sets off the ones next to it (%d)" % gone, gone == 3)
	await _wait(26.0)
	_check("and later there is a new one", first.global_position.distance_to(home) < 0.6)


func _test_mortars() -> void:
	_items.clear()
	var barrage: Node = _box.get_node("Barrage")
	_box._race.phase = 0
	var place: Transform3D = _road.place_on(_road.length * 20.5 / 64.0, 0.0, 0.6)
	_kart = _box._karts[0]
	var hits := [0]
	var event: Dictionary = load("res://items/items.gd").get_script_constant_map().Event
	_items.child_entered_tree.connect(func(node: Node) -> void: hits[0] += int(node.scene_file_path.contains("effect")))
	_kart.place_at(place.origin, 0.0)
	barrage.hunt(9.0)
	await _wait(11.0)
	print("   %d shells went off" % hits[0])
	_check("a drill drops shells", hits[0] > 1)


func _test_jump() -> void:
	for vehicle: Node in [_vehicle("tank"), _vehicle("humvee"), _box._karts[2]]:
		_player.place_at(_road.place_on(20.0, 0.0, 0.2).origin, 0.0)
		_kart = vehicle
		var place: Transform3D = _road.place_on(1100.0, 0.0, 1.0)
		vehicle.place_at(place.origin, place.basis.get_euler().y)
		_player.get_in(vehicle)
		var lowest := INF
		for i in 60 * 18:
			vehicle.throttle = 1.0
			vehicle.steer = clampf(_road.turn_needed(vehicle, 0.0) * 2.5, -1.0, 1.0)
			await physics_frame
			var along: float = _road.distance_along(vehicle.global_position)
			if along > 1170.0 and along < 1215.0:
				lowest = minf(lowest, vehicle.global_position.y)
			if along > 1230.0:
				break
		print("   %s: lowest %.1f m" % [vehicle.stats.display_name, lowest])
		_check("a %s clears the broken bridge" % vehicle.stats.display_name, lowest > 5.0 and _road.distance_along(vehicle.global_position) > 1225.0)

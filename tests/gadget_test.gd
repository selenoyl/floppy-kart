extends "res://tests/item_test.gd"
## The second half of the items, and karts losing their wheels.
## Run: godot --headless --fixed-fps 60 --path . -s tests/gadget_test.gd

const GREASE := 6
const AIRBAG := 7
const BOWLING := 8
const SPRING := 9
const TOOLBOX := 10
const GLOVE := 11
const PIE := 12
const ON_FOOT := 0


func _run() -> void:
	seed(4)
	_box = load("res://levels/test_box.tscn").instantiate()
	root.add_child(_box)
	_player = _box.get_node("Player")
	_kart = _box.get_node("Kart")
	_items = _box.items
	# Nothing lying about but what a test puts there.
	_items._spots.clear()
	_other = _box.get_node("ParkedKarts/Parked1")
	_victim = _box.get_node("People/Person0")
	_box.get_node("People/BadDriver/Brain").set_physics_process(false)
	await _wait(0.5)
	_box.get_node("People/BadDriver").place_at(Vector3(-50, 0.1, 50), 0.0)
	await _test_dents()
	await _test_driving_on_three()
	await _test_grease()
	await _test_airbag()
	await _test_bowling()
	await _test_spring()
	await _test_toolbox()
	await _test_glove()
	await _test_pie()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_dents() -> void:
	await _set_up(20.0, 0)
	var boinks := 0
	while _kart.wheels_off == 0 and boinks < 20:
		_kart.shift(Vector3.ZERO, Quaternion.IDENTITY, Vector3(0, 0, -6))
		await _wait(0.1)
		_kart.linear_velocity = Vector3.ZERO
		boinks += 1
		await _wait(0.6)
	_check("enough boinks and a wheel pops off", _kart.wheels_lost() == 1 and boinks in range(2, 8), "%d boinks" % boinks)
	_check("without throwing anyone out", _player.state == DRIVING)
	_check("the wheel bounces away", _box.get_children().any(func(node: Node) -> bool: return node.name.begins_with("LooseWheel") or node.scene_file_path.ends_with("loose_wheel.tscn")))


func _test_driving_on_three() -> void:
	for wheel in 4:
		await _set_up(-50.0, 0)
		_kart.fix()
		_kart.wheels_off = 1 << wheel
		_kart._until_wheel = 9.0
		await _restart(Vector3(12, 1, 45))
		Input.action_press("accelerate")
		var most_tilt := 0.0
		for i in 60 * 3:
			await physics_frame
			most_tilt = maxf(most_tilt, rad_to_deg(_kart.global_basis.y.angle_to(Vector3.UP)))
		var speed: float = _kart.linear_velocity.length()
		_check("three wheels still drive (%d off)" % wheel, speed > 11.0 and most_tilt < 25.0 and _player.state == DRIVING, "%.1f m/s, tilted %.0f degrees, drifted %.1f m aside" % [speed, most_tilt, absf(_kart.global_position.x - 12.0)])
		Input.action_release("accelerate")
	await _wait(7.0)
	_check("a spare turns up", _kart.wheels_off == 0)


func _test_grease() -> void:
	await _set_up(-14.0, GREASE)
	_press("use_item")
	await _wait(1.2)
	_check("grease lands behind", _items._things.size() == 1 and _items._things[0].is_mine and _items._things[0].node.global_position.z > _kart.global_position.z + 2.0)
	var at: Vector3 = _items._things[0].node.global_position
	_other.place_at(Vector3(at.x, 0.7, at.z + 5.0), 0.0)
	_other.linear_velocity = Vector3(0, 0, -14)
	var most_spin := 0.0
	for i in 60:
		await physics_frame
		most_spin = maxf(most_spin, absf(_other.angular_velocity.y))
	_check("and spins whoever drives over it", most_spin > 5.0, "%.1f rad/s" % most_spin)


func _test_airbag() -> void:
	await _set_up(4.5, AIRBAG)
	var before: Vector3 = _other.global_position
	_press("use_item")
	await _wait(0.8)
	_check("airbag throws the others back", _other.global_position.distance_to(before) > 3.0, "%.1f m" % _other.global_position.distance_to(before))
	_check("not you", _player.state == DRIVING)


func _test_bowling() -> void:
	await _set_up(25.0, BOWLING)
	_other.fix()
	_press("use_item")
	await _wait(1.6)
	_check("bowling ball takes a wheel off", _other.wheels_lost() == 1 and _kart.wheels_off == 0)
	await _wait(3.0)
	_check("and stops at the wall", _items._things.is_empty())


func _test_spring() -> void:
	await _set_up(-30.0, SPRING)
	_press("use_item")
	var highest := 0.0
	for i in 150:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y)
	_check("spring leaps", highest > 3.5 and highest < 9.0, "%.1f m" % highest)
	_check("and lands the right way up", _player.state == DRIVING and not _kart.is_tipped() and _items._leaps.is_empty())


func _test_toolbox() -> void:
	await _set_up(-30.0, TOOLBOX)
	_kart.wheels_off = 5
	_press("use_item")
	await _wait(0.2)
	_check("toolbox puts wheels back", _kart.wheels_off == 0 and _kart.is_boosting and _player.item == 0)


func _test_glove() -> void:
	await _set_up(8.0, GLOVE)
	_press("use_item")
	await _wait(0.1)
	_check("glove shoots out", _items._ropes.size() == 1 and _items._ropes[0].is_glove)
	await _wait(0.6)
	_check("and knocks the driver out", _victim.kart == null and _items._ropes.is_empty())


func _test_pie() -> void:
	await _set_up(18.0, PIE)
	_press("use_item")
	await _wait(1.0)
	_check("pie lands in the other driver's face", _victim.is_pied and not _player.is_pied and _victim.state == DRIVING)
	await _wait(5.2)
	_check("and wears off", not _victim.is_pied)
	_victim.aims_back = true
	_items._throw_pie(_victim)
	_victim.aims_back = false
	_items._things[-1].target = _player
	await _wait(1.5)
	_check("the player gets cream on the screen", _player.is_pied and _box.get_node("HUD/Pie").visible)

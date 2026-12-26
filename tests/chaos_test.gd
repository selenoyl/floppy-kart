extends "res://tests/item_test.gd"
## Shooting from karts, jetpacks, superglue and malfunctions.
## Run: godot --headless --fixed-fps 60 --path . -s tests/chaos_test.gd

const GLUE := 13
const MALFUNCTION := 14
const BLUNDERBUSS := 18
const TENNIS := 19
const JETPACK := 21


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
	await _test_tennis()
	await _test_blunderbuss()
	await _test_glue()
	await _test_jet_kart()
	await _test_jet_on_foot()
	await _test_malfunction()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_tennis() -> void:
	await _set_up(14.0, TENNIS)
	Input.action_press("use_item")
	var slipped := false
	for i in 60 * 3:
		await physics_frame
		slipped = slipped or _other.is_slipping()
	Input.action_release("use_item")
	_check("tennis balls from a kart rattle the one in front", slipped and _victim.state == DRIVING)
	_check("without hitting your own", not _kart.is_slipping() and _player.state == DRIVING)
	_check("and use up the balls", _items._ammo.get(_player, 0) < 40, str(_items._ammo.get(_player, 0)))
	Input.action_press("use_item")
	await _wait(9.0)
	Input.action_release("use_item")
	_check("until the gun is empty", _player.item == 0)


func _test_blunderbuss() -> void:
	await _set_up(5.0, BLUNDERBUSS)
	_press("use_item")
	await _wait(0.4)
	_check("a blunderbuss clears the kart in front", _victim.kart == null and _player.state == DRIVING)


func _test_glue() -> void:
	await _set_up(9.0, GLUE)
	_press("use_item")
	await _wait(0.2)
	_check("superglue joins two karts", _items._ropes.size() == 1 and _items._ropes[0].other != null and _player.item == 0)
	Input.action_press("accelerate")
	var furthest := 0.0
	for i in 60 * 6:
		await physics_frame
		if i > 120:
			furthest = maxf(furthest, _kart.global_position.distance_to(_other.global_position))
	Input.action_release("accelerate")
	_check("and keeps them together", furthest < 6.0, "%.1f m" % furthest)
	await _wait(4.5)
	_check("until it lets go", _items._ropes.is_empty())
	await _set_up(9.0, GLUE)
	_other.place_at(Vector3(-50, 1, -50), 0.0)
	for kart: Node3D in get_nodes_in_group("karts"):
		if kart != _kart and kart != _other:
			kart.place_at(Vector3(-50, 1, kart.get_index() * 5.0), 0.0)
	await _wait(0.1)
	_press("use_item")
	await _wait(0.1)
	_check("nobody near, nothing glued", _player.item == GLUE)


func _test_jet_kart() -> void:
	await _set_up(-40.0, JETPACK)
	_press("use_item")
	var highest := 0.0
	await _wait(0.1)
	_check("a jetpack pulls its driver out of the kart", _player.kart == null and _player.is_jetting)
	for i in 60 * 3:
		await physics_frame
		highest = maxf(highest, _player.global_position.y)
	_check("and up into the air", highest > 3.0 and _kart.global_position.y < 2.0, "%.1f m up" % highest)
	await _wait(13.0)
	_check("and burns out", not _player.is_jetting)


func _test_jet_on_foot() -> void:
	await _set_up(-40.0, 0)
	_player.interact()
	await _wait(1.5)
	_player.place_at(Vector3(20, 0.1, 40), 0.0)
	_player.item = JETPACK
	await _wait(0.2)
	_press("use_item")
	var highest := 0.0
	var start: Vector3 = _player.global_position
	for i in 60 * 3:
		await physics_frame
		highest = maxf(highest, _player.torso.global_position.y)
	_check("a jetpack flies on foot", highest > 3.0 and _player.global_position.distance_to(start) > 10.0, "%.1f m up, %.1f m away" % [highest, _player.global_position.distance_to(start)])
	await _wait(16.0)
	_check("and ends", not _player.is_jetting and _player.torso.global_position.y < 3.0)


func _test_malfunction() -> void:
	await _set_up(-40.0, MALFUNCTION)
	_press("use_item")
	var highest := 0.0
	for i in 60 * 4:
		await physics_frame
		highest = maxf(highest, _kart.global_position.y)
	_check("the floor thumps", _box.has_node("Malfunction") and highest > 1.2, "%.1f m" % highest)
	await _wait(6.0)
	_check("and stops", not _box.has_node("Malfunction"))
	var script: Script = load("res://levels/malfunction.gd")
	var other: Node = script.new()
	other._level = _box
	_box.add_child(other)
	var space := _box.get_world_3d().space
	_check("gravity drops", PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY) < 5.0)
	await _wait(9.5)
	_check("and comes back", PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY) > 17.0)

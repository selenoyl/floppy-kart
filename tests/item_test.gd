extends "res://tests/kart_test.gd"
## Every item: picking it up, what it does and how it backfires.
## Run: godot --headless --fixed-fps 60 --path . -s tests/item_test.gd

const PLUNGER := 1
const BLOWER := 2
const SODA := 3
const GOOSE := 4
const WRAP := 5
const DRIVING := 2
const LIMP := 4

var _items: Node
var _other: Node
var _victim: Node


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
	# Or the goose goes for them.
	_box.get_node("People/BadDriver").place_at(Vector3(-50, 0.1, 50), 0.0)
	await _test_crates()
	await _test_plunger()
	await _test_blower()
	await _test_soda_boost()
	await _test_soda_bomb()
	await _test_soda_mine()
	await _test_goose()
	await _test_wrap()
	await _test_dropping()
	await _test_on_foot()
	await _test_throwing_away()
	await _test_golden_wheel()
	await _test_blowing_at_speed()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


## The player at the back of open space, with the other driver this far ahead.
func _set_up(gap: float, item: int) -> void:
	_items.clear()
	await _restart(Vector3(12, 1, 10))
	_other.place_at(Vector3(12, 1, 10 - gap), 0.0)
	_victim.place_at(Vector3(20, 0.1, 40), 0.0)
	_victim.get_in(_other)
	# Past the few safe seconds after getting in.
	await _wait(3.2)
	_player.item = item


func _test_crates() -> void:
	_items.clear()
	var crate: Node = get_nodes_in_group("item_crates")[0]
	await _restart(crate.global_position + Vector3(0, 1, 6))
	await _hold(["accelerate"], 1.2)
	_check("driving through a crate gives an item", _player.item != 0 and not crate.is_here, "item %d" % _player.item)
	_check("the slot shows it", _box.get_node("HUD/Item").visible)
	await _wait(6.5)
	_check("the crate comes back", crate.is_here)
	var counts := {}
	for i in 600:
		var item := Item.draw(i % 2)
		counts[item] = counts.get(item, 0) + 1
	_check("every item turns up", counts.size() == 15, str(counts))


func _test_plunger() -> void:
	await _set_up(20.0, PLUNGER)
	_press("use_item")
	await _wait(0.6)
	_check("plunger pulls karts together", _items._ropes.size() == 1 and _items._ropes[0].to == _other and _kart.forward_speed() > 4.0, "%.1f m/s" % _kart.forward_speed())
	await _wait(2.6)
	_check("then lets go", _items._ropes.is_empty())
	await _set_up(20.0, PLUNGER)
	_kart.place_at(Vector3(12, 1, -35), 0.0)
	_other.place_at(Vector3(30, 1, 30), 0.0)
	_press("use_item")
	await _wait(0.5)
	_check("it sticks to walls too", _items._ropes.size() == 1 and _items._ropes[0].to == null and _kart.forward_speed() > 3.0)
	await _wait(1.0)


func _test_blower() -> void:
	await _set_up(6.0, BLOWER)
	_press("use_item")
	await _wait(1.0)
	_check("blower pushes the other away", -_other.linear_velocity.z > 5.0, "%.1f m/s" % -_other.linear_velocity.z)
	_check("and pushes back", _kart.linear_velocity.z > 0.3, "%.1f m/s" % _kart.linear_velocity.z)
	await _wait(2.5)
	_check("blower runs out", not _player.is_blowing and _player.item == 0)


func _test_soda_boost() -> void:
	await _set_up(-20.0, SODA)
	_other.place_at(Vector3(-30, 1, 50), 0.0)
	_kart.place_at(Vector3(12, 1, 50), 0.0)
	Input.action_press("accelerate")
	await _wait(0.5)
	_press("use_item")
	await _wait(1.4)
	_check("soda is a boost", _kart.forward_speed() > _kart.stats.top_speed * 1.1, "%.1f m/s" % _kart.forward_speed())
	var ticks := 0
	while _player.state == DRIVING and ticks < 300:
		# Keep it fizzing until the wall.
		if _player.is_fizzing:
			_player.item_left = 1.0
		await physics_frame
		ticks += 1
	await _wait(0.1)
	_release()
	_check("and explodes on a wall", _player.state == LIMP and get_nodes_in_group("dummies").size() > 0 and _items.get_children().any(func(node: Node) -> bool: return node.has_method("show_event")))


func _test_soda_bomb() -> void:
	await _set_up(14.0, SODA)
	# On foot, so that it gets thrown.
	_player.place_at(Vector3(12, 0.1, 8), 0.0)
	_box.get_node("FollowCamera").yaw = 0.0
	await _wait(0.1)
	_player.item = SODA
	_player.aim = Vector3.FORWARD
	_items.use(_player)
	await _wait(1.2)
	_check("a thrown soda blows the driver out", _victim.kart == null and _other.linear_velocity.length() + _other.global_position.distance_to(Vector3(12, 0.5, -4)) > 1.0)


func _test_soda_mine() -> void:
	await _set_up(-12.0, SODA)
	_items.use(_player, true)
	await _wait(1.0)
	_check("dropped behind, it waits", _items._things.size() == 1 and _player.state == DRIVING)
	var mine: Vector3 = _items._things[0].node.global_position
	_kart.place_at(Vector3(-20, 1, -20), 0.0)
	_other.place_at(mine + Vector3(0, 1, 5), 0.0)
	_other.throttle = 1.0
	await _wait(1.5)
	_check("until someone drives into it", _victim.kart == null and _items._things.is_empty())
	_other.throttle = 0.0


func _test_goose() -> void:
	await _set_up(30.0, GOOSE)
	_other.throttle = 0.5
	_press("use_item")
	await _wait(0.1)
	var ticks := 0
	while _items._things and _items._things[0].pecks == 0 and ticks < 300:
		await physics_frame
		ticks += 1
	_check("goose catches the other driver", _items._things and _items._things[0].target == _victim, "%.1f s" % (ticks / 60.0))
	await _wait(3.0)
	_other.throttle = 0.0
	_check("pecks, then leaves", _items._things.is_empty())
	await _set_up(30.0, GOOSE)
	_victim.place_at(Vector3(-40, 0.1, 50), 0.0)
	_press("use_item")
	await _wait(0.1)
	ticks = 0
	while _items._things and _items._things[0].pecks == 0 and ticks < 400:
		await physics_frame
		ticks += 1
	_check("with nobody else around, it turns on you", _items._things and _items._things[0].target == _player, "%.1f s" % (ticks / 60.0))


func _test_wrap() -> void:
	await _set_up(-20.0, WRAP)
	_press("use_item")
	await _wait(0.2)
	_check("wrap goes on", _player.is_wrapped)
	_items.explode(_kart.global_position + Vector3(1.5, 0, 0))
	await _wait(0.2)
	_check("wrap saves you once", _player.state == DRIVING and not _player.is_wrapped)
	await _wait(1.0)
	_items.explode(_kart.global_position + Vector3(1.5, 0, 0))
	await _wait(0.2)
	_check("but not twice", _player.state == LIMP)


func _test_dropping() -> void:
	await _set_up(-20.0, GOOSE)
	_player.go_limp(Vector3(0, 5, 0))
	await _wait(0.3)
	_check("knocked out, you drop your item", _player.item == 0 and _items._things.size() == 1 and _items._things[0].is_dropped)
	_kart.place_at(Vector3(30, 1, 30), 0.0)
	var at: Vector3 = _items._things[0].node.global_position
	_victim.takes_items = true
	_other.place_at(Vector3(at.x, 1, at.z + 5), 0.0)
	_other.throttle = 1.0
	await _wait(1.6)
	_other.throttle = 0.0
	_check("and someone else can take it", _victim.item == GOOSE)
	_victim.takes_items = false


## Items go the way the dummy faces, wherever the camera is looking.
func _test_on_foot() -> void:
	for item in [BLOWER, PLUNGER, SODA]:
		await _set_up(20.0, 0)
		var gap := 14.0 if item == SODA else 6.0
		_other.place_at(Vector3(12 + gap, 1, 10), 0.0)
		_player.place_at(Vector3(12, 0.1, 10), -PI / 2.0)
		_box.get_node("FollowCamera").yaw = -PI / 2.0
		await _wait(3.2)
		_player.item = item
		_press("use_item")
		await _wait(0.5)
		var moved: float = _other.global_position.x - 12.0 - gap
		if item == BLOWER:
			_check("on foot, the blower blows where the dummy faces", moved > 0.3, "%.1f m" % moved)
			var wind: Vector3 = -_player.get_node("Parts/Torso/ItemView/Wind").global_basis.z
			_check("and so does the wind you can see", wind.dot(Vector3.RIGHT) > 0.95)
		elif item == PLUNGER:
			_check("the plunger sticks to what the dummy faces", _items._ropes.size() == 1 and _items._ropes[0].to == _other)
		else:
			await _wait(0.5)
			_check("and soda is thrown at it", _victim.kart == null or absf(moved) > 0.5, "%.1f m" % moved)


func _test_throwing_away() -> void:
	for on_foot: bool in [false, true]:
		await _set_up(30.0, SODA)
		if on_foot:
			_player.place_at(Vector3(12, 0.1, 10), 0.0)
		_press("drop_item")
		await _wait(2.5)
		var things: Array = _items._things
		_check("Q throws the item away" + (" on foot" if on_foot else ""), _player.item == 0 and things.size() == 1 and things[0].kind == SODA and things[0].is_dropped)


## The wind has to keep up with a fast kart, not blow back in the driver's face.
func _test_blowing_at_speed() -> void:
	await _set_up(-30.0, BLOWER)
	Input.action_press("accelerate")
	await _wait(2.0)
	var speed: float = _kart.linear_velocity.length()
	_press("use_item")
	await _wait(1.0)
	var wind: Node3D = _player.get_node("Parts/Torso/ItemView/Wind")
	var ahead: float = _kart.to_local(wind.global_position).z
	_check("the wind comes out ahead of the driver at speed", wind.emitting and wind.local_coords and ahead < _kart.to_local(_player.torso.global_position).z - 0.2 and (-wind.global_basis.z).dot(-_kart.global_basis.z) > 0.95)
	_check("and hardly slows the kart", _kart.linear_velocity.length() > speed * 0.9, "%.1f to %.1f m/s" % [speed, _kart.linear_velocity.length()])
	_release()


func _test_golden_wheel() -> void:
	var fastest: Array[float] = []
	# Clicking slowly, then as fast as anyone can.
	for gap: int in [40, 8]:
		await _set_up(-20.0, 22)
		var top := 0.0
		for i in 60:
			_kart.throttle = 1.0
			if i % gap == 0:
				_items.use(_player)
			await physics_frame
			top = maxf(top, _kart.linear_velocity.length())
		fastest.append(top)
	_check("the golden wheel boosts for every click", fastest[0] > _kart.stats.top_speed and fastest[1] > fastest[0] + 3.0, "%.0f m/s, spamming %.0f" % [fastest[0], fastest[1]])
	_check("and stays in hand", _player.item == 22)
	_kart.place_at(Vector3(12, 1, 10), 0.0)
	await _wait(9.5)
	_check("until its 10 seconds are up", _player.item == 0)

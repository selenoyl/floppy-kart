extends SceneTree
## Checks coins, spilling them, the shop, kart upgrades, lost limbs and pool.
## Run: godot --headless --fixed-fps 60 --path . -s tests/coin_test.gd

const CUE := 20

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	await _in_the_test_area()
	await _after_the_finish()
	await _in_the_room()
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _in_the_test_area() -> void:
	var wallet: GDScript = load("res://coins/wallet.gd")
	# Achievements pay too, which would spoil the sums.
	for feat: Array in load("res://feats/feats.gd").ALL:
		load("res://feats/feats.gd").done[feat[0]] = true
	var upgrades: GDScript = load("res://karts/upgrades.gd")
	var level: Node = load("res://levels/test_box.tscn").instantiate()
	root.add_child(level)
	await _wait(0.5)
	var me: Node = level.player
	var coins: Node = level.coins
	level.get_node("People/BadDriver").process_mode = Node.PROCESS_MODE_DISABLED
	me.leave_world()
	me.place_at(coins._places[1], 0.0)
	await _wait(0.6)
	_check("touching a coin takes it", wallet.coins >= 1 and coins._away[1] > 0.0, "%d coins" % wallet.coins)
	wallet.coins = 100
	coins._pockets[me] = 40.0
	me.place_at(Vector3(0, 0.1, -40), 0.0)
	await _wait(1.0)
	me.flop()
	await _wait(0.2)
	_check("flopping on purpose drops nothing", wallet.coins == 100)
	await _until_standing(me)
	me.knock_out(Vector3(0, 6, 3))
	await _wait(0.3)
	_check("getting knocked out spills some", wallet.coins == 90 and coins._loose.size() > 3, "%d left, %d on the ground" % [wallet.coins, coins._loose.size()])
	await _until_standing(me)
	if not coins._loose.is_empty():
		me.place_at(coins._loose[0].place, 0.0)
	await _wait(1.0)
	_check("and they can be picked up again", wallet.coins > 90, "%d" % wallet.coins)

	var speeds := []
	var kart: Node = level.get_node("Kart")
	for engine: int in [0, 3]:
		me.look = upgrades.with(0, 0, engine)
		kart.place_at(Vector3(30, 0.6, 50), 0.0)
		me.get_in(kart)
		me.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
		kart.throttle = 1.0
		await _wait(3.0)
		speeds.append(kart.forward_speed())
	_check("a better engine is faster", speeds[1] > speeds[0] * 1.05, "%.1f and %.1f m/s" % speeds)
	level.free()
	await process_frame


## The kart drives on by itself while its driver watches others.
func _after_the_finish() -> void:
	var wallet: GDScript = load("res://coins/wallet.gd")
	load("res://menu/settings.gd").robots = 1
	var track: Node = load("res://levels/lab_track.tscn").instantiate()
	root.add_child(track)
	var me: Node = track.player
	var race: Node = track.get_node("Race")
	race.tour_seconds = 0.0
	await _wait(0.5)
	track._start_race()
	while race.phase != 2:
		await physics_frame
	for is_finished: bool in [false, true]:
		if is_finished:
			race.racer_for(me).finished_at = race.clock
		var before: int = wallet.coins
		for i in 3:
			me.kart.place_at(track.coins._places[10 + i + 20 * int(is_finished)] + Vector3.UP * 0.2, 0.0)
			await _wait(0.4)
		if is_finished:
			me.knock_out(Vector3(0, 6, 3))
			await _wait(0.4)
			_check("after the finish there is nothing more to find or to lose", wallet.coins == before, "%+d" % (wallet.coins - before))
		else:
			_check("coins on the road count during the race", wallet.coins > before, "%+d" % (wallet.coins - before))
	track.queue_free()
	await _wait(0.2)


func _in_the_room() -> void:
	var wallet: GDScript = load("res://coins/wallet.gd")
	var room: Node = load("res://breakroom/break_room.tscn").instantiate()
	root.add_child(room)
	await _wait(0.5)
	var me: Node = room.player
	for patron in room.get_node("Patrons").get_children():
		patron.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	me.place_at(room.get_node("Wardrobe").global_position, 0.0)
	await _wait(1.0)
	var shop: Node = room._shop
	_check("the wardrobe opens", shop.visible)
	wallet.coins = 65
	wallet.look = 0
	shop._open_tab(0)
	await _wait(0.1)
	shop._tiles.get_child(1).pressed.emit()
	_check("no hat without the money", wallet.look == 0 and wallet.coins == 65)
	var bare: Mesh = me.get_node("Parts/Head").get_node(DummySkin.NODE).mesh
	shop._tiles.get_child(0).pressed.emit()
	await _wait(0.1)
	_check("a hat can be bought", wallet.coins == 5 and me.look == 1 and me.get_node("Parts/Head").get_node(DummySkin.NODE).mesh != bare, "%d left" % wallet.coins)
	shop._tiles.get_child(0).pressed.emit()
	await _wait(0.1)
	_check("and taken off for free", wallet.coins == 5 and me.look == 0)
	shop.close()

	var jukebox: Node = room.get_node("Jukebox")
	me.place_at(jukebox.get_node("Mat").global_position, 0.0)
	await _wait(1.0)
	_check("the jukebox opens", jukebox.page.visible)
	jukebox.page._buttons[7].pressed.emit()
	_check("and plays what is picked", jukebox.tune == 7 and jukebox.get_node("Music").playing)
	jukebox.page.close()
	room.get_node("FollowCamera").yaw = PI / 2
	me.place_at(jukebox.global_position + Vector3(1.3, 0.05, 0), PI / 2)
	await _wait(0.2)
	me.fists._go_to(2)
	await _wait(0.1)
	_check("a punch skips to the next", jukebox.tune == 8)

	var pool: Node = room.get_node("Pool")
	me.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	me.place_at(pool.to_global(Vector3(-2.7, 0.05, 0)), -PI / 2)
	me.item = CUE
	me.aim = Vector3(1, -0.4, 0.01).normalized()
	await _wait(0.4)
	_check("a cue by the table can take a shot", me.pool_ball.is_finite())
	me.pull = 0.0
	room.press(me, 8)
	await _wait(0.2)
	# Around the table to the other end and back.
	me.aim = Vector3(-1, -0.4, 0.2).normalized()
	await _wait(3.0)
	var stood: Vector3 = pool.to_local(me.global_position)
	_check("turning walks around the table", stood.x > 2.0 and me.fists.is_in_position, "%.1v" % stood)
	me.aim = Vector3(1, -0.4, 0.01).normalized()
	await _wait(3.0)
	stood = pool.to_local(me.global_position)
	_check("and back", stood.x < -2.0 and me.fists.is_in_position, "%.1v" % stood)
	me.swing_held = true
	me.pull = 0.9
	await _wait(0.1)
	me.swing_held = false
	var racked: Array = pool._places.duplicate()
	await _wait(1.0)
	var moved := range(1, 11).filter(func(i: int) -> bool: return pool._places[i].distance_to(racked[i]) > 0.05).size()
	_check("the break scatters the balls", moved >= 5, "%d moved" % moved)
	await _wait(9.0)
	_check("they come to rest", pool.is_still())
	for i in range(1, 11):
		pool._places[i] = Vector2(99, 99)
	pool._places[1] = Vector2(1.75, 0.85)
	pool._places[2] = Vector2(-1.5, 0.5)
	pool._places[0] = Vector2(1.45, 0.55)
	var before: int = wallet.coins
	pool.shoot(me, Vector2(1, 1).normalized(), 0.3)
	await _wait(1.0)
	_check("sinking one pays", wallet.coins != before and pool._scores.get(0, 0) >= 1, "%+d coins" % (wallet.coins - before))

	# Out in the open, with someone to hit.
	var foe: Node = room.get_node("Patrons").get_child(0)
	foe.place_at(Vector3(0, 0.05, -3.5), 0.0)
	await _wait(1.0)
	for i in 4:
		foe.take_punch(me, Vector3.RIGHT, 0.0)
		await _wait(0.4)
	_check("enough punches cost a limb", foe.lost != 0 and foe.state != 4, "%d" % foe.lost)
	foe.lost = 8
	foe._limbs_back_in = 2.0
	foe.move_input = Vector3.RIGHT
	var highest := 0.0
	for i in 90:
		await physics_frame
		highest = maxf(highest, foe.torso.global_position.y - foe.global_position.y)
	foe.move_input = Vector3.ZERO
	_check("on one leg it hops", highest > 0.95, "%.2f m" % highest)
	await _wait(1.5)
	_check("the leg comes back", foe.lost == 0)


func _until_standing(dummy: Node) -> void:
	for i in 900:
		if dummy.state == 0:
			return
		await physics_frame


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await physics_frame


func _check(what: String, is_good: bool, detail := "") -> void:
	print("ok    " if is_good else "FAIL  ", what, "  ", detail)
	if not is_good:
		_failures += 1

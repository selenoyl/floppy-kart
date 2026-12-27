extends SceneTree
## Checks the slot machines: what they pay, and paying for and getting it.
## Run: godot --headless --fixed-fps 60 --path . -s tests/slots_test.gd

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, passed: bool, detail := "") -> void:
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
	if not passed:
		_failures += 1


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _run() -> void:
	seed(3)
	load("res://menu/settings.gd").keeps_changes = false
	var script: GDScript = load("res://breakroom/slots.gd")
	var wallet: GDScript = load("res://coins/wallet.gd")
	var paid := 0
	var wins := 0
	for i in 200000:
		var prize: int = script.pays(script.roll(), 10)
		paid += prize
		wins += int(prize > 0)
	_check("they pay back a bit less than they take", paid / 2000000.0 > 0.75 and paid / 2000000.0 < 0.97, "%.0f%%, wins %.0f%% of the time" % [paid / 20000.0, wins / 2000.0])

	var room: Node = load("res://breakroom/break_room.tscn").instantiate()
	root.add_child(room)
	await _wait(0.5)
	var slots: Node = room.get_node("Slots")
	var me: Node = room.player
	load("res://feats/feats.gd").add("coins", 100)
	wallet.coins = 100
	me.place_at(slots.get_node("Machine3/Mat").global_position, 1.0)
	await _wait(1.0)
	var open: Array = room._pages.filter(func(page: Node) -> bool: return page.visible)
	_check("standing on the mat opens that machine", open.size() == 1 and open[0] == slots.machines[3].page)
	_check("facing it", -me.global_basis.z.dot(slots.get_node("Machine3").global_basis.z) < -0.9)
	slots.pull(3)
	_check("a pull costs 20", wallet.coins == 80)
	slots.pull(3)
	_check("no second pull while it turns", wallet.coins == 80)
	await _wait(3.0)
	var prize: int = slots.machines[3].prize
	_check("and pays what the reels show", wallet.coins == 80 + prize and script.pays(slots.machines[3].stops, 20) == prize, "%d" % prize)
	var front: Array = slots.machines[3].drums.map(func(drum: Node3D) -> int: return posmod(roundi(-drum.rotation.x / TAU * 10.0), 10))
	_check("the reels stop on what was rolled", front == Array(slots.machines[3].stops), str(front))
	slots._spin(3, 1, [4, 4, 9])
	await _wait(3.0)
	_check("three chickens pay 800", wallet.coins == 880 + prize, str(wallet.coins))
	wallet.coins = 5
	slots.pull(3)
	_check("nothing without coins", wallet.coins == 5)
	var before: int = wallet.coins
	for i in 60:
		slots.machines[3].tilt = 0.0
		slots._punch(3, me)
	_check("punching it shakes a few coins out now and then", wallet.coins > before and wallet.coins < before + 400, "%d in 60" % (wallet.coins - before))
	slots._rattle(3, 0)
	wallet.coins = 50
	slots.pull(3)
	_check("not while it says TILT", wallet.coins == 50)
	for i in 6:
		var node: Node = slots.get_node("Machine%d" % i)
		var says: String = node.get_node("Pays").mesh.material.albedo_texture.resource_path if node.has_node("Pays") and node.get_node("Pays").mesh else ""
		_check("machine %d shows its price" % i, "%d COINS" % slots.PRICES[i] in [node.get_node("Display").text, "%d COINS" % slots.PRICES[i] if node.get_node("Display").text == "TILT" else ""] and (says == "" or says.ends_with("_%d.png" % slots.PRICES[i])), says)
	for i in 6:
		slots._spin(i, 0, [4, 0, 9] if i % 2 else [4, 4, 9])
	for i in 60 * 8:
		await physics_frame
	for i in 6:
		_check("machine %d shows its price again after a pull" % i, slots.machines[i].display.text == "%d COINS" % slots.PRICES[i], slots.machines[i].display.text)
	slots._spin(2, 1, [7, 7, 7])
	room.free()
	_check("a win isn't lost when a race starts", wallet.coins == 5050, str(wallet.coins))
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)

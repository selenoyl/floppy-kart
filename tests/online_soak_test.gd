extends "res://tests/online_test.gd"
## Two copies of the game play a battle with lots of robots, while both press
## whatever comes to mind: everything that goes wrong turns up as a SCRIPT ERROR.
## Run: godot --headless --path . -s tests/online_soak_test.gd
## MAP=island, snow or city, SECONDS and SEED to change it.

const HOLDS := ["move_forward", "move_forward", "move_forward", "move_left", "move_right", "move_back", "use_item", "use_item", "grab", "crouch", "accelerate", "accelerate", "steer_left", "steer_right", "drift", "brake"]
const TAPS := ["interact", "interact", "interact", "jump", "go_limp", "drop_item", "next_kart", "swap_item", "swap_item", "swap_seat", "use_item", "use_item", "plane_wheels", "change_view"]


func _level() -> int:
	return {"island": Tracks.ISLAND, "city": Tracks.CITY, "fort": Tracks.FORT}.get(OS.get_environment("MAP"), Tracks.SNOW)


func _first_port() -> int:
	return 32640 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 14


func _host_plays(me: Node, guest: Node) -> void:
	await _mess_about(me, guest)
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	await _mess_about(me, null)


func _mess_about(me: Node, guest: Node) -> void:
	seed(int(OS.get_environment("SEED")) * 2 + int(_is_guest))
	load("res://coins/wallet.gd").kit = (1 << 40) - 1
	var battle: Battle = _game._level
	var until := Time.get_ticks_msec() + 1000 * (int(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") else 90)
	var held := {}
	var turning := 0.0
	var rides := 0
	while is_instance_valid(battle) and _game.online.is_online() and Time.get_ticks_msec() < until:
		var game := battle.game
		var mine: Object = game.player_of(me)
		if mine and mine.back_in == 0.0 and game.phase != FlagMatch.Phase.WAITING:
			var starts: Array = game.starts_of(mine.team)
			if starts:
				game.ask(randi() % FlagMatch.ROLES.size(), starts.pick_random(), true)
		for action: String in held.keys():
			held[action] -= 1
			if held[action] < 0:
				held.erase(action)
				Input.action_release(action)
		if randf() < 0.3:
			var action: String = HOLDS.pick_random()
			if InputMap.has_action(action):
				Input.action_press(action)
				held[action] = randi_range(2, 25)
		if randf() < 0.25:
			var action: String = TAPS.pick_random()
			if InputMap.has_action(action):
				_press(action)
		turning = lerpf(turning, randf_range(-0.5, 0.5), 0.2)
		battle.get_node("FollowCamera").yaw += turning
		rides += int(me.kart != null)
		if guest and randf() < 0.03:
			# Over to something to get in.
			for who: Node in [me, guest]:
				var ride: Node3D = battle._karts.pick_random()
				if who.state == 0 and is_instance_valid(ride):
					who.place_at(ride.global_position + Vector3(randf_range(-2.0, 2.0), 0.6, randf_range(-2.0, 2.0)), 0.0)
		await _wait(0.1)
	for action: String in held:
		Input.action_release(action)
	print("  %s: %d tenths of a second in something" % ["guest" if _is_guest else "host", rides])

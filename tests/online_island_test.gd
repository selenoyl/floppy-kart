extends "res://tests/online_test.gd"
## Two copies of the game fight over the flags on Crash Island. Add "-- lag" for
## a poor connection.
## Run: godot --headless --path . -s tests/online_island_test.gd

var _link: Node


func _level() -> int:
	return Tracks.ISLAND


func _first_port() -> int:
	return 29040 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 4


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


## The same for both.
func _go_shopping() -> void:
	var kit := Arsenal.with(0, Item.Kind.MINE, Arsenal.Track.MAGAZINE, 2)
	for track: Arsenal.Track in Arsenal.Track.values():
		kit = Arsenal.with(Arsenal.with(kit, Item.Kind.RIFLE, track, Arsenal.MOST), Item.Kind.SNIPER, track, 1)
	Wallet.kit = kit


func _host_plays(me: Node, guest: Node) -> void:
	_go_shopping()
	var battle: IslandBattle = _game._level
	var game := battle.game
	await _until(func() -> bool: return game.phase == FlagMatch.Phase.READY, 15.0)
	game.ask(0, game.starts_of(game.player_of(me).team)[0], true)
	await _until(func() -> bool: return game.is_on(), 8.0)
	_check("the battle starts once everyone has chosen", game.is_on())
	for player in game.players:
		if player.dummy.has_node("Brain"):
			player.dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var them := game.player_of(guest)
	var mine := game.player_of(me)
	_check("they are on different teams, with even numbers", them.team != mine.team and game.players.size() == 6)
	await _wait(1.0)
	_check("the guest sees the same", _link.notes.get("team", -1) == them.team and _link.notes.get("count", 0) == 6 and _link.notes.get("tickets") == game.tickets, str(_link.notes))
	await _until(func() -> bool: return _link.notes.get("role", -1) == 2, 6.0)
	_check("the guest is out, with what they chose", them.role == 2 and guest.item == Item.Kind.SNIPER and _link.notes.get("item", 0) == Item.Kind.SNIPER, str(_link.notes))
	_check("and with what they bought, magazines and all", battle.items._pockets[guest].any(func(entry: Array) -> bool: return entry[0] == Item.Kind.MINE and entry[1] == 2) and battle.items._magazine_of(guest).shots == 6 and _link.notes.get("loaded", 0) == 6, "%s, %d" % [battle.items._pockets[guest], _link.notes.get("loaded", 0)])
	_check("they see the golden gun of the host", _link.notes.get("gold", false))
	battle.items.swap(guest)
	await _until(func() -> bool: return _link.notes.get("item", 0) == Item.Kind.DYNAMITE, 4.0)
	await _wait(0.4)
	_check("the other weapon shows up on the guest's screen, with its ammo", _link.notes.get("ammo", 0) == 2, str(_link.notes.get("ammo", 0)))
	guest.place_at(IslandGround.on_round(0.5, 0.0, 0.1), 0.0)
	await _wait(0.6)
	battle.items.pick(guest, 2)
	battle.items.use(guest)
	await _wait(0.5)
	_check("a mine the guest buries is there on both PCs, with their flag", battle.mines.all.size() == 1 and _link.notes.get("mines") == [1, 1], str(_link.notes.get("mines")))
	guest.place_at(IslandGround.on_round(0.7, 0.0, 0.1), 0.0)
	if battle.mines.all:
		battle.mines._go_off(battle.mines.all[0], null)
	await _wait(0.5)
	_check("and gone from both", battle.mines.all.is_empty() and _link.notes.get("mines") == [0, 0], str(_link.notes.get("mines")))
	var post := game.posts[1]
	if post.holder == them.team:
		post.holder = mine.team
		post.raised = FlagMatch.sign_of(mine.team)
	# Whoever happened to start there would hold it up.
	for player in game.players:
		if player.dummy != guest and player.dummy.global_position.distance_to(post.at) < 40.0:
			print("  moved ", player.dummy.name)
			player.dummy.place_at(game.posts[2].at + Vector3(4.0, 0.2, 4.0), 0.0)
	guest.place_at(post.at + Vector3(4.0, 0.2, 0.0), 0.0)
	await _until(func() -> bool: return post.holder == FlagMatch.NOBODY, 9.0)
	await _wait(0.6)
	_check("the flag turns white for both", _link.notes.get("holder", 9) == FlagMatch.NOBODY, str(_link.notes.get("holder")))
	await _until(func() -> bool: return post.holder == them.team, 9.0)
	await _wait(0.6)
	_check("and then it is the guest's", _link.notes.get("holder", 9) == them.team and _link.notes.get("captures", 0) >= 1, str(_link.notes.get("holder")))
	battle._safe[guest] = 0.0
	battle.hurt(me, guest, 0.6)
	await _wait(0.5)
	_check("the guest sees how hurt they are", absf(_link.notes.get("health", 1.0) - 0.4) < 0.1, str(_link.notes.get("health")))
	var before: int = game.tickets[them.team]
	battle.hurt(me, guest, 0.6)
	await _wait(0.6)
	_check("losing the guest takes a ticket on both PCs", game.tickets[them.team] == before - 1 and _link.notes.get("tickets") == game.tickets, str(_link.notes.get("tickets")))
	await _until(func() -> bool: return them.back_in < 0.0, 12.0)
	await _wait(0.6)
	_check("and they come back where they chose", guest.global_position.distance_to(post.at) < 18.0 and guest.global_position.distance_to(_link.notes.get("place", Vector3.INF)) < 2.0, str(_link.notes.get("place")))
	battle._safe[me] = 0.0
	var ladder: Array = Dummy.ladders[0]
	guest.place_at(ladder[0] + ladder[1] * 1.2 + Vector3.UP * 0.6, 0.0)
	await _until(func() -> bool: return guest.global_position.y - ladder[0].y > ladder[2] - 0.4 and guest.is_on_floor(), 6.0)
	await _wait(0.5)
	_check("the guest climbs a ladder", guest.global_position.y - ladder[0].y > ladder[2] - 0.5 and guest.global_position.distance_to(_link.notes.get("place", Vector3.INF)) < 1.0, "%.1f m up, at %s and %s" % [guest.global_position.y - ladder[0].y, guest.global_position, _link.notes.get("place")])
	var jeep: Kart = battle._karts.filter(func(kart: Kart) -> bool: return kart.stats.display_name == "Humvee")[0]
	battle.items.hurt_ride(jeep, 9.0, true, me)
	await _wait(1.0)
	_check("the guest sees a jeep burn", jeep.is_burning() and _link.notes.get("jeep", 0) == 4, str(_link.notes.get("jeep")))
	await _wait(4.0)
	_check("and it is gone for both", battle._gone.has(battle._karts.find(jeep)) and _link.notes.get("jeep_at", Vector3.ZERO).distance_to(jeep.global_position) < 3.0, "%s %s" % [jeep.global_position, _link.notes.get("jeep_at")])
	var boat: Kart = battle._karts.filter(func(kart: Kart) -> bool: return kart.stats.floats)[0]
	guest.get_in(boat)
	await _wait(0.8)
	_check("the guest sees themselves in a boat", _link.notes.get("boat", false), "")
	guest.interact()
	await _wait(1.2)
	_check("and standing up in it", guest.aboard == boat and _link.notes.get("stands", false), str(_link.notes.get("place")))
	var mate: Dummy = game.players.filter(func(player: FlagMatch.Player) -> bool: return player.team == them.team and player != them)[0].dummy
	mate.get_in(boat)
	guest.get_in(boat, 2)
	await _wait(0.8)
	_check("or along for the ride", _link.notes.get("spot", 0) == 2 and boat.driver == mate, str(_link.notes.get("spot")))
	var from := boat.global_position
	for i in 230:
		boat.throttle = 1.0
		await physics_frame
	await _wait(0.4)
	_check("which goes for both", boat.global_position.distance_to(from) > 4.0 and guest.global_position.distance_to(_link.notes.get("place", Vector3.INF)) < 5.0, "%s %s" % [guest.global_position, _link.notes.get("place")])
	var plane: Kart = battle._planes[0]
	guest.get_in(plane)
	battle._safe[guest] = 60.0
	for i in 60 * 9:
		if plane.is_aloft and plane.global_position.y > 22.0:
			break
		await physics_frame
	await _wait(0.5)
	_check("the guest takes off", plane.is_aloft and plane.driver == guest, "%s, off by up to %.2f m" % [plane.global_position, _link.notes.get("off", 0.0)])
	_check("where they think they are", plane.global_position.distance_to(_link.notes.get("plane", Vector3.INF)) < 9.0, str(_link.notes.get("plane")))
	battle.items.hit_plane(plane, Weapon.Shot.FLAK, mate)
	plane.dents = 0.6
	await _wait(0.6)
	_check("and see when it is in a bad way", _link.notes.get("damage", 0) == 2, str(_link.notes.get("damage")))
	guest.interact()
	await _wait(1.4)
	_check("they have a parachute on both PCs", guest.is_under_chute and _link.notes.get("chute", false), "%s %s" % [guest.is_under_chute, _link.notes.get("chute")])
	battle.raid.reload = 0.0
	battle.raid.call_in(mate)
	await _wait(1.0)
	battle.raid._shoot_down(1, battle.raid._age)
	battle.raid._shoot_down.rpc(1, battle.raid._age)
	await _wait(0.6)
	_check("the guest sees the raid, and a plane go down", _link.notes.get("planes", 0) == 4, str(_link.notes.get("planes")))
	battle.items.explode(battle.bridges[1].to_global(Vector3.UP * IslandBridge.top(0.0)), mate, 1.45)
	await _wait(0.6)
	_check("a bridge blows up on both PCs", battle.bridges[1].state == IslandBridge.State.DOWN and _link.notes.get("bridges") == [0, 1], str(_link.notes.get("bridges")))
	battle.bridges[1].clock = 0.0
	await _wait(IslandBridge.MENDING_SECONDS + 1.0)
	_check("and gets mended on both", battle.bridges[1].is_whole() and _link.notes.get("bridges") == [0, 0], str(_link.notes.get("bridges")))
	game.time_left = 0.1
	await _until(func() -> bool: return game.phase == FlagMatch.Phase.RESULTS, 5.0)
	await _wait(0.6)
	_check("the end comes for both", _link.notes.get("phase") == FlagMatch.Phase.RESULTS)
	await _until(func() -> bool: return _game.online.is_voting, 25.0)
	await _wait(0.6)
	_check("then they vote, on the same six maps", _game.online.is_voting and _game.online.choices.size() == 6 and _link.notes.get("choices") == _game.online.choices, str(_link.notes.get("choices")))
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	_go_shopping()
	var battle: IslandBattle = _game._level
	while is_instance_valid(battle) and _game.online.is_online():
		var game := battle.game
		var mine := game.player_of(me)
		if me.kart and me.kart.stats.flies:
			# Full speed, and up a bit.
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		if mine and mine.back_in == 0.0 and game.phase != FlagMatch.Phase.WAITING:
			# The other flag once there is one of their own.
			var starts := game.starts_of(mine.team)
			if not starts.is_empty():
				game.ask(2, 1 if 1 in starts else starts[0], true)
		var is_climbing := false
		for ladder: Array in Dummy.ladders:
			var gap: Vector3 = me.global_position - ladder[0]
			if me.state == Dummy.State.ON_FOOT and gap.slide(Vector3.UP).length() < 1.8 and gap.y < ladder[2]:
				battle.get_node("FollowCamera").yaw = atan2(ladder[1].x, ladder[1].z)
				is_climbing = true
		if is_climbing:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		var jeep: Kart = battle._karts.filter(func(kart: Kart) -> bool: return kart.stats.display_name == "Humvee")[0]
		if mine:
			_link.report.rpc_id(1, {team = mine.team, count = game.players.size(), tickets = game.tickets, item = me.item, ammo = battle.items.my_ammo, loaded = battle.items.my_loaded, gold = Arsenal.is_golden(Item.Kind.RIFLE, _host.kit),
					holder = game.posts[1].holder, health = mine.health, role = mine.role, planes = battle.raid.flying().size(), bridges = battle.bridges.map(func(bridge: IslandBridge) -> int: return bridge.state if bridge._stumps.visible == (bridge.state == IslandBridge.State.DOWN) else -1), chute = me.is_under_chute, plane = me.kart.global_position if me.kart and me.kart.stats.flies else Vector3.ZERO, damage = me.kart.damage_shown if me.kart else 0, off = _sync._kart_correction.length(), spot = me.spot, stands = me.aboard != null, jeep = jeep.damage_shown, jeep_at = jeep.global_position, boat = me.kart != null and me.kart.stats.floats, captures = load("res://feats/feats.gd").counts.get("flag_captures", 0),
					mines = [battle.mines.all.size(), battle.mines.all.filter(func(there: Object) -> bool: return there.node.get_node("Flag").visible).size()],
					place = me.global_position, phase = game.phase, choices = _game.online.choices})
		await _wait(0.1)

extends SceneTree
## A battle on Crash Island with robots, and the rules one at a time.
## Run: godot --headless --fixed-fps 60 --path . -s tests/island_test.gd
## One part at a time, with ONLY=rules, doors, sea, guns, rides or planes: "guns" ends the battle.

var _failures := 0
var _first := []
var _battle: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").robots = 9
	load("res://menu/settings.gd").keeps_changes = false
	_battle = load("res://island/island_battle.tscn").instantiate()
	root.add_child(_battle)
	var player: Node = _battle.player
	player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	var game: Node = _battle.game
	await _seconds(1.5)
	_check("teams are even", game.players.size() == 10 and game.players.filter(func(there: Object) -> bool: return there.team == 0).size() == 5, str(game.players.size()))
	await _seconds(2.0)
	_check("nothing starts before the player has chosen", game.phase == 1 and _battle.get_node("DeployScreen").is_open())
	game.ask(0, 2, true)
	await _seconds(0.3)
	_check("the other team's flag is no place to start", game.player_of(player).back_in == 0.0)
	game.ask(0, 5, true)
	await _seconds(0.3)
	for there: Object in game.players:
		_first.append([there.team, IslandShip.ship_at(there.dummy.global_position)])
	await _seconds(3.7)
	_check("then the battle starts", game.is_on() and not _battle.get_node("DeployScreen").is_open())
	var muddy := []
	for room: Array in _battle.shell.rooms:
		for spot in 81:
			var part: Vector2 = Vector2(spot % 9 - 4, spot / 9 - 4) / 4.6 * room[1]
			var at: Vector2 = room[0] + part.rotated(-room[2])
			var ground := IslandGround.height(at.x, at.y)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, ground + 1.0, at.y), Vector3(at.x, ground - 1.0, at.y), Dummy.WORLD)
			var hit := root.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit and hit.collider.name == "LandBody":
				muddy.append(at.round())
	var stuck := []
	for stand: Array in _battle.shell.parking:
		if IslandShip.is_aboard(stand[0].origin) or stand[1] and (stand[1].is_fixed or stand[1].floats):
			continue
		var ball := PhysicsShapeQueryParameters3D.new()
		ball.shape = SphereShape3D.new()
		ball.shape.radius = 1.1
		ball.collision_mask = Dummy.WORLD
		for i in 10:
			var ahead: Vector3 = stand[0] * Vector3(0, 0, -3.0 - i)
			ball.transform.origin = IslandGround.on(ahead.x, ahead.z, 1.7)
			for hit in root.get_world_3d().direct_space_state.intersect_shape(ball):
				if hit.collider.name != "LandBody":
					stuck.append([ahead.round(), hit.collider.name])
	_check("vehicles can drive off", stuck.is_empty(), str(stuck.slice(0, 5)))
	_check("no ground comes through a floor", muddy.is_empty() and not _battle.shell.rooms.is_empty(), "%d rooms %s" % [_battle.shell.rooms.size(), muddy.slice(0, 4)])
	_check("on their ship, with a rifle and grenades", IslandShip.ship_at(player.global_position) == game.player_of(player).team and player.item == Item.Kind.RIFLE and _battle.items.has(player, Item.Kind.GRENADE), str(player.global_position))
	_check("everybody starts on the ship of their own team", _first.size() == 10 and _first.all(func(there: Array) -> bool: return there[0] == there[1]), str(_first))
	_check("nobody has a flag yet", game.held_by(-1) == 5 and game.posts.all(func(post: Object) -> bool: return post.raised == 0.0))
	_check("nobody is dressed like the other team", _mixed_up(game) == 0, "%d are" % _mixed_up(game))
	var only := OS.get_environment("ONLY")
	if only != "watch":
		_hold_still(game)
	if only in ["", "rules"]:
		await _rules(player, game)
	if only in ["", "doors"]:
		await _through_doors(player)
	if only in ["", "sea"]:
		await _sea(player, game)
	if only in ["", "guns"]:
		await _guns_and_tickets(player, game)
	if only in ["", "rides"]:
		await _rides(player, game)
	if only in ["", "planes"]:
		await _planes(player, game)
	if only == "watch":
		await _watch(game)
	print("%d failure(s)" % _failures)
	quit(_failures)


func _hold_still(game: Node) -> void:
	for there: Object in game.players:
		var brain: Node = there.dummy.get_node_or_null("Brain")
		if brain:
			brain.process_mode = Node.PROCESS_MODE_DISABLED
		there.dummy.move_input = Vector3.ZERO
		there.dummy.swing_held = false
		if there.dummy.kart:
			there.dummy.interact()


## Everyone but these, out of the way.
func _clear(game: Node, but: Array) -> void:
	for there: Object in game.players:
		if there not in but and there.back_in < 0.0:
			there.dummy.place_at(IslandGround.on_round(-0.5 + there.slot * 0.01, 0.0, 0.1), 0.0)


## Friends, foes, health and the flags, with the robots standing by.
func _rules(player: Node, game: Node) -> void:
	await _seconds(3.0)
	var me: Object = game.player_of(player)
	var mate: Object = game.players.filter(func(there: Object) -> bool: return there.team == me.team and there != me)[0]
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team)[0]
	for pair: Array in [[mate, false], [foe, true]]:
		_clear(game, [me, pair[0]])
		player.place_at(IslandGround.on_round(0.45, 0.0, 0.1), 0.0)
		pair[0].dummy.place_at(IslandGround.on_round(0.5, 0.0, 0.1), 0.0)
		await _seconds(0.8)
		player.follows_aim = true
		player.swing_held = true
		var shots := 0
		for i in 150:
			player.aim = (pair[0].dummy.torso.global_position + Vector3.UP * 0.2 - Aiming.eye(player)).normalized()
			await physics_frame
			if pair[0].health < 0.6 and shots == 0:
				shots = 1
				_check("getting hurt costs an arm first", pair[0].back_in < 0.0)
			if pair[0].back_in >= 0.0:
				break
		player.swing_held = false
		_check("shooting a %s %s" % ["foe" if pair[1] else "friend", "takes them out" if pair[1] else "does nothing"], pair[0].back_in >= 0.0 == pair[1], "%d hits" % me.hits)
	_check("which costs a ticket", game.tickets[foe.team] == game.tickets[me.team] - 1, str(game.tickets))
	await _seconds(5.6)
	_check("they come back on their ship", foe.back_in < 0.0 and IslandShip.ship_at(foe.dummy.global_position) == foe.team, str(foe.dummy.global_position))
	await _seconds(2.0)
	_clear(game, [me, foe])
	_battle.hurt(foe.dummy, player, 0.6)
	await _seconds(0.3)
	_check("0.6 is not the end", me.back_in < 0.0 and player.lost != 0, "%.2f, lost %d" % [me.health, player.lost])
	await _seconds(8.0)
	_check("and hiding makes it better", me.health == 1.0 and player.lost == 0, "%.2f" % me.health)
	# A flag.
	var post: Object = game.posts[3]
	_clear(game, [me])
	post.holder = foe.team
	post.raised = 1.0
	player.place_at(post.at + Vector3(5, 0.2, 0), 0.0)
	await _seconds(5.0)
	_check("standing at a flag brings it down", post.raised < 0.6 and post.holder == 1, "%.2f" % post.raised)
	foe.dummy.place_at(post.at + Vector3(-9, 0.2, 0), 0.0)
	await _seconds(0.3)
	var before: float = post.raised
	await _seconds(2.0)
	_check("unless one of theirs is there too", post.raised == before and post.is_contested())
	_clear(game, [me])
	await _seconds(3.4)
	_check("then it is nobody's", post.holder == -1, "%.2f" % post.raised)
	await _seconds(6.6)
	_check("and then ours", post.holder == me.team and me.captures == 1, "%.2f" % post.raised)
	_battle.hurt(foe.dummy, player, 2.0)
	await _seconds(6.0)
	_check("the fallen wait for the player to choose", me.back_in == 0.0 and _battle.get_node("DeployScreen").is_open())
	game.ask(1, 3, true)
	await _seconds(0.3)
	_check("and come back at the new flag, as another role", me.back_in < 0.0 and player.global_position.distance_to(post.at) < 16.0 and player.item == Item.Kind.MACHINE_GUN)
	# Holding more flags.
	var tickets: Array = game.tickets.duplicate()
	game._played = 100.0
	for other: Object in game.posts:
		other.holder = me.team
		other.raised = -1.0
	await _seconds(6.0)
	_check("holding more flags costs the others tickets", game.tickets[foe.team] < tickets[foe.team] and game.tickets[me.team] == tickets[me.team], str(game.tickets))
	player.place_at(_battle.shell.radio_at + Vector3.UP * 0.1, 0.0)
	_battle.raid.reload = 0.0
	await _seconds(0.3)
	_battle.press(player, 4)
	_check("the radio calls in planes", _battle.raid._left > 0.0)
	var barrels := get_nodes_in_group("props").filter(func(prop: Node) -> bool: return prop.has_method("go_off"))
	barrels[0].go_off(player)
	await _seconds(0.3)
	_check("barrels blow up", barrels[0].global_position.y < -20.0, str(barrels.size()))
	await _seconds(8.0)


## How far the ropes end from the boats at most.
func _loosest_rope() -> float:
	var worst := 0.0
	for boat: Kart in _battle._karts.filter(func(kart: Kart) -> bool: return kart.is_hanging()):
		var corners := PackedVector3Array()
		for part: MeshInstance3D in boat.find_children("*", "MeshInstance3D", true, false):
			if part.is_visible_in_tree() and part.mesh and part.name != "Dry":
				corners.append_array(part.global_transform * part.mesh.get_faces())
		for end: float in Davits.ENDS:
			var at := boat.global_position + Vector3.UP * Davits.RIM - boat.global_basis.z * end
			var gap := INF
			for i in range(0, corners.size(), 3):
				for share in 11:
					for side in 3:
						gap = minf(gap, corners[i + side].lerp(corners[i + (side + 1) % 3], share / 10.0).distance_to(at))
			worst = maxf(worst, gap)
	return worst


## How many wear red against the reds, or blue against the blues.
func _mixed_up(game: Node) -> int:
	var count := 0
	for there: Object in game.players:
		for look in 12:
			# Eyes and mouths may be any color, they are small.
			there.dummy.look = Outfit.with(Outfit.with(Outfit.random(1.0, look), Outfit.Slot.EYES, 0), Outfit.Slot.MOUTH, 0)
			for part: String in ["Head", "Torso", "ArmL"]:
				var mesh: Mesh = there.dummy.get_node("Parts/%s/Skin" % part).mesh
				for color: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
					var gap := absf(angle_difference(color.h * TAU, SoccerMatch.COLORS[1 - there.team].h * TAU))
					if color.s > 0.5 and color.v > 0.3 and gap < 0.25:
						count += 1
						break
	return count


## The beach stays outside.
func _run_ashore(boat: Node) -> void:
	var worst := -INF
	for by: float in [0.6, -1.1, 1.7]:
		var from := IslandGround.on_round(by, -IslandGround.half_width(by) - 9.0)
		var way := (IslandGround.on_round(by, 0.0) - from).slide(Vector3.UP).normalized()
		boat.place_at(Vector3(from.x, 0.2, from.z), atan2(-way.x, -way.z))
		for i in 150:
			boat.throttle = 1.0
			await physics_frame
			for spot in 15:
				var at: Vector3 = boat.global_transform * Vector3((spot % 3 - 1) * 0.9, -0.12, (spot / 3 - 2) * 1.2)
				worst = maxf(worst, IslandGround.height(at.x, at.z) - at.y)
	_check("no sand comes through its floor", boat.is_in_sand and worst < 0.0, "%.2f" % worst)


## Changing places, the gun, and walking around in it while it moves.
func _about_the_boat(player: Node, boat: Node) -> void:
	player.swap_seat()
	_check("the next place is the gun", player.kart == boat and player.spot == 1 and boat.driver == null and Items.has_turret(player))
	var heat := 0.0
	player.follows_aim = false
	for turn in 4:
		player.aim = boat.global_basis * Basis(Vector3.UP, turn * PI / 2.0) * Vector3.FORWARD
		player.swing_held = true
		await _seconds(1.0)
		heat = maxf(heat, _battle.items.my_heat)
	player.swing_held = false
	_check("which shoots and gets hot", heat > 0.3, "%.2f" % heat)
	await _seconds(0.5)
	_check("and cools down", _battle.items.my_heat < heat)
	player.follows_aim = true
	for i in 2:
		player.swap_seat()
	_check("then the benches", player.spot == 3 and not Items.has_turret(player))
	player.swap_seat()
	_check("and round to the wheel", player.spot == 0 and boat.driver == player)
	for i in 60:
		boat.throttle = 1.0
		await physics_frame
	player.interact()
	await _seconds(0.8)
	var from: Vector3 = boat.global_position
	var where: Vector3 = boat.global_transform.affine_inverse() * player.global_position
	boat.linear_velocity = -boat.global_basis.z * 15.0
	var strayed := 0.0
	var least := INF
	for i in 240:
		boat.angular_velocity.y = 0.5
		player.move_input = Vector3(sin(i * 0.05), 0, cos(i * 0.07)) if i > 60 and absi(i - 140) > 25 else Vector3.ZERO
		if i == 120:
			player.jump()
		await physics_frame
		var at: Vector3 = boat.global_transform.affine_inverse() * player.global_position
		if i == 20:
			where = at
		elif i > 20 and i < 60:
			strayed = maxf(strayed, at.distance_to(where))
		least = minf(least, 1.15 - absf(at.x))
	player.move_input = Vector3.ZERO
	_check("standing still in a moving boat", strayed < 0.2 and boat.global_position.distance_to(from) > 6.0, "%.2f m off after %.0f m" % [strayed, boat.global_position.distance_to(from)])
	_check("nobody walks through its side", least > 0.2 and player.aboard == boat, "%.2f" % least)
	player.interact()
	await _seconds(0.8)
	_check("and back into a seat", player.kart == boat, str(player.spot))


## The door comes down on the beach.
func _over_the_door(player: Node, boat: Node) -> void:
	boat.throttle = 0.0
	player.interact()
	await _seconds(1.6)
	_check("the door comes down on a beach", boat.boat.is_open() and player.aboard == boat)
	var way: Vector3 = -boat.global_basis.z
	var highest := -INF
	player.move_input = way
	for i in 90:
		await physics_frame
		highest = maxf(highest, player.global_position.y - IslandGround.height(player.global_position.x, player.global_position.z))
	_check("and people run out over it", player.aboard == null and player.state == 0 and player.global_position.distance_to(boat.global_position) > 4.5 and player.has_footing(), "%.1f m, up to %.2f m above the sand" % [player.global_position.distance_to(boat.global_position), highest])
	player.move_input = -way
	await _seconds(2.6)
	player.move_input = Vector3.ZERO
	_check("or back in", player.aboard == boat, "%.1f m" % player.global_position.distance_to(boat.global_position))


## Walks into every hut and bunker, and out again, without a jump.
func _through_doors(player: Node) -> void:
	var stuck := []
	for room: Array in _battle.shell.rooms:
		for way: Array in [[room[4], room[3]], [room[3], room[4]]]:
			var from: Vector2 = way[0]
			var to: Vector2 = way[1]
			var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, IslandGround.height(from.x, from.y) + 1.6, from.y), Vector3(from.x, -5.0, from.y), Dummy.WORLD)
			var hit := root.get_world_3d().direct_space_state.intersect_ray(ray)
			player.place_at(hit.position + Vector3.UP * 0.02, 0.0)
			for i in 90:
				var gap := to - Vector2(player.global_position.x, player.global_position.z)
				player.move_input = Vector3(gap.x, 0, gap.y).normalized() if gap.length() > 0.3 else Vector3.ZERO
				await physics_frame
			var left := Vector2(player.global_position.x, player.global_position.z).distance_to(to)
			if left > 0.5:
				stuck.append([room[0].round(), "in" if to == room[3] else "out", snappedf(left, 0.1)])
	player.move_input = Vector3.ZERO
	_check("every hut can be walked into and out of", stuck.is_empty(), "%d huts, stuck %s" % [_battle.shell.rooms.size(), stuck])


## Boats float, jeeps don't, and people only for a while.
func _sea(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	await _seconds(1.5)
	var boat: Node = _battle._karts.filter(func(kart: Object) -> bool: return kart.stats.floats and kart.driver == null)[0]
	_check("boats hang beside the ship", boat.is_hanging() and boat.global_position.distance_to(boat.davit) < 0.1, str(boat.global_position))
	player.place_at(boat.deck_spot, 0.0)
	await _seconds(0.3)
	player.interact()
	await _seconds(1.6)
	_check("the ropes hold on to every boat", _loosest_rope() < 0.17, "%.2f m off" % _loosest_rope())
	_check("getting into a boat", player.kart == boat)
	await _seconds(1.0)
	_check("and wait for everyone", boat.global_position.distance_to(boat.davit) < 0.1)
	player.interact()
	await _seconds(1.0)
	_check("getting up means standing in it", player.kart == null and player.aboard == boat and player.has_footing(), str(player.global_position))
	player.jump()
	player.move_input = Vector3(1 if boat.deck_spot.x > boat.global_position.x else -1, 0, 0)
	await _seconds(0.7)
	player.move_input = Vector3.ZERO
	await _seconds(0.7)
	_check("with time to change your mind", player.kart == null and player.aboard == null and IslandShip.is_aboard(player.global_position) and player.is_on_floor(), str(player.global_position))
	player.interact()
	await _seconds(1.6)
	for i in 380:
		boat.throttle = 1.0
		boat.steer = clampf((-boat.global_basis.z).signed_angle_to(Vector3.LEFT if me.team else Vector3.RIGHT, Vector3.UP) * 2.0, -1.0, 1.0) if not boat.is_hanging() else 0.0
		await physics_frame
	_check("let down and out to sea", player.kart == boat and boat.global_position.distance_to(boat.davit) > 30.0 and absf(boat.global_position.y - 0.1) < 0.4 and boat.global_basis.y.y > 0.9, str(boat.global_position))
	var lid: Node3D = boat.find_child("Dry", true, false)
	_check("and dry inside", lid.global_position.y > 0.1 and lid.global_position.y - boat.global_position.y < 0.9, "%.2f" % lid.global_position.y)
	var out_at: Transform3D = boat.global_transform
	await _about_the_boat(player, boat)
	await _run_ashore(boat)
	await _over_the_door(player, boat)
	player.place_at(boat.global_position + Vector3.UP * 5.0, 0.0)
	player.get_in(boat)
	boat.place_at(out_at.origin, out_at.basis.get_euler().y)
	boat.throttle = 0.0
	player.interact()
	await _seconds(1.0)
	_check("standing up out there too", player.aboard == boat and player.global_position.distance_to(boat.global_position) < 1.5)
	player.jump()
	player.move_input = boat.global_basis.x
	await _seconds(1.0)
	player.move_input = Vector3.ZERO
	await _seconds(5.0)
	_check("overboard, people float", player.state == 0 and absf(player.global_position.y + 0.95) < 0.3 and me.back_in < 0.0, "%s state %d" % [player.global_position, player.state])
	player.move_input = Vector3(0, 0, -1)
	var from: float = player.global_position.z
	await _seconds(2.0)
	_check("and swim, slowly", from - player.global_position.z > 3.0 and from - player.global_position.z < 9.0, "%.1f m" % (from - player.global_position.z))
	player.move_input = Vector3.ZERO
	player.go_limp(Vector3.UP * 3.0)
	await _seconds(6.0)
	_check("getting up in the water works too", player.state == 0 and absf(player.global_position.y + 0.95) < 0.3, "%s state %d" % [player.global_position, player.state])
	_check("another boat hangs in its place", boat.is_hanging() and IslandShip.is_aboard(boat.global_position), str(boat.global_position))
	var tickets: int = game.tickets[me.team]
	await _seconds(18.0)
	_check("something in the sea takes a ticket", game.tickets[me.team] == tickets - 1 and me.back_in >= 0.0, "swum %.1f" % _battle.swum(player))
	await _seconds(5.0)
	game.ask(0, 5, true)
	await _seconds(0.5)
	var jeep: Node = _battle._karts.filter(func(kart: Object) -> bool: return kart.stats.gun == 1 and not kart.stats.flies and not kart.stats.floats and kart.driver == null)[0]
	jeep.place_at(Vector3(0, 0.6, 60), 0.0)
	player.get_in(jeep)
	await _seconds(2.0)
	_check("jeeps sink and throw people out", player.kart == null and jeep.global_position.y < -0.8 and me.back_in < 0.0, "%s" % jeep.global_position)
	await _seconds(3.0)
	_check("and turn up where they came from", jeep.global_position.y > 0.5, "%s" % jeep.global_position)


## Magazines, and what happens without tickets.
func _shots_drop(player: Node, items: Node) -> void:
	var from: Vector3 = player.global_position + Vector3.UP * 60.0
	var drops := []
	for try: Array in [[Weapon.Shot.BULLET, 25.0], [Weapon.Shot.BULLET, 80.0], [Weapon.Shot.SLUG, 80.0], [Weapon.Shot.SLUG, 200.0]]:
		items._add_shot(try[0], from, Vector3.RIGHT * Weapon.SPEED[try[0]])
		var shot: Object = items._shots.back()
		while shot.node.global_position.x < from.x + try[1]:
			items._fly(shot, 1.0 / 60.0)
		drops.append(from.y - shot.node.global_position.y)
		shot.left = 0.0
	_check("bullets drop a little, a sniper's only far away", drops[0] < 0.2 and drops[1] > 0.8 and drops[1] < 2.0 and drops[2] < 0.05 and drops[3] > 0.8 and drops[3] < 3.0, str(drops))
	var hidden := 0
	var open := 0
	var brain: Node = _battle.game.players.filter(func(there: Object) -> bool: return there.dummy.has_node("Brain"))[0].dummy.get_node("Brain")
	for bush: Node3D in _battle.shell.get_node("Leaves").get_children().slice(-60):
		player.place_at(bush.global_position, 0.0)
		for turn in 8:
			var way := Vector3.RIGHT.rotated(Vector3.UP, turn * TAU / 8.0)
			var behind: Vector3 = bush.global_position - way * 2.5
			player.torso.global_position = behind
			if brain._can_see(behind + way * 20.0, player):
				open += 1
			elif brain._can_see(behind + way * 8.0, player):
				hidden += 1
	_check("bushes hide people from far away", hidden > open * 2, "%d hidden, %d seen" % [hidden, open])


## Somebody else's picture of you has your head on.
func _heads(player: Node) -> void:
	var before := root.get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	for i in 3:
		await process_frame
	_check("your head is on for every other camera", player.shows_head)
	camera.free()
	before.make_current()


func _guns_and_tickets(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var items: Node = _battle.items
	_battle.raid._left = 0.0
	if me.back_in >= 0.0:
		game.ask(0, 5, true)
		await _seconds(6.0)
	_shots_drop(player, items)
	await _heads(player)
	items.stock(player, [Item.Kind.RIFLE, Item.Kind.GRENADE])
	_clear(game, [me])
	player.place_at(IslandGround.on_round(0.5, 0.0, 0.1), 0.0)
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
	await _seconds(3.0)
	_battle.press(player, 128)
	_check("the wheel swaps guns", player.item == Item.Kind.GRENADE and items.has(player, Item.Kind.RIFLE))
	player.follows_aim = true
	player.aim = Vector3(-1, 0.1, 0.0)
	items.use(player)
	await _seconds(0.5)
	_check("a grenade flies", items._shots.any(func(shot: Object) -> bool: return shot.kind == Weapon.Shot.GRENADE))
	await _seconds(1.5)
	foe.dummy.place_at(items._shots[0].node.global_position + Vector3(1, 0.2, 0), 0.0)
	_battle._safe[foe.dummy] = 0.0
	await _seconds(0.6)
	_check("and takes out whoever is next to it", foe.back_in >= 0.0, "health %.2f" % foe.health)
	items.stock(player, [Item.Kind.SNIPER, Item.Kind.DYNAMITE])
	items.swap(player)
	player.aim = Vector3(1, 0.1, 0.0)
	items.use(player)
	await _seconds(3.0)
	var charges: Array = items._shots.filter(func(shot: Object) -> bool: return shot.kind == Weapon.Shot.CHARGE)
	_check("dynamite lies still until told", charges.size() == 1 and charges[0].speed == Vector3.ZERO)
	items.use(player)
	await _seconds(0.3)
	_check("then goes off", items._shots.is_empty())
	await _seconds(6.0)
	items.stock(player, [Item.Kind.RIFLE, Item.Kind.GRENADE])
	await _seconds(0.1)
	player.swing_held = true
	await _seconds(1.0)
	player.swing_held = false
	await _seconds(0.1)
	_check("shooting empties the magazine", items.my_loaded < 25 and items.my_ammo == 150, "%d of %d" % [items.my_loaded, items.my_ammo])
	_battle.press(player, 16)
	await _seconds(0.3)
	_check("R reloads, and no shooting then", player.is_loading)
	await _seconds(2.0)
	_check("which fills it up", items.my_loaded == 30 and not player.is_loading, "%d of %d" % [items.my_loaded, items.my_ammo])
	player.swing_held = true
	await _seconds(4.2)
	_check("an empty one is replaced by itself", player.is_loading, str(items.my_loaded))
	player.swing_held = false
	player.is_loading = false
	var humvee: Object = _battle._karts.filter(func(kart: Object) -> bool: return kart.stats.gun == 1 and not kart.stats.flies and not kart.stats.floats and kart.driver == null)[0] if KartStats.Gun.keys().size() > 1 else null
	player.place_at(humvee.global_position + Vector3(2.4, 0.3, 0), 0.0)
	await _seconds(0.3)
	player.interact()
	await _seconds(2.0)
	player.swing_held = true
	await _seconds(3.0)
	_check("the humvee's gun gets hot", player.kart == humvee and items.my_heat > 0.4 and not items.is_my_gun_over, str(items.my_heat))
	await _seconds(2.2)
	_check("then too hot", items.is_my_gun_over, str(items.my_heat))
	player.swing_held = false
	await _seconds(2.9)
	_check("and cools down again", not items.is_my_gun_over and items.my_heat == 0.0, str(items.my_heat))
	player.interact()
	await _seconds(1.5)
	for thing: Array in _battle.shell.blocked:
		if IslandGround.shore(thing[0].x, thing[0].y) < 1.0 and IslandGround.road_gap(thing[0].x, thing[0].y) - minf(thing[1].x, thing[1].y) < 3.2:
			_check("the road is clear", false, "%s in the way" % thing[0])
	game.tickets[me.team] = 1
	player.go_limp(Vector3.UP)
	player.come_apart()
	await _seconds(0.3)
	_check("the last ticket brings one back", game.tickets[me.team] == 0 and not me.is_gone() and game.phase == 2, "%d tickets, back in %.1f, phase %d, state %d, pieces %s" % [game.tickets[me.team], me.back_in, game.phase, player.state, player.is_in_pieces])
	await _seconds(5.5)
	game.ask(0, 5, true)
	await _seconds(0.3)
	_check("who fights on", me.back_in < 0.0 and game.phase == 2)
	player.go_limp(Vector3.UP)
	player.come_apart()
	await _seconds(0.3)
	_check("then it is over for them, but not for the team", me.is_gone() and game.phase == 2 and _battle.watched() != null and _battle.watched().team == me.team)
	for there: Object in game.players:
		if there.team == me.team and there != me:
			there.dummy.go_limp(Vector3.UP)
			there.dummy.come_apart()
	await _seconds(0.3)
	_check("with nobody left standing, the others win", game.phase == 3 and game.winner() == 1 - me.team)


## Robots only, for a few minutes.
func _press_get_in(who: Node) -> void:
	who.interact()
	await _seconds(0.9)


## Passengers, the gun on a jeep, and the anti-air guns against a raid.
func _rides(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var mate: Node = game.players.filter(func(there: Object) -> bool: return there.team == me.team and there != me)[0].dummy
	var foe: Node = game.players.filter(func(there: Object) -> bool: return there.team != me.team)[0].dummy
	for there: Object in game.players:
		there.dummy.leave_world()
	_clear(game, [me])
	await _seconds(0.3)
	var karts: Array = _battle._karts
	var jeep: Kart = karts.filter(func(kart: Kart) -> bool: return kart.stats.gun == KartStats.Gun.MACHINE_GUN and not kart.stats.flies and not kart.stats.floats)[1]
	mate.get_in(jeep)
	await _seconds(0.2)
	_check("a driver without passengers has the gun", Items.has_turret(mate))
	player.place_at(jeep.global_position + jeep.global_basis.x * 2.4, 0.0)
	await _press_get_in(player)
	_check("the same button gets on next to a mate", player.kart == jeep and player.spot == 1 and jeep.driver == mate, str(player.spot))
	_check("and gives the passenger the gun", Items.has_turret(player) and not Items.has_turret(mate))
	foe.place_at(jeep.global_position - jeep.global_basis.x * 2.4, 0.0)
	await _press_get_in(foe)
	_check("foes don't get a lift", foe.kart == null)
	_clear(game, [me, game.player_of(mate)])
	var from := jeep.global_position
	for i in 90:
		jeep.throttle = 1.0
		await physics_frame
	_check("passengers go where the driver goes", jeep.global_position.distance_to(from) > 8.0 and player.global_position.distance_to(jeep.global_position) < 3.0, "%.1f" % player.global_position.distance_to(jeep.global_position))
	mate.leave_world()
	mate.place_at(jeep.global_position + Vector3(8, 0.5, 0), 0.0)
	await _seconds(1.5)
	player.swap_seat()
	player.swap_seat()
	await _seconds(0.2)
	_check("with the driver gone, it can take the wheel", jeep.driver == player and player.spot == 0 and jeep.riders[0] == null)
	player.interact()
	await _seconds(1.2)
	_check("and then gets out", player.kart == null and jeep.everyone().is_empty())
	var boat: Kart = karts.filter(func(kart: Kart) -> bool: return kart.stats.floats)[0]
	var crew: Array = game.players.filter(func(there: Object) -> bool: return there.team == me.team).slice(0, 4)
	for i in crew.size():
		crew[i].dummy.get_in(boat, i)
	await _seconds(0.4)
	_check("a boat takes four", boat.everyone().size() == 4 and boat.place_for(player) == -1)
	await _seconds(3.0)
	_battle.items.explode(boat.global_position + Vector3.UP, foe, 1.0)
	await _seconds(0.3)
	_check("and a rocket throws all of them out", boat.everyone().is_empty())
	await _seconds(6.0)
	var flak: Kart = karts.filter(func(kart: Kart) -> bool: return kart.stats.is_fixed and not IslandShip.is_aboard(kart.global_position))[0]
	var by: Object = game.players.filter(func(there: Object) -> bool: return there.team == 1 and there.back_in < 0.0)[0]
	_clear(game, [by])
	var gunner: Node = by.dummy
	gunner.place_at(flak.global_position + Vector3(0, 0.2, 2.6), 0.0)
	await _press_get_in(gunner)
	_check("someone can sit at an anti-air gun", gunner.kart == flak and Items.has_turret(gunner), "%.1f m away" % gunner.global_position.distance_to(flak.global_position))
	var at := flak.global_position
	var raid: Node = _battle.raid
	var caller: Object = game.players.filter(func(there: Object) -> bool: return there.team == 0 and there.back_in < 0.0)[0]
	raid.reload = 0.0
	raid.call_in(caller.dummy)
	_check("a raid comes for the other team", raid.against == 1 and _battle.flying_against(1).size() == 5 and _battle.flying_against(0).is_empty())
	var brain: Node = gunner.get_node("Brain")
	brain.skill = 1.0
	brain.process_mode = Node.PROCESS_MODE_INHERIT
	var fewest := 5
	for i in 60 * 13:
		await physics_frame
		if raid._left > 0.0:
			fewest = mini(fewest, _battle.flying_against(1).size())
	_check("a sharp gunner gets one or more", fewest < 5, "%d left" % fewest)
	_check("and the gun stays where it is", flak.global_position.distance_to(at) < 0.01)
	await _seconds(8.0)
	_check("then goes back to the fight", gunner.kart != flak)


## Taking off, bombs, guns, parachutes and what is left when it goes wrong.
func _planes(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team)[0]
	for there: Object in game.players:
		there.dummy.leave_world()
	_clear(game, [me])
	var plane: Kart = _battle._planes[0]
	_check("six planes, two on each ship", _battle._planes.size() == 6 and IslandShip.is_aboard(plane.global_position))
	player.place_at(plane.global_position + plane.global_basis * Vector3(-2.6, -1.6, 0), 0.0)
	await _seconds(0.3)
	await _press_get_in(player)
	_check("people can get in from the deck", player.kart == plane, "%.1f m away" % player.global_position.distance_to(plane.global_position))
	player.get_in(plane)
	player.follows_aim = true
	player.aim = (-plane.global_basis.z + Vector3.UP * 0.15).normalized()
	for i in 60 * 5:
		plane.throttle = 1.0
		await physics_frame
	_check("it takes off", plane.is_aloft and plane.global_position.y > 12.0, "%.0f m up" % plane.global_position.y)
	player.aim = Vector3(1, 0, 0)
	await _seconds(3.0)
	var way := -plane.global_basis.z
	_check("and goes where its pilot looks", way.dot(Vector3(1, 0, 0)) > 0.97 and absf(plane.global_basis.get_euler().z) < 0.2, str(way))
	var height := plane.global_position.y
	await _seconds(2.0)
	_check("without sinking", absf(plane.global_position.y - height) < 3.0, "%.1f" % (plane.global_position.y - height))
	_check("with its wheels up", not plane._gear.visible)
	# Over someone who should have moved.
	foe.dummy.place_at(IslandGround.on_round(-0.5, 0.0, 0.1), 0.0)
	_battle._safe[foe.dummy] = 0.0
	var at: Vector3 = foe.dummy.global_position
	plane.global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 30, 60))
	plane.linear_velocity = Vector3(0, 0, -34)
	plane._last_velocity = plane.linear_velocity
	for i in 10:
		await physics_frame
	plane.drift_held = true
	await _seconds(0.1)
	_check("a bomb is gone", _battle.items.my_bombs == 1)
	plane.drift_held = false
	await _seconds(2.6)
	_check("and so is whoever was under it", foe.back_in >= 0.0 or foe.health < 0.6, "%.2f" % foe.health)
	var by: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
	_battle.items.hit_plane(plane, Weapon.Shot.FLAK, by.dummy)
	_check("flak dents it", plane.dents > 0.05 and plane.dents < 0.2, str(plane.dents))
	player.interact()
	await _seconds(1.2)
	_check("whoever jumps gets a parachute", player.kart == null and player.is_under_chute and player.velocity.y > -6.0, str(player.velocity))
	await _seconds(12.0)
	_check("which goes away on the ground", not player.is_under_chute and me.back_in < 0.0, "%.1f m up" % player.global_position.y)
	_check("the empty plane crashed", _battle._gone.has(0) or plane.global_position.distance_to(_battle._homes[0].origin) < 2.0, str(plane.global_position))
	await _seconds(9.0)
	_check("and another one waits where it stood", plane.global_position.distance_to(_battle._homes[0].origin) < 2.0 and plane.dents == 0.0, str(plane.global_position))
	plane = _battle._planes[1]
	player.place_at(IslandGround.on_round(0.45, 0.0, 0.1), 0.0)
	await _seconds(0.5)
	player.get_in(plane)
	plane.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 40, 60))
	plane.linear_velocity = Vector3(0, 0, -30)
	plane._last_velocity = plane.linear_velocity
	player.aim = Vector3(0, 0, -1)
	await _seconds(3.4)
	_battle._safe[player] = 0.0
	for i in 12:
		_battle.items.hit_plane(plane, Weapon.Shot.SLUG, by.dummy)
		if _battle._gone.has(_battle._karts.find(plane)):
			break
	await _seconds(0.3)
	_check("enough of it brings a plane and its pilot down", _battle._gone.has(_battle._karts.find(plane)) and player.kart == null and me.back_in >= 0.0, "%s %s" % [_battle._gone, me.health])


func _watch(game: Node) -> void:
	var player: Node = _battle.player
	_battle._add_brain(player)
	var seconds := int(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") else 120
	var far := {}
	var drives := 0
	var stuck := {}
	var worst := 0
	var last := {}
	var started := Time.get_ticks_msec()
	for i in seconds:
		await _seconds(1.0)
		if game.phase != 2:
			break
		for there: Object in game.players:
			var at: Vector3 = there.dummy.global_position
			if not at.is_finite():
				_check("nobody flies off", false)
			drives += int(there.dummy.state == 2)
			var still: bool = there.back_in < 0.0 and at.distance_to(last.get(there, Vector3.INF)) < 0.25
			stuck[there] = stuck.get(there, 0) + 1 if still else 0
			if stuck[there] > worst:
				worst = stuck[there]
				if worst > 10:
					print("  still for %d s: %s at %s state %d" % [worst, there.dummy.name, at, there.dummy.state])
			last[there] = at
	var hits := 0
	var losses := 0
	var captures := 0
	for there: Object in game.players:
		hits += there.hits
		losses += there.losses
		captures += there.captures
	print("  %d s: flags %s, tickets %s, hits %d, losses %d, captures %d, seconds driven %d, %.1f ms a step" % [seconds, game.posts.map(func(post: Object) -> int: return post.holder), game.tickets, hits, losses, captures, drives, (Time.get_ticks_msec() - started) / (seconds * 60.0)])
	_check("robots fight", hits > 10, str(hits))
	_check("and go for the flags", captures > 0, str(captures))
	_check("nobody stands still for long", worst < 20, "%d s" % worst)


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, ok: bool, more := "") -> void:
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", what, more])
	_failures += int(not ok)

extends SceneTree
## A battle on Crash Island with robots, and the rules one at a time.
## Run: godot --headless --fixed-fps 60 --path . -s tests/island_test.gd
## One part at a time, with ONLY=rules, eyes, doors, sea, guns, rides, spots, ladders, wrecks, mines, ski (Cold Snap), gunners, dugouts, demolition, landings or planes: "guns" ends the battle.

var _failures := 0
var _first := []
var _battle: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").robots = 9
	load("res://menu/settings.gd").keeps_changes = false
	load("res://island/island_shell.gd").keeps_records = true
	_battle = load("res://snow/snow_battle.tscn" if OS.get_environment("MAP") == "snow" else "res://island/island_battle.tscn").instantiate()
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
	if only in ["", "eyes"]:
		await _eyes(player, game)
	if only in ["", "doors"]:
		await _through_doors(player)
	if only in ["", "trenches"]:
		_defenses()
		await _trenches(player)
		await _over_the_trench(player)
	if only in ["", "bridges"]:
		await _bridges(player, game)
	if only in ["", "sea"]:
		await _sea(player, game)
	if only in ["", "guns"]:
		await _guns_and_tickets(player, game)
	if only in ["", "rides"]:
		await _rides(player, game)
	if only in ["", "wrecks"]:
		await _wrecks(player, game)
	if only in ["", "armory"]:
		await _armory(player, game)
	if only in ["", "mines"]:
		await _mines(player, game)
	if only in ["", "ski"] and IslandGround.land is SnowLand:
		await _ski(player)
	if only in ["", "gunners"]:
		await _gunners(player, game)
	if only in ["", "dugouts"]:
		await _dugouts(player, game)
	if only in ["", "demolition"]:
		await _demolition(player, game)
	if only in ["", "ladders"]:
		_walk_throughs()
		_odd_shapes()
		_growth()
		await _ladders(player)
	if only in ["", "spots"]:
		await _parked()
		await _spotting(player, game)
	if only in ["", "landings"]:
		await _landings(player, game)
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


## The sides there is sea on. Cold Snap has a lake in the middle.
func _shores() -> Array:
	return [1.0] if IslandGround.land.span >= PI else [-1.0, 1.0]


## The beach stays outside.
func _run_ashore(boat: Node) -> void:
	var worst := -INF
	for by: float in [0.6, -1.1, 1.7]:
		var from := IslandGround.on_round(by, _shores()[0] * (IslandGround.half_width(by) + 9.0))
		var way := (IslandGround.on_round(by, 0.0) - from).slide(Vector3.UP).normalized()
		boat.place_at(Vector3(from.x, 0.2, from.z), atan2(-way.x, -way.z))
		for i in 150:
			boat.throttle = 1.0
			await physics_frame
			for spot in 15:
				var at: Vector3 = boat.global_transform * Vector3((spot % 3 - 1) * 0.9, -0.12, (spot / 3 - 2) * 1.2)
				worst = maxf(worst, IslandGround.height(at.x, at.z) - at.y)
	_check("no sand comes through its floor", boat.is_in_sand and worst < 0.0, "%.2f" % worst)


## Boats stop on the beach, whatever their driver wants, and get off it again.
func _stays_at_the_beach(boat: Node) -> void:
	var furthest := 0.0
	var creep := 0.0
	var are_afloat := true
	for by: float in [0.6, -1.1, 1.7]:
		for side: float in _shores():
			var from := IslandGround.on_round(by, side * (IslandGround.half_width(by) + 12.0))
			var way := (IslandGround.on_round(by, 0.0) - from).slide(Vector3.UP).normalized()
			boat.place_at(Vector3(from.x, 0.2, from.z), atan2(-way.x, -way.z))
			var aground := Vector3.INF
			for i in 60 * 5:
				boat.throttle = 1.0
				boat.steer = sin(i * 0.05)
				await physics_frame
				if aground == Vector3.INF and boat.is_in_sand:
					aground = boat.global_position
				if i == 60 * 3:
					from = boat.global_position
			if OS.has_environment("SHOW"):
				print("  beach ", by, " side ", side, " aground ", aground, " now ", boat.global_position, " after 3 s ", from)
			furthest = maxf(furthest, aground.distance_to(boat.global_position))
			creep = maxf(creep, from.distance_to(boat.global_position))
			boat.steer = 0.0
			# Longer where a tank trap has turned it.
			for i in 60 * 8:
				boat.throttle = -1.0
				await physics_frame
				if i > 60 * 4 and not boat.is_in_sand:
					break
			are_afloat = are_afloat and not boat.is_in_sand
			if OS.has_environment("SHOW"):
				print("  beach ", by, " side ", side, " backed to ", boat.global_position, " in sand ", boat.is_in_sand, " blocked ", _battle.shell.blocked.filter(func(thing: Array) -> bool: return thing[0].distance_to(Vector2(boat.global_position.x, boat.global_position.z)) < 6.0))
			boat.throttle = 0.0
	_check("boats go no further than the beach", furthest < 9.0 and creep < 0.5, "%.1f m of sand, then %.2f m" % [furthest, creep])
	_check("and can back out again", are_afloat)


## What is wrong with what someone sees of themselves: nothing but arms, which
## come from below the view and never show where they end.
func _seen_of_self(player: Node) -> Array:
	var camera: Camera3D = _battle.get_node("FollowCamera")
	var faults := []
	for part: Node in player.get_node("Parts").get_children():
		if part.get_node("Skin").cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			faults.append(part.name)
	# Nor anything they wear or have on their back.
	var view: Node = player.item_view
	for thing: GeometryInstance3D in player.find_children("*", "GeometryInstance3D", true, false):
		if thing is CPUParticles3D or not thing.is_visible_in_tree() or thing.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or view._arms.is_ancestor_of(thing):
			continue
		if view.get_node("Hold").is_ancestor_of(thing) and Weapon.is_gun(player.item):
			continue
		faults.append(str(player.get_path_to(thing)))
	for side: String in ["L", "R"]:
		var arm: MeshInstance3D = player.item_view._arms.arm(side)
		if not arm.is_visible_in_tree():
			continue
		var was_out := false
		var end: float = arm.get_aabb().end.y
		for i in 60:
			var is_in := camera.is_position_in_frustum(arm.global_transform * Vector3(0, lerpf(0.0, end, i / 59.0), 0))
			if is_in and was_out or is_in and i == 59:
				faults.append("arm %s ends in view" % side)
				break
			was_out = not is_in
	return faults


## Out of their own eyes, on foot: no body, and both hands on the gun, however
## they look.
func _eyes(player: Node, game: Node) -> void:
	var camera: Camera3D = _battle.get_node("FollowCamera")
	var view: Node = player.item_view
	_clear(game, [game.player_of(player)])
	player.place_at(IslandGround.on_round(0.45, 0.0, 0.1), 0.0)
	await _seconds(4.0)
	var faults := []
	var loose := []
	var lost := []
	for kind: Item.Kind in [Item.Kind.RIFLE, Item.Kind.MACHINE_GUN, Item.Kind.SNIPER, Item.Kind.BAZOOKA, Item.Kind.GRENADE, Item.Kind.DYNAMITE]:
		player.item = kind
		for look: float in [0.0, -1.4, -0.7, 0.7, 1.1]:
			for aims in [false, true]:
				player.grab_held = aims
				for i in 30:
					camera._pitch = look
					player.grab_held = aims
					await physics_frame
				var name: String = Item.Kind.keys()[kind]
				for fault: String in _seen_of_self(player):
					faults.append([name, look, aims, fault])
				if view.is_scoped:
					continue
				var gun: Node3D = view.get_node("Hold")
				if not camera.is_position_in_frustum(view.tip()):
					lost.append([name, look, aims])
				for side: String in ["L", "R"] if Weapon.is_long(kind) else ["R"]:
					var arm: MeshInstance3D = view._arms.arm(side)
					var hand: Vector3 = arm.global_transform * Vector3(0, -0.14, 0)
					var grip: Vector3 = gun.global_transform * (Weapon.GRIPS[kind] if side == "L" else Weapon.HANDLES[kind])
					if not arm.is_visible_in_tree() or hand.distance_to(grip) > 0.1:
						loose.append([name, look, aims, side, snappedf(hand.distance_to(grip), 0.01)])
	player.grab_held = false
	# With a jetpack on the back, before and while it burns.
	player.item = Item.Kind.JETPACK
	for burns: bool in [false, true]:
		if burns:
			_battle.items.use(player)
		for look: float in [0.0, -1.4, 0.9]:
			for i in 20:
				camera._pitch = look
				await physics_frame
			if burns != player.is_jetting:
				faults.append("no jetpack")
			for fault: String in _seen_of_self(player):
				faults.append(["JETPACK", look, burns, fault])
	var pack: Array = view.get_node("Hold").find_children("*", "GeometryInstance3D", true, false)
	FollowCamera.uses_eyes = false
	await _seconds(0.5)
	_check("everyone else sees a jetpack", player.is_jetting and not pack.is_empty() and pack.all(func(part: GeometryInstance3D) -> bool: return part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON))
	FollowCamera.uses_eyes = true
	player.is_jetting = false
	player.item = Item.Kind.RIFLE
	player.place_at(IslandGround.on_round(0.45, 0.0, 0.1), 0.0)
	await _seconds(1.0)
	_check("nobody sees their own body, or where their arms end", faults.is_empty(), str(faults.slice(0, 6)))
	_check("both hands are on the gun", loose.is_empty(), str(loose.slice(0, 6)))
	_check("which never drops out of view", lost.is_empty(), str(lost.slice(0, 6)))
	FollowCamera.uses_eyes = false
	await _seconds(0.5)
	var is_whole: bool = player.shows_body and not view._arms.visible
	for part: Node in player.get_node("Parts").get_children():
		is_whole = is_whole and part.get_node("Skin").cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_check("from behind there is a whole body", is_whole)
	FollowCamera.uses_eyes = true
	player.item = Item.Kind.RIFLE
	await _seconds(0.5)


## The view over the gun of a jeep or a boat: in the gunner's eyes, never under
## water, and with the gun on what is in the middle.
func _over_the_gun(player: Node, kart: Kart, what: String) -> void:
	var camera: Camera3D = _battle.get_node("FollowCamera")
	player.follows_aim = true
	var furthest := 0.0
	var worst := 0.0
	var is_dry := true
	var faults := []
	for look: Vector2 in [Vector2(0, 0), Vector2(0, 0.9), Vector2(2.0, 0.6), Vector2(-2.6, 0.95), Vector2(0.6, -0.15)]:
		for i in 80:
			camera._aside = look
			player.aim = -camera.global_basis.z
			await physics_frame
		furthest = maxf(furthest, camera.global_position.distance_to(player._parts["Head"].global_position))
		is_dry = is_dry and camera.global_position.y > 1.2
		faults.append_array(_seen_of_self(player))
		worst = maxf(worst, rad_to_deg(kart.way_of_gun().angle_to(Aiming.target(player) - kart.muzzle())))
	_check("the gunner of a %s looks out of their own eyes" % what, furthest < 0.6 and not player.shows_body and is_dry, "%.2f m from the head" % furthest)
	_check("and sees only their arms", faults.is_empty(), str(faults.slice(0, 5)))
	_check("and the %s shoots at what is in the middle" % what, worst < 1.5, "%.1f degrees off" % worst)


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
	# Up the middle of the door.
	for i in 156:
		var at: Vector3 = boat.global_transform.affine_inverse() * player.global_position
		player.move_input = boat.global_basis * Vector3(clampf(-at.x, -1.0, 1.0), 0, 0.6)
		await physics_frame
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


## Nothing stands in anything else, hangs in the air or is in the way of boats.
func _defenses() -> void:
	var inside := []
	var things: Array = _battle.shell.blocked
	for i in things.size():
		for k in i:
			var one: Array = things[i]
			var other: Array = things[k]
			if one[0].distance_to(other[0]) > one[1].length() + other[1].length():
				continue
			# Only what has room around it: single things, away from huts and trenches.
			if minf(one[1].x, one[1].y) < 0.7 or minf(other[1].x, other[1].y) < 0.7 or one[1].length() > 3.0 or other[1].length() > 3.0:
				continue
			if Geometry2D.intersect_polygons(_corners(one, -0.05), _corners(other, -0.05)).size():
				inside.append([one[0].round(), other[0].round()])
	_check("nothing big stands in anything else", inside.is_empty(), "%d things, %s" % [things.size(), inside.slice(0, 5)])
	var steel := []
	var traps := 0
	for i in range(0, IslandShell.records.size()):
		var piece: Array = IslandShell.records[i]
		if not piece[0] is BoxMesh or not (piece[0].size - Vector3(IslandDefenses.BEAM, 0.03, IslandDefenses.THICK)).is_zero_approx():
			continue
		traps += 1
		# One end of every beam is on the ground.
		var lowest := INF
		for end: float in [-1.0, 1.0]:
			var tip: Vector3 = piece[1] * Vector3(end * IslandDefenses.BEAM / 2.0, 0, 0)
			lowest = minf(lowest, tip.y - IslandGround.ground_at(tip.x, tip.z))
		if lowest > 0.12 or lowest < -0.45:
			steel.append(snappedf(lowest, 0.01))
	_check("tank traps stand on the ground", steel.is_empty() and traps > 200, "%d traps, %s" % [traps / 6, steel.slice(0, 8)])
	var shut := []
	for which in 5:
		for from: Vector3 in [Vector3(-330, 0, -60), Vector3(330, 0, -60), Vector3(0, 0, -60)]:
			var way := IslandMap.sea_way(from, which)
			for i in range(1, way.size()):
				for share in 11:
					var at := way[i - 1].lerp(way[i], share / 10.0)
					for thing: Array in things:
						if IslandGround.shore(thing[0].x, thing[0].y) > 0.86 and IslandShip.ship_at(Vector3(thing[0].x, 5.0, thing[0].y)) < 0:
							var gap: Vector2 = (at - thing[0]).rotated(thing[2]).abs() - thing[1]
							if gap.max(Vector2.ZERO).length() < 3.5:
								shut.append([which, thing[0].round()])
	_check("boats get through to every beach", shut.is_empty(), str(shut.slice(0, 5)))


func _corners(thing: Array, more: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		found.append(thing[0] + (corner * (thing[1] + Vector2.ONE * more)).rotated(-thing[2]))
	return found


## Down into every trench at one end and out at the other without a jump, a look
## over the edge, and out over the side with one.
func _trenches(player: Node) -> void:
	var stuck := []
	var shallow := []
	var gaps := []
	for line in IslandGround.land.trenches:
		var sides := IslandGround.trench_sides(line)
		# The floor and the walls leave no hole.
		for piece in line.size() - 1:
			for i in 40:
				var share := (i + 0.5) / 40
				for across: float in [-0.97, -0.6, 0.0, 0.6, 0.97]:
					var side: PackedVector2Array = sides[0 if across < 0.0 else 1]
					var at := line[piece].lerp(line[piece + 1], share).lerp(side[piece].lerp(side[piece + 1], share), absf(across))
					var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 15.0, at.y), Vector3(at.x, -5.0, at.y), Dummy.WORLD)
					var hit := root.get_world_3d().direct_space_state.intersect_ray(ray)
					var floor_at := IslandGround.trench_floor(line, sides, piece, share)[1].y
					if not hit or hit.position.y < floor_at - 0.15 or absf(across) < 0.7 and hit.position.y > floor_at + 0.15:
						gaps.append([at.round(), snappedf(hit.position.y - floor_at, 0.01) if hit else INF])
		for back in 2:
			var way := line.duplicate()
			if back:
				way.reverse()
			var start := way[0] + (way[0] - way[1]).normalized() * 1.5
			way.append(way[-1] + (way[-1] - way[-2]).normalized() * 1.5)
			player.place_at(IslandGround.on(start.x, start.y, 0.1), 0.0)
			var next := 0
			var deepest := 0.0
			for i in 60 * 11:
				var here := Vector2(player.global_position.x, player.global_position.z)
				if here.distance_to(way[next]) < 0.4:
					next += 1
					if next == way.size():
						break
				var gap := way[next] - here
				player.move_input = Vector3(gap.x, 0, gap.y).normalized()
				await physics_frame
				deepest = maxf(deepest, IslandGround.ground_at(here.x, here.y) - player.global_position.y)
			if next < way.size():
				stuck.append([start.round(), next])
			if deepest < IslandGround.TRENCH_DEPTH - 0.1:
				shallow.append(snappedf(deepest, 0.01))
	player.move_input = Vector3.ZERO
	_check("trenches have no holes", gaps.is_empty(), "%s" % [gaps.slice(0, 6)])
	_check("one can walk through every trench", stuck.is_empty(), str(stuck))
	_check("and is down in it", shallow.is_empty(), str(shallow))
	var line := IslandGround.land.trenches[0]
	var middle := (line[1] + line[2]) / 2.0
	var edge := IslandGround.ground_at(middle.x, middle.y)
	player.place_at(Vector3(middle.x, edge - IslandGround.TRENCH_DEPTH + 0.05, middle.y), 0.0)
	await _seconds(0.5)
	var standing := Aiming.eye(player).y - edge
	player.crouch_held = true
	await _seconds(0.6)
	var low: float = player._parts["Head"].global_position.y + 0.2 - edge
	player.crouch_held = false
	_check("standing, one sees over the bags", standing > 0.42, "%.2f m above the edge" % standing)
	_check("crouching, one is hidden", low < 0.3, "%.2f m above the edge" % low)
	await _shoot_out(player)
	await _seconds(0.3)
	var way := (line[2] - line[1]).normalized().orthogonal()
	for side: float in [-1.0, 1.0]:
		var at := line[1].lerp(line[2], 0.2)
		player.place_at(Vector3(at.x, edge - IslandGround.TRENCH_DEPTH + 0.1, at.y), 0.0)
		await _seconds(0.3)
		player.move_input = Vector3(way.x, 0, way.y) * side
		await _seconds(0.4)
		player.jump()
		await _seconds(0.9)
		player.move_input = Vector3.ZERO
		_check("and one can jump out", IslandGround.trench_at(player.global_position.x, player.global_position.z) < 0 and player.global_position.y > edge - 0.4, str(player.global_position))
	var out: PackedVector2Array = _battle.map.way(Vector3(middle.x, edge - 1.0, middle.y), _battle.shell.posts[0])
	_check("robots know the way out", out.size() > 3 and Geometry2D.is_point_in_polygon(out[0], IslandGround.trench_outline(line)) and IslandGround.trench_at(out[4].x, out[4].y) < 0, str(out.slice(0, 5)))
	var lost := []
	for from in 5:
		for to in 5:
			var there: PackedVector2Array = _battle.map.way(_battle.shell.posts[from], _battle.shell.posts[to])
			if there[-1].distance_to(Vector2(_battle.shell.posts[to].x, _battle.shell.posts[to].z)) > 5.0:
				lost.append([from, to])
			for i in range(1, there.size()):
				if IslandGround.trench_at((there[i].x + there[i - 1].x) / 2.0, (there[i].y + there[i - 1].y) / 2.0) >= 0:
					lost.append(there[i].round())
	_check("and walk around it", lost.is_empty(), str(lost.slice(0, 5)))


## Where one can see over the bags, bullets go over them too.
func _shoot_out(player: Node) -> void:
	var items: Items = _battle.items
	items.stock(player, [Item.Kind.RIFLE, Item.Kind.GRENADE])
	var blocked := []
	var seen := 0
	var blind := 0
	for spot: Object in _battle.trenches.spots:
		for aims: bool in [false, true]:
			player.place_at(spot.at + Vector3.UP * 0.05, 0.0)
			player.follows_aim = true
			player.grab_held = aims
			await _seconds(0.3)
			var sees := false
			for far: float in [12.0, 10.0, 8.0, 6.5]:
				var at: Vector3 = spot.at + spot.out * far
				at = IslandGround.on(at.x, at.z, 0.9)
				if root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(spot.at.x, Aiming.eye(player).y, spot.at.z), at, Dummy.WORLD)).is_empty():
					sees = true
					player.aim = (at - Aiming.eye(player)).normalized()
					break
			if not sees:
				blind += int(aims)
				if aims:
					print("  blind at ", spot.at.snappedf(0.1), " towards ", spot.out.snappedf(0.1))
				continue
			seen += int(aims)
			items._shots.clear()
			items._reloads.erase(player)
			items.fill(player)
			items.use(player)
			var flown := 0.0
			var start: Vector3 = items._shots[0].node.global_position if not items._shots.is_empty() else Vector3.INF
			for i in 8:
				if items._shots.is_empty():
					break
				flown = start.distance_to(items._shots[0].node.global_position)
				await physics_frame
			if flown < 6.0:
				blocked.append([spot.trench, _battle.trenches.spots.find(spot), aims, snappedf(flown, 0.1)])
	player.grab_held = false
	_check("one sees who comes up from every place", blind == 0, "from %d, not from %d" % [seen, blind])
	_check("and shoots over the bags, aiming or not", blocked.size() <= seen / 8, "%d not: %s" % [blocked.size(), blocked.slice(0, 8)])


## Vehicles bounce through or get out again.
func _over_the_trench(player: Node) -> void:
	for number in 6:
		var which := number % 2
		var line := IslandGround.land.trenches[2]
		var middle := line[1].lerp(line[2], 0.55)
		var way := (line[2] - line[1]).normalized().orthogonal()
		if number >= 4:
			middle = line[1]
		elif number >= 2:
			middle = Vector2.INF
			# Where no tree and no bag is in the way.
			for other in IslandGround.land.trenches:
				for i in 60:
					var piece := i / 20
					var at := other[piece].lerp(other[piece + 1], 0.1 + 0.04 * (i % 20))
					var off := (other[piece + 1] - other[piece]).normalized().orthogonal()
					if middle == Vector2.INF and range(-10, 11).all(func(far: int) -> bool: return _is_clear(at + off * far)):
						middle = at
						way = off
			_check("there is a place to drive over a trench", middle != Vector2.INF, str(middle.round()))
		var kart: Node = _battle._karts.filter(func(there: Object) -> bool: return there.stats == Level.MOTOR_POOL[which])[0]
		var results := []
		for speed: float in [0.35, 1.0]:
			var from := middle - way * 9.0
			kart.place_at(IslandGround.on(from.x, from.y, 1.2), atan2(-way.x, -way.y))
			player.get_in(kart)
			var furthest := -INF
			for i in 60 * 5:
				kart.throttle = speed
				kart.steer = 0.0
				if i % 30 == 0 and OS.has_environment("SHOW"):
					print("  ", kart.global_position.snappedf(0.1), " tipped ", snappedf(kart.global_basis.y.y, 0.01))
				await physics_frame
				furthest = maxf(furthest, (Vector2(kart.global_position.x, kart.global_position.z) - middle).dot(way))
			var here := Vector2(kart.global_position.x, kart.global_position.z)
			if furthest > 4.0:
				# Over it, whatever it ran into after that.
				results.append(snappedf(furthest, 0.1))
				continue
			if here.distance_to(middle) < 4.0:
				# Stuck, so back out.
				if OS.has_environment("SHOW"):
					var around := PhysicsShapeQueryParameters3D.new()
					around.shape = BoxShape3D.new()
					around.shape.size = Vector3(2.6, 0.9, 4.6)
					around.transform = kart.global_transform.translated_local(Vector3.UP * 0.35)
					around.exclude = [kart.get_rid(), kart.shell.get_rid()]
					for hit in root.get_world_3d().direct_space_state.intersect_shape(around, 12):
						var holder: Node3D = hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape)) if hit.collider is StaticBody3D else hit.collider
						print("  touches ", hit.collider.name, " ", holder.get("shape"), " ", holder.global_position, " size ", holder.shape.get("size") if holder.get("shape") else "")
				for i in 60 * 4:
					kart.throttle = -1.0
					if i % 30 == 0 and OS.has_environment("SHOW"):
						print("  back ", kart.global_position.snappedf(0.1), " tipped ", snappedf(kart.global_basis.y.y, 0.01), " up ", kart.global_basis.y)
					await physics_frame
				here = Vector2(kart.global_position.x, kart.global_position.z)
			results.append(snappedf((here - middle).dot(way), 0.1))
		kart.throttle = 0.0
		_check("%s gets over a trench%s" % [kart.stats.resource_path.get_file(), [", or back from one with bags", "", " where it bends"][number / 2]], results.all(func(far: float) -> bool: return absf(far) > 3.0), str(results))


func _is_clear(at: Vector2) -> bool:
	return _battle.shell.blocked.all(func(thing: Array) -> bool:
		if absf(thing[1].y - IslandGround.TRENCH_HALF - 0.25) < 0.01:
			return true
		return (((at - thing[0]).rotated(thing[2]).abs() - thing[1]) as Vector2).max(Vector2.ZERO).length() > 1.7)


## Boats float, jeeps don't, and people only for a while.
func _hop_off(player: Node) -> void:
	player.leave_world()
	player.place_at(IslandGround.on_round(-0.4, 0.0, 0.1), 0.0)


## From one side of a bridge to the other, on wheels. Returns how far along the
## road it got, from the middle, and how high it was there.
func _drive_over(player: Node, kart: Kart, bridge: Node3D, from: float, seconds: float) -> Vector2:
	kart.fix()
	var start := bridge.to_global(Vector3(0.0, 0.0, from))
	kart.place_at(IslandGround.on(start.x, start.z, 1.0), bridge.global_rotation.y + (PI if from < 0.0 else 0.0))
	player.get_in(kart)
	await _seconds(1.2)
	var furthest := from
	for i in int(seconds * 60.0):
		kart.throttle = 1.0
		var there := bridge.to_local(kart.global_position)
		# Back to the middle of the road, a bit further on.
		var way := bridge.to_global(Vector3(0, there.y, there.z - signf(from) * 9.0)) - kart.global_position
		kart.steer = clampf((-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(way.slide(Vector3.UP), Vector3.UP) * 2.2, -1.0, 1.0)
		await physics_frame
		if player.kart != kart:
			# Went for a swim.
			break
		if OS.has_environment("SHOW") and i % 12 == 0:
			print("  ", bridge.to_local(kart.global_position), " ", kart.linear_velocity.length(), " wheels ", kart.wheels_on_ground)
		furthest = minf(furthest, there.z) if from > 0.0 else maxf(furthest, there.z)
		if absf(furthest) > 17.0 and signf(furthest) != signf(from):
			break
	var high := kart.global_position.y
	_hop_off(player)
	kart.throttle = 0.0
	_battle._park(_battle._karts.find(kart))
	return Vector2(furthest, high)


## Along the way robots would take. Returns the seconds that took, and how close
## to the middle of the road and how low they were over the water.
func _walk_over(player: Node, from: Vector3, to: Vector3) -> Vector3:
	player.place_at(from, 0.0)
	await _seconds(0.3)
	var way: PackedVector2Array = _battle.map.way(player.global_position, to)
	var next := 0
	var most_aside := 0.0
	var lowest := INF
	for i in 60 * 40:
		var here := Vector2(player.global_position.x, player.global_position.z)
		while next < way.size() and way[next].distance_to(here) < 1.3:
			next += 1
		if next == way.size():
			player.move_input = Vector3.ZERO
			return Vector3(i / 60.0, most_aside, lowest)
		var gap := (way[next] - here).normalized()
		player.move_input = Vector3(gap.x, 0, gap.y)
		await physics_frame
		var there := IslandGround.cut_gap(player.global_position.x, player.global_position.z)
		if absf(there.x) < 3.0:
			most_aside = maxf(most_aside, absf(there.y))
			lowest = minf(lowest, player.global_position.y)
	player.move_input = Vector3.ZERO
	if OS.has_environment("SHOW"):
		print("  stuck at ", IslandGround.cut_gap(player.global_position.x, player.global_position.z), player.global_position, " next ", next, " of ", way)
	return Vector3(INF, most_aside, lowest)


## Over them, under them, and what happens when one is blown up.
func _bridges(player: Node, game: Node) -> void:
	_clear(game, [game.player_of(player)])
	var jeep: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats == Level.MOTOR_POOL[0])[0]
	var tank: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats == Level.MOTOR_POOL[1])[0]
	var boat: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats.floats)[0]
	for bridge in _battle.bridges:
		var name_of := "east" if bridge.side > 0.0 else "west"
		if OS.get_environment("SIDE") not in ["", name_of]:
			continue
		var worst := INF
		for i in 60:
			for x: float in [-3.0, 0.0, 3.0]:
				var at: Vector3 = bridge.to_global(Vector3(x, 0, lerpf(-12.8, 12.8, i / 59.0)))
				worst = minf(worst, IslandBridge.deck_at(at.x, at.z) - IslandGround.height(at.x, at.z))
		_check("no ground comes through the %s bridge" % name_of, worst > 0.0, "%.2f" % worst)
		for ride: Array in [[jeep, 26.0], [tank, -26.0]]:
			var got := await _drive_over(player, ride[0], bridge, ride[1], 7.0)
			_check("a %s drives over the %s bridge" % [ride[0].stats.display_name, name_of], absf(got.x) > 16.0 and signf(got.x) != signf(ride[1]) and got.y > 1.5, str(got))
		# On foot, and under it.
		var here: Vector3 = bridge.to_global(Vector3(1.0, 0, 19.0))
		var beyond: Vector3 = bridge.to_global(Vector3(-1.0, 0, -19.0))
		here = IslandGround.on(here.x, here.z, 0.1)
		beyond = IslandGround.on(beyond.x, beyond.z)
		var walk := await _walk_over(player, here, beyond)
		_check("robots know the way over it", walk.x < 12.0 and walk.y < 2.4 and walk.z > 3.0, "%.1f s, %.1f m aside, %.1f m up" % [walk.x, walk.y, walk.z])
		for seat in 2:
			var from: Vector3 = bridge.to_global(Vector3(-20.0, 0.3, 0.0))
			boat.place_at(from, bridge.global_rotation.y - PI / 2.0)
			player.get_in(boat, seat)
			await _seconds(0.5)
			var highest := 0.0
			for i in 60 * 5:
				boat.throttle = 0.8
				if seat:
					boat.linear_velocity = -boat.global_basis.z * 8.0
				await physics_frame
				highest = maxf(highest, player._parts["Head"].global_position.y + 0.2)
				if bridge.to_local(boat.global_position).x > 14.0:
					break
			_check("a boat fits under it, with someone %s" % ["at the wheel", "at the gun"][seat], bridge.to_local(boat.global_position).x > 13.0 and highest < IslandBridge.top(2.0) - 0.45, "%s, %.2f m high" % [bridge.to_local(boat.global_position), highest])
			_hop_off(player)
			boat.throttle = 0.0
		_battle._park(_battle._karts.find(boat))
		# From under it.
		here = bridge.to_global(Vector3(0.5, -0.4, 3.0))
		var swim := await _walk_over(player, here, beyond)
		_check("who fell in gets out again", swim.x < 25.0, "%.1f s" % swim.x)
		# Bang.
		_battle.items.explode(bridge.to_global(Vector3(0, IslandBridge.top(9.0), 14.0)), null, 1.25)
		_check("a shell next to it is not enough", bridge.is_whole())
		_battle.items.explode(bridge.to_global(Vector3(1.0, IslandBridge.top(0.0) + 0.2, 1.0)), null, 1.25)
		await _seconds(0.5)
		_check("but one on top takes out the middle", bridge.state == 1 and not bridge._frame.visible and bridge._stumps.visible)
		_check("for five minutes", absf(bridge.clock - 300.0) < 1.0, "%.1f s left" % bridge.clock)
		var got := await _drive_over(player, jeep, bridge, 26.0, 7.0)
		_check("nothing drives over that", got.x > -9.0, str(got))
		here = bridge.to_global(Vector3(1.0, 0, 19.0))
		walk = await _walk_over(player, IslandGround.on(here.x, here.z, 0.1), beyond)
		_check("robots swim instead", walk.x < 30.0 and walk.z < 1.0, "%.1f s, %.1f m aside, %.1f m up" % [walk.x, walk.y, walk.z])
		# And from the edge of the hole.
		here = bridge.to_global(Vector3(1.0, IslandBridge.top(5.2) + 0.2, 5.2))
		walk = await _walk_over(player, here, beyond)
		_check("or jump in from what is left", walk.x < 30.0, "%.1f s" % walk.x)
		var robot: Object = game.players.filter(func(there: Object) -> bool: return there.dummy.has_node("Brain"))[0]
		var brain: Node = robot.dummy.get_node("Brain")
		var start: Vector3 = bridge.to_global(Vector3(0, 0, 45.0))
		jeep.fix()
		jeep.place_at(IslandGround.on(start.x, start.z, 1.0), bridge.global_rotation.y)
		robot.dummy.get_in(jeep)
		brain._post = 1 if bridge.side < 0.0 else 4
		brain._until_rethink = 99.0
		brain.process_mode = Node.PROCESS_MODE_INHERIT
		if bridge.to_local(game.posts[brain._post].at).z > 0.0:
			brain._post = 0 if bridge.side < 0.0 else 3
		brain._road.clear()
		var has_got_out := -1.0
		for i in 60 * 12:
			brain._until_rethink = 99.0
			await physics_frame
			if robot.dummy.kart == null:
				has_got_out = i / 60.0
				break
		_check("a robot stops its jeep before the hole", has_got_out > 0.0 and absf(bridge.to_local(jeep.global_position).z) > 12.0, "after %.1f s at %s" % [has_got_out, bridge.to_local(jeep.global_position)])
		for i in 60 * 25:
			brain._until_rethink = 99.0
			await physics_frame
			if bridge.to_local(robot.dummy.global_position).z < -14.0:
				break
		_check("and goes on without it", bridge.to_local(robot.dummy.global_position).z < -14.0, str(bridge.to_local(robot.dummy.global_position)))
		brain.process_mode = Node.PROCESS_MODE_DISABLED
		robot.dummy.move_input = Vector3.ZERO
		robot.dummy.place_at(IslandGround.on_round(-0.5, 0.0, 0.1), 0.0)
		_battle._park(_battle._karts.find(jeep))
		# Nobody gets a plank through them.
		bridge.clock = minf(bridge.clock, 0.2)
		player.place_at(bridge.to_global(Vector3(0, IslandBridge.top(4.8) + 0.1, 4.8)), 0.0)
		await _seconds(1.0)
		_check("it waits for whoever stands there", bridge.state == 1)
		player.place_at(here + Vector3.UP * 0.1 + (here - beyond).slide(Vector3.UP).normalized() * 14.0, 0.0)
		await _seconds(5.0)
		_check("and is as good as new after a while", bridge.is_whole() and bridge._frame.visible and not bridge._stumps.visible and bridge._planks.all(func(part: Node3D) -> bool: return part.visible))
		got = await _drive_over(player, jeep, bridge, -26.0, 7.0)
		_check("and holds a jeep again", got.x > 16.0 and got.y > 1.5, str(got))


func _sea(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	await _seconds(1.5)
	var boat: Node = _battle._karts.filter(func(kart: Object) -> bool: return kart.stats.floats and kart.driver == null)[0]
	await _stays_behind()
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
	var ashore: Transform3D = boat.global_transform
	var was_at: int = player.spot
	player.get_in(boat)
	await _stays_at_the_beach(boat)
	player.get_in(boat, was_at)
	boat.place_at(ashore.origin, ashore.basis.get_euler().y)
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
	_check("nobody comes to harm by swimming", me.back_in < 0.0 and me.health == 1.0)
	player.go_limp(Vector3.UP * 3.0)
	player.come_apart()
	await _seconds(0.3)
	_check("falling apart takes a ticket", game.tickets[me.team] == tickets - 1 and me.back_in >= 0.0)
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
	_check("your head is on for every other camera", player.shows_body)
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
	# Somebody else's bullet does it too, but only one that hits, and so does a bang.
	for how: String in ["a bullet", "a bang"]:
		await _seconds(1.0)
		while player.state != 0:
			await physics_frame
		items.stock(player, [Item.Kind.SNIPER, Item.Kind.DYNAMITE])
		items.swap(player)
		player.aim = Vector3(1, 0.1, 0.0)
		items.use(player)
		await _seconds(3.0)
		var stick: Object = items._shots.filter(func(shot: Object) -> bool: return shot.kind == Weapon.Shot.CHARGE)[0]
		var there: Vector3 = stick.node.global_position
		var from := there + Vector3(0, 7, 3)
		if how == "a bullet":
			items._fire(foe.dummy, from, (there + Vector3(0.9, 0, 0) - from).normalized(), Weapon.Shot.BULLET)
			await _seconds(0.3)
			_check("a near miss leaves dynamite alone", stick in items._shots)
			items._fire(foe.dummy, from, (there - from).normalized(), Weapon.Shot.BULLET)
		else:
			items.explode(there + Vector3(3, 0.5, 0), foe.dummy, 0.3, Items.Event.KABOOM)
		await _seconds(0.4)
		_check("%s sets dynamite off" % how, stick not in items._shots and stick.is_lit and stick.by == foe.dummy)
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
	player.swap_seat()
	_check("the next seat of a jeep is the one with the gun", player.spot == 1 and Items.has_turret(player))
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
	# However long it takes.
	player._state_time = 500.0
	await _seconds(3.0)
	_check("and nobody who is out gets up again", player.state == Dummy.State.LIMP and player.is_in_pieces, str(player.state))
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
	_check("a driver leaves the gun alone", not Items.has_turret(mate) and jeep.gunner() == null)
	player.place_at(jeep.global_position + jeep.global_basis.x * 2.4, 0.0)
	await _press_get_in(player)
	_check("the same button gets on next to a mate", player.kart == jeep and player.spot == 1 and jeep.driver == mate, str(player.spot))
	_check("and gives the passenger the gun", Items.has_turret(player) and not Items.has_turret(mate))
	foe.place_at(jeep.global_position - jeep.global_basis.x * 2.4, 0.0)
	await _press_get_in(foe)
	_check("foes don't get a lift", foe.kart == null)
	_clear(game, [me, game.player_of(mate)])
	await _over_the_gun(player, jeep, "jeep")
	var from := jeep.global_position
	for i in 90:
		jeep.throttle = 1.0
		await physics_frame
	_check("passengers go where the driver goes", jeep.global_position.distance_to(from) > 8.0 and player.global_position.distance_to(jeep.global_position) < 3.0, "%.1f" % player.global_position.distance_to(jeep.global_position))
	mate.leave_world()
	mate.place_at(jeep.global_position + Vector3(8, 0.5, 0), 0.0)
	await _seconds(1.5)
	# Nobody at the wheel, for as long as they like.
	var stands := jeep.global_position
	_battle._lonely[karts.find(jeep)] = 24.9
	await _seconds(0.5)
	_check("a jeep stays where it is for whoever is on the gun", player.kart == jeep and jeep.global_position.distance_to(stands) < 1.0, "%s %.1f" % [player.kart, jeep.global_position.distance_to(stands)])
	player.swap_seat()
	player.swap_seat()
	await _seconds(0.2)
	_check("with the driver gone, it can take the wheel", jeep.driver == player and player.spot == 0 and jeep.riders[0] == null)
	player.interact()
	await _seconds(1.2)
	_check("and then gets out", player.kart == null and jeep.everyone().is_empty())
	var boat: Kart = karts.filter(func(kart: Kart) -> bool: return kart.stats.floats)[0]
	player.get_in(boat, 1)
	boat.place_at(Vector3(0, 0.3, 150), 0.0)
	await _over_the_gun(player, boat, "boat")
	player.get_in(boat, 2)
	var camera: Camera3D = _battle.get_node("FollowCamera")
	var shots: int = _battle.items._shots_left(player)
	player.swing_held = true
	await _seconds(0.5)
	player.swing_held = false
	_check("passengers have their guns away", player.has_gun_away() and not player.is_aiming() and _battle.items._shots_left(player) == shots, "%d of %d shots left" % [_battle.items._shots_left(player), shots])
	var driest := INF
	for up in 12:
		for i in 20:
			camera._aside = Vector2(up * 0.55, 0.65)
			await physics_frame
			driest = minf(driest, camera.global_position.y if i > 10 else INF)
	_check("passengers who look up don't see the bottom of the sea", driest > 0.3, "%.2f m above it" % driest)
	player.climb_out()
	await _seconds(0.5)
	boat.place_at(boat.davit, PI / 2.0)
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
	# To where the gun is.
	var closest := 0
	for post: Object in game.posts:
		if post.at.distance_to(at) < game.posts[closest].at.distance_to(at):
			closest = post.which
	_give(game, closest, 1)
	raid.call_in(caller.dummy)
	_check("a raid comes for the other team", raid.against == 1 and _battle.flying_against(1).size() == 5 and _battle.flying_against(0).is_empty())
	var brain: Node = gunner.get_node("Brain")
	brain.skill = 1.0
	brain.process_mode = Node.PROCESS_MODE_INHERIT
	var fewest := 5
	# They only just get one on a good day, so there are a few raids.
	for i in 60 * 13 * 3:
		if fewest < 5:
			break
		if i > 0 and i % (60 * 13) == 0:
			raid.reload = 0.0
			raid.call_in(caller.dummy)
		await physics_frame
		# A bomb could blow it up, which is another test.
		_battle._safe[gunner] = 1.0
		if raid._left > 0.0:
			fewest = mini(fewest, _battle.flying_against(1).size())
	_check("a sharp gunner gets one or more", fewest < 5, "%d left, from %s, sees %s, aims %s" % [fewest, flak.global_position.round(), brain._foe, gunner.aim])
	_check("and the gun stays where it is", flak.global_position.distance_to(at) < 0.01, "%.2f m, %d dents, driver %s" % [flak.global_position.distance_to(at), flak.dents, flak.driver])
	flak.can_blow_up = true
	await _seconds(16.0)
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
	var deck := plane.global_position
	var run := 0.0
	var lowest := INF
	for i in 60 * 7:
		plane.throttle = 1.0
		await physics_frame
		if plane.wheels_on_ground > 1:
			run = plane.global_position.distance_to(deck)
		lowest = minf(lowest, plane.global_position.y - deck.y)
	_check("it takes off", plane.is_aloft and plane.global_position.y > 12.0, "%.0f m up" % plane.global_position.y)
	_check("after a good run, but before the end of the deck", run > 18.0 and run < 34.0 and lowest > -0.4, "%.0f m, dips %.2f m" % [run, -lowest])
	player.aim = Vector3(1, 0, 0)
	await _seconds(3.0)
	var way := -plane.global_basis.z
	_check("and goes where its pilot looks", way.dot(Vector3(1, 0, 0)) > 0.97 and absf(plane.global_basis.get_euler().z) < 0.2, str(way))
	var height := plane.global_position.y
	await _seconds(2.0)
	_check("without sinking", absf(plane.global_position.y - height) < 3.0, "%.1f" % (plane.global_position.y - height))
	var tucked: bool = ["L", "R"].all(func(leg: String) -> bool: return absf(plane.to_local(plane._gear.get_node(leg + "/Tire").global_position).y / plane.size) < 0.08)
	_check("its wheels have gone into the wings by themselves", plane.wheels_up and tucked and not plane.is_folding(), str(plane.to_local(plane._gear.get_node("L/Tire").global_position)))
	_battle.press(player, PlayerInput.WHEELS)
	await _seconds(0.8)
	_check("its pilot can let them down, which takes a moment", not plane.wheels_up and plane.is_folding())
	await _seconds(3.0)
	_check("and then they stay down", plane._gear.get_node("L/Tire").global_position.y < plane.global_position.y - 0.4 and not plane.wheels_up)
	plane._will_tuck = true
	plane._leaving_for = 0.0
	await _seconds(Kart.TUCKS_AFTER + 0.3)
	_battle.press(player, PlayerInput.WHEELS)
	await _seconds(2.0)
	_check("pressing it right when they go up by themselves changes nothing", plane.wheels_up and not plane.is_folding())
	await _wing_guns(player, plane)
	plane.steer = 1.0
	var least := 1.0
	for i in 60:
		await physics_frame
		least = minf(least, plane.global_basis.y.y)
	plane.steer = 0.0
	_check("it rolls right over", least < -0.9, "%.2f" % least)
	await _seconds(1.5)
	_check("and comes out level", plane.global_basis.y.y > 0.95 and plane.is_aloft, "%.2f" % plane.global_basis.y.y)
	player.aim = Vector3(0, 0.8, -1)
	await _seconds(6.0)
	_check("it goes higher than before", plane.global_position.y > 90.0, "%.0f m" % plane.global_position.y)
	player.aim = Vector3(0, 0, -1)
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
	_check("a plane that has had enough burns", plane.is_burning() and player.kart == plane)
	await _seconds(Kart.BURN_SECONDS + 0.3)
	_check("enough of it brings a plane and its pilot down", _battle._gone.has(_battle._karts.find(plane)) and player.kart == null and me.back_in >= 0.0, "%s %s" % [_battle._gone, me.health])


## What is put back where it came from leaves everyone who touches it alone.
func _stays_behind() -> void:
	var people: Array = _battle.game.players.filter(func(there: Object) -> bool: return there.dummy.has_node("Brain") and there.back_in < 0.0).slice(0, 6)
	var rides: Array = _battle._karts.filter(func(kart: Kart) -> bool: return kart.driver == null and not kart.stats.flies and not kart.stats.is_fixed).slice(0, 3)
	var fastest := 0.0
	var modes: Array = people.map(func(there: Object) -> int: return there.dummy.get_node("Brain").process_mode)
	for round in 6:
		for i in people.size():
			var dummy: Node = people[i].dummy
			dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
			_battle._safe[dummy] = 20.0
			var ride: Kart = rides[i % 3]
			var at := Vector3(-40.0 + (i % 3) * 30.0, 0.0, 335.0)
			ride.place_at(at + Vector3.UP * 0.3, 0.0)
			# In the water right against it, or on top of it.
			dummy.place_at(at + (Vector3(ride.half_size().x + 0.1, -0.9, 0.0) if i < 3 else Vector3(0.0, 2.0, 0.0)), 0.0)
			if (round + i) % 2:
				dummy.go_limp(Vector3(-6.0 if i < 3 else 0.0, 0.0, 0.0))
		await _seconds(0.1 + round * 0.1)
		for i in 3:
			_battle._park(_battle._karts.find(rides[i]))
		for i in 30:
			await physics_frame
			for there: Object in people:
				fastest = maxf(fastest, maxf(there.dummy.velocity.length(), there.dummy.torso.linear_velocity.length()))
	for i in people.size():
		var there: Object = people[i]
		_battle._rescue_dummy(there.dummy)
		_battle._safe[there.dummy] = 0.0
		there.dummy.get_node("Brain").process_mode = modes[i]
	_check("nobody is dragged along when a ride goes back where it came from", fastest < 25.0, "%.0f m/s" % fastest)


## The cursor, the circle and the bullets, flying straight ahead, up and down.
func _wing_guns(player: Node, plane: Kart) -> void:
	var items: Node = _battle.items
	for climb: float in [0.0, 0.25, -0.25]:
		# Planes turn back by themselves at the end of the map.
		plane.global_position = Vector3(-200, 90, 0)
		player.aim = Vector3(1, climb, 0).normalized()
		await _seconds(1.5)
		var eye: Vector3 = Aiming.eye(player)
		var circle: Vector3 = items.turret_lands_at(plane)
		var off := rad_to_deg((circle - eye).angle_to(player.aim))
		_check("the circle is on the cursor", off < 0.25, "%.2f degrees at %.0f m" % [off, circle.distance_to(eye)])
		var bullets := []
		var paths := {}
		player.swing_held = true
		for i in 150:
			await physics_frame
			player.swing_held = i < 40
			for shot: Object in items._shots:
				if shot.by == player and shot not in bullets and i < 40:
					bullets.append(shot)
					paths[shot] = [circle + plane.global_position - eye + Vector3.UP * Aiming.PILOT.y, INF]
				if shot in paths:
					paths[shot][1] = minf(paths[shot][1], shot.node.global_position.distance_to(paths[shot][0]))
		var apart := 0.0
		for shot: Object in bullets:
			apart += paths[shot][1] / bullets.size()
		_check("and that is where the bullets go", bullets.size() > 4 and apart < 3.2, "%d bullets, %.1f m off" % [bullets.size(), apart])
	plane.global_position = Vector3(-200, 60, 0)
	player.aim = Vector3(1, 0, 0)
	await _seconds(1.0)


## Whatever is big enough to bump into has to be solid.
func _walk_throughs() -> void:
	var space: PhysicsDirectSpaceState3D = _battle.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.08
	var found := {}
	for piece: Array in IslandShell.records:
		var place: Transform3D = piece[1]
		var box: AABB = piece[0].get_aabb()
		var size := box.size * place.basis.get_scale()
		var sizes := [size.x, size.y, size.z]
		sizes.sort()
		# Trees are only solid at the trunk, and bushes are to hide in.
		if piece[0] is ArrayMesh or piece[0] is SphereMesh or sizes[0] < 0.06 or sizes[1] < 0.14:
			continue
		var whole := place * box
		var middle := place * box.get_center()
		var floor_at: float = _battle.ground_below(middle + Vector3.UP * 0.2).y
		if whole.end.y - floor_at < 0.3 or whole.position.y - floor_at > 1.7:
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = ball
		query.transform.origin = middle
		query.collision_mask = 1 | 128
		if space.intersect_shape(query, 1).is_empty():
			var key := "%s %.1f x %.1f x %.1f" % [piece[0].get_class(), size.x, size.y, size.z]
			found.get_or_add(key, []).append(middle.round())
	_check("nothing big can be walked through", found.is_empty(), "%d pieces, %s" % [IslandShell.records.size(), str(found).left(1500)])


## The same for what isn't a box or a tube: hulls, rocks, drifts. Something has to
## be in the way at knee height, from one side at least.
func _odd_shapes() -> void:
	var space: PhysicsDirectSpaceState3D = _battle.get_world_3d().direct_space_state
	var leaves: Array = _battle.shell.get_node("Leaves").get_children().map(func(ball: Node3D) -> Vector3: return ball.global_position)
	var found := {}
	var looked := 0
	for piece: Array in IslandShell.records:
		if not (piece[0] is ArrayMesh or piece[0] is SphereMesh):
			continue
		var box: AABB = (piece[1] as Transform3D) * (piece[0] as Mesh).get_aabb()
		var middle := box.get_center()
		var ground := IslandGround.on(middle.x, middle.z).y
		# Trees have their trunks, small bushes are soft, and the ground itself is
		# not a thing.
		if minf(box.size.x, box.size.z) < 1.9 or box.size.y > 4.5 or box.end.y < ground + 0.7 or box.position.y > ground + 0.6 or maxf(box.size.x, box.size.z) > 60.0:
			continue
		if leaves.any(func(at: Vector3) -> bool: return at.distance_squared_to(middle) < 4.0):
			continue
		looked += 1
		var is_solid := false
		for k in 8:
			var way := Vector3.FORWARD.rotated(Vector3.UP, k * PI / 4.0)
			var to := Vector3(middle.x, maxf(ground, box.position.y) + 0.45, middle.z)
			var query := PhysicsRayQueryParameters3D.create(to - way * (box.size.slide(Vector3.UP).length() / 2.0 + 0.5), to, 1)
			query.hit_from_inside = true
			is_solid = is_solid or not space.intersect_ray(query).is_empty()
		if not is_solid:
			found.get_or_add("%s %.1v" % [piece[0].get_class(), box.size], []).append(middle.round())
	_check("nor anything round or odd", found.is_empty() and looked > 20, "%d pieces, %s" % [looked, str(found).left(900)])


## Up every ladder, over the edge at the top, and down again.
func _ladders(player: Node) -> void:
	_check("there are ladders", Dummy.ladders.size() >= (2 if OS.get_environment("MAP") == "snow" else 4), str(Dummy.ladders.size()))
	for ladder: Array in Dummy.ladders:
		var foot: Vector3 = ladder[0]
		var out: Vector3 = ladder[1]
		player.place_at(_battle.ground_below(foot + out * 1.6 + Vector3.UP * 1.5), 0.0)
		player.follows_aim = false
		await _seconds(0.3)
		player.move_input = -out
		var was_climbing := false
		var seconds := 0.0
		while seconds < 5.0 and not (player.is_on_floor() and was_climbing):
			await physics_frame
			seconds += 1.0 / 60.0
			was_climbing = was_climbing or player.is_climbing
		var top: float = player.global_position.y - foot.y
		_check("up a ladder", was_climbing and player.is_on_floor() and top > ladder[2] - 0.5, "%.1f m in %.1f s, at %s" % [top, seconds, foot.round()])
		player.move_input = -out
		await _seconds(0.12)
		player.move_input = Vector3.ZERO
		await _seconds(0.4)
		_check("and stands up there", player.is_on_floor() and player.global_position.y - foot.y > ladder[2] - 0.5)
		player.move_input = out
		seconds = 0.0
		var fastest := 0.0
		while seconds < 5.0 and player.global_position.y > foot.y + 0.35:
			await physics_frame
			seconds += 1.0 / 60.0
			fastest = minf(fastest, player.velocity.y)
		player.move_input = Vector3.ZERO
		_check("and down again without falling", seconds < 4.0 and fastest > -5.0 and player.state == 0, "%.1f s, %.1f m/s, state %d" % [seconds, fastest, player.state])


## On its wheels on the airstrip, and then not so gently.
func _landings(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	await _until_back(me)
	var plane: Kart = _battle._planes.filter(func(there: Kart) -> bool: return not IslandShip.is_aboard(_battle._homes[_battle._karts.find(there)].origin))[0]
	var home: Transform3D = _battle._homes[_battle._karts.find(plane)]
	for is_hard: bool in [false, true]:
		await _until_back(me)
		player.place_at(IslandGround.on_round(0.45, 0.0, 0.1), 0.0)
		await _seconds(0.3)
		player.get_in(plane)
		var ahead := -home.basis.z
		var from := home.origin - ahead * 22.0 + Vector3.UP * (22.0 if is_hard else 3.5)
		plane.global_transform = Transform3D(home.basis, from)
		plane.linear_velocity = ahead * 19.0
		plane._last_velocity = plane.linear_velocity
		player.aim = (ahead + Vector3.DOWN * (1.5 if is_hard else 0.13)).normalized()
		var way := ""
		for i in 60 * 7:
			plane.throttle = 1.0 if is_hard else -1.0 if plane.linear_velocity.length() > 2.0 else 0.0
			await physics_frame
			if plane.is_on_ground() and way == "":
				way = "%s at %.1f m/s" % [plane.global_position, plane.linear_velocity.length()]
		var is_gone: bool = _battle._gone.has(_battle._karts.find(plane))
		if is_hard:
			_check("a dive into the ground is the end of a plane", is_gone and me.back_in >= 0.0, str(plane.global_position))
		else:
			_check("a gentle landing on the island is not", not is_gone and plane.linear_velocity.length() < 4.0 and player.kart == plane and plane.dents < 0.1, "touched down %s, %.1f m/s now" % [way, plane.linear_velocity.length()])
			player.climb_out()
			await _seconds(1.0)
			_battle._park(_battle._karts.find(plane))


func _until_back(me: Object) -> void:
	for i in 60 * 14:
		if me.back_in < 0.0:
			return
		me.is_ready = true
		me.wants = FlagMatch.SHIP
		await physics_frame


## Everything on wheels, on the water or bolted down can be shot to bits.
func _wrecks(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	await _until_back(me)
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
	var hits := {}
	var seen := []
	for kart: Kart in _battle._karts:
		if kart.stats in seen or kart.stats.flies:
			continue
		seen.append(kart.stats)
		var which: int = _battle._karts.find(kart)
		var name := kart.stats.display_name
		await _until_back(me)
		player.place_at(kart.global_position + Vector3(0, 1, 6), 0.0)
		player.get_in(kart)
		await _seconds(0.3)
		_battle._safe[player] = 0.0
		var rockets := 0
		while not kart.is_burning() and rockets < 9:
			rockets += 1
			_battle.items.hurt_ride(kart, Weapon.BANG_ON_RIDES * 0.95, true, foe.dummy)
		var bullets: float = 1.0 / (Weapon.HURTS_RIDES[Weapon.Shot.BULLET] * (1.0 - kart.stats.armor))
		hits[name] = "%d rockets or %d bullets" % [rockets, bullets]
		await _seconds(0.5)
		var has_fire := kart._flames != null and kart._smoke.emitting
		await _seconds(Kart.BURN_SECONDS)
		var is_gone: bool = _battle._gone.has(which) and me.back_in >= 0.0
		_battle._gone[which] = 0.05
		await _seconds(1.0)
		_check("%s burns, blows up and comes back" % name, has_fire and is_gone and not kart.is_burning() and kart._flames == null and kart.dents == 0.0 and kart.global_position.distance_to(_battle._homes[which].origin) < 2.0, "fire %s, gone %s, %.1f m from home" % [has_fire, is_gone, kart.global_position.distance_to(_battle._homes[which].origin)])
	print("  ", hits)


## No tree or bush grows under a roof or through a wall.
func _growth() -> void:
	var space: PhysicsDirectSpaceState3D = _battle.get_world_3d().direct_space_state
	var bad := []
	var leaves: Node = _battle.shell.get_node("Leaves")
	for ball: CollisionShape3D in leaves.get_children():
		var at := ball.global_position
		var ground := IslandGround.on(at.x, at.z).y
		# A trunk ends below this.
		var up := PhysicsRayQueryParameters3D.create(Vector3(at.x, ground + 4.1, at.z), Vector3(at.x, ground + 16.0, at.z), 1)
		up.hit_from_inside = true
		var roof := space.intersect_ray(up)
		var shape := SphereShape3D.new()
		shape.radius = ball.shape.radius * 0.45
		var wall := PhysicsShapeQueryParameters3D.new()
		wall.shape = shape
		wall.transform.origin = Vector3(at.x, maxf(at.y, ground + shape.radius + 0.35), at.z)
		wall.collision_mask = 1
		var into := space.intersect_shape(wall, 4).filter(func(hit: Dictionary) -> bool: return hit.collider.name != "Ground" and not _is_trunk(hit, at))
		if roof or into:
			bad.append([at.round(), "roof" if roof else "wall"])
	_check("nothing grows into a building", bad.is_empty() and leaves.get_child_count() > 100, "%d of %d: %s" % [bad.size(), leaves.get_child_count(), bad.slice(0, 6)])


func _is_trunk(hit: Dictionary, at: Vector3) -> bool:
	var body: CollisionObject3D = hit.collider
	var owner_id := body.shape_find_owner(hit.shape)
	return body.shape_owner_get_shape(owner_id, 0) is CylinderShape3D and ((body.global_transform * body.shape_owner_get_transform(owner_id)).origin - at).slide(Vector3.UP).length() < 2.0


## What is bought in the Break Room comes along, and nothing else does.
func _armory(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var items: Node = _battle.items
	await _until_back(me)
	_check("no landmines without buying them", not items.has(player, Item.Kind.MINE) and items._pockets[player].size() == 1, str(items._pockets[player]))
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
	var plain := await _hit_worth(player, foe)
	for role: int in [3, 4]:
		game.ask(role, FlagMatch.SHIP, true)
		_check("the %s is not for free" % Arsenal.ROLE_NAMES[role], me.role == 0)
	var kit := Arsenal.with(0, Item.Kind.MINE, Arsenal.Track.MAGAZINE, 1)
	for track: Arsenal.Track in Arsenal.Track.values():
		kit = Arsenal.with(kit, Item.Kind.RIFLE, track, Arsenal.MOST)
	kit = Arsenal.with(kit, Item.Kind.GRENADE, Arsenal.Track.MAGAZINE, 2)
	kit = Arsenal.with_class(Arsenal.with_class(kit, 4), 3)
	Wallet.kit = kit
	await _again(player, me, 0)
	_check("bigger magazines", items.my_loaded == 48 and player.item == Item.Kind.RIFLE, "%d of %d" % [items.my_loaded, items.my_ammo])
	_check("one landmine", items._pockets[player].any(func(entry: Array) -> bool: return entry[0] == Item.Kind.MINE and entry[1] == 1), str(items._pockets[player]))
	_check("more grenades", items._pockets[player].any(func(entry: Array) -> bool: return entry[0] == Item.Kind.GRENADE and entry[1] == 5), str(items._pockets[player]))
	var strong := await _hit_worth(player, foe)
	_check("harder hits", plain > 0.05 and absf(strong / plain - 1.18) < 0.02, "%.3f and %.3f" % [plain, strong])
	foe.dummy.kit = Arsenal.with_armor(0, Arsenal.MOST)
	var softened := await _hit_worth(player, foe)
	_check("armor takes some of it", absf(softened / strong - 0.76) < 0.02, "%.3f and %.3f" % [strong, softened])
	var shot := Items.Shot.new()
	shot.kind = Weapon.Shot.BULLET
	shot.is_big = true
	shot.node = Node3D.new()
	_battle.add_child(shot.node)
	_check("but not from the big guns", items._worth(shot, foe.dummy) == Weapon.BIG_GUN_HURTS, str(items._worth(shot, foe.dummy)))
	shot.is_big = false
	shot.node.global_position = foe.dummy._parts["Head"].global_position
	_check("and not from a hit in the head", items._worth(shot, foe.dummy) == Weapon.IN_THE_HEAD, str(items._worth(shot, foe.dummy)))
	shot.node.queue_free()
	foe.dummy.kit = 0
	items._magazine_of(player).shots = 3
	items.reload(player)
	var took := 0
	while player.is_loading and took < 400:
		took += 1
		await physics_frame
	_check("quicker reloads", items.my_loaded == 48 and absf(took / 60.0 - 1.9 * 0.61) < 0.1, "%.2f s" % (took / 60.0))
	await _seconds(0.2)
	var gold := 0
	for part: MeshInstance3D in player.find_children("Welded", "MeshInstance3D", true, false):
		if str(part.get_path()).contains("/Hold/"):
			gold += int(_has_gold(part.mesh))
	_check("the gun is golden", gold > 0, str(gold))
	for role: int in [3, 4]:
		await _again(player, me, role)
		_check("the %s comes out with theirs" % Arsenal.ROLE_NAMES[role], player.item == Arsenal.ROLES[role][0] and items.my_loaded == Weapon.MAGAZINE[player.item], "%d, %d" % [player.item, items.my_loaded])
	Wallet.kit = 0
	await _again(player, me, 1)
	_check("nothing is left of it afterwards", not items.has(player, Item.Kind.MINE) and items.my_loaded == 100)


func _again(player: Node, me: Object, role: int) -> void:
	_battle.items.stock(player, [Item.Kind.RIFLE])
	_battle._safe[player] = 0.0
	_battle.hurt(null, player, 2.0)
	for i in 60 * 14:
		await physics_frame
		if me.back_in == 0.0:
			_battle.game.ask(role, FlagMatch.SHIP, true)
		if me.back_in < 0.0:
			break
	await _seconds(0.3)


## What one bullet from up close takes off.
func _hit_worth(player: Node, foe: Object) -> float:
	var shot: Object = _battle.items.Shot.new()
	shot.kind = Weapon.Shot.BULLET
	shot.power = Arsenal.power(player.item, player.kit)
	shot.node = Node3D.new()
	_battle.add_child(shot.node)
	shot.node.global_position = foe.dummy.global_position
	shot.by = player
	var worth: float = _battle.items._worth(shot, foe.dummy)
	shot.node.queue_free()
	await physics_frame
	return worth


func _has_gold(mesh: Mesh) -> bool:
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color in colors:
		if absf(color.g - Gilding.GOLD.srgb_to_linear().g) < 0.03 or absf(color.g - Gilding.GOLD.g) < 0.02 and color.b < 0.2:
			return true
	return false


## Landmines: who buries them, who sees them, and who flies.
func _mines(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var mines: Node = _battle.mines
	var items: Node = _battle.items
	await _until_back(me)
	var two := Arsenal.with(0, Item.Kind.MINE, Arsenal.Track.MAGAZINE, 2)
	me.kit = two
	player.kit = two
	items.stock(player, Arsenal.things(me.role, two))
	var others: Array = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)
	var friend: Object = game.players.filter(func(there: Object) -> bool: return there.team == me.team and there != me and there.back_in < 0.0)[0]
	var foe: Object = others[0]
	_clear(game, [me])
	var road := IslandGround.on_round(0.5, 0.0, 0.1)
	player.place_at(road, 0.0)
	await _seconds(1.0)
	_check("mines that were bought are there", items.has(player, Item.Kind.MINE))
	items.pick(player, 2)
	_check("3 takes them out", player.item == Item.Kind.MINE, str(player.item))
	items.use(player)
	await _seconds(0.3)
	_check("one goes into the ground", mines.all.size() == 1 and mines.all[0].team == me.team and mines.all[0].by == player, str(mines.all.size()))
	if mines.all.is_empty():
		return
	var mine: Object = mines.all[0]
	_check("lying on it", absf(mine.at.y - IslandGround.on(mine.at.x, mine.at.z).y) < 0.12 and mine.node.global_basis.y.y > 0.9, "%.2f m off" % (mine.at.y - IslandGround.on(mine.at.x, mine.at.z).y))
	_check("with a flag for the team", mine.node.get_node("Flag").visible)
	await _seconds(2.5)
	_check("one is left", player.item == Item.Kind.MINE and items.my_ammo == 1 and items.my_loaded == 1, "%d %d" % [items.my_ammo, items.my_loaded])
	items.use(player)
	_check("not one on top of another", mines.all.size() == 1)
	friend.dummy.place_at(mine.at + Vector3.UP * 0.1, 0.0)
	await _seconds(1.0)
	_check("friends are safe", mine in mines.all)
	friend.dummy.place_at(road + Vector3(14, 0.3, 0), 0.0)
	player.place_at(road + Vector3(-12, 0.3, 0), 0.0)
	_battle._safe[foe.dummy] = 0.0
	foe.dummy.place_at(mine.at + Vector3(1.2, 0.1, 0), 0.0)
	await _seconds(0.5)
	_check("next to it, nothing happens", mine in mines.all and mine.fuse < 0.0)
	var hits: int = me.hits
	foe.dummy.place_at(mine.at + Vector3(0.3, 0.1, 0), 0.0)
	await physics_frame
	await physics_frame
	var clicked: bool = mine.fuse >= 0.0
	await _seconds(0.4)
	_check("whoever steps on it is done for", clicked and mines.all.is_empty() and foe.back_in >= 0.0 and me.hits == hits + 1, "clicked %s, health %.2f, hits %d" % [clicked, foe.health, me.hits - hits])
	# What drives.
	for stats: KartStats in [Level.MOTOR_POOL[0], Level.MOTOR_POOL[1]]:
		await _seconds(6.0)
		var who: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
		var ride: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats == stats and kart.driver == null and not kart.is_burning())[0]
		player.place_at(road, 0.0)
		await _seconds(0.3)
		items.stock(player, [Item.Kind.MINE])
		items.use(player)
		await _seconds(1.2)
		mine = mines.all[0] if mines.all else null
		if mine == null:
			_check("another one for the %s" % stats.display_name, false)
			return
		player.place_at(road + Vector3(-12, 0.3, 0), 0.0)
		who.dummy.get_in(ride)
		# Long enough to have settled in.
		await _seconds(3.0)
		_battle._safe[who.dummy] = 0.0
		ride.place_at(mine.at + Vector3(0, 0.6, 5.5), 0.0)
		await _seconds(0.9)
		var ground: float = ride.global_position.y
		var high := ground
		for i in 150:
			if mine in mines.all:
				ride.linear_velocity = Vector3(0, ride.linear_velocity.y, -9.0)
			await physics_frame
			high = maxf(high, ride.global_position.y)
		_check("the %s flies" % stats.display_name, mine not in mines.all and high - ground > (2.5 if stats.armor < 0.5 else 0.3), "%.1f m up, dents %.2f, burning %s, driver %s" % [high - ground, ride.dents, ride.is_burning(), ride.driver != null])
		if stats == Level.MOTOR_POOL[0]:
			_check("and burns", ride.is_burning() or _battle._gone.has(_battle._karts.find(ride)))
			_check("its driver doesn't stay in it", ride.driver == null)
	# Shot, and set off by something else.
	player.place_at(road, 0.0)
	await _seconds(0.5)
	for how: String in ["a bullet", "a bang"]:
		player.place_at(road, 0.0)
		await _seconds(0.5)
		items.stock(player, [Item.Kind.MINE])
		items.use(player)
		await _seconds(0.3)
		player.place_at(road + Vector3(-14, 0.3, 0), 0.0)
		await _seconds(0.3)
		mine = mines.all[0]
		if how == "a bullet":
			var from: Vector3 = mine.at + Vector3(0, 6, 4)
			items._fire(friend.dummy, from, (mine.at + Vector3(1.0, 0, 0) - from).normalized(), Weapon.Shot.BULLET)
			await _seconds(0.3)
			_check("a near miss leaves a mine alone", mine in mines.all)
			items._fire(friend.dummy, from, (mine.at - from).normalized(), Weapon.Shot.BULLET)
		else:
			items.explode(mine.at + Vector3(2.5, 0.3, 0), friend.dummy, 0.2, Items.Event.KABOOM)
		await _seconds(0.5)
		_check("%s sets a mine off" % how, mine not in mines.all)
	# Not through a deck or a floor, and no more than so many each.
	player.place_at(IslandShip.start(me.team, 3), 0.0)
	await _seconds(1.0)
	_check("not on a ship", not mines.place_for(player).is_finite())
	for i in 5:
		player.place_at(IslandGround.on_round(0.5 + i * 0.05, 0.0, 0.1), 0.0)
		await _seconds(0.4)
		mines.bury(player)
	_check("the oldest goes when there are too many", mines.all.size() == 3, str(mines.all.size()))
	mines.clear()
	# A robot on its own, next to a flag of its team.
	friend.dummy.place_at(_battle.map.free_near(game.posts[1].at + Vector3(13, 0, 0)) + Vector3.UP * 0.2, 0.0)
	game.posts[1].holder = friend.team
	game.posts[1].raised = -1.0 if friend.team == 0 else 1.0
	friend.dummy.kit = two
	items.stock(friend.dummy, Arsenal.things(friend.role, two))
	for there: Object in game.players:
		if there.team != friend.team and there.back_in < 0.0:
			there.dummy.place_at(IslandShip.start(there.team, there.slot), 0.0)
	var brain := _wake(friend)
	brain._post = 1
	brain._until_mine = 1.0
	brain._unseen_for = INF
	for i in 60 * 22:
		await physics_frame
		if i % 120 == 0 and mines.all.is_empty():
			print("  ", friend.dummy.global_position.round(), " foe ", brain._foe, " digs ", brain.dugout != null, " good ", brain._is_good_for_mine(friend), " place ", mines.place_for(friend.dummy).is_finite(), " until %.1f left %.1f" % [brain._until_mine, brain._buries_left], " kart ", friend.dummy.kart)
		if mines.all.size() > 0 and i % 60 == 0 and friend.dummy.item == FlagMatch.ROLES[friend.role][0]:
			break
	_check("a robot buries one by its flag", mines.all.size() > 0 and mines.all[0].by == friend.dummy)
	_check("and takes its gun again", friend.dummy.item == FlagMatch.ROLES[friend.role][0], str(friend.dummy.item))


## Cold Snap: straight down the mountain and off the end, and then on the ice.
func _ski(player: Node) -> void:
	var me: Object = _battle.game.player_of(player)
	await _until_back(me)
	var jeep: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats == Level.MOTOR_POOL[0] and kart.driver == null)[0]
	player.place_at(jeep.global_position + Vector3(2.4, 0.3, 0), 0.0)
	player.get_in(jeep)
	await _seconds(3.5)
	_check("in a jeep", player.kart == jeep, str(player.state))
	var feats: GDScript = load("res://feats/feats.gd")
	for aside: float in [0.0, 2.0]:
		_battle._safe[player] = 99.0
		var before: int = feats.counts.get("ski_jumps", 0)
		jeep.place_at(IslandGround.on(aside, IslandGround.land.center.y + 104.0, 0.7), 0.0)
		var lowest := INF
		var fastest := 0.0
		var in_air := 0.0
		var longest := 0.0
		for i in 60 * 11:
			jeep.throttle = 1.0
			var had: bool = player.kart == jeep
			var was := jeep.linear_velocity
			await physics_frame
			if had and player.kart != jeep:
				print("  lost the driver at %s, from %s to %s, state %d" % [jeep.global_position, was, jeep.linear_velocity, player.state])
			fastest = maxf(fastest, jeep.linear_velocity.length())
			lowest = minf(lowest, jeep.global_basis.y.y)
			in_air = 0.0 if jeep.is_on_ground() else in_air + 1.0 / 60.0
			longest = maxf(longest, in_air)
			if jeep.global_position.z < IslandGround.land.center.y - 35.0:
				break
		_check("a jeep flies off the ski jump, %.0f m from the middle" % aside, longest > 0.6 and player.kart == jeep and feats.counts.get("ski_jumps", 0) == before + 1, "%.1f s in the air, %.0f m/s, leaned to %.2f, ends at %s, driver %s, counted %d" % [longest, fastest, lowest, jeep.global_position.round(), player.kart != null, feats.counts.get("ski_jumps", 0) - before])
		_check("and is not too damaged to go on", jeep.dents < 0.7 and not jeep.is_burning(), "%.2f" % jeep.dents)
	# The same turn on ice and on the road.
	var turned := []
	for at: Vector3 in [IslandGround.on(-40.0, IslandGround.land.runway.y, 0.6), IslandGround.on_round(-0.3, 0.0, 0.6)]:
		if player.kart != jeep:
			await _until_back(me)
			player.get_in(jeep)
			await _seconds(0.5)
		_battle._safe[player] = 99.0
		jeep.place_at(at, -PI / 2.0)
		var most := 0.0
		for i in 150:
			jeep.throttle = 1.0
			jeep.steer = 0.0 if i < 90 else 1.0
			await physics_frame
			if i > 90:
				most = maxf(most, rad_to_deg((-jeep.global_basis.z).slide(Vector3.UP).angle_to(jeep.linear_velocity.slide(Vector3.UP))))
		turned.append(most)
		jeep.steer = 0.0
		jeep.throttle = 0.0
	_check("it slides on the lake", turned[0] > turned[1] * 1.5, "up to %.0f degrees sideways on ice, %.0f on the road" % turned)


## Whether robots stay at an anti-air gun, or go and do something else.
func _gunners(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	await _until_back(me)
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
	var brain: Node = foe.dummy.get_node("Brain")
	# Not good enough to go flying instead.
	brain.skill = 0.4
	var gun: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats.is_fixed and IslandShip.is_aboard(kart.global_position) and IslandShip.team_at(kart.global_position) == foe.team)[0]
	foe.dummy.get_in(gun)
	brain.process_mode = Node.PROCESS_MODE_INHERIT
	brain.set_physics_process(true)
	# A plane that comes and goes.
	var plane: Kart = _battle._planes.filter(func(there: Kart) -> bool: return not IslandShip.is_aboard(there.global_position))[0]
	player.get_in(plane)
	var changes := 0
	var was_in := true
	var seconds := 0.0
	for i in 60 * 60:
		var turn := i / 60.0 * 0.12
		plane.global_transform = Transform3D(Basis.looking_at(Vector3(-sin(turn), 0, cos(turn))), Vector3(0, 70, 0) + Vector3(cos(turn), 0, sin(turn)) * 190.0)
		plane.linear_velocity = Vector3(-sin(turn), 0, cos(turn)) * 23.0
		plane._last_velocity = plane.linear_velocity
		plane.dents = 0.0
		plane._burning = -1.0
		me.health = 1.0
		await physics_frame
		if player.kart != plane:
			break
		var is_in: bool = foe.dummy.kart != null and foe.dummy.kart.stats.is_fixed
		changes += int(is_in != was_in)
		was_in = is_in
		seconds += 1.0 / 60.0 if is_in else 0.0
	_check("a robot at an anti-air gun makes up its mind", changes <= 3 and seconds > 5.0, "%d times in or out, %.0f s on it" % [changes, seconds])


func _wake(who: Object, skill := 0.95) -> Node:
	var brain: Node = who.dummy.get_node("Brain")
	brain.skill = skill
	brain._was_out = false
	brain._ride = null
	brain._until_rethink = 99.0
	brain.process_mode = Node.PROCESS_MODE_INHERIT
	return brain


func _put_to_sleep(who: Object) -> void:
	var brain: Node = who.dummy.get_node("Brain")
	brain.process_mode = Node.PROCESS_MODE_DISABLED
	brain._leave_trench()
	brain.job = null
	who.dummy.move_input = Vector3.ZERO
	who.dummy.crouch_held = false
	who.dummy.swing_held = false


func _give(game: Node, which: int, team: int) -> void:
	game.posts[which].holder = team
	game.posts[which].raised = 0.0 if team < 0 else -1.0 if team == 0 else 1.0


## Whether someone fits through from one point to the next.
func _is_open(way: PackedVector2Array) -> String:
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = SphereShape3D.new()
	body.shape.radius = 0.32
	body.collision_mask = Dummy.WORLD
	for i in way.size() - 1:
		for step in ceili(way[i].distance_to(way[i + 1]) / 0.3):
			var at := way[i].move_toward(way[i + 1], step * 0.3)
			body.transform.origin = IslandGround.on(at.x, at.y, 0.95)
			for hit in root.get_world_3d().direct_space_state.intersect_shape(body):
				if hit.collider.name != "LandBody":
					return "%s at %s" % [hit.collider.name, at]
	return ""


## Robots in the trenches.
func _dugouts(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var shut := []
	for line in IslandGround.land.trenches:
		for is_end: bool in [false, true]:
			var mouth := IslandTrenches.mouth(line, is_end)
			for i in 12:
				var from := mouth + Vector2.from_angle(TAU * i / 12.0) * 9.0
				if IslandGround.trench_at(from.x, from.y) >= 0 or not _battle.map.is_free(IslandGround.on(from.x, from.y)):
					continue
				var way: PackedVector2Array = _battle.map.way(IslandGround.on(from.x, from.y, 0.1), IslandGround.on(line[-1 if is_end else 0].x, line[-1 if is_end else 0].y))
				var found := _is_open(way.slice(0, way.size() - 2))
				if found:
					shut.append([mouth.round(), i, found])
	for which in 5:
		for i in 14:
			var turn := TAU * i / 14.0
			var from: Vector3 = _battle.map.free_near(game.posts[which].at + Vector3(cos(turn), 0, sin(turn)) * 7.0)
			var line := IslandGround.land.trenches[which]
			var way: PackedVector2Array = _battle.map.way(from + Vector3.UP * 0.1, IslandGround.on(line[i % 2 * -1].x, line[i % 2 * -1].y))
			var found := _is_open(way.slice(0, way.size() - 2))
			if found:
				shut.append([which, i, found])
	_check("nothing stands in front of a trench", shut.is_empty(), "%d: %s" % [shut.size(), shut.slice(0, 6)])
	var foes: Array = game.players.filter(func(there: Object) -> bool: return there.team != me.team)
	for which in 5:
		_give(game, which, foes[0].team)
	await _seconds(3.0)
	_clear(game, [])
	await _seconds(0.5)
	# To every place in every one of them.
	var spots: Array = _battle.trenches.spots.duplicate()
	seed(5)
	spots.shuffle()
	var lost := []
	var slowest := 0.0
	while not spots.is_empty():
		var batch := {}
		for foe: Object in foes:
			if spots.is_empty():
				break
			var spot: Object = spots.pop_back()
			var at: Vector3 = _battle.map.free_near(game.posts[spot.trench].at + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
			foe.dummy.place_at(at + Vector3.UP * 0.1, 0.0)
			var brain := _wake(foe)
			brain._post = spot.trench
			brain._goal = Vector3.INF
			brain.dugout = spot
			brain._is_on_guard = true
			brain._digs_left = 99.0
			batch[brain] = spot
		var after := 0.0
		while after < 20.0 and batch.keys().any(func(brain: Node) -> bool: return not brain._is_dug_in()):
			await _seconds(0.25)
			after += 0.25
		slowest = maxf(slowest, after)
		for brain: Node in batch:
			if not brain._is_dug_in():
				print("  ", brain.dugout, " state ", brain._dummy.state, " way ", brain._way.slice(brain._next, brain._next + 4), brain._foe)
				lost.append([batch[brain].trench, batch[brain].at.round(), brain._dummy.global_position.round()])
			_put_to_sleep(game.player_of(brain._dummy))
	_check("robots get to every place in the trenches", lost.is_empty() and _battle.trenches.spots.size() > 18, "%d, the last after %.1f s, %s" % [_battle.trenches.spots.size(), slowest, lost.slice(0, 5)])
	# By themselves.
	_clear(game, [])
	var foe: Object = foes[0]
	var brain := _wake(foe)
	var post: Object = game.posts[0]
	foe.dummy.place_at(_battle.map.free_near(post.at + Vector3(3, 0, 3)) + Vector3.UP * 0.1, 0.0)
	brain._goal = Vector3.INF
	brain._post = 0
	var after := 0.0
	while not brain._is_dug_in() and after < 50.0:
		brain._until_rethink = 99.0
		if brain.dugout == null:
			brain._has_considered = false
		await _seconds(0.25)
		after += 0.25
	_check("who holds a flag gets into the trench by it", brain._is_dug_in() and brain.dugout.trench == 0, "after %.0f s" % after)
	brain._digs_left = 999.0
	var low := 0
	var seaward := 0
	for i in 80:
		await _seconds(0.25)
		low += int(foe.dummy.is_crouching())
		seaward += int(foe.dummy.aim.dot(brain.dugout.out) > 0.5)
	_check("watches the sea from there, and ducks at times", low > 4 and low < 60 and seaward > 60, "down %d %%, looks out %d %%" % [low * 100 / 80, seaward * 100 / 80])
	# Somebody lands, and it has just found something.
	_battle.items._pocket(foe.dummy)
	foe.dummy.item = Item.Kind.JETPACK
	var beach: Vector3 = brain.dugout.at + brain.dugout.out * 11.5
	player.place_at(IslandGround.on(beach.x, beach.z, 0.1), 0.0)
	me.health = 1.0
	var hits := 0
	var strays := 0.0
	var ducked := 0
	var fought := 0
	for i in 60 * 20:
		if me.health < 1.0:
			hits += 1
			me.health = 1.0
		foe.health = 1.0
		if me.back_in >= 0.0 or player.state == Dummy.State.LIMP:
			# In the head, or blown away.
			hits += 4
			break
		await physics_frame
		if brain._foe == null:
			continue
		fought += 1
		ducked += int(foe.dummy.is_crouching())
		strays = maxf(strays, Vector2(brain.dugout.at.x, brain.dugout.at.z).distance_to(Vector2(foe.dummy.global_position.x, foe.dummy.global_position.z)) if brain.dugout else INF)
	_check("fights from there", hits > 3 and strays < 1.0, "%d hits, %.2f m from its place" % [hits, strays])
	await _until_back(me)
	_check("up to shoot, down to load and wait", fought < 400 or ducked > fought * 0.1 and ducked < fought * 0.8, "down %d %% of the fight" % (ducked * 100.0 / maxi(fought, 1)))
	_clear(game, [foe])
	_give(game, 0, -1)
	after = 0.0
	while foe.dummy.global_position.distance_to(post.at) > 9.0 and after < 40.0:
		brain._until_rethink = 99.0
		await _seconds(0.25)
		after += 0.25
	_check("and comes back when the flag is lost", after < 30.0 and brain.dugout == null, "after %.1f s" % after)
	_put_to_sleep(foe)


## Robots and bridges.
func _demolition(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var foes: Array = game.players.filter(func(there: Object) -> bool: return there.team != me.team)
	var foe: Object = foes[0]
	var mate: Object = foes[1]
	var bridge: Object = _battle.bridges[0]
	_clear(game, [])
	for which in 5:
		_give(game, which, foe.team)
	_give(game, 1, me.team)
	# The end of it on the side of the flag at the tip.
	var end := signf(bridge.to_local(game.posts[0].at).z)
	var deck: Vector3 = bridge.to_global(Vector3(0, IslandBridge.top(1.0) + 0.1, 1.0))
	_check("a bridge between two flags is worth it", BridgeJob.worth(_battle, foe.team, bridge) >= BridgeJob.WORTH_IT, "%.2f" % BridgeJob.worth(_battle, foe.team, bridge))
	_check("not one between their own", BridgeJob.worth(_battle, foe.team, _battle.bridges[1]) < BridgeJob.WORTH_IT)
	for with_dynamite in [true, false]:
		var kinds := [Item.Kind.SNIPER, Item.Kind.DYNAMITE] if with_dynamite else [Item.Kind.MACHINE_GUN, Item.Kind.BAZOOKA]
		var name_of := "dynamite" if with_dynamite else "rockets"
		_battle.items.stock(foe.dummy, kinds)
		var start: Vector3 = bridge.to_global(Vector3(3.0, 0, 45.0 * end))
		foe.dummy.place_at(_battle.map.free_near(start) + Vector3.UP * 0.1, 0.0)
		foe.health = 1.0
		var brain := _wake(foe)
		brain._goal = Vector3.INF
		brain._post = 0
		var after := 0.0
		while brain.job == null and after < 30.0:
			brain._until_rethink = 99.0
			brain._has_considered = true
			await _seconds(0.25)
			after += 0.25
		_check("a robot with %s goes for it" % name_of, brain.job != null and brain.job.bridge == bridge, "after %.1f s" % after)
		if brain.job == null:
			continue
		if with_dynamite:
			brain.job._hopes = 999.0
			after = 0.0
			while (brain.job.stage != BridgeJob.Stage.WAIT or foe.dummy.global_position.distance_to(brain.job.goal) > 2.0) and after < 40.0:
				await _seconds(0.25)
				after += 0.25
				if brain.job == null:
					break
			_check("puts it down and gets out of the way", brain.job != null and _battle.items.is_charge_near(foe.dummy, BridgeJob.middle(bridge)) and foe.dummy.global_position.distance_to(BridgeJob.middle(bridge)) > Items.BANG_RANGE + 2.0, "after %.1f s, %.1f m away" % [after, foe.dummy.global_position.distance_to(BridgeJob.middle(bridge))])
			await _seconds(2.0)
			_check("and waits, down low", bridge.is_whole() and foe.dummy.is_crouching())
			brain.job._clock = 0.0
			mate.dummy.place_at(deck, 0.0)
			player.place_at(deck + Vector3(0.8, 0, 0.8), 0.0)
			me.health = 1.0
			await _seconds(2.0)
			_check("not with a friend on it", bridge.is_whole())
			_clear(game, [foe, me])
			after = 0.0
			while bridge.is_whole() and after < 5.0:
				await _seconds(0.1)
				after += 0.1
			_check("but with somebody else on it", not bridge.is_whole() and after < 2.0, "after %.1f s" % after)
			await _seconds(0.5)
			_check("who doesn't like that", me.back_in >= 0.0 or me.health < 0.5, "%.2f" % me.health)
		else:
			after = 0.0
			while bridge.is_whole() and after < 40.0:
				await _seconds(0.25)
				after += 0.25
			_check("and shoots it down", not bridge.is_whole(), "after %.1f s, from %.0f m away" % [after, foe.dummy.global_position.distance_to(BridgeJob.middle(bridge))])
		_check("without blowing itself up", foe.back_in < 0.0 and foe.health == 1.0, "%.2f" % foe.health)
		await _seconds(1.0)
		_check("and then goes on with the battle", brain.job == null)
		_put_to_sleep(foe)
		_clear(game, [])
		bridge.clock = minf(bridge.clock, 0.2)
		await _seconds(5.0)
		_check("there it is again", bridge.is_whole())
	# With a tank.
	var tank: Kart = _battle._karts.filter(func(kart: Kart) -> bool: return kart.stats == Level.MOTOR_POOL[1])[0]
	var stand: Vector3 = bridge.to_global(Vector3(0, 0, 42.0 * end))
	tank.place_at(IslandGround.on(stand.x, stand.z, 1.0), bridge.global_rotation.y + (0.0 if end > 0.0 else PI))
	foe.dummy.get_in(tank)
	var brain := _wake(foe)
	brain._post = 0
	var after := 0.0
	while bridge.is_whole() and after < 40.0:
		brain._until_rethink = 99.0
		brain._post = 0
		tank.throttle = 0.0
		await physics_frame
		after += 1.0 / 60.0
	_check("a tank does it from further away", not bridge.is_whole(), "after %.1f s, from %.0f m" % [after, tank.global_position.distance_to(bridge.global_position)])
	_put_to_sleep(foe)


## Who sees whom, crouching, and picking guns by number.
func _spotting(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	await _until_back(me)
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team and there.back_in < 0.0)[0]
	_clear(game, [me, foe])
	var brain: Node = foe.dummy.get_node("Brain")
	brain.skill = 0.5
	# On the airstrip, where nothing is in between.
	var strip: Array = _battle._planes.filter(func(plane: Kart) -> bool: return not IslandShip.is_aboard(plane.global_position)).map(func(plane: Kart) -> Vector3: return plane.global_position)
	var at: Vector3 = _battle.ground_below(strip[0].lerp(strip[1], 0.5))
	var ahead: Vector3 = (strip[1] - strip[0]).normalized()
	var seconds := []
	var gaps := []
	for case: Array in [[ahead * 30.0, false], [ahead * 30.0, true], [ahead * -30.0, false]]:
		foe.dummy.place_at(at, 0.0)
		player.place_at(_battle.ground_below(at + case[0] + Vector3.UP * 20.0), 0.0)
		player.crouch_held = case[1]
		await _seconds(0.4)
		brain._spotted.clear()
		brain._foe = null
		foe.dummy.aim = ahead
		foe.dummy.follows_aim = true
		foe.hit_by = null
		foe.dummy.fired_in = -10000
		player.fired_in = -10000
		var after := 0.0
		gaps.append(foe.dummy.global_position.distance_to(player.global_position))
		while brain._foe == null and after < 8.0:
			brain._look_for_foes(foe)
			after += 0.25
		seconds.append(after)
	_check("robots take a moment to notice someone", seconds[0] > 0.3 and seconds[0] < 3.0, str(seconds))
	_check("longer for someone down low", seconds[1] > seconds[0] * 1.5, str(seconds))
	_check("and don't see behind them", seconds[2] >= 8.0, "%s %s" % [seconds, gaps])
	player.crouch_held = false
	await _seconds(0.5)
	var head: float = player.find_child("Head", true, false).global_position.y
	player.crouch_held = true
	await _seconds(0.5)
	var low: float = player.find_child("Head", true, false).global_position.y
	_check("crouching is a lot lower", head - low > 0.25 and head - low < 0.5, "%.2f" % (head - low))
	player.move_input = ahead
	await _seconds(0.8)
	_check("and slower", player.velocity.length() < 3.6 and player.velocity.length() > 2.5, "%.1f" % player.velocity.length())
	player.move_input = Vector3.ZERO
	player.crouch_held = false
	var items: Items = _battle.items
	items.stock(player, [Item.Kind.RIFLE, Item.Kind.GRENADE])
	items.pick(player, 1)
	_check("2 takes out the second", player.item == Item.Kind.GRENADE)
	items.pick(player, 1)
	items.pick(player, 2)
	_check("and stays there", player.item == Item.Kind.GRENADE)
	items.pick(player, 0)
	_check("1 goes back to the first, still full", player.item == Item.Kind.RIFLE and items.my_ammo == items.full(Item.Kind.RIFLE), str(items.my_ammo))
	var post: Object = game.posts[1]
	post.holder = me.team
	post.there[1 - me.team] = 0
	var could: bool = game.can_start(me.team, 1)
	post.there[1 - me.team] = 1
	_check("nobody starts at a flag that is being taken", could and not game.can_start(me.team, 1))
	post.there[1 - me.team] = 0


## Nothing taller than a sandbag may be in the way of a gun that turns, nor
## anything at all inside a parked car.
func _parked() -> void:
	var space: PhysicsDirectSpaceState3D = _battle.get_world_3d().direct_space_state
	var bad := []
	for kart: Kart in _battle._karts:
		var box := AABB()
		for part: MeshInstance3D in kart._body.find_children("*", "MeshInstance3D", true, false):
			var piece: AABB = kart.global_transform.affine_inverse() * (part.global_transform * part.get_aabb())
			box = piece if box.size == Vector3.ZERO else box.merge(piece)
		var query := PhysicsShapeQueryParameters3D.new()
		query.collision_mask = 1
		query.exclude = [kart.get_rid(), kart.shell.get_rid()]
		if kart.stats.is_fixed:
			var round_it := CylinderShape3D.new()
			round_it.radius = Vector2(box.size.x, box.size.z).length() / 2.0 + 0.3
			round_it.height = 1.2
			query.shape = round_it
			query.transform = kart.global_transform.translated_local(Vector3.UP * 1.1)
		else:
			var body := BoxShape3D.new()
			body.size = Vector3(box.size.x, maxf(box.size.y - 0.8, 0.3), box.size.z)
			query.shape = body
			query.transform = kart.global_transform.translated_local(box.get_center() + Vector3.UP * 0.4)
		for hit in space.intersect_shape(query, 8):
			var owner: Node = hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
			var shape: Shape3D = owner.shape if owner is CollisionShape3D else null
			if shape is BoxShape3D and shape.size.y > 1.25 or shape is CylinderShape3D or shape is ConvexPolygonShape3D:
				bad.append("%s at %s: %s" % [kart.stats.display_name, kart.global_position.round(), shape.get_class()])
	_check("nothing is parked inside a hut or a tree", bad.is_empty(), str(bad))
	var wrong: Array = _battle._planes.filter(func(plane: Kart) -> bool:
		return IslandShip.is_aboard(plane.global_position) and (plane.team_paint == null or plane.team_paint.albedo_color != SoccerMatch.COLORS[IslandShip.team_at(plane.global_position)]))
	_check("planes have the color of their ship", wrong.is_empty(), str(wrong))
	for plane: Kart in _battle._planes:
		var tire: Vector3 = plane._gear.get_node("L/Tire").global_position
		var bottom := tire.y - 0.27 * plane.stats.size
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(tire, tire + Vector3.DOWN * 3.0, 1))
		_check("a plane stands on its wheels", hit and absf(bottom - hit.position.y) < 0.05, "%.2f m above" % (bottom - hit.position.y if hit else 9.0))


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
	var downs := 0
	var crossed := {}
	var sides := {}
	var dug_in := 0
	var ducked := 0
	var jobs := {}
	var good := 0
	var near := 0
	for i in seconds:
		await _seconds(1.0)
		for bridge in _battle.bridges:
			downs += int(bridge.state == 1 and bridge.clock > IslandBridge.DOWN_SECONDS - 1.0)
			for team in 2:
				if BridgeJob.worth(_battle, team, bridge) >= BridgeJob.WORTH_IT:
					good += 1
					near += int(game.players.any(func(there: Object) -> bool: return there.team == team and there.role > 0 and there.back_in < 0.0 and there.dummy.kart == null and there.dummy.global_position.distance_to(bridge.global_position) < IslandBrain.BRIDGE_FROM))
		if game.phase != 2:
			break
		for there: Object in game.players:
			var at: Vector3 = there.dummy.global_position
			if not at.is_finite():
				_check("nobody flies off", false)
			drives += int(there.dummy.state == 2)
			var brain: Node = there.dummy.get_node("Brain")
			var is_dug_in: bool = brain._is_dug_in()
			dug_in += int(is_dug_in)
			ducked += int(is_dug_in and there.dummy.is_crouching())
			if brain.job:
				jobs[brain.job] = "%s %s" % [there.dummy.name, brain.job.Stage.find_key(brain.job.stage)]
			var gap := IslandGround.cut_gap(at.x, at.z)
			if absf(gap.y) < 45.0 and absf(gap.x) < 30.0 and there.back_in < 0.0:
				if there in sides and signf(sides[there]) != signf(gap.x):
					crossed[there] = crossed.get(there, 0) + 1
				sides[there] = gap.x
			else:
				sides.erase(there)
			var still: bool = there.back_in < 0.0 and not is_dug_in and (brain.job == null or brain.job.stage != 1) and at.distance_to(last.get(there, Vector3.INF)) < 0.25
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
	print("  %d s in trenches, %d of them ducked, went for a bridge: %s" % [dug_in, ducked, jobs.values()])
	print("  a bridge was worth it for %d s, with someone close to it for %d s" % [good, near])
	print("  buried %d mines, %d still there, %d vehicles hit one" % [_battle.mines._next_id, _battle.mines.all.size(), load("res://feats/feats.gd").counts.get("mined_rides", 0)])
	print("  bridges blown up %d times, crossed %d times" % [downs, crossed.values().reduce(func(sum: int, more: int) -> int: return sum + more, 0)])
	print("  %d s: flags %s, tickets %s, hits %d, losses %d, captures %d, seconds driven %d, %.1f ms a step" % [seconds, game.posts.map(func(post: Object) -> int: return post.holder), game.tickets, hits, losses, captures, drives, (Time.get_ticks_msec() - started) / (seconds * 60.0)])
	_check("robots fight", hits > 2, str(hits))
	_check("and go for the flags", captures > 0, str(captures))
	_check("nobody stands still for long", worst < 20, "%d s" % worst)


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, ok: bool, more := "") -> void:
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", what, more])
	_failures += int(not ok)

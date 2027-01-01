extends SceneTree
## Checks Fort Scrap: every attacker, the gates, the shops and the waves.
## Run: godot --headless --fixed-fps 60 --path . -s tests/fort_test.gd
## One part at a time, with ONLY=map, kinds, mech, jets, shop, bunker, posts or waves.

var _battle: Node
var _horde: Node
var _fight: Object
var _player: Node
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, is_right: bool, more := "") -> void:
	print("  %s  %s%s" % ["ok" if is_right else "FAIL", what, "" if is_right or more == "" else ": " + more])
	_failed += int(not is_right)


func _seconds(count: float) -> void:
	for i in roundi(count * 60.0):
		await physics_frame


func _run() -> void:
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 2
	_battle = load("res://fort/fort_battle.tscn").instantiate()
	root.add_child(_battle)
	_player = _battle.player
	_horde = _battle.horde
	_fight = _battle.fight
	_player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	await _seconds(2.0)
	_check("everybody is on the same side", _fight.players.size() == 3 and _fight.players.all(func(who: Object) -> bool: return who.team == 0))
	_check("nothing starts before the player has chosen", _fight.phase == 1 and _battle.get_node("DeployScreen").is_open())
	_fight.ask(0, 5, true)
	await _seconds(4.5)
	_check("then it starts, with a break first", _fight.is_on() and _fight.stage == 0 and _fight.wave == 0)
	_check("in the yard, with a rifle", absf(_player.global_position.x) < 18.0 and absf(_player.global_position.z) < 14.0 and _player.item == Item.Kind.RIFLE, str(_player.global_position))
	# The robots and the clock stay out of it, apart from the last parts.
	_fight.rest = 1000.0
	for who: Object in _fight.players:
		if who.dummy != _player:
			who.dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
			who.dummy.global_position = Vector3(15.5, 0.05, -12.5 + who.slot * 0.9)
	var only := OS.get_environment("ONLY")
	for part: String in ["map", "kinds", "mech", "jets", "shop", "bunker", "posts", "waves"]:
		if only in ["", part]:
			print(part)
			await call("_" + part)
			_horde.clear()
			_heal()
	print("%d failed" % _failed)
	quit(mini(_failed, 1))


func _heal() -> void:
	for who: Object in _fight.players:
		who.health = 1.0
	_fight.oil = 100.0
	_fight.boards.assign(FortShell.BOARDS)


func _stand(at: Vector3, yaw := 0.0) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.rotation.y = yaw


## Shoots right at it from there, and says how much that took.
func _shoot(one: Object, from: Vector3, high: float, kind := Weapon.Shot.BULLET) -> float:
	var before: float = one.health
	var at: Vector3 = one.at + Vector3.UP * high
	_battle.items.fire_from(from, (at - from).normalized(), kind, _player)
	await _seconds(0.6)
	return before - one.health


func _map() -> void:
	var map: Object = _battle.map
	var lost := []
	for lane in 3:
		for aside: float in [-0.9, 0.0, 0.9]:
			if not map.leads_to_oil(_battle.shell.door_of(lane, aside)):
				lost.append([lane, aside])
	_check("every lane leads to the oil", lost.is_empty(), str(lost))
	var space := root.get_world_3d().direct_space_state
	var blocked := []
	for spot: Array in _battle.shell.posts + [[FortShell.LEVER + Vector3(0, 0, -1.2)], [FortShell.HORN + Vector3(0, 0, -1.0)], [FortShell.OIL_SHOP + Vector3(0, 0, 1.2)], [FortShell.SPARE_SHOP + Vector3(0, 0, 1.2)]]:
		var ball := PhysicsShapeQueryParameters3D.new()
		ball.shape = SphereShape3D.new()
		ball.shape.radius = 0.28
		ball.collision_mask = Dummy.WORLD
		ball.transform.origin = spot[0] + Vector3.UP * 0.5
		if space.intersect_shape(ball):
			blocked.append(spot[0])
	_check("there is room to stand at every post and shop", blocked.is_empty(), str(blocked))
	# What they walk through must be open, and what is solid must be in their way.
	var wrong := []
	for x in range(-70, 71, 2):
		for z in range(-13, 70, 2):
			var at := Vector3(x + 0.5, 0, z + 0.5)
			if not map.is_free(at) or not map.leads_to_oil(at) or _battle.shell.gates.any(func(gate: Object) -> bool: return gate.at.distance_to(at) < 3.0):
				continue
			var ball := PhysicsShapeQueryParameters3D.new()
			ball.shape = SphereShape3D.new()
			ball.shape.radius = 0.2
			ball.collision_mask = Dummy.WORLD
			ball.transform.origin = at + Vector3.UP * 0.6
			if space.intersect_shape(ball):
				wrong.append(at)
	_check("nothing solid stands where they walk", wrong.is_empty(), "%d %s" % [wrong.size(), wrong.slice(0, 6)])
	# Nobody gets out of the yard: somebody thin, as high as
	# they can jump, in every direction.
	var gaps := []
	var thin := PhysicsShapeQueryParameters3D.new()
	thin.shape = SphereShape3D.new()
	thin.shape.radius = 0.2
	thin.collision_mask = Dummy.WORLD
	for from: Vector3 in [Vector3(0, 2.9, 22), Vector3(0, 2.9, 50), Vector3(-25, 2.9, 0), Vector3(25, 2.9, 0), Vector3(-50, 2.9, 0), Vector3(50, 2.9, 0), Vector3(-25, 2.9, 20), Vector3(25, 2.9, 20), Vector3(-25, 2.9, -11), Vector3(25, 2.9, -11), Vector3(0, 2.9, 8)]:
		for i in 180:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 180.0)
			thin.transform.origin = from
			thin.motion = way * 130.0
			if space.cast_motion(thin)[0] >= 1.0:
				gaps.append([from, roundi(i * 2.0)])
	_check("there is no way out between the junk", gaps.is_empty(), "%d %s" % [gaps.size(), gaps.slice(0, 5)])


func _kinds() -> void:
	_stand(Vector3(0, 0.05, 9.0), PI)
	var grunt: Object = _horde.add(0, Vector3(0, 0, 24.0), Vector2(0, -1))
	await _seconds(1.0)
	_check("a Replacement walks up to the gate", grunt.at.z < 22.0, str(grunt.at))
	var took := await _shoot(grunt, Vector3(0, 1.5, 12.0), 0.9)
	_check("a bullet hurts it", took > 0.1, str(took))
	took = await _shoot(grunt, Vector3(0, 1.5, 12.0), 1.35)
	_check("one in the head is the end of it", grunt not in _horde.all, str(took))
	grunt = _horde.add(0, Vector3(1.0, 0, 18.0), Vector2(0, -1))
	_stand(Vector3(-12.0, 0.05, -10.0))
	await _seconds(6.0)
	_check("it hacks away at the boards", _fight.boards[0] < 7.5 and grunt.at.z > 15.3, "%.1f at %s" % [_fight.boards[0], grunt.at])
	_fight.boards[0] = 3.0
	for i in 3:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = _battle.get_world_3d().direct_space_state
	var is_hit := func(high: float) -> bool:
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(1.5, high, 17.5), Vector3(1.5, high, 13.5), 1)).is_empty()
	_check("shots go over a gate with few boards left, and not through them", is_hit.call(0.3) and not is_hit.call(1.05), "%s %s" % [is_hit.call(0.3), is_hit.call(1.05)])
	_fight.boards[0] = 0.0
	await _seconds(8.0)
	_check("and goes for the oil once they are gone", _fight.oil < 99.5, "%.1f at %s" % [_fight.oil, grunt.at])
	_horde.clear()
	_heal()
	# The one with the lid.
	_stand(Vector3(0, 0.05, 6.0))
	var lid: Object = _horde.add(4, Vector3(0, 0, 30.0), Vector2(0, -1))
	await _seconds(0.5)
	took = await _shoot(lid, Vector3(lid.at.x, 1.0, lid.at.z - 6.0), 0.8)
	_check("a lid stops bullets", took == 0.0, str(took))
	took = await _shoot(lid, Vector3(lid.at.x, 1.0, lid.at.z + 6.0), 0.8)
	_check("but not from behind", took > 0.1, str(took))
	_horde.clear()
	var bomber: Object = _horde.add(5, Vector3(0, 0, 18.0), Vector2(0, -1))
	await _seconds(2.0)
	_check("one with a barrel blows a hole in the gate", bomber not in _horde.all and _fight.boards[0] < 5.0, "%.1f" % _fight.boards[0])
	_heal()
	# One that gets blown up early takes the others along.
	bomber = _horde.add(5, Vector3(0, 0, 34.0), Vector2(0, -1))
	var near: Object = _horde.add(0, Vector3(1.4, 0, 34.0), Vector2(0, -1))
	_horde.hurt(bomber, 1.0, _player, Vector2(0, 1))
	await _seconds(1.5)
	_check("shooting the barrel takes its friends along", bomber not in _horde.all and near not in _horde.all)
	var tiny: Object = _horde.add(1, Vector3(-2.0, 0, 50.0), Vector2(0, -1))
	var giant: Object = _horde.add(2, Vector3(2.0, 0, 50.0), Vector2(0, -1))
	await _seconds(2.0)
	_check("little ones run and giants don't", 50.0 - tiny.at.z > 1.6 * (50.0 - giant.at.z) and giant.at.z < 48.0, "%s %s" % [tiny.at, giant.at])
	_horde.clear()
	_stand(Vector3(0, 0.05, 22.0), PI)
	giant = _horde.add(2, Vector3(0, 0, 25.5), Vector2(0, -1))
	await _seconds(2.2)
	_check("a giant sends people flying", _player.state == Dummy.State.LIMP and _fight.player_of(_player).health < 0.7, "%s %.2f" % [_player.state, _fight.player_of(_player).health])
	_horde.clear()
	await _seconds(3.0)
	_heal()
	# Fists.
	_stand(Vector3(0, 0.05, 22.0), PI)
	grunt = _horde.add(0, Vector3(0, 0, 22.9), Vector2(0, -1))
	await physics_frame
	_check("a fist gets through to them", _horde.take_punch(_player, Vector3(0, 1.0, 22.7), 0.3, Vector3(0, 0, 1), 1.0) and (grunt not in _horde.all or grunt.mode == HordeLooks.Mode.THROWN))
	_horde.clear()
	# The jeep.
	var jeep: Node = null
	for kart: Node in get_nodes_in_group("karts"):
		if kart.stats.display_name == "Humvee":
			jeep = kart
	var many := []
	for i in 4:
		many.append(_horde.add(0, Vector3(-1.5 + i, 0, 44.0), Vector2(0, -1)))
	jeep._jump_to(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.95, 26.0)))
	await _seconds(0.3)
	for i in 60:
		jeep.linear_velocity = Vector3(0, jeep.linear_velocity.y, 16.0)
		await physics_frame
	await _seconds(0.5)
	var hurt := many.filter(func(one: Object) -> bool: return one not in _horde.all or one.health < 0.4)
	_check("a jeep bowls them over", hurt.size() >= 2, "%d" % hurt.size())


func _mech() -> void:
	_stand(Vector3(-4.2, FortShell.BOX.y + 0.05, 15.6), PI)
	await _seconds(0.5)
	var mech: Object = _horde.add(6, Vector3(0, 0, 46.0), Vector2(0, -1))
	mech.until_shot = 0.0
	var raised := false
	var rockets := 0
	for i in 60 * 4:
		await physics_frame
		raised = raised or mech.mode == HordeLooks.Mode.AIM
		rockets = maxi(rockets, _battle.items._shots.filter(func(shot: Object) -> bool: return shot.kind == Weapon.Shot.WRIST).size())
	_check("a mech raises its arm and fires a salvo", raised and rockets >= 3, "%s %d" % [raised, rockets])
	_check("which hurts someone who stands still on the wall", _fight.player_of(_player).health < 0.9, "%.2f" % _fight.player_of(_player).health)
	_heal()
	await _seconds(3.0)
	# Now somebody who runs from side to side.
	var health := 1.0
	for round in 3:
		_heal()
		mech.at = Vector3(0, 0, 46.0)
		mech.mode = HordeLooks.Mode.WALK
		mech.until_shot = 0.0
		for i in 60 * 4:
			if _player.state == Dummy.State.ON_FOOT:
				if _player.global_position.y < 2.0:
					_stand(Vector3(-8.0, FortShell.BOX.y + 0.05, 15.6), PI)
				_player.move_input = Vector3(-1 if i / 75 % 2 == 0 else 1, 0, 0)
			await physics_frame
		health = minf(health, _fight.player_of(_player).health)
	_player.move_input = Vector3.ZERO
	print("   while dodging, the worst of three salvos left %.2f" % health)
	_check("running helps", health > 0.3, "%.2f" % health)
	_heal()
	# From the front into the seat, and then the plates.
	mech.mode = HordeLooks.Mode.WALK
	mech.until_shot = 100.0
	mech.stunned = 100.0
	mech.yaw = 0.0
	await _seconds(0.2)
	var plate := await _shoot(mech, mech.at + Vector3(0, 1.3, -8.0), 1.3)
	var seat := await _shoot(mech, mech.at + Vector3(0, 3.3, -8.0), 3.3)
	_check("the one in it can be hit from the front", seat > plate * 2.5 and plate > 0.0, "%.2f %.2f" % [plate, seat])
	var before: int = _horde.all.size()
	_horde.hurt(mech, 100.0, _player, Vector2(0, 1))
	await physics_frame
	var pilot: Object = _horde.all.back() if _horde.all else null
	_check("whoever was in it jumps out", before == 1 and _horde.all.size() == 1 and pilot.kind == 0 and pilot.at.y > 1.0)
	await _seconds(3.0)
	_check("and comes on foot", pilot in _horde.all and pilot.at.y == 0.0 and pilot.mode != HordeLooks.Mode.THROWN)
	_check("it is worth some scrap", _fight.purse_of(_player) >= 25, str(_fight.purse_of(_player)))


func _jets() -> void:
	_stand(Vector3(3.0, 0.05, 6.0))
	var jet: Object = _horde.add(3, Vector3(0, 0, 30.0), Vector2(0, -1))
	var highest := 0.0
	var has_dropped := false
	for i in 60 * 14:
		await physics_frame
		highest = maxf(highest, jet.at.y)
		has_dropped = has_dropped or _battle.items._shots.any(func(shot: Object) -> bool: return shot.kind == Weapon.Shot.GRENADE and shot.is_hostile)
	_check("one with a jetpack flies over the wall", highest > 5.0 and jet.at.z < 14.0, "%.1f %s" % [highest, jet.at])
	_check("and drops grenades", has_dropped)
	_check("that leave the walls and the gates alone", _fight.boards[0] == 8.0)
	_horde.hurt(jet, 2.0, _player, Vector2(0, 1))
	await _seconds(2.5)
	_check("shot down, it crashes", jet not in _horde.all)


func _shop() -> void:
	var me: Object = _fight.player_of(_player)
	_fight.purses[me.id] = 0
	_stand(FortShell.OIL_SHOP + Vector3(0, 0.05, 1.2))
	_fight.oil = 40.0
	_fight.wave = 2
	await _seconds(0.3)
	_battle.press(_player, PlayerInput.INTERACT)
	_check("nothing for nothing", _fight.oil == 40.0)
	_fight.purses[me.id] = 200
	_fight.stage = HordeMatch.Stage.FIGHT
	_battle.press(_player, PlayerInput.INTERACT)
	_battle.works._process(0.01)
	_check("no oil while they attack, and the sign says so", _fight.oil == 40.0 and _battle.shell.oil_sign.text.ends_with("CLOSED"), _battle.shell.oil_sign.text)
	_fight.stage = HordeMatch.Stage.BREAK
	await _seconds(0.1)
	_check("the sign has the price", _battle.shell.oil_sign.text.ends_with("60 SCRAP"), _battle.shell.oil_sign.text)
	_battle.press(_player, PlayerInput.INTERACT)
	_check("a full tank costs what is missing", _fight.oil == 100.0 and _fight.purse_of(_player) == 140, "%.0f %d" % [_fight.oil, _fight.purse_of(_player)])
	_fight.oil = 90.0
	_check("the less is missing, the cheaper", _fight.oil_price() == 10, str(_fight.oil_price()))
	_fight.wave = 6
	_check("and dearer with every wave", _fight.oil_price() == 30, str(_fight.oil_price()))
	_fight.wave = 2
	_fight.oil = 20.0
	_fight.purses[me.id] = 40
	_battle.press(_player, PlayerInput.INTERACT)
	_check("half the money gets half the oil", _fight.oil == 60.0 and _fight.purse_of(_player) == 0, "%.0f %d" % [_fight.oil, _fight.purse_of(_player)])
	_fight.purses[me.id] = 200
	_stand(FortShell.SPARE_SHOP + Vector3(0, 0.05, 1.2))
	var spares: int = _fight.tickets[0]
	_battle.press(_player, PlayerInput.INTERACT)
	_check("a spare body for scrap", _fight.tickets[0] == spares + 1 and _fight.purse_of(_player) == 180)
	_battle.press(_player, PlayerInput.INTERACT)
	_battle.works._process(0.01)
	_check("the next one costs more, and the one after that even more", _fight.purse_of(_player) == 150 and _battle.shell.spare_sign.text.ends_with("40 SCRAP"), "%d %s" % [_fight.purse_of(_player), _battle.shell.spare_sign.text])
	_fight.purses[me.id] = 200
	_stand(FortShell.SENTRY_SPOTS[0] + Vector3(1.2, 0.05, 0))
	_battle.press(_player, PlayerInput.INTERACT)
	_check("a sentry for scrap", _fight.sentries[0] and _fight.purse_of(_player) == 200 - HordeMatch.SENTRY_PRICE)
	var grunt: Object = _horde.add(0, Vector3(-28.0, 0, 15.0), Vector2(1, 0))
	await _seconds(4.0)
	_check("which takes care of whoever comes close", grunt not in _horde.all)
	# Nailing.
	_fight.boards[1] = 2.0
	_stand(Vector3(-17.5, 0.05, 0.5))
	for i in 5:
		_battle.press(_player, PlayerInput.INTERACT)
		await _seconds(0.4)
	_check("a gate gets its boards back", _fight.boards[1] == 6.0, str(_fight.boards[1]))
	# The press.
	var under := [_horde.add(0, FortShell.CRUSHER + Vector3(-2, 0, 1.5)), _horde.add(2, FortShell.CRUSHER + Vector3(2, 0, 1.0))]
	_stand(FortShell.LEVER + Vector3(0, 0.05, -1.2))
	_battle.press(_player, PlayerInput.INTERACT)
	await _seconds(0.5)
	_check("the press flattens whoever is under it", under.all(func(one: Object) -> bool: return one not in _horde.all), str(under.map(func(one: Object) -> bool: return one in _horde.all)))
	var next: Object = _horde.add(0, FortShell.CRUSHER + Vector3(0, 0, 0.5))
	_battle.press(_player, PlayerInput.INTERACT)
	await _seconds(0.5)
	_check("and then has to wait", next in _horde.all and _fight.crusher_in > 30.0)
	# The horn.
	_fight.rest = 20.0
	_stand(FortShell.HORN + Vector3(0, 0.05, -1.2))
	_battle.press(_player, PlayerInput.INTERACT)
	_check("the horn calls them in early", _fight.rest <= 3.0)
	_fight.rest = 1000.0
	_fight.sentries[0] = false


## Everything in the armory, and that somebody gets there on foot.
func _bunker() -> void:
	var me: Object = _fight.player_of(_player)
	var map: Object = _battle.map
	var odd := []
	for which in Bunker.STATIONS.size():
		var spot := Bunker.spot_of(which)
		if not map.is_free(spot) or not map.leads_to_oil(spot) or Bunker.station_at(spot) != which:
			odd.append([which, spot, map.is_free(spot), map.leads_to_oil(spot), Bunker.station_at(spot)])
	_check("there is a way to everything for sale", odd.is_empty(), str(odd))
	for room: Vector3 in [Vector3(0.5, 0, -19.0), Vector3(0.9, 0, -23.5), Vector3(8.0, 0, -20.0)]:
		_check("and to every room", map.leads_to_oil(room), str(room))
	# In through the door, without jumping.
	_stand(Vector3(6.0, 0.05, -11.5), 0.0)
	for goal: Vector3 in [Vector3(6.0, 0, -18.0), Vector3(8.6, 0, -20.5), Vector3(11.5, 0, -20.5)]:
		for i in 240:
			var gap: Vector3 = (goal - _player.global_position).slide(Vector3.UP)
			_player.move_input = gap.normalized()
			if gap.length() < 0.3:
				break
			await physics_frame
	_player.move_input = Vector3.ZERO
	_check("somebody can walk in", _player.global_position.distance_to(Vector3(11.5, 0, -20.5)) < 0.8, str(_player.global_position))
	var items: Object = _battle.items
	_fight.purses[me.id] = 0
	_stand(Bunker.spot_of(0) + Vector3.UP * 0.05)
	await _seconds(0.2)
	_battle.press(_player, PlayerInput.INTERACT)
	_check("nothing for free in there either", _fight.perk_of(_player, 0) == 0)
	var was := Arsenal.magazine(_player.item, _player.kit)
	var mines: bool = items.has(_player, Item.Kind.MINE)
	_fight.purses[me.id] = 2000
	for which in Bunker.STATIONS.size():
		_stand(Bunker.spot_of(which) + Vector3.UP * 0.05)
		await _seconds(0.1)
		var purse: int = _fight.purse_of(_player)
		for level in 4:
			_battle.press(_player, PlayerInput.INTERACT)
		_battle.works._process(0.01)
		var paid := 0
		for price: int in HordeMatch.PERK_PRICES[which]:
			paid += price
		_check("three levels of %s" % Bunker.STATIONS[which][2], _fight.perk_of(_player, which) == 3 and purse - _fight.purse_of(_player) == paid and _battle.shell.bunker.prices[which].text == "SOLD OUT" and _battle.shell.bunker.levels[which].text == "3 / 3", "%d, %d of %d, %s" % [_fight.perk_of(_player, which), purse - _fight.purse_of(_player), paid, _battle.shell.bunker.prices[which].text])
	_check("magazines are bigger and full", Arsenal.magazine(_player.item, _player.kit) > was * 1.5 and items.my_loaded == Arsenal.magazine(_player.item, _player.kit), "%d %d %d" % [was, Arsenal.magazine(_player.item, _player.kit), items.my_loaded])
	_check("there are mines now, and there weren't before", not mines and items.has(_player, Item.Kind.MINE))
	_check("and a launcher", items.has(_player, Item.Kind.BAZOOKA))
	items.pick(_player, 3)
	_check("the fourth thing comes out with 4", _player.item == Item.Kind.BAZOOKA, str(_player.item))
	# What a rocket does to a big one, from far enough not to kill it.
	var took := []
	for boom: int in [0, 3]:
		var giant: Object = _horde.add(2, Vector3(0, 0, 24.0), Vector2(0, -1))
		_player.kit = Arsenal.with_perk(_player.kit, Arsenal.Perk.BOOM, boom)
		_stand(Vector3(4.2, 2.65, 15.7), PI)
		_player.follows_aim = true
		await _seconds(0.5)
		var before: float = giant.health
		items._reloads.erase(_player)
		_player.aim = (giant.at + Vector3.UP * 1.5 - Aiming.eye(_player)).normalized()
		await _seconds(0.1)
		items.use(_player)
		await _seconds(0.8)
		took.append(before - giant.health)
		_horde.clear()
		await _seconds(1.5)
		items.fill(_player)
	_check("stronger rockets hit harder", took[0] > 0.1 and took[1] > took[0] * 1.5, str(took))
	# A mine in the lane.
	_stand(Vector3(0, 0.05, 20.0), PI)
	await _seconds(0.2)
	var is_buried: bool = _battle.mines.bury(_player)
	_stand(Vector3(-12.0, 0.05, -10.0))
	var victim: Object = _horde.add(0, Vector3(0, 0, 25.0), Vector2(0, -1))
	for i in 300:
		if victim not in _horde.all:
			break
		await physics_frame
	_check("a mine goes off under one of them", is_buried and victim not in _horde.all and _battle.mines.all.is_empty(), "%s at %s" % [is_buried, victim.at])
	_horde.clear()
	_heal()
	# Who comes back still has it all, and a new match starts without.
	var start: int = me.kit
	_fight._note_wish(me, 0, FlagMatch.SHIP, false, 0)
	_check("it stays for the whole match", Arsenal.perk(me.kit, Arsenal.Perk.MINES) == 3 and me.kit == start, "%x %x" % [me.kit, start])
	_fight.perks.clear()
	_fight.sentry_level = 0
	_fight._note_wish(me, 0, FlagMatch.SHIP, false, Arsenal.with(0, Item.Kind.MINE, Arsenal.Track.MAGAZINE, 3))
	_check("and no mines from home", Arsenal.perk(me.kit, Arsenal.Perk.MINES) == 0)
	_player.kit = me.kit
	# Robots go shopping too.
	var who: Object = _fight.players.filter(func(one: Object) -> bool: return one.dummy != _player)[0]
	var brain: Node = who.dummy.get_node("Brain")
	brain.process_mode = Node.PROCESS_MODE_INHERIT
	for which in 3:
		_fight.boards[which] = FortShell.BOARDS[which]
	_fight.purses[who.id] = 90
	_fight.tickets[0] = 9
	_fight.oil = 100.0
	_fight.rest = 1000.0
	_fight.sentries.assign([true, true, true, true])
	for i in 40:
		await _seconds(1.0)
		if who.id in _fight.perks:
			break
	_check("a robot with scrap to spare buys something", who.id in _fight.perks, "%s %s" % [who.dummy.global_position, brain._errand])
	# And they bring back whoever is out.
	_fight.tickets[0] = 0
	_fight.purses[who.id] = 200
	_player.go_limp(Vector3.ZERO)
	_player.come_apart()
	await _seconds(0.3)
	_check("without a spare body they are out", me.is_gone() and _fight.is_on())
	for i in 30:
		await _seconds(1.0)
		if not me.is_gone():
			break
	_check("until a robot buys them one", not me.is_gone(), "%s %s" % [who.dummy.global_position, brain._errand])
	_fight.ask(0, 5, true)
	await _seconds(2.0)
	brain.process_mode = Node.PROCESS_MODE_DISABLED
	_fight.sentries.assign([false, false, false, false])
	_fight.perks.clear()


## Robots find their way up and down.
func _posts() -> void:
	var who: Object = _fight.players.filter(func(one: Object) -> bool: return one.dummy != _player)[0]
	var brain: Node = who.dummy.get_node("Brain")
	brain.process_mode = Node.PROCESS_MODE_INHERIT
	var missed := []
	var posts: Array = _battle.shell.posts.duplicate()
	for i in posts.size():
		# From one end to the other.
		var post: Array = posts[(i * 5) % posts.size()]
		brain._post = post
		brain._until_post = 1000.0
		brain._way.clear()
		for frame in 60 * 18:
			await physics_frame
			brain._until_post = 1000.0
			if who.dummy.global_position.distance_to(post[0]) < 0.9:
				break
		if who.dummy.global_position.distance_to(post[0]) > 1.2:
			missed.append([post[0], who.dummy.global_position])
	_check("robots reach every post on the walls", missed.is_empty(), "%d %s" % [missed.size(), missed.slice(0, 4)])
	brain.process_mode = Node.PROCESS_MODE_DISABLED


func _waves() -> void:
	_check("no spare bodies to start with", _fight.tickets[0] == 0 and _fight.is_on(), str(_fight.tickets))
	_fight.rest = 0.1
	await _seconds(0.5)
	_check("the first wave comes", _fight.stage == 1 and _fight.wave == 1 and _fight.left > 5, "%d" % _fight.left)
	_horde.queue.clear()
	_horde.clear()
	await _seconds(0.5)
	_check("and when it is gone there is a break", _fight.stage == 0 and _fight.rest > 20.0)
	_check("which gives nobody a spare body", _fight.tickets[0] == 0, str(_fight.tickets))
	for which in range(1, 23):
		_fight.waves = 22
		var plan: Array = _fight._plan(which)
		if which in [1, 2, 3, 4, 5, 8, 12, 22]:
			var counts := {}
			for kind: int in plan:
				counts[Horde.Kind.keys()[kind]] = counts.get(Horde.Kind.keys()[kind], 0) + 1
			print("   wave %d: %s" % [which, counts])
	_fight.waves = 2
	_fight.rest = 0.1
	await _seconds(0.5)
	_horde.queue.clear()
	_horde.clear()
	await _seconds(0.5)
	_check("after the last one the fort has held", _fight.phase == 3 and _fight.has_won and _fight.winner() == 0)
	await _seconds(1.0)
	_battle._start_match()
	_fight.ask(0, 5, true)
	await _seconds(5.0)
	_check("and it can start all over again", _fight.is_on() and _fight.wave == 0 and _fight.oil == 100.0)
	_fight.drain(200.0)
	await _seconds(0.3)
	_check("without oil it is lost", _fight.phase == 3 and not _fight.has_won and _fight.winner() == 1)
	_battle._start_match()
	_fight.ask(0, 5, true)
	await _seconds(5.0)
	var is_on: bool = _fight.is_on()
	for who: Object in _fight.players:
		who.dummy.go_limp(Vector3.ZERO)
		who.dummy.come_apart()
	await _seconds(0.5)
	_check("out for good: %s" % str(_fight.players.map(func(who: Object) -> bool: return who.is_gone())), _fight.players.all(func(who: Object) -> bool: return who.is_gone()))
	_check("with nobody left and no spare body it is lost", is_on and _fight.phase == 3 and not _fight.has_won, "%d" % _fight.phase)

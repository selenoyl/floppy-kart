class_name HordeBattle
extends Battle
## Fort Scrap: everyone together against the Replacements, who want the oil.
## HordeMatch keeps count, Horde runs the attackers.

const MOST_ROBOTS := 5
const REACH := 2.3
const GATE_REACH := 2.6
const PRIZE_A_WAVE := 9
const PRIZE_WIN := 60
const PRIZE_HIT := 1
const MOST_HIT_PRIZE := 60

## The same as game.
var fight: HordeMatch
var shell: FortShell
var horde: Horde
var works: FortWorks
var map: HordeMap


func _enter_tree() -> void:
	super()
	rings_for = "replaced"
	shell = FortShell.new()
	add_child(shell)
	move_child(shell, 0)
	map = HordeMap.new(shell.blocked, Vector2(FortShell.TANK.x, FortShell.TANK.z))
	for spot: Array in shell.parking:
		_add_ride(spot[0], spot[1])
	fight = HordeMatch.new()
	_add_game(fight)
	_add_mines()


func _ready() -> void:
	super()
	horde = Horde.new()
	horde.battle = self
	horde.map = map
	add_child(horde)
	works = FortWorks.new()
	works.battle = self
	add_child(works)


func _add_screens() -> void:
	var text := HordeText.new()
	text.name = "BattleText"
	text.battle = self
	add_child(text)
	var screen := DeployScreen.new()
	screen.name = "DeployScreen"
	screen.battle = self
	add_child(screen)


func deploy_title(_mine: FlagMatch.Player) -> String:
	return "Hold the fort"


func _new_brain() -> Node:
	return DefenderBrain.new()


func _new_match() -> void:
	fight.begin(_pick_teams(), Tracks.waves(online.laps if online else Settings.laps))


func loose_parts() -> Array[Node3D]:
	return [mines]


func weld_cell() -> float:
	return 60.0


func is_ground(what: Node) -> bool:
	return what.get_parent() == shell


func lowest_ground() -> float:
	return -0.1


func ground_color(_x: float, _z: float) -> Color:
	return Color(0.32, 0.24, 0.17)


#region Who plays

func _fill_teams() -> void:
	if not has_robots:
		return
	var taken := [0]
	if sync:
		taken = online.members.values()
	for slot in _grid_size():
		if _robots.size() < mini(Settings.robots, MOST_ROBOTS) and slot not in taken and slot not in _robots:
			_add_robot(slot)


func _smaller_team() -> int:
	return FlagMatch.DENTS


func _replace_leavers() -> void:
	pass


func _pick_teams() -> Array[FlagMatch.Player]:
	var found: Array[FlagMatch.Player] = []
	if sync:
		for id: int in sync.people():
			found.append(_player(id, sync.players[id].slot, FlagMatch.DENTS, sync.players[id].dummy))
	else:
		found.append(_player(1, 0, FlagMatch.DENTS, player))
	for slot: int in _robots:
		found.append(_player(_robots[slot][0], slot, FlagMatch.DENTS, _robots[slot][1]))
	return found


## Everyone keeps their own colors. The others are the ones with the red eyes.
func _dress() -> void:
	for there in game.players:
		if is_instance_valid(there.dummy) and there.dummy:
			_get_used_to_water(there.dummy)


func spot(slot: int) -> Vector3:
	return start_of(0, FlagMatch.SHIP, slot)


## In the yard, in front of the tank.
func start_of(_team: int, _where: int, number: int) -> Vector3:
	return Vector3(-6.25 + 2.5 * (number % 6), 0.05, 2.0 + 2.2 * (number / 6 % 2))


func _facing(_team: int, _where: int, _at: Vector3) -> float:
	return PI


func look_spots() -> Array[Vector3]:
	return [Vector3(0, 2.0, 2.0), Vector3(-FortShell.RING.x, 4.4, FortShell.RING.y), Vector3(FortShell.RING.x, 4.4, FortShell.RING.y), Vector3(0, 2.0, 32.0)]


func coin_spots() -> Array:
	var found := []
	for i in 12:
		found.append([Vector3(0.0 + 2.0 * sin(i * 0.9), 0.9, 21.0 + i * 3.4), Coins.GOLD if i % 6 == 3 else Coins.SILVER])
	for side: float in [-1.0, 1.0]:
		for i in 10:
			found.append([Vector3(side * (25.0 + i * 3.8), 0.9, 2.0 * sin(i * 0.9)), Coins.GOLD if i % 5 == 3 else Coins.SILVER])
	return found

#endregion
#region The match

func _clear_up() -> void:
	horde.clear()


## Everybody who is down gets up again, and whoever isn't feels better.
func wave_done(which: int) -> void:
	for there: FlagMatch.Player in game.players:
		there.health = 1.0
		if there.back_in >= 0.0:
			there.back_in = minf(there.back_in, 1.0)
	get_tree().call_group("feats", "reach", "best_wave", which)
	items.happen(Items.Event.FIXED, FortShell.TANK + Vector3.UP * 5.0)


func _give_prize(won: int) -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var did_win := won == FlagMatch.DENTS
	var held: int = fight.wave - int(not did_win)
	coins.win(PRIZE_A_WAVE * held + int(did_win) * PRIZE_WIN + mini(PRIZE_HIT * mine.hits, MOST_HIT_PRIZE))
	Feats.add("fort_matches")
	Feats.reach("best_wave", held)
	if did_win:
		Feats.add("fort_wins")
		if fight.oil >= 90.0:
			Feats.add("full_tanks")
	Feats.save()


func press(dummy: Dummy, presses: int) -> void:
	if is_done(dummy):
		return
	if presses & PlayerInput.INTERACT and dummy.state == Dummy.State.ON_FOOT and _use_fort(dummy):
		presses &= ~PlayerInput.INTERACT
	# That button shows the scores here.
	super(dummy, presses & ~PlayerInput.NEXT_KART)


## Returns whether there was something within reach.
func _use_fort(dummy: Dummy) -> bool:
	var at := dummy.global_position
	var is_host := multiplayer.is_server()
	for which in FortShell.SENTRY_SPOTS.size():
		if at.distance_to(FortShell.SENTRY_SPOTS[which]) < REACH and not fight.sentries[which]:
			if is_host:
				fight.buy_sentry(dummy, which)
			return true
	if at.y > 1.5:
		return false
	for thing: Array in [[FortShell.LEVER, _drop_press], [FortShell.HORN, _call_in], [FortShell.OIL_SHOP, fight.buy_oil], [FortShell.SPARE_SHOP, fight.buy_spare]]:
		if at.distance_to(thing[0]) < REACH:
			if is_host:
				thing[1].call(dummy)
			return true
	var station := Bunker.station_at(at)
	if station >= 0:
		if is_host:
			fight.buy_perk(dummy, station)
		return true
	for which in shell.gates.size():
		var inside: Vector2 = shell.gates[which].inside(at)
		if absf(inside.x) < shell.gates[which].half + 0.6 and absf(inside.y) < GATE_REACH:
			if is_host:
				fight.nail(dummy, which)
			return true
	return false


func _drop_press(by: Dummy) -> void:
	if fight.crusher_in > 0.0:
		items.happen(Items.Event.BROKE, by.global_position + Vector3.UP)
		return
	fight.crusher_in = HordeMatch.CRUSHER_SECONDS
	works.drop(by)


func _call_in(_by: Dummy) -> void:
	if fight.stage != HordeMatch.Stage.BREAK:
		return
	items.happen(Items.Event.HORN, FortShell.HORN + Vector3.UP * 2.5)
	fight.call_in()


func hit_crowd(from: Vector3, to: Vector3, shot: Items.Shot) -> Vector3:
	return horde.hit(from, to, shot)


func is_crowd_on(at: Vector3, reach: float) -> bool:
	return horde.is_on(at, reach)


func blast_crowd(by: Dummy, from: Vector3, way: Vector3) -> void:
	horde.blast(by, from, way)


func hostile_bang(at: Vector3, kind: Weapon.Shot) -> void:
	horde.bang(at, kind)


func _process(delta: float) -> void:
	super(delta)
	if fight.stage == HordeMatch.Stage.BREAK and not multiplayer.is_server():
		# The host says so now and then, and in between it goes on by itself.
		fight.rest = maxf(fight.rest - delta, 0.0)


func hidden_looks() -> Array[Node3D]:
	return horde.hidden_looks() + works.hidden_looks()

#endregion

class_name IslandBattle
extends Level
## The battle for Crash Island. Each team comes from its own ship, and nobody
## has any of the flags at the start. Everyone chooses where to come back and
## with which guns. FlagMatch keeps the score.

signal race_over

const SECONDS_FOR_STRAGGLERS := 90.0
const SECONDS_ALONE := 1.0
const BACK_SECONDS := 5.0
## Nobody gets hurt right after coming back.
const SAFE_SECONDS := 2.5
## Until someone unhurt for this long gets better, and how much each second.
const HEALS_AFTER := 4.5
const HEALS := 0.28
## An arm comes off below the first, a leg below the other, and they come back
## above the last.
const LOSES_AT := Vector2(0.55, 0.28)
const WHOLE_AT := 0.75
const KART_DEPTH := -0.8
const PLANE_BLAST := 1.3
const PLANE_BACK_SECONDS := 15.0
const RIDE_BACK_SECONDS := 20.0
## Out of sight, until then.
const HANGAR := Vector3(0, -40.0, 0)
const FLAK_REACH := 3.6
const SHOT_REACH := 2.0
const LONELY_SECONDS := 25.0
const BOAT_BACK_SECONDS := 7.0
const RADIO_REACH := 2.4
const PRIZE_WIN := 60
const PRIZE_DRAW := 35
const PRIZE_LOSS := 20
const PRIZE_CAPTURE := 10
const PRIZE_HIT := 2

## Turn off to play only against other players.
@export var has_robots := true
@export var starts_by_itself := true

var rule: HouseRule.Kind = HouseRule.Kind.NONE
var game: FlagMatch
var raid: AirRaid
var shell: IslandShell
var map: IslandMap
var trenches: IslandTrenches
var bridges: Array[IslandBridge] = []
var mines: Mines

var _karts: Array[Kart] = []
var _homes: Array[Transform3D] = []
var _lonely: Array[float] = []
## Host only: the robot in each slot, as [id, dummy].
var _robots := {}
var _taken_over: Dummy
var _has_gone_on := false
## What Feats counts when it is over. See Tracks.MATCHES.
var counts_as := "island_matches"
var _has_won_prize := false
var _starts_in := -1.0
var _last_phase := FlagMatch.Phase.WAITING
var _was_out := false
## The ones that fly, and the seconds until a lost one is back.
var _planes: Array[Kart] = []
var _gone := {}
var _team_paints := {}
## Host only: seconds until each can be hurt again.
var _safe := {}
var _next_start := 0
var _lamp_on := StandardMaterial3D.new()


func _enter_tree() -> void:
	if online:
		rule = online.rule
	has_first_person = true
	has_magazines = true
	has_pockets = true
	has_health = true
	IslandGround.land = _new_land()
	shell = _new_shell()
	trenches = IslandTrenches.new()
	add_child(shell)
	move_child(shell, 0)
	for side: float in [-1.0, 1.0]:
		var bridge := IslandBridge.new(shell, side)
		bridge.battle = self
		bridges.append(bridge)
		add_child(bridge)
	map = IslandMap.new(shell)
	for i in shell.parking.size():
		var kart: Kart = KART.instantiate()
		kart.name = "Kart%d" % i
		var stats: KartStats = shell.parking[i][1]
		kart.stats = stats if stats else garage[i % garage.size()]
		$Karts.add_child(kart)
		_karts.append(kart)
		_homes.append(shell.parking[i][0])
		_lonely.append(0.0)
		# The driver has enough to do.
		kart.keeps_hands_on_wheel = true
		kart.can_blow_up = true
		kart.wrecked.connect(_lose_ride.bind(i))
		kart.needs_gunner = stats == Level.MOTOR_POOL[0]
		if kart.stats.floats:
			kart.davit = _homes[i].origin
			kart.deck_spot = _homes[i] * Vector3(IslandShip.BOAT_OUT - IslandShip.HALF.y + 1.4, IslandShip.BOAT_DOWN, 0)
		if kart.stats.flies:
			_planes.append(kart)
	game = FlagMatch.new(shell.posts)
	game.name = "Match"
	game.battle = self
	add_child(game)
	raid = AirRaid.new()
	raid.name = "Raid"
	raid.battle = self
	add_child(raid)
	mines = Mines.new()
	mines.battle = self
	add_child(mines)


#region What another map does differently, see SnowBattle

func _new_land() -> IslandLand:
	return IslandLand.new()


func _new_shell() -> IslandShell:
	return IslandShell.new()


## The picture on the screen where people choose where to start. See
## tools/make_island_map.gd.
func chart() -> Texture2D:
	return preload("res://island/island_map.jpg")

#endregion


func _ready() -> void:
	for i in _karts.size():
		_park(i)
	super()
	Dummy.ladders = shell.ladders
	for post in game.posts:
		add_child(TeamFlag.new(post))
	var boats := _karts.filter(func(kart: Kart) -> bool: return kart.stats.floats)
	add_child(Davits.new(boats, Array(boats.map(func(boat: Kart) -> Transform3D: return _homes[_karts.find(boat)]), TYPE_TRANSFORM3D, "", null)))
	_get_used_to_water(player)
	_lamp_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell.radio_lamp.material_override = _lamp_on
	game.changed.connect(_on_changed)
	if not is_show:
		var text := BattleText.new()
		text.name = "BattleText"
		text.battle = self
		add_child(text)
		var screen := DeployScreen.new()
		screen.name = "DeployScreen"
		screen.battle = self
		add_child(screen)
	if multiplayer.is_server():
		_fill_teams()
		if sync:
			sync.players_changed.connect(_on_players_changed)
		if starts_by_itself:
			_starts_in = SECONDS_FOR_STRAGGLERS if online else SECONDS_ALONE


## Everyone starts on foot.
func first_kart() -> Kart:
	return null


func hit_sky(from: Vector3, to: Vector3, kind: Weapon.Shot, by: Dummy) -> Vector3:
	var hit := raid.hit(from, to, kind, by)
	if hit != Vector3.INF or kind == Weapon.Shot.BOMB:
		return hit
	var room := FLAK_REACH if kind == Weapon.Shot.FLAK else SHOT_REACH
	for plane in _planes:
		if not plane.is_aloft or by and (plane == by.kart or plane.driver and spares(by, plane.driver)):
			continue
		var near := Geometry3D.get_closest_point_to_segment(plane.global_position, from, to)
		if near.distance_to(plane.global_position) < room:
			if multiplayer.is_server():
				items.hit_plane(plane, kind, by)
			return near
	return Vector3.INF


func bury_mine(dummy: Dummy) -> bool:
	return mines.bury(dummy)


func hit_mine(from: Vector3, to: Vector3, by: Dummy) -> Vector3:
	return mines.hit(from, to, by)


## Where everything is that flies for the others, and how fast it goes.
func flying_against(team: int) -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	if raid.against == team:
		found = raid.flying()
	for plane in _planes:
		var pilot := game.player_of(plane.driver) if plane.is_aloft and plane.driver else null
		if pilot and pilot.team != team:
			found.append(PackedVector3Array([plane.global_position, plane.linear_velocity]))
	return found


## Shot down, burnt out or driven into something. There will be another where it
## came from.
func _lose_ride(which: int) -> void:
	var ride := _karts[which]
	var by := items.who_downed(ride)
	if by and ride.stats.flies and ride.driver:
		get_tree().call_group("feats", "credit", by, "planes_downed")
	var aboard := ride.everyone()
	_gone[which] = PLANE_BACK_SECONDS if ride.stats.flies else RIDE_BACK_SECONDS
	items.explode(ride.global_position, by, PLANE_BLAST, Items.Event.KABOOM)
	for passenger in aboard:
		# Nobody walks away from that.
		items._harm(by, passenger, 1.0)


## In the colors of whoever flies them, or of the ship they stand on.
func _paint_planes() -> void:
	for plane in _planes:
		var pilot := game.player_of(plane.driver) if plane.driver else null
		var home := _homes[_karts.find(plane)].origin
		if pilot:
			plane.team_paint = _paint_of(pilot.team)
		elif plane.global_position.distance_to(home) < 4.0:
			plane.team_paint = _paint_of(IslandShip.team_at(home)) if IslandShip.is_aboard(home) else null


func _paint_of(team: int) -> StandardMaterial3D:
	if team not in _team_paints:
		_team_paints[team] = StandardMaterial3D.new()
		_team_paints[team].albedo_color = SoccerMatch.COLORS[team]
		_team_paints[team].roughness = 0.6
	return _team_paints[team]


## The one that is out on the road from there to that flag, or null.
func bridge_out(from: Vector3, which: int) -> IslandBridge:
	var here := IslandGround.round_of(from.x, from.z).x
	var there: float = IslandGround.land.posts[which].x
	for bridge in bridges:
		var at := IslandGround.land.cut * bridge.side
		if not bridge.is_whole() and (here < at) != (there < at):
			return bridge
	return null


## The first bridge on the road from there to that flag, or null.
func bridge_between(from: Vector3, which: int) -> IslandBridge:
	var here := IslandGround.round_of(from.x, from.z).x
	var there: float = IslandGround.land.posts[which].x if which >= 0 else here
	var found: IslandBridge = null
	for bridge in bridges:
		var at := IslandGround.land.cut * bridge.side
		if (here < at) != (there < at) and (found == null or absf(here - at) < absf(here - IslandGround.land.cut * found.side)):
			found = bridge
	return found


func weld_cell() -> float:
	return 92.0


func loose_parts() -> Array[Node3D]:
	return [shell.radio_lamp, raid, mines]


func spot(slot: int) -> Vector3:
	return IslandShip.start(slot % 2, slot)


## Around a flag, or on the team's ship.
func start_of(team: int, where: int, number: int) -> Vector3:
	if where == FlagMatch.SHIP:
		return IslandShip.start(team, number)
	var turn := number * 2.4
	var at: Vector3 = shell.posts[where] + Vector3(cos(turn), 0, sin(turn)) * (6.0 + number % 3 * 2.0)
	return map.free_near(at) + Vector3.UP * 0.1


## Facing the island from the ship, and the lagoon from a flag.
func _facing(team: int, where: int, at: Vector3) -> float:
	return IslandShip.place(team).basis.get_euler().y if where == FlagMatch.SHIP else atan2(at.x - IslandGround.land.center.x, at.z - IslandGround.land.center.y)


func look_spots() -> Array[Vector3]:
	var found: Array[Vector3] = [IslandShip.start(0, 4) + Vector3.UP * 1.8, IslandShip.start(1, 4) + Vector3.UP * 1.8]
	for post in shell.posts:
		found.append(post + Vector3.UP * 4.0)
	return found


func coin_spots() -> Array:
	var found := []
	for i in 46:
		var by := lerpf(-1.0, 1.0, i / 45.0) * (IslandGround.land.posts[4].x + 0.03)
		var at := IslandGround.on_round(by, sin(i * 0.9) * 2.0, 0.9)
		at.y = maxf(at.y, IslandBridge.deck_at(at.x, at.z) + 0.9)
		found.append([at, Coins.GOLD if i % 6 == 3 else Coins.SILVER])
	return found


func ground_below(at: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 60.0, Dummy.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else IslandGround.on(at.x, at.z)


func is_out(dummy: Dummy) -> bool:
	var there := game.player_of(dummy)
	return there != null and there.back_in >= 0.0


## No buttons before the start, after the end or while down.
func is_done(dummy: Dummy) -> bool:
	return not game.is_on() or is_out(dummy)


#region Who hurts whom

func spares(by: Dummy, victim: Dummy) -> bool:
	if by == null or by == victim:
		return false
	return not game.is_on() or game.team_of(by) == game.team_of(victim) and game.team_of(by) >= 0 or _safe.get(victim, 0.0) > 0.0


func hurt(by: Dummy, victim: Dummy, amount: float) -> bool:
	var there := game.player_of(victim)
	if there == null or is_out(victim) or not game.is_on() or _safe.get(victim, 0.0) > 0.0:
		return false
	if by and by != victim:
		game.note_hit(by, victim)
	there.health -= amount
	there.since_hurt = 0.0
	game.tell_soon()
	if there.health > 0.0:
		_shed(there)
		return false
	victim.is_wrapped = false
	victim.go_limp(Vector3.UP * 4.0)
	victim.come_apart()
	return true


func _shed(there: FlagMatch.Player) -> void:
	var gone := 0
	if there.health < LOSES_AT.x:
		gone |= Dummy.ARM_L
	if there.health < LOSES_AT.y:
		gone |= Dummy.LEG_L if there.slot % 2 else Dummy.LEG_R
	if gone & ~there.dummy.lost:
		there.dummy.lose_most(gone)


func _heal(there: FlagMatch.Player, delta: float) -> void:
	there.since_hurt += delta
	if there.since_hurt > HEALS_AFTER and there.health < 1.0:
		there.health = minf(there.health + HEALS * delta, 1.0)
	if there.dummy.lost and there.health > WHOLE_AT:
		there.dummy.lost = 0


func _run_losses(delta: float) -> void:
	for there: FlagMatch.Player in game.players:
		var dummy := there.dummy
		if not is_instance_valid(dummy):
			continue
		_safe[dummy] = maxf(_safe.get(dummy, 0.0) - delta, 0.0)
		if there.back_in >= 0.0:
			# Stays down until then.
			dummy._limp_seconds = 99.0
			if there.is_gone():
				continue
			there.back_in = maxf(there.back_in - delta, 0.0)
			if there.back_in == 0.0:
				if is_robot(there):
					_choose_for(there)
				if there.is_ready and game.can_start(there.team, there.wants):
					_bring_back(there)
			continue
		_heal(there, delta)
		if dummy.kart and dummy.kart.global_position.y < KART_DEPTH:
			# Only boats float.
			dummy.go_limp(Vector3.UP * 5.0)
			items.happen(Items.Event.POP, Vector3(dummy.global_position.x, 0.2, dummy.global_position.z))
		if dummy.is_in_pieces:
			there.back_in = BACK_SECONDS if game.note_loss(dummy) else FlagMatch.GONE
			there.is_ready = false


func is_robot(there: FlagMatch.Player) -> bool:
	return there.dummy.has_node("Brain")


## Robots choose for themselves.
func _choose_for(there: FlagMatch.Player) -> void:
	var brain: IslandBrain = there.dummy.get_node("Brain")
	var starts := game.starts_of(there.team)
	there.is_ready = not starts.is_empty()
	if there.is_ready:
		there.role = brain.choose_role()
		there.kit = brain.kit()
		there.wants = brain.choose_start(there, starts)


func _bring_back(there: FlagMatch.Player) -> void:
	_next_start += 1
	there.back_in = -1.0
	there.is_ready = false
	there.health = 1.0
	there.since_hurt = 0.0
	there.dummy.leave_world()
	there.dummy.empty_pockets()
	there.dummy.lost = 0
	var at := start_of(there.team, there.wants, _next_start)
	there.dummy.place_at(at, _facing(there.team, there.wants, at))
	there.dummy.kit = there.kit
	items.stock(there.dummy, Arsenal.things(there.role, there.kit))
	_safe[there.dummy] = SAFE_SECONDS
	game.tell_soon()


## Before the first start, and for whoever joins later.
func _line_up(there: FlagMatch.Player) -> void:
	_get_used_to_water(there.dummy)
	there.back_in = 0.0
	there.is_ready = false
	there.wants = FlagMatch.SHIP
	there.dummy.leave_world()
	there.dummy.empty_pockets()
	there.dummy.lost = 0
	var at := start_of(there.team, there.wants, there.slot)
	there.dummy.place_at(at, _facing(there.team, there.wants, at))


func _get_used_to_water(dummy: Dummy) -> void:
	dummy.swims = true
	dummy.has_chute = true
	dummy.has_health = true

#endregion
#region Who plays

func make_room(slot: int) -> void:
	_taken_over = _robots[slot][1] if slot in _robots else null


func player_arrived(id: int, dummy: Dummy, slot: int) -> void:
	if _taken_over:
		game.swap(_taken_over, id, dummy)
		_remove_robot(slot)
	elif game.phase != FlagMatch.Phase.WAITING:
		game.players.append(_player(id, slot, _smaller_team(), dummy))
	var there := game.player_of(dummy)
	if there:
		_line_up(there)


func _smaller_team() -> int:
	var counts := [0, 0]
	for there in game.players:
		counts[there.team] += 1
	return 0 if counts[0] <= counts[1] else 1


## The chosen number of robots, or one more to make the teams even.
func _fill_teams() -> void:
	if not has_robots:
		return
	var taken := [0]
	if sync:
		taken = online.members.values()
	var wanted := Settings.robots
	if wanted > 0 and (wanted + taken.size()) % 2 and wanted + taken.size() < _grid_size():
		wanted += 1
	for slot in _grid_size():
		if _robots.size() < wanted and slot not in taken and slot not in _robots:
			_add_robot(slot)


func _add_robot(slot: int) -> void:
	var dummy: Dummy = WorldSync.DUMMY.instantiate()
	dummy.name = "Robot%d" % slot
	dummy.paint = WorldSync.PAINTS[slot]
	dummy.takes_items = true
	dummy.look = Outfit.random(0.3)
	dummy.position = spot(slot)
	_get_used_to_water(dummy)
	_add_brain(dummy)
	add_child(dummy, true)
	_robots[slot] = [sync.add_robot(dummy, slot) if sync else -slot, dummy]


func _add_brain(dummy: Dummy) -> void:
	var brain := IslandBrain.new()
	brain.name = "Brain"
	brain.battle = self
	dummy.add_child(brain)


func _be_a_show() -> void:
	super()
	_add_brain(player)


func _remove_robot(slot: int) -> void:
	var dummy: Dummy = _robots[slot][1]
	if sync:
		sync.remove_robot(_robots[slot][0])
	dummy.leave_world()
	dummy.queue_free()
	_robots.erase(slot)


## When a player leaves, a robot takes their place in the team.
func _on_players_changed() -> void:
	if game.phase != FlagMatch.Phase.WAITING:
		_replace_leavers.call_deferred()


func _replace_leavers() -> void:
	if not has_robots or Settings.robots == 0:
		return
	var counts := [0, 0]
	for there in game.players:
		if is_instance_valid(there.dummy) and not there.dummy.is_queued_for_deletion():
			counts[there.team] += 1
	if counts[0] == counts[1]:
		return
	for slot in _grid_size():
		if slot not in online.members.values() and slot not in _robots:
			_add_robot(slot)
			var there := _player(_robots[slot][0], slot, 0 if counts[0] < counts[1] else 1, _robots[slot][1])
			game.players.append(there)
			_line_up(there)
			return


func _player(id: int, slot: int, team: int, dummy: Dummy) -> FlagMatch.Player:
	var made := FlagMatch.Player.new()
	made.id = id
	made.slot = slot
	made.team = team
	made.dummy = dummy
	return made


## As in SoccerArena: dealt out over both teams, or everyone against the robots.
func _pick_teams() -> Array[FlagMatch.Player]:
	var found: Array[FlagMatch.Player] = []
	var humans := []
	if sync:
		for id: int in sync.people():
			humans.append([id, sync.players[id].slot, sync.players[id].dummy])
	else:
		humans.append([1, 0, player])
	humans.shuffle()
	var first := randi() % 2 if humans.size() > 1 else FlagMatch.DENTS
	var is_together := rule == HouseRule.Kind.AGAINST_ROBOTS and not _robots.is_empty()
	var counts := [0, 0]
	for i in humans.size():
		var team: int = first if is_together else (first + i) % 2
		counts[team] += 1
		found.append(_player(humans[i][0], humans[i][1], team, humans[i][2]))
	for slot: int in _robots:
		var team := 1 - first if is_together and counts[1 - first] <= counts[first] else 0 if counts[0] < counts[1] else 1
		counts[team] += 1
		found.append(_player(_robots[slot][0], slot, team, _robots[slot][1]))
	return found

#endregion
#region The match

func _start_match() -> void:
	_starts_in = -1.0
	_fill_teams()
	items.clear()
	raid.stop()
	mines.clear()
	for bridge in bridges:
		bridge.mend()
	_gone.clear()
	for i in _karts.size():
		if _karts[i].driver:
			_karts[i].driver.leave_world()
		_park(i)
	game.start(_pick_teams(), Tracks.tickets(online.laps if online else Settings.laps))
	for there in game.players:
		_line_up(there)


func go_on() -> void:
	if _has_gone_on:
		return
	if online == null and race_over.get_connections().is_empty():
		_start_match()
		return
	_has_gone_on = true
	if online:
		online.open_vote()
	else:
		race_over.emit()


## On every PC, whenever there is news.
func _on_changed() -> void:
	_dress()
	var phase := game.phase
	if phase == _last_phase:
		return
	_last_phase = phase
	match phase:
		FlagMatch.Phase.READY:
			_has_won_prize = false
			$FollowCamera.snap.call_deferred()
		FlagMatch.Phase.PLAYING:
			$Go.play()
		FlagMatch.Phase.RESULTS:
			$Whistle.play()
			$Cheer.play()
			_give_prize(game.winner())


## In the color of their team.
func _dress() -> void:
	for there in game.players:
		if is_instance_valid(there.dummy) and there.dummy:
			there.dummy.uniform = SoccerMatch.COLORS[there.team]
			_get_used_to_water(there.dummy)


func _give_prize(won: int) -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var prize := PRIZE_DRAW if won < 0 else PRIZE_WIN if won == mine.team else PRIZE_LOSS
	coins.win(prize + PRIZE_CAPTURE * mine.captures + PRIZE_HIT * mine.hits)
	Feats.add(counts_as)
	if won == mine.team:
		Feats.add("island_wins")
	Feats.save()


func press(dummy: Dummy, presses: int) -> void:
	if is_done(dummy):
		return
	if presses & PlayerInput.INTERACT and _is_at_radio(dummy):
		if multiplayer.is_server():
			raid.call_in(dummy)
		presses &= ~PlayerInput.INTERACT
	# That button shows the scores here.
	super(dummy, presses & ~PlayerInput.NEXT_KART)


## Out for good, all that is left is to watch the rest of the team.
func _watch_mates() -> void:
	var mine := game.player_of(player)
	var camera: FollowCamera = $FollowCamera
	if mine == null or not mine.is_gone() or not game.is_on():
		if camera.target != player:
			camera.target = player
			camera.snap()
		return
	var standing: Array[Dummy] = []
	for there in game.players:
		if there.team == mine.team and there.back_in < 0.0 and is_instance_valid(there.dummy):
			standing.append(there.dummy)
	if standing.is_empty():
		return
	var by := 0
	if not is_menu_open():
		by = int(Input.is_action_just_pressed("steer_right")) - int(Input.is_action_just_pressed("steer_left"))
	var now := standing.find(camera.target)
	if now < 0 or by != 0 and standing.size() > 1:
		camera.target = standing[posmod(now + by, standing.size()) if now >= 0 else 0]
		camera.snap()


func is_menu_open() -> bool:
	return not player.get_node("PlayerInput").is_listening


## Whoever is watched instead, or null.
func watched() -> FlagMatch.Player:
	var target: Dummy = $FollowCamera.target
	return game.player_of(target) if target != player else null


func _is_at_radio(dummy: Dummy) -> bool:
	return dummy.state == Dummy.State.ON_FOOT and dummy.global_position.distance_to(shell.radio_at) < RADIO_REACH


func _unhandled_input(event: InputEvent) -> void:
	if not multiplayer.is_server() or is_show or not event.is_action_pressed("start_race"):
		return
	if game.phase == FlagMatch.Phase.WAITING:
		_start_match()
	elif game.phase == FlagMatch.Phase.RESULTS:
		go_on()


func _process(delta: float) -> void:
	super(delta)
	for kart in _karts:
		kart.is_held = not game.is_on()
	_lamp_on.albedo_color = Color(0.3, 1.0, 0.35) if raid.is_ready() else Color(0.9, 0.15, 0.1)
	# Looks the right way when back on their feet.
	var is_out_now := is_out(player)
	if _was_out and not is_out_now:
		$FollowCamera.snap.call_deferred()
	_was_out = is_out_now
	_watch_mates()


func _physics_process(delta: float) -> void:
	super(delta)
	_paint_planes()
	for kart in _karts:
		if kart.stats.floats:
			# Runs aground on a beach.
			kart.is_in_sand = kart.is_on_ground() and kart.global_position.z < 180.0 and IslandGround.height(kart.global_position.x, kart.global_position.z) > -0.5
			kart.way_to_water = IslandGround.land.way_to_water(kart.global_position.x, kart.global_position.z)
	if not multiplayer.is_server():
		return
	if _starts_in >= 0.0 and not LoadingScreen.is_open():
		_starts_in -= delta
		if online and online.is_everyone_in and _is_everyone_here():
			_starts_in = minf(_starts_in, SECONDS_ALONE)
		if _starts_in < 0.0:
			_start_match()
	if game.phase != FlagMatch.Phase.WAITING:
		_run_losses(delta)
	_run_karts(delta)


func _is_everyone_here() -> bool:
	return online.members.keys().all(func(id: int) -> bool: return id in sync.players or id not in online.loaded)

#endregion
#region Things to drive

func _grid_size() -> int:
	if online:
		return online.grid
	return clampi(Settings.robots + 2 if has_robots else 1, Online.SMALLEST_GRID, Online.BIGGEST_GRID)


func _park(which: int) -> void:
	_karts[which].place_at(_homes[which].origin, _homes[which].basis.get_euler().y)
	_karts[which].fix()
	_lonely[which] = 0.0


## Left somewhere, or in the sea, they go back to where they came from.
func _run_karts(delta: float) -> void:
	for i in _karts.size():
		var kart := _karts[i]
		if _gone.has(i):
			_gone[i] -= delta
			kart.place_at(HANGAR + Vector3.RIGHT * i * 12.0, 0.0)
			if _gone[i] <= 0.0:
				_gone.erase(i)
				_park(i)
			continue
		if kart.stats.flies and kart.global_position.y < 0.3 and kart.linear_velocity.length() > 5.0:
			items.happen(Items.Event.POP, Vector3(kart.global_position.x, 0.2, kart.global_position.z))
			kart.wreck()
			continue
		var is_away := kart.global_position.distance_to(_homes[i].origin) > 6.0 or kart.is_tipped() or kart.stats.floats and not kart.is_hanging()
		_lonely[i] = _lonely[i] + delta if kart.driver == null and is_away and not (kart.boat and kart.is_in_use()) else 0.0
		if _lonely[i] > (2.0 if kart.global_position.y < KART_DEPTH else BOAT_BACK_SECONDS if kart.stats.floats else LONELY_SECONDS):
			_park(i)


func _rescue_dummy(dummy: Dummy) -> void:
	var there := game.player_of(dummy)
	var team := there.team if there else FlagMatch.DENTS
	var where: int = game.starts_of(team)[0]
	var at := start_of(team, where, 0)
	dummy.place_at(at, _facing(team, where, at))


func _reset(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart()
	if kart and kart.is_tipped():
		kart.flip_upright()

#endregion

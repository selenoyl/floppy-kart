class_name IslandBattle
extends Level
## Capture the flag on Crash Island. Everyone starts on foot with a rifle at
## their own base, and there are things to drive for whoever gets there first.
## FlagMatch keeps the score.

signal race_over

const SECONDS_FOR_STRAGGLERS := 90.0
const SECONDS_ALONE := 1.0
const BACK_SECONDS := 4.0
## Nobody gets hurt right after coming back.
const SAFE_SECONDS := 2.5
const SPARE_SECONDS := 1.6
const SEA_DEPTH := -0.9
const KART_DEPTH := -0.8
const LONELY_SECONDS := 22.0
const RADIO_REACH := 2.4
const PRIZE_WIN := 60
const PRIZE_DRAW := 35
const PRIZE_LOSS := 20
const PRIZE_CAPTURE := 20
const PRIZE_HIT := 2
const STARTS: Array[Vector2] = [Vector2(4.4, 2.0), Vector2(-4.4, 2.0), Vector2(4.4, 4.6), Vector2(-4.4, 4.6), Vector2(7.6, 2.4),
		Vector2(-7.6, 2.4), Vector2(4.2, 12.4), Vector2(-4.2, 12.4), Vector2(7.0, 11.0), Vector2(-7.0, 11.0)]

## Turn off to play only against other players.
@export var has_robots := true
@export var starts_by_itself := true

var rule: HouseRule.Kind = HouseRule.Kind.NONE
var game: FlagMatch
var raid: AirRaid
var shell: IslandShell
var map: IslandMap

var _karts: Array[Kart] = []
var _homes: Array[Transform3D] = []
var _lonely: Array[float] = []
## Host only: the robot in each slot, as [id, dummy].
var _robots := {}
var _taken_over: Dummy
var _has_gone_on := false
var _has_won_prize := false
var _starts_in := -1.0
var _last_phase := FlagMatch.Phase.WAITING
var _was_out := false
## Host only: seconds without a gun, and until each can be hurt again.
var _empty_for := {}
var _safe := {}
var _next_start := 0
var _lamp_on := StandardMaterial3D.new()


func _enter_tree() -> void:
	if online:
		rule = online.rule
	spare_gun = Item.Kind.RIFLE
	has_first_person = true
	has_magazines = true
	shell = IslandShell.new()
	add_child(shell)
	move_child(shell, 0)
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
	game = FlagMatch.new()
	game.name = "Match"
	game.battle = self
	add_child(game)
	raid = AirRaid.new()
	raid.name = "Raid"
	raid.battle = self
	add_child(raid)


func _ready() -> void:
	for i in _karts.size():
		_park(i)
	super()
	for team in 2:
		add_child(TeamFlag.new(self, team))
	_lamp_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell.radio_lamp.material_override = _lamp_on
	game.changed.connect(_on_changed)
	if not is_show:
		var text := BattleText.new()
		text.name = "BattleText"
		text.battle = self
		add_child(text)
	if multiplayer.is_server():
		_fill_teams()
		if sync:
			sync.players_changed.connect(_on_players_changed)
		if starts_by_itself:
			_starts_in = SECONDS_FOR_STRAGGLERS if online else SECONDS_ALONE


## Everyone starts on foot.
func first_kart() -> Kart:
	return null


func weld_cell() -> float:
	return 60.0


func loose_parts() -> Array[Node3D]:
	return [shell.radio_lamp, raid]


func spot(slot: int) -> Vector3:
	return start_of(slot % 2, slot / 2)


func start_of(team: int, number: int) -> Vector3:
	var side := IslandShell.side_of(team)
	var at := STARTS[number % STARTS.size()]
	return IslandGround.on(at.x, side * (IslandGround.BASE_AT + at.y), 0.1)


func look_spots() -> Array[Vector3]:
	return [IslandGround.on(0, 70, 4), IslandGround.on(-43, 0, 4), IslandGround.on(0, -70, 4), IslandGround.on(20, 5, 5)]


func coin_spots() -> Array:
	var found := []
	for i in 10:
		var z := -63.0 + i * 14.0
		for side: float in [-1.0, 1.0]:
			var x := side * IslandGround.ROAD_BOW * cos(z / IslandGround.BASE_AT * PI / 2.0)
			found.append([IslandGround.on(x, z, 0.9), Coins.GOLD if i % 5 == 2 else Coins.SILVER])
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


func shot_down(by: Dummy, victim: Dummy) -> void:
	game.note_hit(by, victim)
	if not is_out(victim):
		victim.come_apart()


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
			there.back_in -= delta
			if there.back_in < 0.0:
				there.back_in = -1.0
				_bring_back(there)
			continue
		_hand_out_spare(dummy, delta)
		var is_at_sea := dummy.global_position.y < SEA_DEPTH if dummy.kart == null else dummy.kart.global_position.y < KART_DEPTH
		if is_at_sea or dummy.is_in_pieces:
			if is_at_sea:
				dummy.go_limp(Vector3.UP * 3.0)
				items.happen(Items.Event.POP, Vector3(dummy.global_position.x, 0.2, dummy.global_position.z))
			there.back_in = BACK_SECONDS if game.note_loss(dummy, is_at_sea) else FlagMatch.GONE


func _bring_back(there: FlagMatch.Player) -> void:
	_next_start += 1
	there.dummy.leave_world()
	there.dummy.empty_pockets()
	there.dummy.lost = 0
	there.dummy.place_at(start_of(there.team, _next_start), 0.0 if there.team == 0 else PI)
	there.dummy.item = spare_gun
	items.fill(there.dummy)
	_safe[there.dummy] = SAFE_SECONDS


## Nobody goes without a gun for long.
func _hand_out_spare(dummy: Dummy, delta: float) -> void:
	if dummy.item != Item.Kind.NONE or dummy.held or dummy.is_jetting or dummy.lost & Dummy.ARM_R or dummy.state not in [Dummy.State.ON_FOOT, Dummy.State.DRIVING]:
		_empty_for[dummy] = 0.0
		return
	_empty_for[dummy] = _empty_for.get(dummy, 0.0) + delta
	if _empty_for[dummy] > SPARE_SECONDS:
		dummy.item = spare_gun
		items.fill(dummy)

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
		_bring_back(there)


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
	_add_brain(dummy)
	add_child(dummy, true)
	_robots[slot] = [sync.add_robot(dummy, slot) if sync else -slot, dummy]


func _add_brain(dummy: Dummy) -> void:
	var brain := FlagBrain.new()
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
			_bring_back(there)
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
	var first := randi() % 2 if humans.size() > 1 else 0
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
	for i in _karts.size():
		if _karts[i].driver:
			_karts[i].driver.leave_world()
		_park(i)
	game.start(_pick_teams(), Tracks.tickets(online.laps if online else Settings.laps))
	for there in game.players:
		_bring_back(there)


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


func _give_prize(won: int) -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var prize := PRIZE_DRAW if won < 0 else PRIZE_WIN if won == mine.team else PRIZE_LOSS
	coins.win(prize + PRIZE_CAPTURE * mine.captures + PRIZE_HIT * mine.hits)
	Feats.add("island_matches")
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
	# Looks away from the base when back on their feet.
	var is_out_now := is_out(player)
	if _was_out and not is_out_now:
		$FollowCamera.snap.call_deferred()
	_was_out = is_out_now
	_watch_mates()


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server():
		return
	if _starts_in >= 0.0:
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
		var is_away := kart.global_position.distance_to(_homes[i].origin) > 6.0 or kart.is_tipped()
		_lonely[i] = _lonely[i] + delta if kart.driver == null and is_away else 0.0
		if _lonely[i] > (2.0 if kart.global_position.y < KART_DEPTH else LONELY_SECONDS):
			_park(i)


func _rescue_dummy(dummy: Dummy) -> void:
	var team := maxi(game.team_of(dummy), 0)
	dummy.place_at(start_of(team, 0), 0.0 if team == 0 else PI)


func _reset(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart()
	if kart and kart.is_tipped():
		kart.flip_upright()

#endregion

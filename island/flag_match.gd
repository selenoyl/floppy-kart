class_name FlagMatch
extends Node
## The referee on the island: teams, flags, tickets, the clock and who won. The
## host's is the real one, and tells everyone else.

signal changed
## Something worth telling: a News, who did it, and to whom. Either can be null.
signal heard(news: News, by: Player, victim: Player)

enum Phase { WAITING, READY, PLAYING, RESULTS }
enum Place { HOME, CARRIED, DROPPED }
enum News { WRECKED, FELL_APART, LOST_AT_SEA, TAKEN, DROPPED, RETURNED, CAPTURED, RAID, LAST_STAND }

const READY_SECONDS := 4.0
const RESULTS_SECONDS := 16.0
const PLAY_SECONDS := 8.0 * 60.0
const TO_WIN := 3
## Never coming back, as there was no ticket left.
const GONE := 9999.0
const DROPPED_SECONDS := 25.0
const REACH := 1.7
const KART_REACH := 3.4
const HOME_REACH := 3.4
const SECONDS_BETWEEN_UPDATES := 0.25
const DRAW := -1
## Blame for falling apart goes to whoever hit them this recently.
const BLAME_SECONDS := 6.0

class Player:
	## A connection id, or below 0 for a robot.
	var id: int
	var slot: int
	var team: int
	var dummy: Dummy
	var hits := 0
	var losses := 0
	var captures := 0
	## Host only.
	var hit_by: Player
	var hit_at := -INF
	## Until they are back, or below 0.
	var back_in := -1.0

	func is_gone() -> bool:
		return back_in >= GONE

class Flag:
	var team: int
	var place := Place.HOME
	var carrier: Player
	## Its foot.
	var at := Vector3.ZERO
	var left := 0.0

var battle: IslandBattle
var phase := Phase.WAITING
## Counts down to GO, or to whatever comes after the results.
var clock := 0.0
var time_left := PLAY_SECONDS
var score: Array[int] = [0, 0]
var tickets: Array[int] = [0, 0]
var players: Array[Player] = []
var flags: Array[Flag] = []

var _until_update := 0.0
var _played := 0.0


func _init() -> void:
	for team in 2:
		var flag := Flag.new()
		flag.team = team
		flag.at = IslandShell.stand_of(team)
		flags.append(flag)


func player_of(dummy: Dummy) -> Player:
	for player in players:
		if player.dummy == dummy:
			return player
	return null


func player_with(id: int) -> Player:
	for player in players:
		if player.id == id:
			return player
	return null


func team_of(dummy: Dummy) -> int:
	var player := player_of(dummy)
	return player.team if player else DRAW


func is_on() -> bool:
	return phase == Phase.PLAYING


func carries(player: Player) -> bool:
	return flags[1 - player.team].carrier == player


## Those who are standing, or have paid a ticket to be soon.
func left_of(team: int) -> int:
	var count := 0
	for player in players:
		count += int(player.team == team and not player.is_gone())
	return count


## Being out of tickets is not the end, as long as anyone is left.
func _is_wiped_out(team: int) -> bool:
	return tickets[team] <= 0 and left_of(team) == 0


func winner() -> int:
	for team in 2:
		if score[team] >= TO_WIN:
			return team
	if _is_wiped_out(0) != _is_wiped_out(1):
		return 1 if _is_wiped_out(0) else 0
	if score[0] != score[1]:
		return 0 if score[0] > score[1] else 1
	return DRAW if tickets[0] == tickets[1] else 0 if tickets[0] > tickets[1] else 1


#region Host

func start(with: Array[Player], tickets_each: int) -> void:
	players = with
	score = [0, 0]
	time_left = PLAY_SECONDS
	_played = 0.0
	var sizes := [0, 0]
	for player in players:
		sizes[player.team] += 1
	# A smaller team doesn't get fewer.
	var each_side := tickets_each * maxi(sizes.max(), 1)
	tickets = [each_side, each_side]
	for flag in flags:
		_send_home(flag)
	clock = READY_SECONDS
	_go_to(Phase.READY)


func note_hit(by: Dummy, victim: Dummy) -> void:
	var hurt := player_of(victim)
	var who := player_of(by)
	if hurt and who and who != hurt:
		hurt.hit_by = who
		hurt.hit_at = _played


## Costs the team a ticket. Returns whether there was one, to come back with.
func note_loss(dummy: Dummy, at_sea := false) -> bool:
	var player := player_of(dummy)
	if player == null or phase != Phase.PLAYING:
		return true
	player.losses += 1
	var comes_back := tickets[player.team] > 0
	if comes_back:
		tickets[player.team] -= 1
	var by: Player = player.hit_by if _played - player.hit_at < BLAME_SECONDS else null
	player.hit_by = null
	if by and by not in players:
		by = null
	if by and by.team != player.team:
		by.hits += 1
		get_tree().call_group("feats", "credit", by.dummy, "island_hits")
	tell(News.WRECKED if by else News.LOST_AT_SEA if at_sea else News.FELL_APART, by, player)
	if comes_back and tickets[player.team] == 0:
		tell(News.LAST_STAND, null, null, player.team)
	_tell_everyone()
	return comes_back


## Someone took over a robot's place, or left.
func swap(old: Dummy, id: int, dummy: Dummy) -> void:
	var player := player_of(old)
	if player:
		player.id = id
		player.dummy = dummy
		_tell_everyone()


func _physics_process(delta: float) -> void:
	match phase:
		Phase.READY, Phase.RESULTS:
			clock = maxf(clock - delta, 0.0)
		Phase.PLAYING:
			_played += delta
			time_left = maxf(time_left - delta, 0.0)
	if not multiplayer.is_server():
		return
	for player in players.duplicate():
		if not is_instance_valid(player.dummy) or player.dummy.is_queued_for_deletion():
			for flag in flags:
				if flag.carrier == player:
					_drop(flag)
			players.erase(player)
	match phase:
		Phase.READY:
			if clock == 0.0:
				_go_to(Phase.PLAYING)
		Phase.PLAYING:
			for flag in flags:
				_run_flag(flag, delta)
			if time_left == 0.0 or score.max() >= TO_WIN or _is_wiped_out(0) or _is_wiped_out(1):
				clock = RESULTS_SECONDS
				_go_to(Phase.RESULTS)
		Phase.RESULTS:
			if clock == 0.0:
				battle.go_on()
	_until_update -= delta
	if _until_update <= 0.0:
		_tell_everyone()


func _can_hold(player: Player) -> bool:
	return player.back_in < 0.0 and player.dummy.state != Dummy.State.LIMP


func _run_flag(flag: Flag, delta: float) -> void:
	if flag.place == Place.CARRIED:
		if not _can_hold(flag.carrier):
			var by := flag.carrier
			_drop(flag)
			tell(News.DROPPED, by, null)
			return
		flag.at = flag.carrier.dummy.global_position
		var own := flags[flag.carrier.team]
		if own.place == Place.HOME and _gap(flag.at, IslandShell.stand_of(own.team)) < HOME_REACH + (1.6 if flag.carrier.dummy.kart else 0.0):
			_capture(flag)
		return
	if flag.place == Place.DROPPED:
		flag.left -= delta
		if flag.left <= 0.0:
			_send_home(flag)
			tell(News.RETURNED, null, null, flag.team)
			return
	for player in players:
		if player.team == flag.team and flag.place == Place.HOME or not _can_hold(player):
			continue
		var there := player.dummy.kart.global_position if player.dummy.kart else player.dummy.global_position
		if _gap(there, flag.at) > (KART_REACH if player.dummy.kart else REACH) or absf(there.y - flag.at.y) > 3.5:
			continue
		if player.team == flag.team:
			_send_home(flag)
			get_tree().call_group("feats", "credit", player.dummy, "flag_returns")
			tell(News.RETURNED, player, null)
		else:
			flag.place = Place.CARRIED
			flag.carrier = player
			tell(News.TAKEN, player, null)
		_tell_everyone()
		return


func _gap(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()


func _drop(flag: Flag) -> void:
	flag.place = Place.DROPPED
	flag.carrier = null
	flag.left = DROPPED_SECONDS
	var ground := battle.ground_below(flag.at)
	if ground.y < -0.25:
		_send_home(flag)
	else:
		flag.at = ground


func _send_home(flag: Flag) -> void:
	flag.place = Place.HOME
	flag.carrier = null
	flag.at = IslandShell.stand_of(flag.team)


func _capture(flag: Flag) -> void:
	var player := flag.carrier
	_send_home(flag)
	player.captures += 1
	score[player.team] += 1
	get_tree().call_group("feats", "credit", player.dummy, "flag_captures")
	tell(News.CAPTURED, player, null)
	_tell_everyone()


func _go_to(next: Phase) -> void:
	phase = next
	if not battle.is_show:
		Watchdog.place = "%s, %s" % [battle.scene_file_path, Phase.keys()[phase]]
	_tell_everyone()


## Everyone hears of it at once.
func tell(news: News, by: Player, victim: Player, team := DRAW) -> void:
	_hear(news, by.id if by else 0, victim.id if victim else 0, team)
	if battle.sync:
		for id: int in battle.sync.people():
			if id != 1:
				_hear.rpc_id(id, news, by.id if by else 0, victim.id if victim else 0, team)


func _tell_everyone() -> void:
	_until_update = SECONDS_BETWEEN_UPDATES
	changed.emit()
	if battle.sync == null:
		return
	var rows := PackedInt32Array()
	for player in players:
		rows.append_array([player.id, player.slot, player.team, player.hits, player.losses, player.captures, ceili(player.back_in)])
	var places := PackedFloat32Array()
	for flag in flags:
		places.append_array([flag.place, flag.at.x, flag.at.y, flag.at.z])
	var carriers := PackedInt32Array([flags[0].carrier.id if flags[0].carrier else 0, flags[1].carrier.id if flags[1].carrier else 0])
	for id: int in battle.sync.people():
		if id != 1:
			_take_news.rpc_id(id, phase, clock, time_left, score, tickets, places, carriers, rows)

#endregion

## Of which team it is about, when nobody in particular did it.
var news_team := DRAW


@rpc("authority", "reliable")
func _hear(news: News, by: int, victim: int, team: int) -> void:
	news_team = team
	heard.emit(news, player_with(by) if by else null, player_with(victim) if victim else null)


@rpc("authority", "reliable")
func _take_news(new_phase: Phase, new_clock: float, new_time: float, new_score: Array[int], new_tickets: Array[int], places: PackedFloat32Array, carriers: PackedInt32Array, rows: PackedInt32Array) -> void:
	phase = new_phase
	clock = new_clock
	time_left = new_time
	score = new_score
	tickets = new_tickets
	var there := {}
	for i in range(0, rows.size(), 7):
		var player := player_with(rows[i])
		if player == null:
			player = Player.new()
			player.id = rows[i]
			players.append(player)
		player.slot = rows[i + 1]
		player.team = rows[i + 2]
		player.hits = rows[i + 3]
		player.losses = rows[i + 4]
		player.captures = rows[i + 5]
		player.back_in = rows[i + 6]
		player.dummy = battle.sync.players[player.id].dummy if player.id in battle.sync.players else null
		there[player] = true
	players = players.filter(func(player: Player) -> bool: return player in there)
	for i in 2:
		flags[i].place = int(places[i * 4]) as Place
		flags[i].at = Vector3(places[i * 4 + 1], places[i * 4 + 2], places[i * 4 + 3])
		flags[i].carrier = player_with(carriers[i]) if carriers[i] else null
	changed.emit()

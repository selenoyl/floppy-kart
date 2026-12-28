class_name RinkMatch
extends Node
## Keeps the clock and everybody's points at the roller rink. The host's is the
## real one, and tells everyone else.

signal changed

## At TIME the clock has run out, but what is still in the air may count.
enum Phase { WAITING, KICKOFF, PLAYING, TIME, RESULTS }

const KICKOFF_SECONDS := 3.0
const TIME_SECONDS := 1.6
const RESULTS_SECONDS := 16.0
const SECONDS_BETWEEN_UPDATES := 0.25
const FOR_DRIVER := 400
const FOR_SKATER := 100
## One throw is one knockout, however many things it took.
const SECONDS_BETWEEN_HITS := 2.0
## Nobody banks more than this at once. Guests only say what they made.
const MOST_AT_ONCE := 60000

class Player:
	## A connection id, or below 0 for a robot.
	var id: int
	var slot: int
	var dummy: Dummy
	var points := 0
	var hits := 0
	var best := 0

var rink: RollerRink
var phase := Phase.WAITING
var clock := 0.0
var time_left := 0.0
var players: Array[Player] = []

var _until_update := 0.0
var _last_hit := {}
var _played := 0.0


func player_of(dummy: Dummy) -> Player:
	for player in players:
		if player.dummy == dummy:
			return player
	return null


## The best first.
func standings() -> Array[Player]:
	var found := players.duplicate()
	found.sort_custom(func(a: Player, b: Player) -> bool: return [a.points, a.hits, -a.slot] > [b.points, b.hits, -b.slot])
	return found


## From 1. Those with as many points share a place.
func place_of(player: Player) -> int:
	return 1 + players.filter(func(other: Player) -> bool: return other.points > player.points).size()


func is_on() -> bool:
	return phase == Phase.PLAYING


#region Host

func start(with: Array[Player], seconds: float) -> void:
	players = with
	time_left = seconds
	clock = KICKOFF_SECONDS
	_last_hit.clear()
	rink.line_everyone_up()
	_go_to(Phase.KICKOFF)


func bank(dummy: Dummy, points: int) -> void:
	var player := player_of(dummy)
	if player == null or phase not in [Phase.PLAYING, Phase.TIME] or points <= 0:
		return
	points = mini(points, MOST_AT_ONCE)
	player.points += points
	player.best = maxi(player.best, points)


## Someone was sent flying.
func note_hit(by: Dummy, victim: Dummy) -> void:
	if by == null or by == victim or phase != Phase.PLAYING:
		return
	var player := player_of(by)
	if player == null or _played - _last_hit.get(victim, -INF) < SECONDS_BETWEEN_HITS:
		return
	_last_hit[victim] = _played
	var is_skater := victim.is_in_group("pedestrians")
	player.points += FOR_SKATER if is_skater else FOR_DRIVER
	player.hits += 1
	get_tree().call_group("feats", "credit", by, "rink_hits")
	_tell_everyone()


func _physics_process(delta: float) -> void:
	match phase:
		Phase.KICKOFF, Phase.TIME, Phase.RESULTS:
			clock = maxf(clock - delta, 0.0)
		Phase.PLAYING:
			_played += delta
			time_left = maxf(time_left - delta, 0.0)
	if not multiplayer.is_server():
		return
	for player in players.duplicate():
		if not is_instance_valid(player.dummy) or player.dummy.is_queued_for_deletion():
			players.erase(player)
	if phase == Phase.PLAYING and time_left == 0.0:
		clock = TIME_SECONDS
		_go_to(Phase.TIME)
	elif clock == 0.0:
		match phase:
			Phase.KICKOFF:
				_go_to(Phase.PLAYING)
			Phase.TIME:
				clock = RESULTS_SECONDS
				_go_to(Phase.RESULTS)
			Phase.RESULTS:
				rink.go_on()
	_until_update -= delta
	if _until_update <= 0.0:
		_tell_everyone()


func _go_to(next: Phase) -> void:
	phase = next
	if not rink.is_show:
		Watchdog.place = "%s, %s" % [rink.scene_file_path, Phase.keys()[phase]]
	_tell_everyone()


func _tell_everyone() -> void:
	_until_update = SECONDS_BETWEEN_UPDATES
	changed.emit()
	if rink.sync == null:
		return
	var rows := []
	for player in players:
		rows.append([player.id, player.slot, player.points, player.hits, player.best])
	for id: int in rink.sync.people():
		if id != 1:
			_take_news.rpc_id(id, phase, clock, time_left, rows)

#endregion

## A guest's own PC counts their stunts, since only that one feels them right.
func report(points: int) -> void:
	if multiplayer.is_server():
		bank(rink.player, points)
	else:
		_take_points.rpc_id(1, points)


@rpc("any_peer", "reliable")
func _take_points(points: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and rink.sync and id in rink.sync.players:
		bank(rink.sync.players[id].dummy, points)


@rpc("authority", "reliable")
func _take_news(new_phase: Phase, new_clock: float, new_time: float, rows: Array) -> void:
	phase = new_phase
	clock = new_clock
	time_left = new_time
	players.clear()
	for row: Array in rows:
		var player := Player.new()
		player.id = row[0]
		player.slot = row[1]
		player.points = row[2]
		player.hits = row[3]
		player.best = row[4]
		player.dummy = rink.sync.players[player.id].dummy if player.id in rink.sync.players else null
		players.append(player)
	changed.emit()

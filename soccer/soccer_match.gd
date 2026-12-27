class_name SoccerMatch
extends Node
## The referee: teams, kick-offs, goals, the clock and who won. The host's is the
## real one, and tells everyone else.

signal changed

enum Phase { WAITING, KICKOFF, PLAYING, GOAL, RESULTS }

const TEAMS: Array[String] = ["The Dents", "The Dings"]
const COLORS: Array[Color] = [Color(0.95, 0.3, 0.2), Color(0.16, 0.5, 0.98)]
const KICKOFF_SECONDS := 3.0
const GOAL_SECONDS := 3.6
const RESULTS_SECONDS := 16.0
## Only this long before the next goal does a touch still count as part of it.
const TOUCH_SECONDS := 10.0
const SECONDS_BETWEEN_UPDATES := 0.25
const DRAW := -1

class Player:
	## A connection id, or below 0 for a robot.
	var id: int
	var slot: int
	var team: int
	var dummy: Dummy
	var goals := 0
	var saves := 0
	var touches := 0

var arena: SoccerArena
var phase := Phase.WAITING
## Counts down to GO, to the end of the match, or to whatever comes next. Counts
## up in overtime.
var clock := 0.0
var time_left := 0.0
var is_overtime := false
var score: Array[int] = [0, 0]
var players: Array[Player] = []
## Of the last goal: who scored, and whether it went into their own.
var scorer_id := 0
var was_own_goal := false
var goals_so_far := 0

var _until_update := 0.0
## Host only: [player, when], per team.
var _last_touch: Array = [null, null]
var _last_team := DRAW
var _played := 0.0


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


func winner() -> int:
	return DRAW if score[0] == score[1] else 0 if score[0] > score[1] else 1


## Whether the whistle has gone and nobody has scored or won yet.
func is_on() -> bool:
	return phase == Phase.PLAYING


#region Host

func start(with: Array[Player], seconds: float) -> void:
	players = with
	score = [0, 0]
	goals_so_far = 0
	time_left = seconds
	is_overtime = false
	kick_off()


func kick_off() -> void:
	_last_touch = [null, null]
	_last_team = DRAW
	clock = KICKOFF_SECONDS
	arena.line_everyone_up()
	_go_to(Phase.KICKOFF)


func note_touch(dummy: Dummy) -> void:
	var player := player_of(dummy)
	if player == null or phase != Phase.PLAYING:
		return
	var last: Variant = _last_touch[player.team]
	if last == null or last[0] != player or _played - last[1] > 1.0:
		player.touches += 1
		_note_save(player)
	_last_touch[player.team] = [player, _played]
	_last_team = player.team


## Getting to a ball that was on its way in.
func _note_save(player: Player) -> void:
	if _last_team != 1 - player.team:
		return
	var ball := arena.ball
	var way := ArenaShell.goal_side(player.team)
	var speed: float = ball.last_speed_in * way
	var gap := ArenaShell.HALF_LENGTH - ball.global_position.z * way
	if speed > 7.0 and gap < 16.0 and absf(ball.global_position.x) < ArenaShell.GOAL_HALF + 2.0:
		player.saves += 1
		get_tree().call_group("feats", "credit", player.dummy, "saves")


func note_goal(team: int, at: Vector3) -> void:
	if phase != Phase.PLAYING:
		return
	score[team] += 1
	goals_so_far += 1
	var player: Player = null
	was_own_goal = false
	var by_them: Variant = _last_touch[team]
	var by_others: Variant = _last_touch[1 - team]
	if by_them and _played - by_them[1] < TOUCH_SECONDS:
		player = by_them[0]
		player.goals += 1
		get_tree().call_group("feats", "credit", player.dummy, "goals")
	elif by_others:
		player = by_others[0]
		was_own_goal = true
		get_tree().call_group("feats", "credit", player.dummy, "own_goals")
	scorer_id = player.id if player else 0
	clock = GOAL_SECONDS
	arena.celebrate(team, at)
	_go_to(Phase.GOAL)


## Someone took over a robot's place, or left.
func swap(old: Dummy, id: int, dummy: Dummy) -> void:
	var player := player_of(old)
	if player:
		player.id = id
		player.dummy = dummy
		_tell_everyone()


func _physics_process(delta: float) -> void:
	match phase:
		Phase.KICKOFF, Phase.GOAL, Phase.RESULTS:
			clock = maxf(clock - delta, 0.0)
		Phase.PLAYING:
			_played += delta
			time_left = time_left + delta if is_overtime else maxf(time_left - delta, 0.0)
	if not multiplayer.is_server():
		return
	for player in players.duplicate():
		if not is_instance_valid(player.dummy) or player.dummy.is_queued_for_deletion():
			players.erase(player)
	match phase:
		Phase.KICKOFF:
			if clock == 0.0:
				_go_to(Phase.PLAYING)
		Phase.PLAYING:
			if not is_overtime and time_left == 0.0 and not _is_ball_in_the_air():
				if winner() == DRAW:
					is_overtime = true
					arena.whistle()
					kick_off()
				else:
					_finish()
		Phase.GOAL:
			if clock == 0.0:
				if is_overtime or time_left == 0.0 and winner() != DRAW:
					_finish()
				else:
					is_overtime = time_left == 0.0
					kick_off()
		Phase.RESULTS:
			if clock == 0.0:
				arena.go_on()
	_until_update -= delta
	if _until_update <= 0.0:
		_tell_everyone()


## The last kick still counts until it lands.
func _is_ball_in_the_air() -> bool:
	return arena.ball.global_position.y > SoccerBall.RADIUS + 0.35


func _finish() -> void:
	clock = RESULTS_SECONDS
	_go_to(Phase.RESULTS)


func _go_to(next: Phase) -> void:
	phase = next
	if not arena.is_show:
		Watchdog.place = "%s, %s" % [arena.scene_file_path, Phase.keys()[phase]]
	_tell_everyone()


func _tell_everyone() -> void:
	_until_update = SECONDS_BETWEEN_UPDATES
	changed.emit()
	if arena.sync == null:
		return
	var rows := []
	for player in players:
		rows.append([player.id, player.slot, player.team, player.goals, player.saves, player.touches])
	for id: int in arena.sync.people():
		if id != 1:
			_take_news.rpc_id(id, phase, clock, time_left, is_overtime, score, [scorer_id, was_own_goal, goals_so_far], rows)

#endregion

@rpc("authority", "reliable")
func _take_news(new_phase: Phase, new_clock: float, new_time: float, overtime: bool, new_score: Array[int], goal: Array, rows: Array) -> void:
	phase = new_phase
	clock = new_clock
	time_left = new_time
	is_overtime = overtime
	score = new_score
	scorer_id = goal[0]
	was_own_goal = goal[1]
	goals_so_far = goal[2]
	players.clear()
	for row: Array in rows:
		var player := Player.new()
		player.id = row[0]
		player.slot = row[1]
		player.team = row[2]
		player.goals = row[3]
		player.saves = row[4]
		player.touches = row[5]
		player.dummy = arena.sync.players[player.id].dummy if player.id in arena.sync.players else null
		players.append(player)
	changed.emit()

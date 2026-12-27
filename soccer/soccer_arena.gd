class_name SoccerArena
extends Level
## Soccer with karts in the Dummy Dome: two teams, a giant ball and no brakes on
## anybody's behavior. SoccerMatch keeps the score.

signal race_over

const SPOTS: Array[Vector2] = [
	Vector2(0, 15), Vector2(-13, 21), Vector2(13, 21), Vector2(0, 35), Vector2(-21, 29),
	Vector2(21, 29), Vector2(-6, 27), Vector2(6, 27), Vector2(-14, 37), Vector2(14, 37),
]
const SECONDS_FOR_STRAGGLERS := 90.0
const SECONDS_ALONE := 1.0
const STURDINESS := 1.7
const PARKING_GAP := 3.2
const PRIZE_WIN := 60
const PRIZE_DRAW := 35
const PRIZE_LOSS := 20
const PRIZE_GOAL := 10
## A kart called for drops in from this high.
const DELIVERY_HEIGHT := 5.0
const CONFETTI := 90
const BALL_START := Vector3(0, SoccerBall.RADIUS + 0.02, 0)

## Turn off to play only against other players.
@export var has_robots := true
@export var starts_by_itself := true

var rule: HouseRule.Kind = HouseRule.Kind.NONE
var game: SoccerMatch
var ball: SoccerBall

var _karts: Array[Kart] = []
## Host only: the robot in each slot, as [id, dummy].
var _robots := {}
var _taken_over: Dummy
var _taken_kart: Kart
var _has_gone_on := false
var _has_won_prize := false
var _goals_shown := 0
var _starts_in := -1.0
var _shell: ArenaShell
var _screens: Array[Label3D] = []


func _enter_tree() -> void:
	if online:
		rule = online.rule
	for i in _grid_size():
		var kart: Kart = KART.instantiate()
		kart.name = "Kart%d" % i
		kart.stats = garage[i % garage.size()]
		kart.can_leap = true
		kart.sturdiness = STURDINESS
		$Karts.add_child(kart)
		_karts.append(kart)
	_shell = ArenaShell.new()
	_shell.name = "Shell"
	add_child(_shell)
	move_child(_shell, 0)
	ball = $Ball
	ball.arena = self
	game = SoccerMatch.new()
	game.name = "Match"
	game.arena = self
	add_child(game)


func _ready() -> void:
	for i in _karts.size():
		_park(i)
	super()
	$FollowCamera.watched = ball
	ball.put(BALL_START)
	ball.is_held = true
	for board: Node3D in $Boards.get_children():
		_screens.append(board.get_node("Text"))
	game.changed.connect(_on_changed)
	var marks := TeamMarks.new()
	marks.name = "TeamMarks"
	marks.arena = self
	add_child(marks)
	if not is_show:
		var text := SoccerText.new()
		text.name = "SoccerText"
		text.arena = self
		add_child(text)
	if multiplayer.is_server():
		ball.touched.connect(game.note_touch)
		if player.kart == null:
			player.get_in(_karts[0])
		_fill_teams()
		if sync:
			sync.players_changed.connect(_on_players_changed)
		if starts_by_itself:
			_starts_in = SECONDS_FOR_STRAGGLERS if online else SECONDS_ALONE


func first_kart() -> Kart:
	return _karts[0]


func loose_parts() -> Array[Node3D]:
	return [ball]


func spot(slot: int) -> Vector3:
	var side := 1.0 if slot % 2 == 0 else -1.0
	var at := SPOTS[(slot / 2) % SPOTS.size()]
	return Vector3(at.x, 0.1, at.y * side)


func look_spots() -> Array[Vector3]:
	return [Vector3(0, 3, 0), Vector3(0, 4, 38), Vector3(0, 4, -38)]


func coin_spots() -> Array:
	var found := []
	for i in 20:
		var angle := i * TAU / 20.0
		found.append([Vector3(cos(angle) * 22.0, 0.9, sin(angle) * 34.0), Coins.GOLD if i % 5 == 0 else Coins.SILVER])
	return found


## Whoever is behind gets the better items.
func place_share(dummy: Dummy) -> float:
	var team := game.team_of(dummy)
	return 0.5 if team < 0 else clampf(0.5 + 0.2 * (game.score[1 - team] - game.score[team]), 0.0, 1.0)


func is_done(_dummy: Dummy) -> bool:
	return game.phase == SoccerMatch.Phase.RESULTS


func drive_itself(_kart: Kart) -> Vector2:
	return Vector2.ZERO


func seconds() -> float:
	return minutes(online.laps if online else Settings.laps) * 60.0


## The number of laps doubles as how long to play.
static func minutes(laps: int) -> int:
	return laps + 1


#region Who plays

func make_room(slot: int) -> void:
	_taken_over = null
	_taken_kart = null
	if slot in _robots:
		_taken_over = _robots[slot][1]
		_taken_kart = _taken_over.kart


## Takes over from the robot that had this place, if there was one.
func player_arrived(id: int, dummy: Dummy, slot: int) -> void:
	var kart := _taken_kart if _taken_kart else _karts[slot]
	if _taken_over:
		game.swap(_taken_over, id, dummy)
		_remove_robot(slot)
	elif game.phase != SoccerMatch.Phase.WAITING:
		game.players.append(_player(id, slot, _smaller_team(), dummy))
	if kart.driver and kart.driver != dummy:
		kart = _karts[slot]
	if kart.driver == null:
		if _taken_kart == null:
			var place := spot(slot)
			kart.place_at(place + Vector3.UP * 0.55, 0.0 if place.z > 0.0 else PI)
		dummy.get_in(kart)
	give_own_kart(dummy)


func _smaller_team() -> int:
	var counts := [0, 0]
	for player_there in game.players:
		counts[player_there.team] += 1
	return 0 if counts[0] <= counts[1] else 1


func give_own_kart(dummy: Dummy) -> void:
	if dummy.kart == null or not multiplayer.is_server():
		return
	var bought := Showroom.ridden(dummy.look)
	if bought != Showroom.HOMEMADE:
		dummy.kart.stats = Showroom.karts()[bought - 1]
	elif dummy.kart.stats in Showroom.karts():
		dummy.kart.stats = garage[_karts.find(dummy.kart) % garage.size()]


## The chosen number of robots, or one more to make the teams even.
func _fill_teams() -> void:
	if not has_robots:
		return
	var taken := [0]
	if sync:
		taken = online.members.values()
	var wanted := Settings.robots
	if wanted > 0 and (wanted + taken.size()) % 2 and wanted + taken.size() < _karts.size():
		wanted += 1
	for slot in _karts.size():
		if _robots.size() < wanted and slot not in taken and slot not in _robots:
			_add_robot(slot)


func _add_robot(slot: int) -> void:
	var dummy: Dummy = WorldSync.DUMMY.instantiate()
	dummy.name = "Robot%d" % slot
	dummy.paint = WorldSync.PAINTS[slot]
	dummy.takes_items = true
	dummy.look = Showroom.with(Wheels.with(Outfit.random(0.3), Wheels.random()), Showroom.random())
	dummy.position = spot(slot)
	_add_brain(dummy)
	add_child(dummy, true)
	_robots[slot] = [sync.add_robot(dummy, slot) if sync else -slot, dummy]
	if _karts[slot].driver == null:
		_karts[slot].place_at(spot(slot) + Vector3.UP * 0.55, 0.0)
		dummy.get_in(_karts[slot])
		give_own_kart(dummy)


func _add_brain(dummy: Dummy) -> void:
	var brain := SoccerBrain.new()
	brain.name = "Brain"
	brain.arena = self
	brain.skill = randf_range(0.8, 0.95)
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
	if game.phase != SoccerMatch.Phase.WAITING:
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
	for slot in _karts.size():
		if slot not in online.members.values() and slot not in _robots:
			_add_robot(slot)
			game.players.append(_player(_robots[slot][0], slot, 0 if counts[0] < counts[1] else 1, _robots[slot][1]))
			return


func _player(id: int, slot: int, team: int, dummy: Dummy) -> SoccerMatch.Player:
	var made := SoccerMatch.Player.new()
	made.id = id
	made.slot = slot
	made.team = team
	made.dummy = dummy
	return made


## Players are dealt out over both teams, unless they all play against the
## robots. Those even things out.
func _pick_teams() -> Array[SoccerMatch.Player]:
	var found: Array[SoccerMatch.Player] = []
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
	game.start(_pick_teams(), seconds())


## Everyone back in a kart on their own half, ready for the kick-off.
func line_everyone_up() -> void:
	ball.is_out = false
	ball.put(BALL_START)
	ball.is_held = true
	var counts := [0, 0]
	var used := {}
	for there in game.players:
		var at := SPOTS[counts[there.team] % SPOTS.size()]
		counts[there.team] += 1
		var side := ArenaShell.goal_side(there.team)
		var place := Vector3(at.x * side, 0.1, at.y * side)
		var kart := _karts[there.slot]
		if there.dummy.kart:
			there.dummy.leave_world()
		used[kart] = [there, place, 0.0 if side > 0.0 else PI]
	for i in _karts.size():
		var kart := _karts[i]
		if kart in used:
			var there: SoccerMatch.Player = used[kart][0]
			if kart.driver:
				kart.driver.leave_world()
			there.dummy.place_at(used[kart][1], used[kart][2])
			kart.place_at(used[kart][1] + Vector3.UP * 0.55, used[kart][2])
			kart.fix()
			there.dummy.get_in(kart)
			give_own_kart(there.dummy)
		elif kart.driver == null:
			_park(i)
	if online == null or multiplayer.is_server():
		$FollowCamera.snap.call_deferred()


## Host only.
func celebrate(team: int, at: Vector3) -> void:
	items.explode(at, null, 1.1, Items.Event.KABOOM)
	ball.is_out = true


func whistle() -> void:
	$Whistle.play()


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


var _last_phase := SoccerMatch.Phase.WAITING


## On every PC, whenever there is news.
func _on_changed() -> void:
	var phase := game.phase
	if phase == _last_phase:
		return
	_last_phase = phase
	ball.is_held = phase in [SoccerMatch.Phase.WAITING, SoccerMatch.Phase.KICKOFF]
	match phase:
		SoccerMatch.Phase.KICKOFF:
			_has_won_prize = false
			ball.is_out = false
			ball.put(BALL_START)
			ball.is_held = true
			if not multiplayer.is_server():
				$FollowCamera.snap.call_deferred()
		SoccerMatch.Phase.PLAYING:
			$Go.play()
		SoccerMatch.Phase.GOAL:
			_show_goal()
		SoccerMatch.Phase.RESULTS:
			$Whistle.play()
			$Cheer.play()
			var won := game.winner()
			if won >= 0:
				_shell.cheer(won)
			_give_prize(won)


func _show_goal() -> void:
	# Whoever defends the other end has just scored.
	var end := ArenaShell.goal_of(0 if ball.global_position.z > 0.0 else 1)
	var team := 1 if end.z > 0.0 else 0
	ball.is_out = true
	_shell.cheer(team)
	$Cheer.play()
	$Horn.play()
	for side: float in [-1.0, 0.0, 1.0]:
		_throw_confetti(end + Vector3(side * 6.0, 2.0, -signf(end.z) * 3.0), SoccerMatch.COLORS[team])


func _throw_confetti(at: Vector3, color: Color) -> void:
	var paper: CPUParticles3D = $Confetti.duplicate()
	paper.position = at
	paper.color = color
	add_child(paper)
	paper.emitting = true
	paper.finished.connect(paper.queue_free)


func _give_prize(won: int) -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var prize := PRIZE_DRAW if won < 0 else PRIZE_WIN if won == mine.team else PRIZE_LOSS
	coins.win(prize + PRIZE_GOAL * mine.goals)
	Feats.add("soccer_matches")
	if won == mine.team:
		Feats.add("soccer_wins")
	Feats.reach("match_goals", mine.goals)
	Feats.save()


func press(dummy: Dummy, presses: int) -> void:
	if game.phase == SoccerMatch.Phase.KICKOFF:
		presses &= PlayerInput.NEXT_KART
	super(dummy, presses)


func _unhandled_input(event: InputEvent) -> void:
	if not multiplayer.is_server() or is_show or not event.is_action_pressed("start_race"):
		return
	if game.phase == SoccerMatch.Phase.WAITING:
		_start_match()
	elif game.phase == SoccerMatch.Phase.RESULTS:
		go_on()


func _process(delta: float) -> void:
	super(delta)
	var is_held := game.phase == SoccerMatch.Phase.KICKOFF or game.phase == SoccerMatch.Phase.WAITING or online != null and not online.is_everyone_in and starts_by_itself
	for kart in _karts:
		kart.is_held = is_held
	for screen in _screens:
		screen.text = "%d - %d\n%s" % [game.score[0], game.score[1], SoccerText.time_text(game)]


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
	if game.is_on():
		var at := ball.global_position
		if absf(at.z) > ArenaShell.HALF_LENGTH + SoccerBall.RADIUS * 0.7:
			game.note_goal(1 if at.z > 0.0 else 0, at)
	if game.phase != SoccerMatch.Phase.WAITING:
		for kart in _karts:
			if kart.driver and not ArenaShell.is_inside(kart.global_position):
				_rescue_kart(kart)


func _is_everyone_here() -> bool:
	return online.members.keys().all(func(id: int) -> bool: return id in sync.players or id not in online.loaded)

#endregion

func _grid_size() -> int:
	if online:
		return online.grid
	return clampi(Settings.robots + 2 if has_robots else 1, Online.SMALLEST_GRID, Online.BIGGEST_GRID)


## Karts nobody drives wait in front of the stands.
func _park(slot: int) -> void:
	_karts[slot].place_at(Vector3(ArenaShell.HALF_WIDTH + 2.9, 0.6, (slot - _karts.size() / 2.0) * PARKING_GAP), PI / 2.0)


func kart_of(dummy: Dummy) -> Kart:
	var there := game.player_of(dummy)
	return _karts[there.slot] if there else null


## Drops their own kart, or any empty one, next to someone on foot.
func give_kart(dummy: Dummy) -> void:
	if dummy.kart:
		return
	var kart := kart_of(dummy)
	if kart == null or kart.driver:
		for other in _karts:
			if other.driver == null:
				kart = other
				break
	if kart == null or kart.driver:
		return
	var middle := -dummy.global_position.slide(Vector3.UP).limit_length(1.0)
	var at := ArenaShell.keep_inside(dummy.global_position + middle * 3.0, 3.0)
	kart.place_at(Vector3(at.x, DELIVERY_HEIGHT, at.z), atan2(at.x - ball.global_position.x, at.z - ball.global_position.z))


func _rescue_kart(kart: Kart) -> void:
	var at := ArenaShell.keep_inside(kart.global_position, 4.0)
	kart.place_at(Vector3(at.x, 1.0, clampf(at.z, -40.0, 40.0)), kart.global_rotation.y)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(Vector3(0, 0.5, 30.0 * ArenaShell.goal_side(maxi(game.team_of(dummy), 0))), 0.0)


## On foot it calls for a kart.
func _reset(dummy: Dummy) -> void:
	if dummy.kart:
		if dummy.kart.is_tipped():
			dummy.kart.flip_upright()
	elif dummy.state == Dummy.State.ON_FOOT:
		var near := dummy.nearest_kart()
		if near and near.is_tipped():
			near.flip_upright()
		else:
			give_kart(dummy)

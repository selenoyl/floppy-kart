class_name RollerRink
extends StuntBowl
## Everybody for themselves on the ice: stunts and knockouts give points, and
## whoever has the most when the clock runs out wins. RinkMatch counts.

signal race_over

const SPRINGS_AT: Array[Vector3] = [Vector3(21, 0, -49), Vector3(-21, 0, -49), Vector3(-21, 0, 49)]
const SECONDS_FOR_STRAGGLERS := 90.0
const SECONDS_ALONE := 1.0
const PRIZES: Array[int] = [80, 55, 40]
const PRIZE_FOR_REST := 20
## How much hold wheels have on the ice. Ramps and the deck are normal.
const ICE := 0.34
const ICE_UP_TO := 1.1
const SKATERS := 9
const PEOPLE: Array[PackedScene] = [preload("res://people/bystander.tscn"), preload("res://people/golfer.tscn"), preload("res://people/cowboy.tscn")]

@export var starts_by_itself := true

var game: RinkMatch
var ball: MirrorBall

var _starts_in := -1.0
var _has_gone_on := false
var _has_won_prize := false
## The wheels of each shin, until they are put on.
var _skates := {}
var _last_phase := RinkMatch.Phase.WAITING


func _enter_tree() -> void:
	super()
	ball = MirrorBall.new()
	ball.rink = self
	add_child(ball)
	game = RinkMatch.new()
	game.name = "Match"
	game.rink = self
	add_child(game)
	_add_skaters()


func _ready() -> void:
	crowd = $Crowd
	super()
	# Once they are dressed: that throws out what it doesn't know.
	for shin: Node3D in _skates:
		for wheel: MeshInstance3D in _skates[shin]:
			shin.add_child(wheel)
	_skates.clear()
	game.changed.connect(_on_changed)
	if not is_show:
		score.banked.connect(game.report)
		var text := RinkText.new()
		text.name = "RinkText"
		text.rink = self
		add_child(text)
	if multiplayer.is_server():
		_watch(player)
		for skater in crowd.people:
			_watch(skater)
		if starts_by_itself:
			_starts_in = SECONDS_FOR_STRAGGLERS if online else SECONDS_ALONE


#region What is here

func make_shell() -> StuntShell:
	return RinkShell.new()


func springs() -> Array[Vector3]:
	return SPRINGS_AT


func pin_rows() -> int:
	return 0


func parking() -> Array:
	return [[MOTOR_POOL[-1], Vector3(-34, 1.2, -4), PI], [MOTOR_POOL[-1], Vector3(4, 1.2, 60), -PI / 2.0]]


func title() -> String:
	return "The Roller Rink"


## There is a countdown here.
func flights() -> Array:
	return []


func jumped(from: Vector3, to: Vector3, seconds: float) -> Array:
	if seconds > StuntScore.LEAST_AIR and absf(from.x - 23.0) < 5.5 and absf(to.x - 23.0) < 7.0 and signf(from.z - 2.0) != signf(to.z - 2.0) and absf(from.z - to.z) > 16.0:
		return [["Skate jump", 400.0]]
	if seconds > 0.6 and absf(from.z + 36.0) < 6.5 and from.y > 2.0 and absf(from.x) < 5.0 and absf(to.x) > 5.0:
		return [["Spine", 200.0]]
	return []


func loose_parts() -> Array[Node3D]:
	var found := super()
	found.append(ball)
	return found


## All round the lane, so nobody starts on top of a ramp.
func _start(slot: int) -> Transform3D:
	var rink: RinkShell = shell
	return rink.lane_place(slot * rink.lane_length() / maxi(_karts.size(), 1))


func spot(slot: int) -> Vector3:
	return _start(slot).origin + Vector3.UP * 0.1


func heading(slot: int) -> float:
	return _start(slot).basis.get_euler().y


func look_spots() -> Array[Vector3]:
	return [Vector3(0, 6, 50), Vector3(-34, 5, 0), Vector3(34, 5, 0), Vector3(0, 6, -52)]


func coin_spots() -> Array:
	var found := super()
	var rink: RinkShell = shell
	for i in 28:
		found.append([rink.lane_place(i * rink.lane_length() / 28.0, 17.0).origin + Vector3.UP * 0.9, Coins.GOLD if i % 7 == 0 else Coins.SILVER])
	return found


## On wheels, all with their own idea of where the lane is.
func _add_skaters() -> void:
	var there := Crowd.new()
	there.name = "Crowd"
	var rink: RinkShell = shell
	for i in SKATERS:
		var dummy: Dummy = PEOPLE[i % PEOPLE.size()].instantiate()
		dummy.name = "Skater%d" % i
		var brain := dummy.get_node("Brain")
		brain.set_script(SkaterBrain)
		brain.shell = rink
		brain.home = (i + 0.5) * rink.lane_length() / SKATERS
		var place := rink.lane_place(brain.home, 16.0)
		dummy.position = place.origin + Vector3.UP * 0.1
		dummy.rotation.y = place.basis.get_euler().y
		dummy.look = Outfit.random(0.8)
		for side: String in ["L", "R"]:
			var foot: MeshInstance3D = dummy.get_node("Parts/Shin%s/Foot" % side)
			_skates[foot.get_parent()] = RollerSkate.wheels(foot, i % RollerSkate.COLORS.size())
		there.add_child(dummy)
	add_child(there)

#endregion
#region Who plays

func _add_robot(slot: int) -> void:
	super(slot)
	var dummy: Dummy = _robots[slot][1]
	var counter := StuntScore.new()
	counter.name = "Stunts%d" % slot
	counter.level = self
	counter.who = dummy
	counter.is_silent = true
	counter.banked.connect(func(points: int) -> void: game.bank(dummy, points))
	dummy.add_child(counter)
	_watch(dummy)


## Host only: whoever sends this one flying gets points for it.
func _watch(dummy: Dummy) -> void:
	dummy.launched.connect(func(by: Dummy) -> void: game.note_hit(by, dummy))
	dummy.wronged.connect(func(by: Dummy) -> void:
		if dummy.state == Dummy.State.LIMP:
			game.note_hit(by, dummy))


## Whoever takes over from a robot starts from nothing.
func player_arrived(id: int, dummy: Dummy, slot: int) -> void:
	super(id, dummy, slot)
	_watch(dummy)
	if game.phase != RinkMatch.Phase.WAITING:
		game.players.append(_row(id, slot, dummy))


func _row(id: int, slot: int, dummy: Dummy) -> RinkMatch.Player:
	var made := RinkMatch.Player.new()
	made.id = id
	made.slot = slot
	made.dummy = dummy
	return made


func _everyone() -> Array[RinkMatch.Player]:
	var found: Array[RinkMatch.Player] = []
	if sync:
		for id: int in sync.people():
			found.append(_row(id, sync.players[id].slot, sync.players[id].dummy))
	else:
		found.append(_row(1, 0, player))
	for slot: int in _robots:
		found.append(_row(_robots[slot][0], slot, _robots[slot][1]))
	return found


func place_share(dummy: Dummy) -> float:
	var row := game.player_of(dummy)
	return (game.place_of(row) - 1.0) / maxi(game.players.size() - 1, 1) if row else 0.5


func is_done(_dummy: Dummy) -> bool:
	return game.phase == RinkMatch.Phase.RESULTS


func seconds() -> float:
	return SoccerArena.minutes(online.laps if online else Settings.laps) * 60.0

#endregion
#region The match

func _start_match() -> void:
	_starts_in = -1.0
	_add_robots()
	items.clear()
	game.start(_everyone(), seconds())


## Everyone back in their own kart along the lane.
func line_everyone_up() -> void:
	for there in game.players:
		if there.dummy.kart:
			there.dummy.leave_world()
	for there in game.players:
		var kart := _karts[there.slot]
		if kart.driver:
			kart.driver.leave_world()
		there.dummy.place_at(spot(there.slot), heading(there.slot))
		kart.place_at(spot(there.slot) + Vector3.UP * 0.55, heading(there.slot))
		kart.fix()
		there.dummy.get_in(kart)
	crowd.go_home()
	$FollowCamera.snap.call_deferred()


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
	var rink: RinkShell = shell
	var best := game.standings().slice(0, 3)
	for board in rink.boards:
		var lines := best.map(func(who: RinkMatch.Player) -> String: return "%s  %s" % [name_of(who), StuntScore.with_commas(who.points)])
		var text := "\n".join(lines) if lines else "ROLLER RINK"
		if board.text != text:
			board.text = text
	var phase := game.phase
	if phase == _last_phase:
		return
	_last_phase = phase
	match phase:
		RinkMatch.Phase.KICKOFF:
			_has_won_prize = false
			if score:
				score.forget()
			if not multiplayer.is_server():
				$FollowCamera.snap.call_deferred()
		RinkMatch.Phase.PLAYING:
			$Go.play()
		RinkMatch.Phase.TIME:
			$Whistle.play()
			for counter: StuntScore in find_children("*", "StuntScore", true, false):
				counter.hurry()
		RinkMatch.Phase.RESULTS:
			$Cheer.play()
			shell.cheer_all()
			_give_prize()


func name_of(who: RinkMatch.Player) -> String:
	return Online.name_of(who.slot, who.dummy == player) if who.id > 0 else Leaderboard.NAMES[who.slot]


func _give_prize() -> void:
	var mine := game.player_of(player)
	if mine == null or is_show or _has_won_prize:
		return
	_has_won_prize = true
	var place := game.place_of(mine)
	coins.win(PRIZES[place - 1] if place <= PRIZES.size() and game.players.size() > place else PRIZE_FOR_REST)
	Feats.add("rink_matches")
	if place == 1 and game.players.size() > 1:
		Feats.add("rink_wins")
	Feats.reach("rink_points", mine.points)
	Feats.save()


func press(dummy: Dummy, presses: int) -> void:
	if game.phase == RinkMatch.Phase.KICKOFF:
		presses &= PlayerInput.NEXT_KART
	super(dummy, presses)


func _unhandled_input(event: InputEvent) -> void:
	if not multiplayer.is_server() or is_show or not event.is_action_pressed("start_race"):
		return
	if game.phase == RinkMatch.Phase.WAITING:
		_start_match()
	elif game.phase == RinkMatch.Phase.RESULTS:
		go_on()


func _process(delta: float) -> void:
	super(delta)
	var is_held := game.phase == RinkMatch.Phase.KICKOFF or game.phase == RinkMatch.Phase.WAITING or online != null and not online.is_everyone_in and starts_by_itself
	for kart in _karts:
		kart.is_held = is_held


func _physics_process(delta: float) -> void:
	super(delta)
	for kart in _karts + _vehicles:
		kart.grip_share = ICE if kart.global_position.y < ICE_UP_TO and kart.stats.armor == 0.0 and _is_on_ice(kart) else 1.0
	if not multiplayer.is_server() or _starts_in < 0.0 or LoadingScreen.is_open():
		return
	_starts_in -= delta
	if online and online.is_everyone_in and _is_everyone_here():
		_starts_in = minf(_starts_in, SECONDS_ALONE)
	if _starts_in < 0.0:
		_start_match()


## Flat on the floor, and not at the foot of a ramp.
func _is_on_ice(kart: Kart) -> bool:
	return kart.up.y > 0.99 and shell.outside_by(kart.global_position) < -8.5


func _is_everyone_here() -> bool:
	return online.members.keys().all(func(id: int) -> bool: return id in sync.players or id not in online.loaded)

#endregion
#region Malfunction

func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "DISCO BALL LOOSE"


func malfunction_seconds() -> float:
	return 20.0


func begin_malfunction(malfunction: Malfunction) -> void:
	ball.drop()
	malfunction.tree_exiting.connect(ball.pull_up)

#endregion

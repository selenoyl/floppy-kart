class_name SoccerBrain
extends Node
## Plays soccer with the dummy above it. The one who can get to the ball first
## goes for it, one stays home to guard the goal, and the rest wait behind the
## ball for their turn. Thrown out, it gets back in, or fights whoever did it.

enum Job { ATTACK, SUPPORT, KEEPER }

const STEPS_BETWEEN_LOOKS := 6
const MOST_SECONDS_AHEAD := 1.1
const KEEPER_LINE := 5.0
## The ball this close to home is the keeper's.
const KEEPER_REACH := 19.0
const LEAPS_FROM := 6.0
const LEAPS_FOR_BALL_ABOVE := 2.9
const STUCK_SPEED := 1.5
const SECONDS_BEFORE_REVERSING := 0.9
const REVERSE_SECONDS := 0.8
const SECONDS_BEFORE_CALLING := 3.0
const RUNNING_DISTANCE := 16.0
const FIGHT_SECONDS := 7.0

var arena: SoccerArena
var skill := 0.9

var _job := Job.SUPPORT
var _goal := Vector3.ZERO
var _look := 0
var _slow_time := 0.0
var _reverse_time := 0.0
var _foot_time := 0.0
var _leap_wait := 0.0
var _dodge_in := -1.0
var _miss := 0.0
var _until_item := 3.0
var _foe: Dummy
var _fight_left := 0.0

@onready var _dummy: Dummy = get_parent()
@onready var _brawler := Brawler.new(_dummy)


func _ready() -> void:
	_look = randi() % STEPS_BETWEEN_LOOKS
	_dummy.wronged.connect(func(by: Dummy) -> void:
		if arena.game.team_of(by) != arena.game.team_of(_dummy):
			_foe = by
			_fight_left = FIGHT_SECONDS)


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.grab_held = false
	_dummy.swing_held = false
	_dummy.pace = 1.0
	var is_playing := arena.game.is_on()
	match _dummy.state:
		Dummy.State.DRIVING:
			_foot_time = 0.0
			_dummy.kart.drift_held = false
			if is_playing:
				_drive(_dummy.kart, delta)
			elif arena.game.phase in [SoccerMatch.Phase.GOAL, SoccerMatch.Phase.RESULTS]:
				_mess_about(_dummy.kart)
			else:
				_dummy.kart.release_controls()
		Dummy.State.ON_FOOT:
			_foot_time += delta
			if arena.game.phase != SoccerMatch.Phase.WAITING:
				_get_back_in(delta)


## Donuts, until the next kick-off.
func _mess_about(kart: Kart) -> void:
	kart.throttle = 0.7
	kart.steer = 1.0 if _dummy.get_instance_id() % 2 else -1.0


func _drive(kart: Kart, delta: float) -> void:
	_look += 1
	if _look % STEPS_BETWEEN_LOOKS == 0:
		_job = _pick_job()
		_goal = _where_to(kart)
	var way := (_goal - kart.global_position).slide(Vector3.UP)
	var ahead := (-kart.global_basis.z).slide(Vector3.UP)
	var angle := ahead.signed_angle_to(way, Vector3.UP)
	var distance := way.length()
	# Positive steers left.
	kart.steer = clampf(angle * 2.4, -1.0, 1.0)
	var speed := 1.0 if absf(angle) < 0.6 else 0.6 if absf(angle) < 1.6 else 0.35
	if _job != Job.ATTACK:
		speed *= clampf(distance / 9.0, 0.0, 1.0)
		if distance < 2.5:
			_face(kart, arena.ball.global_position)
	kart.throttle = speed * skill
	if _dummy.is_pied:
		kart.steer = clampf(kart.steer + 0.5 * sin(_dummy.pied_left * 6.0), -1.0, 1.0)
	_get_unstuck(kart, distance, delta)
	_leap(kart, delta)
	_use_item(delta)


func _face(kart: Kart, point: Vector3) -> void:
	var way := (point - kart.global_position).slide(Vector3.UP)
	var angle := (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(way, Vector3.UP)
	kart.steer = clampf(angle * 2.0, -1.0, 1.0)


func _team() -> int:
	return maxi(arena.game.team_of(_dummy), 0)


## Robots leave some room for the players on their team.
func _pick_job() -> Job:
	var team := _team()
	var ball := arena.ball.after(0.4)
	var home := ArenaShell.goal_of(team)
	var mates := arena.game.players.filter(func(there: SoccerMatch.Player) -> bool:
		return there.team == team and there.dummy and there.dummy.state == Dummy.State.DRIVING)
	var my_wait := _seconds_to(_dummy, ball)
	var my_way_home := _dummy.global_position.distance_to(home)
	var ahead_of_me := 0
	var is_last_man := true
	for there: SoccerMatch.Player in mates:
		if there.dummy == _dummy:
			continue
		if _seconds_to(there.dummy, ball) < my_wait - (0.0 if there.id > 0 else 0.001):
			ahead_of_me += 1
		if there.id <= 0 and there.dummy.global_position.distance_to(home) < my_way_home:
			is_last_man = false
	if mates.size() >= 3 and is_last_man:
		return Job.ATTACK if ball.distance_to(home) < KEEPER_REACH else Job.KEEPER
	# In a big team, two go for it.
	return Job.ATTACK if ahead_of_me < (2 if mates.size() > 5 else 1) else Job.SUPPORT


## Being on the wrong side of the ball counts as further away.
func _seconds_to(dummy: Dummy, ball: Vector3) -> float:
	var gap := (ball - dummy.global_position).slide(Vector3.UP)
	var home := ArenaShell.goal_side(arena.game.team_of(dummy))
	return gap.length() / 20.0 + (0.7 if gap.z * home > 2.0 else 0.0)


func _where_to(kart: Kart) -> Vector3:
	var team := _team()
	var side := ArenaShell.goal_side(team)
	var here := kart.global_position
	var gap := arena.ball.global_position.distance_to(here)
	var ball := arena.ball.after(clampf(gap / 22.0, 0.0, MOST_SECONDS_AHEAD))
	match _job:
		Job.KEEPER:
			return Vector3(clampf(ball.x * 0.4, -6.5, 6.5), 0.0, side * (ArenaShell.HALF_LENGTH - KEEPER_LINE))
		Job.SUPPORT:
			var spread := 9.0 if _dummy.get_instance_id() % 2 else -9.0
			var place := Vector3(ball.x * 0.5 + spread, 0.0, ball.z + side * 17.0)
			return ArenaShell.keep_inside(place, 5.0)
	if randf() < 0.1:
		_miss = randf_range(-1.0, 1.0) * (1.0 - skill) * 22.0
	var target := ArenaShell.goal_of(1 - team) + Vector3(_miss, 0, 0)
	var shot := (target - ball).slide(Vector3.UP).normalized()
	var to_ball := (ball - here).slide(Vector3.UP)
	if to_ball.normalized().dot(shot) > 0.45:
		# Behind it: through the ball, a little off center to turn it goalwards.
		var off := to_ball.normalized() - shot
		return ball + off * SoccerBall.RADIUS * 0.8 + to_ball.normalized() * 2.0
	# On the wrong side: around it, on whichever side is closer.
	var beside := Vector3(-shot.z, 0.0, shot.x)
	if beside.dot(here - ball) < 0.0:
		beside = -beside
	return ArenaShell.keep_inside(ball - shot * 8.0 + beside * 4.5, 2.0)


func _get_unstuck(kart: Kart, distance: float, delta: float) -> void:
	if _reverse_time > 0.0:
		_reverse_time -= delta
		kart.throttle = -0.9
		kart.steer = -kart.steer
		return
	var is_waiting := _job != Job.ATTACK and distance < 4.0
	_slow_time = _slow_time + delta if kart.linear_velocity.length() < STUCK_SPEED and not is_waiting else 0.0
	if _slow_time > SECONDS_BEFORE_REVERSING:
		_slow_time = 0.0
		_reverse_time = REVERSE_SECONDS


## Jumps at a high ball, and sometimes lunges at one on the ground.
func _leap(kart: Kart, delta: float) -> void:
	_leap_wait -= delta
	if _dodge_in > 0.0:
		_dodge_in -= delta
		if _dodge_in <= 0.0:
			kart.drift_held = true
		return
	if _job != Job.ATTACK or _leap_wait > 0.0 or kart.wheels_on_ground < 3 or absf(kart.steer) > 0.28:
		return
	var gap := arena.ball.global_position - kart.global_position
	var flat := gap.slide(Vector3.UP)
	if flat.length() > LEAPS_FROM or flat.normalized().dot(-kart.global_basis.z) < 0.85:
		return
	var is_high := arena.ball.global_position.y > LEAPS_FOR_BALL_ABOVE
	if is_high and arena.ball.global_position.y < 5.5 or randf() < 0.03 * skill:
		kart.drift_held = true
		_leap_wait = randf_range(1.0, 2.5)
		if randf() < 0.6:
			_dodge_in = 0.16


func _use_item(delta: float) -> void:
	if _dummy.item == Item.Kind.NONE:
		_until_item = randf_range(1.5, 5.0)
		return
	_until_item -= delta
	if _until_item > 0.0:
		return
	_dummy.aims_back = false
	var ahead := arena.items.kart_in_sight(_dummy)
	var is_foe := ahead != null and ahead.driver != null and arena.game.team_of(ahead.driver) != _team()
	if is_foe or _until_item < -7.0:
		arena.items.use(_dummy, false)
		_until_item = 0.4


## On foot: settles the score, runs for a kart, or waves for one.
func _get_back_in(delta: float) -> void:
	_fight_left -= delta
	if is_instance_valid(_foe) and _fight_left > 0.0 and _foe.kart == null and _foe.global_position.distance_to(_dummy.global_position) < 12.0:
		_brawler.fight(_foe, delta)
		return
	_foe = null
	_dummy.pace = 1.35
	var best: Kart = null
	var nearest := RUNNING_DISTANCE
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var distance := kart.global_position.distance_to(_dummy.global_position)
		if kart.driver == null and distance < nearest and ArenaShell.is_inside(kart.global_position):
			best = kart
			nearest = distance
	if best:
		var way := (best.global_position - _dummy.global_position).slide(Vector3.UP)
		if nearest < Dummy.REACH * 0.8:
			_dummy.interact()
			if _dummy.state != Dummy.State.ON_FOOT:
				return
		_dummy.move_input = way.normalized()
		if _foot_time > 0.7 and _dummy.velocity.slide(Vector3.UP).length() < 1.0:
			_dummy.jump()
	if _foot_time > (SECONDS_BEFORE_CALLING if best else 1.5):
		_foot_time = 0.0
		arena.give_kart(_dummy)

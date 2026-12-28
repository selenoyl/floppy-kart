class_name GolferBrain
extends PatronBrain
## A member of the country club, or so they say. Plays the holes behind the Break
## Room with a ball of its own, takes the results badly, and takes it out on
## whoever gets in the way.

const NEAR_ENOUGH := 0.16
## They think about a shot for at least this long, and then stand there a bit.
const THINK_SECONDS := 1.4
const LINE_UP_SECONDS := Vector2(0.6, 1.7)
const TRIES := 14
## A step in their head is bigger than a real one.
const THOUGHT_STEP := 1.0 / 200.0
## How much of a shot is worked out each step.
const THOUGHTS_AT_ONCE := 45
const LONGEST_THOUGHT := 900
## They know where it should go. Getting it there is another matter.
const SHAKY_AIM := 0.075
const SHAKY_HANDS := 0.07
## After this many they pick it up and walk on.
const GIVES_UP_AFTER := 8
const SPARE_CLUB_AFTER := 3.0

enum Mood { FINE, HAPPY, FURIOUS }

var _golf: Golf
var _ball: Golf.Ball
var _number := 0
var _mood := Mood.FINE
var _mood_left := 0.0
var _until_hop := 0.0
var _without_club := 0.0
var _thought_for := 0.0
var _line_up := 0.0
var _hold_for := 0.0
var _stuck_for := 0.0
var _last_place := Vector3.ZERO
var _dodge := 1.0

## The shot they are thinking about, and the best so far.
var _try := GolfHole.Roll.new()
var _try_way := Vector2.ZERO
var _try_charge := 0.0
var _try_steps := 0
var _tries := 0
var _best := INF
var _best_way := Vector2.ZERO
var _best_charge := 0.0


func _ready() -> void:
	super()
	_golf = _level.get_node("Patio/Golf")
	_number = _dummy.get_index()
	_dummy.follows_aim = true
	_dummy.item = Item.Kind.CLUB
	_dummy.punched.connect(func(by: Dummy) -> void: get_tree().call_group("feats", "credit", by, "golfers"))


func _physics_process(delta: float) -> void:
	if _level.is_show:
		return
	if _ball == null and multiplayer.is_server():
		# Spread out, so that there is always somebody to see.
		_ball = _golf.join(_number, _number * 4)
	super(delta)
	if _foe and is_instance_valid(_foe):
		_dummy.aim = (_foe.torso.global_position - _dummy.torso.global_position).normalized()


## They hold on to the club.
func _calm_down() -> void:
	_foe = null
	_calm_for = 0.0
	_walked_for = 0.0
	_dummy.is_angry = false
	_dummy.swing_held = false
	_forget()


func _forget() -> void:
	_tries = 0
	_best = INF
	_try_steps = 0
	_thought_for = 0.0
	_stuck_for = 0.0
	_hold_for = 0.0
	_line_up = randf_range(LINE_UP_SECONDS.x, LINE_UP_SECONDS.y)


#region What they think of it

func see_ball_hit(by: Dummy) -> void:
	if by != _dummy and _foe == null and by.state != Dummy.State.DRIVING:
		_level.items.happen(Items.Event.SHOUT, _dummy.torso.global_position + Vector3.UP * 0.8)
		_start_on(by)


func see_result(strokes: int, par: int) -> void:
	_feel(Mood.HAPPY if strokes <= par else Mood.FURIOUS if strokes > par + 1 else Mood.FINE)


func see_splash() -> void:
	_feel(Mood.FURIOUS)


func _feel(mood: Mood) -> void:
	_mood = mood
	_mood_left = [0.4, 1.9, 2.4][mood]
	_until_hop = 0.25
	if mood == Mood.FURIOUS:
		_level.items.happen(Items.Event.SHOUT, _dummy.torso.global_position + Vector3.UP * 0.8)


## Hops and turns for joy, or stamps about and throws the club away.
func _show_feelings(delta: float) -> void:
	_mood_left -= delta
	_until_hop -= delta
	_dummy.is_angry = _mood == Mood.FURIOUS and _mood_left > 0.0
	var turn := 7.0 if _mood == Mood.HAPPY else 2.5 * signf(sin(_mood_left * 9.0))
	if _mood != Mood.FINE:
		_dummy.aim = _dummy.aim.rotated(Vector3.UP, turn * delta)
	if _until_hop <= 0.0 and _mood != Mood.FINE:
		_until_hop = 0.62 if _mood == Mood.HAPPY else 0.45
		if _mood == Mood.HAPPY:
			_dummy.jump()
		elif _dummy.is_on_floor():
			_dummy.velocity.y = 2.6
			if _dummy.item == Item.Kind.CLUB and randf() < 0.3:
				_level.items.drop(_dummy)

#endregion

func _go_and_sit(delta: float) -> void:
	_dummy.pace = 0.5
	if _dummy.item != Item.Kind.CLUB:
		# There is always another in the bag.
		_without_club += delta
		if _without_club > SPARE_CLUB_AFTER and _dummy.fists.mode == Fists.Mode.IDLE:
			if _dummy.item != Item.Kind.NONE:
				_level.items.drop(_dummy)
			_dummy.item = Item.Kind.CLUB
	else:
		_without_club = 0.0
	if _mood_left > 0.0:
		_show_feelings(delta)
		return
	if _ball == null:
		return
	if _dummy.fists.mode != Fists.Mode.IDLE:
		_swing()
		return
	if not _ball.is_still():
		_watch_ball()
		return
	if _ball.strokes >= GIVES_UP_AFTER:
		_feel(Mood.FURIOUS)
		_golf.pick_up(_ball)
		_forget()
		return
	_think()
	var goal := _spot()
	var gap := (Patio.by_the_door(_dummy.global_position, goal) - _dummy.global_position).slide(Vector3.UP)
	# Next to a bumper is good enough too.
	var is_by_it := _stuck_for > 0.5 and Vector2(_dummy.global_position.x, _dummy.global_position.z).distance_to(_ball.place) < Golf.REACH * 0.8
	if not is_by_it and (gap.length() > NEAR_ENOUGH and _thought_for == 0.0 or gap.length() > Golf.REACH * 0.6):
		_walk_to(goal, gap, delta)
		return
	_line_up_shot(delta)


## Beside the ball, with the left side to where it should go.
func _spot() -> Vector3:
	var way := _best_way if _best_way else _golf.holes[_ball.hole].away
	var spot := _ball.place - way.rotated(PI / 2.0) * Golf.STANCE
	if _ball.hole == Patio.POND_HOLE and Patio.POND.has_point(spot):
		# From behind it instead, or they would get wet feet.
		spot = _ball.place - way * Golf.STANCE
	return Vector3(spot.x, _dummy.global_position.y, spot.y)


func _walk_to(goal: Vector3, gap: Vector3, delta: float) -> void:
	_walked_for += delta
	_stuck_for = _stuck_for + delta if _dummy.global_position.distance_to(_last_place) < 0.9 * delta else maxf(_stuck_for - delta, 0.0)
	_last_place = _dummy.global_position
	if _walked_for > SECONDS_BEFORE_SKIPPING_THE_WALK * 2.5:
		_walked_for = 0.0
		_dummy.place_at(goal + Vector3.UP * 0.5, _dummy.global_rotation.y)
		return
	var way := _golf_way_round(gap)
	if _stuck_for > 0.5:
		way = way.rotated(Vector3.UP, 1.3 * _dodge)
		if _stuck_for > 1.4:
			_stuck_for = 0.0
			_dodge = -_dodge
	_dummy.move_input = way * clampf(gap.length() * 1.6, 0.25, 1.0)
	_dummy.aim = way


## Turns aside for what is in the way.
func _golf_way_round(gap: Vector3) -> Vector3:
	var way := gap.normalized()
	var here := Vector2(_dummy.global_position.x, _dummy.global_position.z)
	var there := here + Vector2(gap.x, gap.z)
	for thing: Vector3 in Patio.IN_THE_WAY:
		var middle := Vector2(thing.x, thing.y)
		if there.distance_to(middle) < thing.z:
			continue
		var to := middle - here
		var flat := Vector2(way.x, way.z)
		var along := to.dot(flat)
		var aside := flat.cross(to)
		if along > 0.0 and along < minf(gap.length(), thing.z + 2.0) and absf(aside) < thing.z:
			var side := -1.0 if aside > 0.0 else 1.0
			var tangent := to.normalized().rotated(side * acos(clampf(1.0 - (thing.z + 0.4) / maxf(to.length(), thing.z + 0.4), 0.0, 1.0)))
			way = Vector3(tangent.x, 0, tangent.y)
	return way


func _line_up_shot(delta: float) -> void:
	_walked_for = 0.0
	_thought_for += delta
	_dummy.aim = _aim()
	# Close enough to turn sideways before the swing already.
	if _tries < TRIES or _thought_for < THINK_SECONDS + _line_up or _dummy.item != Item.Kind.CLUB:
		return
	if not _golf.can_putt(_dummy, _ball):
		if _thought_for > THINK_SECONDS + _line_up + 2.0:
			_forget()
		return
	var charge := clampf(_best_charge + randfn(0.0, SHAKY_HANDS), 0.0, 1.0)
	_best_way = _best_way.rotated(randfn(0.0, SHAKY_AIM))
	_hold_for = lerpf(Fists.CHARGE_AFTER, Fists.PUTT_FULL_AFTER, charge)
	_dummy.swing_held = true
	_dummy.fists.wind_up()


func _aim() -> Vector3:
	var way := _best_way if _best_way else _golf.holes[_ball.hole].away
	return Vector3(way.x, -0.35, way.y).normalized()


func _swing() -> void:
	_dummy.aim = _aim()
	if _dummy.fists.mode == Fists.Mode.WINDING:
		_dummy.swing_held = _dummy.fists.time < _hold_for
	elif _tries:
		_forget()


func _watch_ball() -> void:
	var gap := _golf.world_place(_ball) - _dummy.torso.global_position
	_dummy.aim = gap.normalized()
	_best_way = Vector2.ZERO


## Rolls a ball through its head, a little each step, and keeps the best idea.
func _think() -> void:
	if _tries >= TRIES:
		return
	var hole := _golf.holes[_ball.hole]
	if _try_steps == 0:
		var goal := hole.next_goal(_ball.place)
		# Straight there first, then a bit of everything.
		var wide := 0.0 if _tries == 0 else 0.12 if _tries < TRIES / 2 else 0.7
		_try_way = _ball.place.direction_to(goal).rotated(randf_range(-wide, wide))
		if _best < 1.0 and _tries >= TRIES / 2:
			_try_way = _best_way.rotated(randf_range(-0.06, 0.06))
		_try_charge = clampf(_ball.place.distance_to(goal) * 0.05 + randf_range(0.08, 0.36), 0.0, 1.0)
		if hole.loop and goal == hole.path[1]:
			# It takes some to get round.
			_try_charge = randf_range(0.46, 0.68)
		_try.set_off(_ball.place, _try_way * Golf.speed_of(_try_charge), Golf.lift_of(_try_charge), hole.height(_ball.place))
	for i in THOUGHTS_AT_ONCE:
		_try_steps += 1
		# Nobody can plan for a windmill.
		var fate := hole.roll(_try, THOUGHT_STEP, 0.8)
		if fate == GolfHole.Fate.ROLLS and _try_steps < LONGEST_THOUGHT:
			continue
		var score := hole.to_go(_try.place) if fate != GolfHole.Fate.SINKS else 0.0
		if fate == GolfHole.Fate.LEAVES:
			score = 50.0
		if score < _best:
			_best = score
			_best_way = _try_way
			_best_charge = _try_charge
		_tries += 1
		_try_steps = 0
		return

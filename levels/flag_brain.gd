class_name FlagBrain
extends Node
## Fights for the flags with the dummy above it. Picks one to take or hold, gets
## there on foot or by road, and shoots what it can see on the way. Some are a lot
## better at it than others. Each kind of map adds what is special there.

const SECONDS_BETWEEN_PLANS := 0.7
const SECONDS_BETWEEN_LOOKS := 0.25
const SIGHT := 75.0
## They only see what is in front of them, this far to each side in radians.
const LOOKS_ASIDE := 1.15
## Closer than this they hear people anywhere, and shots from this far.
const HEARS_STEPS := 7.0
const HEARS_SHOTS := 55.0
## Seconds in plain sight until someone is noticed: close by, and at the end of
## what they can see. Being down low makes it longer, and shooting shorter.
const SPOTS_IN := Vector2(0.25, 1.8)
const CROUCHED_IS_HARDER := 2.4
## Out of sight, they are kept in mind for this long.
const FORGETS_AFTER := 3.5
## Bushes hide people from robots that are further away than this.
const SEES_THROUGH_LEAVES := 9.0
const SHOOTS_FROM := Vector2(38.0, 60.0)
const HOLDS_AT := Vector2(8.0, 19.0)
const HOLDS_FOR := 3.0
const ENOUGH_OF_GUNS := 40.0
const GUARDS_FOR := 25.0
## How many go round the back rather than to where everybody is.
const RAID_CHANCE := 0.3
## How good each one is, dealt out at random. 0 is hopeless and 1 rarely misses.
const SKILLS: Array[float] = [0.0, 0.2, 0.3, 0.3, 0.5, 0.5, 0.7, 0.85, 1.0]
## How far off the first shots at someone are, in radians, and the later ones.
## For the worst and for the best.
const ERROR := [Vector2(0.12, 0.06), Vector2(0.05, 0.012)]
const SETTLES_IN := [2.2, 0.8]
const NOTICES_IN := [Vector2(0.5, 1.1), Vector2(0.1, 0.25)]
const LOOKS_ABOUT := 0.9
const BURST := Vector2(0.45, 1.0)
const REST := Vector2(0.7, 1.7)
const FAR_ENOUGH := 1.3
## Closer than this to a flag, they are there.
const AT_POST := 9.0
const DRIVES_FROM := 26.0
const WORTH_A_DRIVE := 70.0
const DRIVE_CHANCE := 0.6
const GETS_OUT_AT := 18.0
const SECONDS_STUCK := 0.9
const THINKS_AGAIN := Vector2(9.0, 16.0)
const TOSS_RANGE := Vector2(8.0, 19.0)
const ROCKET_RANGE := Vector2(9.0, 45.0)
## Below this much health, the clever ones look for cover.
const HIDES_BELOW := 0.4
## Whoever holds a flag may do so from the closest trench, so many of them at
## each flag and for so long.
const DIGS_IN := Vector2(0.45, 0.8)
const DUG_IN_AT_ONCE := 2
const DIGS_IN_FOR := Vector2(22.0, 45.0)
const TRENCH_OF_FLAG := 56.0
## In a fight, a trench this close is better than none.
const DIVES_IN_FROM := 17.0
const DIVES_IN_FOR := Vector2(9.0, 17.0)
## If it's not there by then, something is in the way.
const SECONDS_TO_GET_IN := 24.0
const DIVES_IN := Vector2(0.12, 0.6)
## Down behind the bags and up again, with nobody there.
const DUCKS_FOR := Vector2(1.2, 2.6)
const PEEKS_FOR := Vector2(3.5, 8.0)
const WATCHES_THE_SEA := 0.8
## The sly ones bury a mine now and then, by a flag of theirs or in the road.
const BURIES := 0.25
const BURIES_EVERY := Vector2(25.0, 70.0)
const BURIES_FOR := 2.2
const MINES_APART := 11.0
const MINES_BY_FLAG := Vector2(4.0, 24.0)

var battle: Battle
## How close to a turn of the road wheels go before they take it.
var turns_at := 7.0
## See SKILLS.
var skill: float = SKILLS.pick_random()
var _way := PackedVector2Array()
var _next := 0
var _goal := Vector3.INF
## The flag it is after.
var _post := -1
## Goes for a flag behind the others' backs this time.
var _is_raiding := false
## How long it has been at a flag with nothing going on.
var _guarded_for := 0.0
## Seconds sat in something that is on fire.
var _fire_for := 0.0
var _until_rethink := 0.0
var _until_plan := 0.0
var _until_look := 0.0
var _foe: Dummy
var _seen_for := 0.0
## How sure it is that each of the others is there. From 1 on, it is.
var _spotted := {}
## Where it last saw the one it was after, and how long ago.
var _last_seen := Vector3.INF
var _unseen_for := INF
var _miss := Vector2.ZERO
var _until_burst := 0.0
var _until_special := randf_range(4.0, 9.0)
var _special_for := 0.0
var _side := 1.0
var _strafe := 0.0
var _slow := 0.0
var _dodge := 0.0
var _ride: Kart
var _was_out := true
var _reverse := 0.0
var _jams := 0
var _road := PackedVector2Array()
var _idle := 0.0
var _no_guns_until := 0
var _wobbles := randf() * TAU
var _clock := 0.0
## Its place in a trench, and how much longer it stays there.
var dugout: IslandTrenches.Spot
var _digs_left := 0.0
var _digs_since := 0.0
## Whether that is to hold a flag, and whether it has thought of that already.
var _is_on_guard := false
var _has_considered := false
## Down for this long, or up for this long if it is less than 0.
var _ducks := 0.0
## Something that takes a while, with a goal and run(delta). See BridgeJob.
var job: RefCounted
## Until it thinks of burying a mine, and how much longer it is at it.
var _until_mine := randf_range(8.0, 50.0)
var _buries_left := 0.0

@onready var _dummy: Dummy = get_parent()


func _ready() -> void:
	_until_plan = randf() * SECONDS_BETWEEN_PLANS
	_until_look = randf() * SECONDS_BETWEEN_LOOKS


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.swing_held = false
	_dummy.grab_held = false
	_dummy.follows_aim = false
	_dummy.crouch_held = false
	var game := battle.game
	var me := game.player_of(_dummy)
	if me == null or not game.is_on() or me.back_in >= 0.0:
		_was_out = true
		if _dummy.state == Dummy.State.DRIVING:
			_dummy.kart.release_controls()
		return
	if _was_out:
		_was_out = false
		_set_out(me)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = SECONDS_BETWEEN_LOOKS
		_look_for_foes(me)
	_until_rethink -= delta
	if _until_rethink <= 0.0:
		_until_rethink = randf_range(THINKS_AGAIN.x, THINKS_AGAIN.y)
		_choose_post(me)
	_until_plan -= delta
	match _dummy.state:
		Dummy.State.ON_FOOT:
			if _until_plan <= 0.0:
				_until_plan = SECONDS_BETWEEN_PLANS
				_plan(me)
			_walk(me, delta)
			if _dummy.item != Item.Kind.NONE and not Weapon.is_gun(_dummy.item):
				# Found on the way. It has no idea what to do with it.
				_take_gun()
			if job and not job.run(delta):
				job = null
				_goal = Vector3.INF
			if job == null and not _bury(me, delta):
				_shoot(delta)
				_keep_down(me, delta)
		Dummy.State.DRIVING:
			_leave_trench()
			job = null
			if _dummy.kart.is_burning():
				_fire_for += delta
				if _fire_for > lerpf(3.0, 0.4, skill):
					_get_out()
					return
			else:
				_fire_for = 0.0
			# It may have got out just now. The released game crashes if it goes on
			# as if it hadn't.
			if _runs_something_else(me, delta) or _dummy.kart == null:
				return
			if not _dummy.kart.stats.is_fixed:
				if _dummy.spot:
					_ride_along(me, delta)
				else:
					_drive(me, delta)
			if _dummy.kart:
				_shoot(delta)


## A new life, and maybe another flag.
func _set_out(me: FlagMatch.Player) -> void:
	_goal = Vector3.INF
	_way.clear()
	_foe = null
	_spotted.clear()
	_last_seen = Vector3.INF
	_ride = null
	_jams = 0
	_road.clear()
	_post = -1
	_until_rethink = 0.0
	_leave_trench()
	job = null
	_buries_left = 0.0


## Back to what it came with.
func _take_gun() -> void:
	battle.items.switch_to(_dummy, FlagMatch.ROLES[battle.game.player_of(_dummy).role][0])


#region What is different on each map

## Crews of things that have a brain function of their own. Returns whether that
## was all for now.
func _runs_something_else(_me: FlagMatch.Player, _delta: float) -> bool:
	return false


## Whatever can be done in passing.
func _look_around(_me: FlagMatch.Player) -> void:
	pass


## Something more important than the flags.
func _has_other_plans(_me: FlagMatch.Player) -> bool:
	return false


## A gunner without anyone to shoot at. Returns whether there is something else.
func _shoots_something_else(_delta: float) -> bool:
	return false


## A place to hold out that is free: this close, by that flag if it matters, and
## not right next to the one it hides from.
func _find_dugout(_reach: float, _which: int, _from := Vector3.INF) -> IslandTrenches.Spot:
	return null


## The way there on wheels.
func _road_to(from: Vector3, post: FlagMatch.Post) -> PackedVector2Array:
	return battle.map.way(from, post.at)

#endregion
#region Where to go

func choose_role() -> int:
	return [0, 0, 1, 2].pick_random()


## The better ones have been to the armory, for landmines.
func kit() -> int:
	return Arsenal.with(0, Item.Kind.MINE, Arsenal.Track.MAGAZINE, 2 if skill >= 0.85 else 1 if skill >= 0.5 else 0)


## Close to the flag they would want next. The hopeless ones just pick one.
func choose_start(me: FlagMatch.Player, starts: Array) -> int:
	_is_raiding = randf() < RAID_CHANCE and battle.game.posts.any(func(post: FlagMatch.Post) -> bool: return post.holder == me.team)
	if _is_raiding:
		return FlagMatch.SHIP
	if randf() > 0.4 + skill * 0.6:
		return starts.pick_random()
	var best: int = starts[0]
	var most := -INF
	for where: int in starts:
		var at := battle.home_of(me.team) if where == FlagMatch.SHIP else battle.game.posts[where].at
		var worth := randf() * 0.25
		for post in battle.game.posts:
			worth = maxf(worth, _need(me, post) - at.distance_to(post.at) / 260.0 + randf() * 0.2)
		if worth > most:
			most = worth
			best = where
	return best


## How far a flag is from the nearest one that is theirs, from 0 to 1.
func _behind_the_lines(me: FlagMatch.Player, post: FlagMatch.Post) -> float:
	if post.holder == me.team:
		return 0.0
	var nearest := INF
	for other in battle.game.posts:
		if other.holder == me.team:
			nearest = minf(nearest, other.at.distance_to(post.at))
	return clampf(nearest / 300.0, 0.0, 1.0) if nearest < INF else 0.0


## How much a flag needs someone.
func _need(me: FlagMatch.Player, post: FlagMatch.Post) -> float:
	if post.holder != me.team:
		return 1.0 if post.holder >= 0 else 1.15
	if post.there[1 - me.team] > 0:
		return 1.25
	# Safe, so someone may keep an eye on it, but not all day.
	return 0.35 if _guarded_for < GUARDS_FOR else -0.6


func _choose_post(me: FlagMatch.Player) -> void:
	if dugout and _is_on_guard or job:
		return
	var game := battle.game
	var going: Array[int] = [0, 0, 0, 0, 0]
	for there in game.players:
		var brain: FlagBrain = there.dummy.get_node_or_null("Brain") if is_instance_valid(there.dummy) else null
		if brain and brain != self and there.team == me.team and there.back_in < 0.0 and brain._post >= 0:
			going[brain._post] += 1
	var best := 0
	var most := -INF
	for post in game.posts:
		var far := _dummy.global_position.distance_to(post.at)
		var worth := _need(me, post) - far / 220.0 - going[post.which] * lerpf(0.05, 0.16, skill) + randf() * lerpf(0.6, 0.15, skill)
		if _is_raiding:
			worth += _behind_the_lines(me, post) * 1.6 + far / 300.0
		if post.which == _post:
			# Not back and forth.
			worth += 0.25
		if worth > most:
			most = worth
			best = post.which
	if best != _post:
		_has_considered = false
		_post = best
		_road.clear()
		_find_ride()


func _find_ride() -> void:
	_ride = null
	if _dummy.kart or randf() > DRIVE_CHANCE or battle.game.posts[_post].at.distance_to(_dummy.global_position) < WORTH_A_DRIVE:
		return
	var best := DRIVES_FROM
	for kart: Kart in battle._karts:
		var gap := kart.global_position.distance_to(_dummy.global_position)
		if kart.place_for(_dummy) >= 0 and gap < best and not kart.is_tipped() and not _is_wanted(kart):
			best = gap
			_ride = kart


## Whether all of its places are spoken for.
func _is_wanted(kart: Kart) -> bool:
	var places := 1 + (kart.riders.size() if kart.stats.floats or kart.driver else 0)
	return kart.everyone().size() + _headed_for(kart) >= places


## How many others are on their way to it.
func _headed_for(kart: Kart) -> int:
	var count := 0
	for there in battle.game.players:
		var brain: FlagBrain = there.dummy.get_node_or_null("Brain") if is_instance_valid(there.dummy) else null
		if brain and brain != self and brain._ride == kart and there.back_in < 0.0:
			count += 1
	return count


## Gets off where it is time to fight, and takes the wheel if nobody has it.
func _ride_along(_me: FlagMatch.Player, delta: float) -> void:
	_ride = null
	var kart := _dummy.kart
	if kart.driver == null:
		_idle += delta
		if _idle > 0.6:
			_idle = 0.0
			if kart.stats.floats and not kart.is_in_sand:
				_dummy.get_in(kart)
			else:
				_jump_off()
		return
	_idle = 0.0
	var is_there := kart.is_in_sand if kart.stats.floats else battle.game.posts[_post].at.distance_to(kart.global_position) < GETS_OUT_AT
	if is_there and kart.linear_velocity.length() < 5.0:
		_jump_off()


## Not to the wheel, which is what getting out does when nobody has it.
func _jump_off() -> void:
	_goal = Vector3.INF
	_way.clear()
	_dummy.climb_out()


func _plan(me: FlagMatch.Player) -> void:
	var here := _dummy.global_position
	_look_around(me)
	if _ride:
		if _ride.place_for(_dummy) < 0 or _ride.global_position.distance_to(here) > 95.0:
			_ride = null
		elif _dummy.nearest_kart() == _ride:
			_dummy.interact()
			return
		else:
			_go_to(_ride.global_position)
			return
	if _has_other_plans(me):
		return
	var post := battle.game.posts[_post]
	var is_quiet := post.holder == me.team and post.there[1 - me.team] == 0 and here.distance_to(post.at) < AT_POST * 1.5
	if _use_trench(me, post, is_quiet):
		return
	_guarded_for = _guarded_for + SECONDS_BETWEEN_PLANS if is_quiet else maxf(_guarded_for - SECONDS_BETWEEN_PLANS * 0.4, 0.0)
	if post.holder == me.team and post.there[1 - me.team] == 0 and absf(post.raised) == 1.0 and here.distance_to(post.at) < AT_POST and _until_rethink > 3.0 and skill > 0.4:
		# Done here, so where next.
		_until_rethink = randf_range(0.5, 3.0)
	if _foe and skill >= 0.5 and me.health < HIDES_BELOW and here.distance_to(post.at) > 3.0:
		var away := (here - _foe.global_position).slide(Vector3.UP).normalized() * 11.0
		_go_to(here + away.rotated(Vector3.UP, 0.7 * _side))
		return
	if here.distance_to(post.at) < AT_POST:
		# Stays within reach of the flag, but not on the spot.
		if _goal == Vector3.INF or here.distance_to(_goal) < 2.5 or _goal.distance_to(post.at) > AT_POST:
			var turn := randf() * TAU
			_go_to(battle.map.free_near(post.at + Vector3(cos(turn), 0, sin(turn)) * randf_range(3.0, AT_POST - 1.0)))
		return
	_go_to(post.at)


func _go_to(place: Vector3) -> void:
	if _goal != Vector3.INF and _goal.distance_to(place) < 1.5 and _next < _way.size():
		return
	_goal = place
	_way = battle.map.way(_dummy.global_position, place)
	_next = 0


func _walk(_me: FlagMatch.Player, delta: float) -> void:
	var here := Vector2(_dummy.global_position.x, _dummy.global_position.z)
	while _next < _way.size() and _way[_next].distance_to(here) < (0.6 if dugout else FAR_ENOUGH):
		_next += 1
	var way := Vector2.ZERO
	if _next < _way.size():
		way = (_way[_next] - here).normalized()
	elif _goal != Vector3.INF:
		var left := Vector2(_goal.x, _goal.z) - here
		if left.length() > 0.7:
			way = left.normalized()
	if _is_dug_in():
		# Right there, and no further.
		var left := Vector2(dugout.at.x, dugout.at.z) - here
		way = left / 0.6 if left.length() > 0.25 else Vector2.ZERO
	# In a fight they hold their ground, but not when there is a flag to take.
	elif _foe and dugout == null and job == null and _seen_for < HOLDS_FOR and _post >= 0 and not _dummy.is_afloat():
		var gap := _foe.global_position - _dummy.global_position
		if gap.length() < HOLDS_AT.y:
			_strafe -= delta
			if _strafe <= 0.0:
				_strafe = randf_range(0.5, 1.4)
				_side = -_side
			var to := Vector2(gap.x, gap.z).normalized()
			way = to.orthogonal() * _side * lerpf(0.3, 1.0, skill) - to * (0.6 if gap.length() < HOLDS_AT.x else 0.0)
			if not battle.map.is_free(_dummy.global_position + Vector3(way.x, 0, way.y) * 2.5):
				way = to * 0.5
	_dodge -= delta
	if _dodge > 0.0:
		way = way.rotated(1.1 * _side)
	_dummy.move_input = Vector3(way.x, 0, way.y)
	if way.length() > 0.5 and _dummy.velocity.slide(Vector3.UP).length() < 0.8:
		_slow += delta
		if _slow > SECONDS_STUCK:
			_slow = 0.0
			_dodge = 0.5
			_side = -_side
			_way.clear()
			_goal = Vector3.INF
			_dummy.jump()
	else:
		_slow = 0.0


## By road, until the flag is close.
func _drive(_me: FlagMatch.Player, delta: float) -> void:
	var kart := _dummy.kart
	_ride = null
	var post := battle.game.posts[_post]
	if _road.is_empty():
		_road = _road_to(kart.global_position, post)
		_next = 0
	var here := Vector2(kart.global_position.x, kart.global_position.z)
	while _next < _road.size() - 1 and _road[_next].distance_to(here) < turns_at:
		_next += 1
	var way := _road[_next] - here
	var angle := (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(Vector3(way.x, 0, way.y), Vector3.UP)
	kart.steer = clampf(angle * 2.2, -1.0, 1.0)
	kart.throttle = lerpf(0.75, 1.0, skill) if absf(angle) < 0.6 else 0.5
	if _reverse > 0.0:
		_reverse -= delta
		kart.throttle = -0.8
		kart.steer = -kart.steer
	elif kart.linear_velocity.length() < 1.2 and _dummy._state_time > 1.5:
		_slow += delta
		if _slow > SECONDS_STUCK:
			_slow = 0.0
			_reverse = 0.9
			_jams += 1
	else:
		_slow = 0.0
	if kart.global_position.distance_to(post.at) < GETS_OUT_AT:
		kart.throttle = -0.6 if kart.forward_speed() > 3.0 else 0.0
		# Tanks stay a while.
		if absf(kart.forward_speed()) < 4.0 and (kart.barrel == null or _dummy._state_time > 45.0 or not _foe and randf() < delta * 0.2):
			_get_out()
	elif kart.is_tipped() or _jams > 3:
		_get_out()


func _get_out() -> void:
	_road.clear()
	_jams = 0
	_goal = Vector3.INF
	_way.clear()
	_idle = 0.0
	if _dummy.kart and _dummy.kart.stats.is_fixed:
		_no_guns_until = Time.get_ticks_msec() + int(ENOUGH_OF_GUNS * 1000.0)
	_dummy.climb_out()

#endregion
#region Holding out

func _is_dug_in() -> bool:
	return dugout != null and Vector2(dugout.at.x, dugout.at.z).distance_to(Vector2(_dummy.global_position.x, _dummy.global_position.z)) < 0.9 and absf(_dummy.global_position.y - dugout.at.y) < 0.7


func _leave_trench() -> void:
	dugout = null
	_is_on_guard = false
	_digs_since = 0.0
	_ducks = 0.0


## Goes to one, stays in it, or leaves it. Returns whether that is all for now.
func _use_trench(me: FlagMatch.Player, post: FlagMatch.Post, is_quiet: bool) -> bool:
	if dugout:
		_digs_since += SECONDS_BETWEEN_PLANS
		if _is_dug_in():
			_digs_left -= SECONDS_BETWEEN_PLANS
		elif _digs_since > SECONDS_TO_GET_IN:
			_digs_left = 0.0
		var is_needed := post.holder != me.team or post.there[1 - me.team] > 0 and _foe == null
		if _digs_left <= 0.0 or (is_needed and _is_on_guard) or not _is_on_guard and _unseen_for > 7.0 and me.health >= HIDES_BELOW:
			_leave_trench()
			_until_rethink = minf(_until_rethink, 0.5)
			return false
		_go_to(dugout.at)
		return true
	if is_quiet and absf(post.raised) == 1.0 and not _has_considered:
		# This one is safe. Keeping it that way is worth something too.
		_has_considered = true
		if randf() < lerpf(DIGS_IN.x, DIGS_IN.y, skill) and _dug_in_at(me, _post) < DUG_IN_AT_ONCE:
			dugout = _find_dugout(TRENCH_OF_FLAG, _post)
			_digs_left = randf_range(DIGS_IN_FOR.x, DIGS_IN_FOR.y)
			_is_on_guard = dugout != null
	elif _foe and _dummy.global_position.distance_to(post.at) > AT_POST:
		var is_hurt := me.health < HIDES_BELOW
		if is_hurt and skill > 0.3 or randf() < lerpf(DIVES_IN.x, DIVES_IN.y, skill):
			dugout = _find_dugout(DIVES_IN_FROM, -1, _foe.global_position)
			_digs_left = randf_range(DIVES_IN_FOR.x, DIVES_IN_FOR.y)
	if dugout:
		_go_to(dugout.at)
	return dugout != null


## How many on its team hold that flag from the trench.
func _dug_in_at(me: FlagMatch.Player, which: int) -> int:
	return battle.game.players.filter(func(there: FlagMatch.Player) -> bool:
		var brain: FlagBrain = there.dummy.get_node_or_null("Brain") if is_instance_valid(there.dummy) else null
		return brain and brain != self and there.team == me.team and there.back_in < 0.0 and brain._is_on_guard and brain._post == which).size()


## In a trench: down behind the bags while there is nothing to shoot with or at,
## and up again for a look.
func _keep_down(me: FlagMatch.Player, delta: float) -> void:
	if not _is_dug_in():
		return
	_ducks -= delta
	if _foe == null and _unseen_for > FORGETS_AFTER and _ducks < -randf_range(PEEKS_FOR.x, PEEKS_FOR.y):
		_ducks = randf_range(DUCKS_FOR.x, DUCKS_FOR.y)
	var is_hurt := me.health < HIDES_BELOW and me.since_hurt < 6.0
	_dummy.crouch_held = _ducks > 0.0 or _dummy.is_loading and skill > 0.2 or is_hurt and skill > 0.4


## Stops for a moment to bury a mine, where the others are likely to come by.
## Returns whether it is busy with that.
func _bury(me: FlagMatch.Player, delta: float) -> bool:
	_until_mine -= delta
	if _buries_left <= 0.0:
		if _dummy.item == Item.Kind.MINE:
			_take_gun()
		if _until_mine > 0.0 or skill < BURIES or _foe or _unseen_for < 5.0 or _is_dug_in():
			return false
		_until_mine = 1.5
		if not battle.items.has(_dummy, Item.Kind.MINE) or not _is_good_for_mine(me) or not battle.mines.place_for(_dummy).is_finite():
			return false
		_buries_left = BURIES_FOR
	_buries_left -= delta
	_dummy.move_input = Vector3.ZERO
	_dummy.crouch_held = true
	_dummy.follows_aim = true
	_dummy.aim = (-_dummy.global_basis.z * 0.7 + Vector3.DOWN).normalized()
	if _foe:
		_buries_left = 0.0
	elif battle.items.switch_to(_dummy, Item.Kind.MINE) and _buries_left < BURIES_FOR - 0.9:
		var here := battle.mines.all.size()
		battle.items.use(_dummy)
		if battle.mines.all.size() > here or _buries_left < 0.4:
			_buries_left = 0.0
			_until_mine = randf_range(BURIES_EVERY.x, BURIES_EVERY.y) * lerpf(1.5, 0.8, skill)
	return true


func _is_good_for_mine(me: FlagMatch.Player) -> bool:
	var at := _dummy.global_position
	if battle.mines.near(at, me.team, MINES_APART) > 0:
		return false
	for post in battle.game.posts:
		var far := Vector2(at.x - post.at.x, at.z - post.at.z).length()
		if far < MINES_BY_FLAG.y:
			return post.holder == me.team and far > MINES_BY_FLAG.x
	return battle.is_road(at.x, at.z)

#endregion
#region Shooting

func _look_for_foes(me: FlagMatch.Player) -> void:
	var best: Dummy = null
	var closest := SIGHT
	var eye := _dummy.torso.global_position + Vector3.UP * 0.6
	for there in battle.game.players:
		if there.team == me.team or there.back_in >= 0.0 or there.dummy == null or there.dummy.state == Dummy.State.LIMP:
			continue
		var gap := there.dummy.torso.global_position.distance_to(eye)
		if not _spots(me, there, eye, gap):
			continue
		if there.health < 0.5:
			gap *= lerpf(1.0, 0.7, skill)
		if there.dummy == _foe:
			gap *= 0.75
		if gap < closest:
			closest = gap
			best = there.dummy
	if best:
		_last_seen = best.global_position
		_unseen_for = 0.0
	else:
		_unseen_for += SECONDS_BETWEEN_LOOKS
	if best != _foe:
		_foe = best
		_seen_for = 0.0
		var notices: Vector2 = NOTICES_IN[0].lerp(NOTICES_IN[1], skill)
		_until_burst = randf_range(notices.x, notices.y)


## Takes a good look at one of the others. Returns whether it can see them and
## knows it. That takes a moment, and longer the further away and the lower down
## they are.
func _spots(me: FlagMatch.Player, there: FlagMatch.Player, eye: Vector3, gap: float) -> bool:
	var them := there.dummy
	var knows: float = _spotted.get(them, 0.0)
	var has_fired := Engine.get_physics_frames() - them.fired_in < 40
	var is_low := them.is_crouching()
	var sight := SIGHT * (0.65 if is_low and not has_fired else 1.0)
	var way := them.torso.global_position - eye
	var is_ahead := absf(angle_difference(atan2(-way.x, -way.z), _looks_at())) < LOOKS_ASIDE
	var is_heard := gap < HEARS_STEPS and not is_low or has_fired and gap < HEARS_SHOTS
	if me.hit_by == there and me.since_hurt < 1.0:
		# Now it knows where they are.
		is_heard = true
		knows = maxf(knows, 0.7)
	if gap > sight or not (is_ahead or is_heard or knows >= 1.0) or not _can_see(eye, them):
		_spotted[them] = maxf(knows - SECONDS_BETWEEN_LOOKS / FORGETS_AFTER, 0.0)
		return false
	var seconds := lerpf(SPOTS_IN.x, SPOTS_IN.y, clampf(gap / SIGHT, 0.0, 1.0)) * lerpf(1.4, 0.6, skill)
	if has_fired:
		seconds *= 0.35
	elif is_low:
		seconds *= CROUCHED_IS_HARDER
	elif them.velocity.length() < 1.0 and them.kart == null:
		seconds *= 1.4
	_spotted[them] = minf(knows + SECONDS_BETWEEN_LOOKS / seconds, 1.5)
	return _spotted[them] >= 1.0


## Which way its eyes point.
func _looks_at() -> float:
	if _dummy.follows_aim and _dummy.aim.length() > 0.1:
		return atan2(-_dummy.aim.x, -_dummy.aim.z)
	return _dummy.kart.global_rotation.y if _dummy.kart else _dummy.global_rotation.y


func _can_see(eye: Vector3, them: Dummy) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eye, them.torso.global_position + Vector3.UP * 0.3, Dummy.WORLD if eye.distance_to(them.torso.global_position) < SEES_THROUGH_LEAVES else Dummy.WORLD | IslandShell.LEAVES)
	return battle.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _shoot(delta: float) -> void:
	var is_gunner := Items.has_turret(_dummy)
	if (_foe == null or not is_instance_valid(_foe)) and not is_gunner:
		battle.items.top_up(_dummy)
	if _foe == null or not is_instance_valid(_foe) or not is_gunner and not Weapon.is_gun(_dummy.item):
		if not is_gunner or not _shoots_something_else(delta):
			_look_about(delta)
		return
	_seen_for += delta
	_until_burst -= delta
	_dummy.follows_aim = true
	var gap := Aiming.middle_of(_foe) - Aiming.eye(_dummy)
	if not is_gunner and (_use_special(gap.length(), delta) or not Weapon.is_gun(_dummy.item)):
		return
	var kind: Weapon.Shot = (Weapon.Shot.FLAK if _dummy.kart.stats.is_fixed else Weapon.Shot.BULLET) if is_gunner else Weapon.SHOT_OF[_dummy.item]
	var seconds := gap.length() / Weapon.SPEED[kind]
	gap += (_foe.kart.linear_velocity if _foe.kart else _foe.velocity) * seconds * lerpf(0.4, 1.0, skill)
	# The better ones know how far bullets drop.
	gap.y += Weapon.fallen(kind, seconds) * lerpf(0.5, 1.0, skill)
	var straight := gap.normalized()
	var side := straight.cross(Vector3.UP).normalized()
	_dummy.aim = (straight + side * _miss.x + Vector3.UP * _miss.y).normalized()
	var reach := lerpf(SHOOTS_FROM.x, SHOOTS_FROM.y, skill)
	if gap.length() > reach:
		return
	if is_gunner or _dummy.item in Weapon.AUTOMATIC:
		_dummy.swing_held = _until_burst < 0.0
		if _until_burst < -randf_range(BURST.x, BURST.y):
			_pause()
	elif _until_burst < 0.0 and (_dummy.item != Item.Kind.BLUNDERBUSS or gap.length() < 8.0):
		_pause()
		battle.items.use(_dummy)


## With nobody to shoot at. First at where the last one went, and then around,
## especially when standing guard.
func _look_about(delta: float) -> void:
	_clock += delta
	var is_driving := _dummy.state == Dummy.State.DRIVING
	var is_idle := _dummy.move_input.length() < 0.1
	if not is_driving and not is_idle and _unseen_for > FORGETS_AFTER:
		return
	_dummy.follows_aim = true
	if _unseen_for < FORGETS_AFTER and _last_seen.is_finite() and not (is_driving and _dummy.spot == 0):
		var way := (_last_seen - _dummy.global_position).slide(Vector3.UP)
		if way.length() > 1.0:
			_dummy.aim = way.normalized()
			return
	var body: Node3D = _dummy.kart if is_driving else _dummy
	var ahead := -body.global_basis.z.slide(Vector3.UP).normalized()
	if is_driving and _dummy.spot == 0:
		_dummy.aim = ahead
		return
	if is_driving:
		_dummy.aim = ahead.rotated(Vector3.UP, sin(_clock * 0.8 + _wobbles) * 1.4)
	elif _is_dug_in():
		_dummy.aim = dugout.out.rotated(Vector3.UP, sin(_clock * 0.5 + _wobbles) * WATCHES_THE_SEA)
	else:
		# The body comes along, so this goes all the way round.
		_dummy.aim = ahead.rotated(Vector3.UP, LOOKS_ABOUT * (1.0 if sin(_clock * 0.35 + _wobbles) > 0.0 else -1.0))


## A grenade, a rocket or dynamite now and then, when the distance is right.
## Returns whether it is busy with that.
func _use_special(far: float, delta: float) -> bool:
	var special: Item.Kind = Item.Kind.NONE
	for kind: Item.Kind in [Item.Kind.GRENADE, Item.Kind.DYNAMITE, Item.Kind.BAZOOKA]:
		if _dummy.item == kind or battle.items.has(_dummy, kind):
			special = kind
	var reach := ROCKET_RANGE if special == Item.Kind.BAZOOKA else TOSS_RANGE
	_until_special -= delta
	if special == Item.Kind.NONE or _until_special > 0.0 or far < reach.x or far > reach.y:
		# Back to the other one.
		if (_dummy.item == special or _dummy.item == Item.Kind.MINE) and special != Item.Kind.NONE and _special_for <= 0.0:
			_take_gun()
		_special_for -= delta
		return false
	if not battle.items.switch_to(_dummy, special):
		if _dummy.item != special:
			_until_special = 3.0
			return false
	_special_for = 0.6
	var gap := Aiming.middle_of(_foe) - Aiming.eye(_dummy)
	var flat := gap.slide(Vector3.UP)
	if special == Item.Kind.BAZOOKA:
		_dummy.aim = (gap + Vector3.DOWN * 0.7).normalized()
	else:
		# Further takes a higher throw.
		_dummy.aim = (flat.normalized() + Vector3.UP * (far / 26.0 - 0.3)).normalized()
	if _until_special < -0.45:
		battle.items.use(_dummy)
		if special == Item.Kind.DYNAMITE and not battle.items.is_charge_near(_dummy, _foe.global_position):
			# Waits for them to come close.
			_until_special = -0.2
			if _seen_for > 6.0:
				_until_special = 5.0
			return true
		_until_special = randf_range(5.0, 9.0) * lerpf(1.8, 1.0, skill)
	return true


func _pause() -> void:
	_until_burst = randf_range(REST.x, REST.y) * lerpf(1.25, 0.55, skill)
	var error: Vector2 = ERROR[0].lerp(ERROR[1], skill)
	var off := lerpf(error.x, error.y, clampf(_seen_for / lerpf(SETTLES_IN[0], SETTLES_IN[1], skill), 0.0, 1.0))
	_miss = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * off
	if _is_dug_in() and randf() < lerpf(0.25, 0.9, skill):
		_ducks = _until_burst

#endregion

class_name IslandBrain
extends FlagBrain
## Fights for the flags on an island. Also takes boats and planes, mans the guns
## against those, calls in raids and blows up bridges.

const MANS_FROM := 45.0
const CALLS_RAIDS := 0.4
const RADIO_IN_REACH := 12.0
## Who gets into a plane that is close by, and who goes after other planes.
const PILOTS := 0.4
const FLIES_FROM := 0.3
const FIGHTS_FROM := 0.5
const PLANE_FROM := 60.0
const LEAST_HEIGHT := 17.0
const FLIES_AT := Vector2(30.0, 50.0)
const SHOOTS_PLANES_AT := 130.0
const TOO_CLOSE := 26.0
## Better out than in, with this much wrong with it.
const JUMPS_AT := 0.7
const LEAVES_GUN_AFTER := 14.0
## An anti-air gun is of use against planes this close, and whoever leaves one
## finds something else to do for so long.
const GUN_SEES := 230.0
## Boats wait this long for whoever is on the way.
const WAITS_FOR := 7.0
const WAITS_FOR_PEOPLE := 14.0
## From the middle of a bridge that isn't there.
const STOPS_FOR_HOLES := 27.0
## Who goes for a bridge from how far, and how often they think of it, each time
## they make up their mind.
const BLOWS_BRIDGES := 0.3
const BRIDGE_FROM := 95.0
const THINKS_OF_BRIDGES := 0.2
const SHELLS_FROM := 75.0
const BOMBS_BRIDGES := 0.3

var _leg := Vector3.INF
var _leg_left := 0.0
var _is_bombing := false
var _hunts := false
## How bad its plane looked, and how much longer it rolls to shake someone off.
var _dents := 0.0
var _roll_left := 0.0
## The bridge a tank is aiming at.
var _shells: IslandBridge


func _set_out(me: FlagMatch.Player) -> void:
	super(me)
	_shells = null


func _runs_something_else(me: FlagMatch.Player, delta: float) -> bool:
	if _dummy.kart.stats.flies:
		_pilot(me, delta)
		return true
	return _dummy.kart.stats.is_fixed and _man_gun(me, delta)


func _look_around(me: FlagMatch.Player) -> void:
	if _ride == null and job == null:
		_ride = _gun_to_man(me)
	if skill >= CALLS_RAIDS and battle.raid.is_ready() and _dummy.global_position.distance_to(battle.shell.radio_at) < RADIO_IN_REACH and battle.game.posts.any(func(any: FlagMatch.Post) -> bool: return any.holder == 1 - me.team):
		battle.raid.call_in(_dummy)


func _has_other_plans(me: FlagMatch.Player) -> bool:
	if IslandShip.is_aboard(_dummy.global_position):
		# No boat, no war.
		_find_ride()
		return true
	if job:
		_go_to(job.goal)
		return true
	return _think_of_bridge(me)


func _shoots_something_else(delta: float) -> bool:
	return _shell_bridge(delta)


func _find_dugout(reach: float, which: int, from := Vector3.INF) -> IslandTrenches.Spot:
	return battle.trenches.free_near(battle, _dummy, reach, which, from)


func _shoot(delta: float) -> void:
	if is_instance_valid(_foe):
		_shells = null
	super(delta)


#region Getting there

func _find_ride() -> void:
	_ride = _plane_to_take()
	if _ride:
		return
	var is_at_sea := IslandShip.is_aboard(_dummy.global_position)
	if _dummy.kart or not is_at_sea and (randf() > DRIVE_CHANCE or battle.game.posts[_post].at.distance_to(_dummy.global_position) < WORTH_A_DRIVE):
		return
	if not is_at_sea and battle.bridge_out(_dummy.global_position, _post):
		return
	var best := 90.0 if is_at_sea else DRIVES_FROM
	_ride = _gun_to_man(battle.game.player_of(_dummy))
	if _ride:
		return
	for kart: Kart in battle._karts:
		var gap := kart.global_position.distance_to(_dummy.global_position)
		if kart.place_for(_dummy) >= 0 and not kart.stats.is_fixed and not kart.stats.flies and gap < best and kart.stats.floats == is_at_sea and not kart.is_tipped() and IslandShip.is_aboard(kart.global_position) == is_at_sea and not _is_wanted(kart):
			best = gap
			_ride = kart


## An anti-air gun close by with nobody at it, when there is something to shoot
## at. The hopeless ones never think of that.
func _gun_to_man(me: FlagMatch.Player) -> Kart:
	if me == null or skill < 0.25 or Time.get_ticks_msec() < _no_guns_until:
		return null
	var here := _dummy.global_position
	if not battle.flying_against(me.team).any(func(plane: PackedVector3Array) -> bool: return plane[0].distance_to(here) < GUN_SEES * 0.85):
		return null
	var best := MANS_FROM
	var found: Kart = null
	for kart: Kart in battle._karts:
		var gap := kart.global_position.distance_to(_dummy.global_position)
		if kart.stats.is_fixed and kart.driver == null and gap < best and not _is_wanted(kart):
			best = gap
			found = kart
	return found


func _plane_to_take() -> Kart:
	if skill < FLIES_FROM or _dummy.kart or randf() > PILOTS:
		return null
	for plane in battle._planes:
		if plane.driver == null and plane.global_position.distance_to(_dummy.global_position) < PLANE_FROM and absf(plane.global_position.y - _dummy.global_position.y) < 4.0 and not plane.is_aloft and not _is_wanted(plane):
			return plane
	return null


## Along the road or over the sea, until the flag is close.
func _drive(_me: FlagMatch.Player, delta: float) -> void:
	var kart := _dummy.kart
	var is_boat := kart.stats.floats
	_ride = null
	var post := battle.game.posts[_post]
	if _road.is_empty():
		_road = IslandMap.sea_way(kart.global_position, _post) if is_boat else IslandMap.road(kart.global_position, _post)
		_next = 0
	if is_boat and _dummy._state_time < WAITS_FOR and IslandShip.is_aboard(kart.global_position) and _is_waited_for(kart, _me):
		kart.release_controls()
		return
	var here := Vector2(kart.global_position.x, kart.global_position.z)
	while _next < _road.size() - 1 and _road[_next].distance_to(here) < (11.0 if is_boat else 7.0):
		_next += 1
	var way := _road[_next] - here
	var angle := (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(Vector3(way.x, 0, way.y), Vector3.UP)
	kart.steer = clampf(angle * 2.2, -1.0, 1.0)
	kart.throttle = lerpf(0.75, 1.0, skill) if absf(angle) < 0.6 else 0.5
	var is_ashore := is_boat and kart.is_in_sand
	var out: IslandBridge = null if is_boat else battle.bridge_out(kart.global_position, _post)
	if out and out.to_local(kart.global_position).length() < STOPS_FOR_HOLES:
		# On foot from here, or rather swimming.
		kart.throttle = -1.0 if kart.forward_speed() > 1.5 else 0.0
		if absf(kart.forward_speed()) < 3.0:
			_get_out()
		return
	if _reverse > 0.0:
		_reverse -= delta
		kart.throttle = -0.8
		kart.steer = -kart.steer
	elif kart.linear_velocity.length() < 1.2 and _dummy._state_time > 1.5 and not is_ashore:
		_slow += delta
		if _slow > SECONDS_STUCK:
			_slow = 0.0
			_reverse = 0.9
			_jams += 1
	else:
		_slow = 0.0
	var is_there := is_ashore and (kart.linear_velocity.length() < 4.0 or way.length() < 4.0) if is_boat else kart.global_position.distance_to(post.at) < GETS_OUT_AT
	if is_there:
		if is_boat:
			_get_out()
			return
		kart.throttle = -0.6 if kart.forward_speed() > 3.0 else 0.0
		# Tanks stay a while.
		if absf(kart.forward_speed()) < 4.0 and (kart.barrel == null or _dummy._state_time > 45.0 or not _foe and randf() < delta * 0.2):
			_get_out()
	elif kart.is_tipped() or _jams > 3:
		_get_out()


## Robots on their way, or people close by on deck.
func _is_waited_for(kart: Kart, me: FlagMatch.Player) -> bool:
	if null not in kart.riders:
		return false
	if _headed_for(kart) > 0:
		return true
	return battle.game.players.any(func(there: FlagMatch.Player) -> bool:
		return there.team == me.team and there.back_in < 0.0 and is_instance_valid(there.dummy) and there.dummy.kart == null and not there.dummy.has_node("Brain") and there.dummy.global_position.distance_to(kart.global_position) < WAITS_FOR_PEOPLE)

#endregion
#region Planes and guns

## Up, then over the flags with bombs and after the other planes. All there is
## to it is where to look.
func _pilot(me: FlagMatch.Player, delta: float) -> void:
	_ride = null
	var plane := _dummy.kart
	var here := plane.global_position
	var ahead := -plane.global_basis.z
	_dummy.follows_aim = true
	plane.throttle = 1.0
	plane.steer = 0.0
	plane.drift_held = false
	if not plane.is_aloft:
		_leg = Vector3.INF
		_dents = plane.dents
		_dummy.aim = (ahead.slide(Vector3.UP).normalized() + Vector3.UP * 0.2).normalized()
		_slow = _slow + delta if plane.linear_velocity.length() < 2.0 else 0.0
		if _slow > 4.0:
			_slow = 0.0
			_get_out()
		return
	if plane.dents > _dents + 0.02:
		_dents = plane.dents
		if skill > 0.3 and here.y > 20.0:
			_roll_left = randf_range(0.7, 1.6)
			_side = -_side
	_roll_left -= delta
	if _roll_left > 0.0 and not _is_bombing:
		plane.steer = _side
	if plane.dents > JUMPS_AT and skill > 0.4 and here.y > 12.0:
		_get_out()
		return
	var height := here.y - maxf(IslandGround.height(here.x, here.z), 0.0)
	_leg_left -= delta
	if _leg == Vector3.INF or _leg_left <= 0.0:
		_choose_leg(me, here)
	var way := _leg - here
	if _hunts:
		way = _chase(me, plane, delta)
	elif _is_bombing:
		var flat := way.slide(Vector3.UP).length()
		# Where one would land that was let go now.
		var carry := plane.linear_velocity.slide(Vector3.UP).length() * sqrt(2.0 * maxf(height, 1.0) / 18.0)
		way.y = 0.0 if height < FLIES_AT.y else -flat * 0.3
		if flat < carry + lerpf(14.0, 3.0, skill) and ahead.slide(Vector3.UP).normalized().dot(way.slide(Vector3.UP).normalized()) > 0.9:
			# Again and again, as only pressing it counts.
			plane.drift_held = Engine.get_physics_frames() % 24 < 12
		if flat < 9.0 or carry > flat + 22.0:
			_fly_off(here, ahead)
			if randf() < 0.12 and here.y > 12.0:
				_get_out()
				return
	elif way.length() < 35.0:
		_leg = Vector3.INF
	if way.length() < 0.1:
		way = ahead
	way = way.normalized()
	if height < LEAST_HEIGHT and way.y < 0.4:
		way = (way.slide(Vector3.UP).normalized() + Vector3.UP * lerpf(0.75, 0.2, clampf(height / LEAST_HEIGHT, 0.0, 1.0))).normalized()
	_dummy.aim = way


func _choose_leg(me: FlagMatch.Player, here: Vector3) -> void:
	_leg_left = 14.0
	_hunts = skill >= FIGHTS_FROM and randf() < 0.65 and not battle.flying_against(me.team).is_empty()
	_is_bombing = not _hunts
	var wanted := battle.game.posts.filter(func(post: FlagMatch.Post) -> bool: return post.holder != me.team)
	if wanted.is_empty():
		_is_bombing = false
		_leg = Vector3(randf_range(-150.0, 150.0), randf_range(FLIES_AT.x, FLIES_AT.y), randf_range(-150.0, 150.0))
	else:
		_leg = wanted.pick_random().at
		if randf() < BOMBS_BRIDGES:
			for bridge in battle.bridges:
				if BridgeJob.worth(battle, me.team, bridge) >= BridgeJob.WORTH_IT:
					_leg = bridge.global_position
	if _is_bombing and _leg.distance_to(here) < 90.0:
		_fly_off(here, -_dummy.kart.global_basis.z)


## Some way on, to come back from.
func _fly_off(here: Vector3, ahead: Vector3) -> void:
	_is_bombing = false
	_hunts = false
	_leg_left = 7.0
	var at := here + ahead.slide(Vector3.UP).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)) * randf_range(120.0, 180.0)
	_leg = Vector3(clampf(at.x, -230.0, 230.0), randf_range(FLIES_AT.x, FLIES_AT.y), clampf(at.z, -230.0, 230.0))


## After the closest one, a little ahead of it. Returns where to look.
func _chase(me: FlagMatch.Player, plane: Kart, delta: float) -> Vector3:
	var here := plane.global_position
	var best := 260.0
	var found := PackedVector3Array()
	for other in battle.flying_against(me.team):
		var gap := other[0].distance_to(here)
		if gap < best:
			best = gap
			found = other
	if found.is_empty():
		_leg = Vector3.INF
		return -plane.global_basis.z
	if best < TOO_CLOSE:
		_fly_off(here, -plane.global_basis.z)
		return _leg - here
	var speed := Weapon.SPEED[Weapon.Shot.BULLET]
	var way := found[0] - here + (found[1] - plane.linear_velocity) * (best / speed) * lerpf(0.5, 1.0, skill)
	_until_burst -= delta
	if _until_burst < -1.2:
		_pause()
	var side := way.normalized().cross(Vector3.UP)
	way += (side * _miss.x + Vector3.UP * _miss.y) * way.length() * 0.6
	_dummy.swing_held = best < SHOOTS_PLANES_AT and _until_burst < 0.4 and plane.way_of_gun().dot(way.normalized()) > 0.985
	return way


## Follows the closest plane, a little ahead of it. Returns whether there is one.
func _man_gun(me: FlagMatch.Player, delta: float) -> bool:
	_ride = null
	var kart := _dummy.kart
	var best := GUN_SEES
	var gap := Vector3.ZERO
	for plane in battle.flying_against(me.team):
		var way := plane[0] - kart.barrel.global_position
		if way.length() < best:
			best = way.length()
			var seconds := way.length() / Weapon.SPEED[Weapon.Shot.FLAK]
			# Where it will be, by the time the shot has got to where it will be.
			var ahead: Vector3 = way + plane[1] * seconds
			seconds = lerpf(seconds, ahead.length() / Weapon.SPEED[Weapon.Shot.FLAK], skill)
			gap = way + plane[1] * seconds * lerpf(0.6, 1.0, skill)
	if gap == Vector3.ZERO:
		_seen_for = 0.0
		_idle += delta
		if _idle > LEAVES_GUN_AFTER and _foe == null:
			_get_out()
		return false
	_idle = 0.0
	# They get better at it as the raid goes on.
	_seen_for += delta
	_until_burst -= delta
	if _until_burst < -1.6:
		_pause()
	var straight := gap.normalized()
	var side := straight.cross(Vector3.UP).normalized()
	_dummy.follows_aim = true
	# Sweeps past it and back, some more than others.
	_clock += delta
	var off := lerpf(0.11, 0.035, skill)
	_dummy.aim = (straight + side * (_miss.x + sin(_clock * 1.7 + _wobbles) * off) + side.cross(straight) * (_miss.y + sin(_clock * 2.3 + _wobbles) * off)).normalized()
	_dummy.swing_held = _until_burst < 0.4 and kart.way_of_gun().dot(straight) > 0.97
	return true

#endregion
#region Bridges

## Once in a while, someone who has what it takes and is close enough.
func _think_of_bridge(me: FlagMatch.Player) -> bool:
	# Only once done here, or on the way past it.
	if skill < BLOWS_BRIDGES or dugout or _foe or randf() > THINKS_OF_BRIDGES:
		return false
	var has_dynamite := _dummy.item == Item.Kind.DYNAMITE or battle.items.has(_dummy, Item.Kind.DYNAMITE)
	if not has_dynamite and not (_dummy.item == Item.Kind.BAZOOKA or battle.items.has(_dummy, Item.Kind.BAZOOKA)):
		return false
	for bridge in battle.bridges:
		if bridge.global_position.distance_to(_dummy.global_position) < BRIDGE_FROM and not _is_seen_to(me, bridge) and BridgeJob.worth(battle, me.team, bridge) >= (BridgeJob.WORTH_A_TRAP if has_dynamite else BridgeJob.WORTH_IT):
			job = BridgeJob.new(self, me, bridge, has_dynamite)
			_go_to(job.goal)
			return true
	return false


## Whether somebody on its team is at it already.
func _is_seen_to(me: FlagMatch.Player, bridge: IslandBridge) -> bool:
	return battle.game.players.any(func(there: FlagMatch.Player) -> bool:
		var brain: FlagBrain = there.dummy.get_node_or_null("Brain") if is_instance_valid(there.dummy) else null
		return brain and brain != self and there.team == me.team and brain.job != null and brain.job.bridge == bridge)


## A tank with nobody to shoot at has a look at the bridges. Returns whether it
## is aiming at one.
func _shell_bridge(delta: float) -> bool:
	var tank := _dummy.kart
	if tank == null or tank.stats.gun != KartStats.Gun.CANNON or tank.gunner() != _dummy:
		return false
	var me := battle.game.player_of(_dummy)
	if _shells == null:
		if skill < BLOWS_BRIDGES or randf() > delta * 0.25:
			return false
		for bridge in battle.bridges:
			if _is_worth_a_shell(me, bridge, BridgeJob.WORTH_IT):
				_shells = bridge
	elif not _is_worth_a_shell(me, _shells, 0.01):
		_shells = null
	if _shells == null:
		return false
	var gap := BridgeJob.middle(_shells) - Aiming.eye(_dummy)
	_dummy.follows_aim = true
	_dummy.aim = gap.normalized()
	_dummy.swing_held = tank.way_of_gun().dot((BridgeJob.middle(_shells) - tank.muzzle()).normalized()) > 0.996
	return true


func _is_worth_a_shell(me: FlagMatch.Player, bridge: IslandBridge, least: float) -> bool:
	var far := bridge.global_position.distance_to(_dummy.global_position)
	return far > Items.BANG_RANGE * 2.0 and far < SHELLS_FROM and battle.bridge_between(_dummy.global_position, _post) != bridge and BridgeJob.worth(battle, me.team, bridge) >= least and BridgeJob.is_in_sight(bridge, _dummy.kart.muzzle())

#endregion

class_name FlagBrain
extends Node
## Fights for the flag with the dummy above it. Most go for the other team's,
## some stay home, and whoever is close goes after a thief. They shoot what they
## can see on the way.

const SECONDS_BETWEEN_PLANS := 0.7
const SECONDS_BETWEEN_LOOKS := 0.25
const SIGHT := 58.0
const SHOOTS_FROM := 42.0
const HOLDS_AT := Vector2(8.0, 19.0)
const HOLDS_FOR := 3.0
const HELPS_FROM := 60.0
## How far off the first shots at someone are, in radians, and the later ones.
const ERROR := Vector2(0.095, 0.042)
const SETTLES_IN := 1.6
const BURST := Vector2(0.45, 1.0)
const REST := Vector2(0.7, 1.7)
const FAR_ENOUGH := 1.3
const DRIVES_FROM := 13.0
const DRIVE_CHANCE := 0.45
const GETS_OUT_AT := 26.0
const SECONDS_STUCK := 0.9

var battle: IslandBattle

var _way := PackedVector2Array()
var _next := 0
var _goal := Vector3.INF
var _until_plan := 0.0
var _until_look := 0.0
var _foe: Dummy
var _seen_for := 0.0
var _miss := Vector2.ZERO
var _until_burst := 0.0
var _side := 1.0
var _strafe := 0.0
var _slow := 0.0
var _dodge := 0.0
var _via := Vector3.INF
var _ride: Kart
var _was_out := true
var _reverse := 0.0
var _jams := 0
var _road := PackedVector2Array()

@onready var _dummy: Dummy = get_parent()


func _ready() -> void:
	_until_plan = randf() * SECONDS_BETWEEN_PLANS
	_until_look = randf() * SECONDS_BETWEEN_LOOKS


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.swing_held = false
	_dummy.grab_held = false
	_dummy.follows_aim = false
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
	_until_plan -= delta
	match _dummy.state:
		Dummy.State.ON_FOOT:
			if _until_plan <= 0.0:
				_until_plan = SECONDS_BETWEEN_PLANS
				_plan(me)
			_walk(me, delta)
			_shoot(delta)
		Dummy.State.DRIVING:
			_drive(me, delta)
			_shoot(delta)


## A new life, and maybe another way there.
func _set_out(me: FlagMatch.Player) -> void:
	_goal = Vector3.INF
	_way.clear()
	_foe = null
	_ride = null
	_jams = 0
	_road.clear()
	_via = [Vector3.INF, IslandGround.on(27, 0), IslandGround.on(-27, 0), IslandGround.on(0, -11), IslandGround.on(0, 11), IslandGround.on(-43, 12 * IslandShell.side_of(me.team))].pick_random()
	if _is_guard(me) or randf() > DRIVE_CHANCE:
		return
	var best := DRIVES_FROM
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position.distance_to(_dummy.global_position)
		if kart.driver == null and gap < best and not kart.is_tipped() and not _is_wanted(kart):
			best = gap
			_ride = kart


func _is_wanted(kart: Kart) -> bool:
	return battle.game.players.any(func(there: FlagMatch.Player) -> bool:
		var brain: FlagBrain = there.dummy.get_node_or_null("Brain") if there.dummy else null
		return brain != null and brain != self and brain._ride == kart)


## One in four, but never the only one there is.
func _is_guard(me: FlagMatch.Player) -> bool:
	var number := 0
	for there in battle.game.players:
		if there == me:
			break
		number += int(there.team == me.team)
	return number % 4 == 2


## Every other one runs for the flag and shoots on the way, whoever is there.
func _is_runner(me: FlagMatch.Player) -> bool:
	return me.slot % 2 == 0 and not _is_guard(me)


#region Where to go

func _plan(me: FlagMatch.Player) -> void:
	var game := battle.game
	var mine := game.flags[me.team]
	var theirs := game.flags[1 - me.team]
	var here := _dummy.global_position
	if _ride:
		if _ride.driver or _ride.global_position.distance_to(here) > DRIVES_FROM * 1.5:
			_ride = null
		elif _dummy.nearest_kart() == _ride:
			_dummy.interact()
			return
		else:
			_go_to(_ride.global_position)
			return
	if theirs.carrier == me:
		# Without their own at home it doesn't count.
		_go_to(IslandShell.stand_of(me.team))
		return
	if mine.place != FlagMatch.Place.HOME and here.distance_to(mine.at) < (HELPS_FROM if not _is_guard(me) else 95.0):
		_go_to(mine.at)
		return
	if _is_guard(me):
		if _goal == Vector3.INF or here.distance_to(_goal) < 3.0:
			var turn := randf() * TAU
			_go_to(IslandShell.stand_of(me.team) + Vector3(cos(turn), 0, sin(turn)) * randf_range(6.0, 15.0))
		return
	if theirs.place == FlagMatch.Place.CARRIED and theirs.carrier:
		var mate := theirs.carrier.dummy.global_position
		_go_to(mate + Vector3(_side * 4.0, 0, 0))
		return
	if _via != Vector3.INF:
		if here.distance_to(_via) < 9.0 or absf(here.z - theirs.at.z) < absf(_via.z - theirs.at.z) - 4.0:
			_via = Vector3.INF
		else:
			_go_to(_via)
			return
	_go_to(theirs.at)


func _go_to(place: Vector3) -> void:
	if _goal != Vector3.INF and _goal.distance_to(place) < 1.5 and _next < _way.size():
		return
	_goal = place
	_way = battle.map.way(_dummy.global_position, place)
	_next = 0


func _walk(me: FlagMatch.Player, delta: float) -> void:
	var here := Vector2(_dummy.global_position.x, _dummy.global_position.z)
	while _next < _way.size() and _way[_next].distance_to(here) < FAR_ENOUGH:
		_next += 1
	var way := Vector2.ZERO
	if _next < _way.size():
		way = (_way[_next] - here).normalized()
	elif _goal != Vector3.INF:
		var left := Vector2(_goal.x, _goal.z) - here
		if left.length() > 0.7:
			way = left.normalized()
	# In a fight they hold their ground, but not with the flag or right next to it.
	if _foe and _seen_for < HOLDS_FOR and not _is_runner(me) and not battle.game.carries(me) and _dummy.global_position.distance_to(battle.game.flags[1 - me.team].at) > 14.0:
		var gap := _foe.global_position - _dummy.global_position
		if gap.length() < HOLDS_AT.y:
			_strafe -= delta
			if _strafe <= 0.0:
				_strafe = randf_range(0.5, 1.4)
				_side = -_side
			var to := Vector2(gap.x, gap.z).normalized()
			way = to.orthogonal() * _side * 0.8 - to * (0.6 if gap.length() < HOLDS_AT.x else 0.0)
			if not battle.map.is_free(_dummy.global_position + Vector3(way.x, 0, way.y) * 2.5):
				way = to * 0.5
	_dodge -= delta
	if _dodge > 0.0:
		way = way.rotated(1.1 * _side)
	_dummy.move_input = Vector3(way.x, 0, way.y)
	if way.length() > 0.5 and _dummy.velocity.slide(Vector3.UP).length() < 1.0:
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


## Along the road, into their base and out.
func _drive(me: FlagMatch.Player, delta: float) -> void:
	var kart := _dummy.kart
	_ride = null
	var home := IslandShell.stand_of(me.team)
	var there := IslandShell.stand_of(1 - me.team)
	if _road.is_empty():
		_road = IslandMap.road(1.0 if kart.global_position.x > 0.0 else -1.0, me.team)
	var here := Vector2(kart.global_position.x, kart.global_position.z)
	var closest := 0
	for i in _road.size():
		if _road[i].distance_to(here) < _road[closest].distance_to(here):
			closest = i
	var goal := _road[mini(closest + 2, _road.size() - 1)]
	var way := goal - here
	var angle := (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(Vector3(way.x, 0, way.y), Vector3.UP)
	kart.steer = clampf(angle * 2.2, -1.0, 1.0)
	kart.throttle = 0.9 if absf(angle) < 0.6 else 0.5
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
	var is_there := kart.global_position.distance_to(there) < (GETS_OUT_AT if kart.barrel == null else GETS_OUT_AT + 12.0)
	if is_there:
		kart.throttle = -0.6 if kart.forward_speed() > 3.0 else 0.0
		if absf(kart.forward_speed()) < 4.0 and (kart.barrel == null or _dummy._state_time > 32.0 or not _foe and randf() < delta * 0.25):
			_road.clear()
			_dummy.interact()
	elif kart.is_tipped() or _jams > 3 or battle.game.flags[me.team].carrier and home.distance_to(kart.global_position) < 40.0 and kart.barrel == null:
		_road.clear()
		_dummy.interact()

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
		if battle.game.carries(there):
			gap *= 0.5
		if there.dummy == _foe:
			gap *= 0.75
		if gap < closest and _can_see(eye, there.dummy):
			closest = gap
			best = there.dummy
	if best != _foe:
		_foe = best
		_seen_for = 0.0
		_until_burst = randf_range(0.15, 0.5)


func _can_see(eye: Vector3, them: Dummy) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eye, them.torso.global_position + Vector3.UP * 0.3, Dummy.WORLD)
	return battle.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _shoot(delta: float) -> void:
	var is_gunner := Items.has_turret(_dummy)
	if (_foe == null or not is_instance_valid(_foe)) and not is_gunner:
		battle.items.top_up(_dummy)
	if _foe == null or not is_instance_valid(_foe) or not is_gunner and not Weapon.is_gun(_dummy.item):
		if _dummy.state == Dummy.State.DRIVING:
			_dummy.follows_aim = true
			_dummy.aim = -_dummy.kart.global_basis.z
		return
	_seen_for += delta
	_until_burst -= delta
	_dummy.follows_aim = true
	var gap := Aiming.middle_of(_foe) - Aiming.eye(_dummy)
	var seconds := gap.length() / (72.0 if is_gunner else Weapon.SPEED[Weapon.SHOT_OF[_dummy.item]])
	gap += (_foe.kart.linear_velocity if _foe.kart else _foe.velocity) * seconds
	var straight := gap.normalized()
	var side := straight.cross(Vector3.UP).normalized()
	_dummy.aim = (straight + side * _miss.x + Vector3.UP * _miss.y).normalized()
	if gap.length() > SHOOTS_FROM:
		return
	if is_gunner or _dummy.item in Weapon.AUTOMATIC:
		_dummy.swing_held = _until_burst < 0.0
		if _until_burst < -randf_range(BURST.x, BURST.y):
			_pause()
	elif _until_burst < 0.0 and (_dummy.item != Item.Kind.BLUNDERBUSS or gap.length() < 8.0):
		_pause()
		battle.items.use(_dummy)


func _pause() -> void:
	_until_burst = randf_range(REST.x, REST.y)
	var error := lerpf(ERROR.x, ERROR.y, clampf(_seen_for / SETTLES_IN, 0.0, 1.0))
	_miss = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * error

#endregion

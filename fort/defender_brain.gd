class_name DefenderBrain
extends Node
## Holds the fort with the dummy above it: takes a place on the wall, shoots at
## what comes, nails the gates shut in between, and spends its scrap.

const SIGHT := 46.0
const SECONDS_BETWEEN_LOOKS := 0.3
const SECONDS_BETWEEN_PLANS := 0.6
const CHANGES_POST := Vector2(14.0, 28.0)
## How far off the first shots are, for the worst and for the best, and after a
## while.
const ERROR := [Vector2(0.1, 0.055), Vector2(0.04, 0.018)]
const BURST := Vector2(0.5, 1.1)
const REST := Vector2(0.5, 1.2)
const NAILS_EVERY := 0.5
const ROCKET_RANGE := Vector2(9.0, 48.0)
const TOSS_RANGE := Vector2(8.0, 20.0)
## So many of them close together are worth a grenade.
const BUNCH := 4
const ON_WALL := 2.0
const SAVES_OIL_BELOW := 65.0
const LEAST_FOR_OIL := 15
const SHOPS_BEFORE := 11.0
const SPARE_SPOT := FortShell.SPARE_SHOP + Vector3(0, 0, 1.3)

var battle: HordeBattle
## See FlagBrain.SKILLS.
var skill: float = FlagBrain.SKILLS.pick_random()

var _post: Array = []
var _until_post := 0.0
var _until_plan := randf() * SECONDS_BETWEEN_PLANS
var _until_look := randf() * SECONDS_BETWEEN_LOOKS
var _until_burst := 0.0
var _until_special := randf_range(4.0, 9.0)
var _special_for := 0.0
var _until_nail := 0.0
var _foe: Horde.Attacker
var _seen_for := 0.0
var _miss := Vector2.ZERO
var _way: Array[Vector3] = []
var _was_up := false
## Something to do that isn't shooting: where, and what then.
var _errand := Vector3.INF
var _does := Callable()
var _slow := 0.0
var _dodge := 0.0
var _side := 1.0

@onready var _dummy: Dummy = get_parent()


func choose_role() -> int:
	return [0, 0, 1, 1, 2].pick_random()


func kit() -> int:
	return Arsenal.with(0, Item.Kind.MINE, Arsenal.Track.MAGAZINE, 0)


func choose_start(_me: FlagMatch.Player, _starts: Array) -> int:
	return FlagMatch.SHIP


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.swing_held = false
	_dummy.grab_held = false
	_dummy.follows_aim = false
	_dummy.crouch_held = false
	var me := battle.game.player_of(_dummy)
	if me == null or not battle.game.is_on() or me.back_in >= 0.0:
		_post = []
		_way.clear()
		_errand = Vector3.INF
		_foe = null
		return
	if _dummy.state != Dummy.State.ON_FOOT:
		return
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = SECONDS_BETWEEN_LOOKS
		_look()
	_until_post -= delta
	_until_plan -= delta
	if _until_plan <= 0.0:
		_until_plan = SECONDS_BETWEEN_PLANS
		_plan()
	_walk(delta)
	if _dummy.item != Item.Kind.NONE and not Weapon.is_gun(_dummy.item):
		_take_gun(me)
	_shoot(me, delta)


func _take_gun(me: FlagMatch.Player) -> void:
	battle.items.switch_to(_dummy, FlagMatch.ROLES[me.role][0])


#region Where to go

func _plan() -> void:
	var here := _dummy.global_position
	_run_errands(here)
	if _errand.is_finite():
		_go_to(_errand)
		return
	if _post.is_empty() or _until_post <= 0.0:
		_post = _choose_post()
		_until_post = randf_range(CHANGES_POST.x, CHANGES_POST.y)
		_way.clear()
	_go_to(_post[0])


func _run_errands(here: Vector3) -> void:
	var fight := battle.fight
	if _errand.is_finite():
		if Vector2(here.x - _errand.x, here.z - _errand.z).length() < 1.5 and absf(here.y - _errand.y) < 1.5:
			if _does.is_valid():
				_does.call()
			return
		if fight.stage == HordeMatch.Stage.FIGHT and fight.left > 6 and _errand.y < 1.0 and not (_errand == SPARE_SPOT and _is_someone_out()):
			_forget()
		return
	if fight.oil < SAVES_OIL_BELOW and fight.stage == HordeMatch.Stage.BREAK and fight.purse_of(_dummy) >= LEAST_FOR_OIL:
		_errand = FortShell.OIL_SHOP + Vector3(0, 0, 1.3)
		_does = func() -> void:
			fight.buy_oil(_dummy)
			_forget()
		return
	if _is_someone_out() and fight.purse_of(_dummy) >= fight.spare_price() and not _is_taken(SPARE_SPOT):
		# That brings them back. None to put by, as the gates need the time more.
		_errand = SPARE_SPOT
		_does = func() -> void:
			fight.buy_spare(_dummy)
			_forget()
		return
	if fight.stage != HordeMatch.Stage.BREAK or fight.rest < 5.0:
		return
	if fight.purse_of(_dummy) >= HordeMatch.SENTRY_PRICE:
		for which in FortShell.SENTRY_SPOTS.size():
			if not fight.sentries[which] and not _is_taken(FortShell.SENTRY_SPOTS[which]):
				var spot := FortShell.SENTRY_SPOTS[which]
				_errand = spot - Vector3(signf(spot.x) * 1.3, 0, 0)
				_does = func() -> void:
					fight.buy_sentry(_dummy, which)
					_forget()
				return
	var worst := -1
	var most := 0.9
	for which in 3:
		var gone: float = FortShell.BOARDS[which] - fight.boards[which] - 2.5 * _others_at(which)
		if gone > most:
			most = gone
			worst = which
	if worst < 0:
		_go_shopping()
		return
	var gate := battle.shell.gates[worst]
	_errand = gate.at - Vector3(gate.out.x, 0, gate.out.y) * 1.5 + Vector3(gate.out.y, 0, gate.out.x) * randf_range(-1.0, 1.0) * (gate.half - 1.0)
	_does = func() -> void:
		if fight.boards[worst] >= FortShell.BOARDS[worst] or fight.stage == HordeMatch.Stage.FIGHT:
			_forget()
			return
		_until_plan = NAILS_EVERY
		fight.nail(_dummy, worst)


func _is_someone_out() -> bool:
	return battle.fight.players.any(func(there: FlagMatch.Player) -> bool: return there.is_gone())


## Whatever is left over goes to the armory. It is a bit of a walk.
func _go_shopping() -> void:
	var fight := battle.fight
	if fight.rest < SHOPS_BEFORE:
		return
	var me := fight.player_of(_dummy)
	var wants: Array[int] = [Arsenal.Perk.AMMO, Arsenal.Perk.TRACERS, Arsenal.Perk.TRACERS]
	if Arsenal.perk(me.kit, Arsenal.Perk.ROCKETS) or FlagMatch.ROLES[me.role][1] == Item.Kind.BAZOOKA:
		wants.append_array([Arsenal.Perk.BOOM, Arsenal.Perk.ROCKETS])
	if fight.sentries.any(func(is_there: bool) -> bool: return is_there):
		wants.append(Arsenal.Perk.SENTRIES)
	var which: int = wants.pick_random()
	var price := fight.perk_price(_dummy, which)
	if price == 0 or price > fight.purse_of(_dummy) or _is_taken(Bunker.spot_of(which)):
		return
	_errand = Bunker.spot_of(which)
	_does = func() -> void:
		fight.buy_perk(_dummy, which)
		_forget()


func _forget() -> void:
	_errand = Vector3.INF
	_does = Callable()
	_way.clear()


func _brains() -> Array:
	var found := []
	for there in battle.game.players:
		if is_instance_valid(there.dummy) and there.dummy != _dummy and there.dummy.has_node("Brain"):
			found.append(there.dummy.get_node("Brain"))
	return found


func _is_taken(spot: Vector3) -> bool:
	return _brains().any(func(brain: DefenderBrain) -> bool: return brain._errand.is_finite() and brain._errand.distance_to(spot) < 2.5)


func _others_at(gate: int) -> int:
	var at := battle.shell.gates[gate].at
	return _brains().filter(func(brain: DefenderBrain) -> bool: return brain._errand.is_finite() and brain._errand.distance_to(at) < 4.0).size()


## Where the most of them come, as long as there aren't enough friends already.
func _choose_post() -> Array:
	var need: Array[float] = [1.0, 0.0, 0.0]
	for lane in battle.horde.lanes:
		need[lane] += 1.5
	for one in battle.horde.all:
		for which in 3:
			if battle.shell.gates[which].at.distance_to(one.at) < 32.0:
				need[which] += Horde.WORTH[one.kind] * 0.3
	var taken := []
	for brain: DefenderBrain in _brains():
		if brain._post:
			need[brain._post[1]] *= 0.45
			taken.append(brain._post[0])
	var best := []
	var most := -INF
	for post: Array in battle.shell.posts:
		if taken.any(func(other: Vector3) -> bool: return other.distance_to(post[0]) < 2.0):
			continue
		var worth: float = need[post[1]] * randf_range(0.7, 1.3) - _dummy.global_position.distance_to(post[0]) * 0.02
		if worth > most:
			most = worth
			best = post
	return best if best else battle.shell.posts.pick_random()


func _go_to(place: Vector3) -> void:
	var here := _dummy.global_position
	var is_up := here.y > ON_WALL
	if _way and _way[-1].distance_to(place) < 0.5 and is_up == _was_up:
		return
	_was_up = is_up
	_way.clear()
	if here.distance_to(place) < 0.6:
		return
	if place.y > ON_WALL:
		var ramp := _ramp_to(place)
		if is_up and _ramp_to(here) == ramp:
			_add_wall_way(here, place)
			return
		_add_ground_way(here, battle.shell.ramps[ramp][0])
		_way.append(battle.shell.ramps[ramp][1])
		_add_wall_way(battle.shell.ramps[ramp][1], place)
		return
	_add_ground_way(here, place)


## Which ramp leads to that part of the wall.
func _ramp_to(place: Vector3) -> int:
	return 2 if place.z < 0.0 else 0 if place.x < 0.0 else 1


## Along the walls, by way of the corner if it is around one.
func _add_wall_way(from: Vector3, to: Vector3) -> void:
	var on_side := func(at: Vector3) -> bool: return absf(at.x) > FortShell.YARD.x - 0.1 and absf(at.z) < FortShell.YARD.y
	var wide := FortShell.RING
	var end := signf(to.z) * wide.y
	if on_side.call(from) and on_side.call(to) and signf(from.x) == signf(to.x):
		_way.append(to)
		return
	if on_side.call(to):
		if absf(from.z) < FortShell.YARD.y and to.z > 0.0:
			# Right off the landing.
			_way.append(Vector3(to.x, to.y, from.z))
		else:
			_way.append(Vector3(from.x, to.y, end))
			_way.append(Vector3(signf(to.x) * wide.x, to.y, end))
	elif on_side.call(from):
		_way.append(Vector3(signf(from.x) * wide.x, to.y, end))
	else:
		_way.append(Vector3(from.x, to.y, end))
	_way.append(to)


func _add_ground_way(from: Vector3, to: Vector3) -> void:
	if from.y > ON_WALL:
		# Over the edge, and down into the yard.
		from = Vector3(clampf(from.x, -FortShell.YARD.x + 1.5, FortShell.YARD.x - 1.5), 0, clampf(from.z, -FortShell.YARD.y + 1.5, FortShell.YARD.y - 1.5))
		from = battle.map.free_near(from)
		_way.append(from)
	for spot in battle.map.way(from, to):
		_way.append(Vector3(spot.x, 0, spot.y))
	_way.append(Vector3(to.x, 0, to.z))


func _walk(delta: float) -> void:
	var here := _dummy.global_position
	while _way and Vector2(_way[0].x - here.x, _way[0].z - here.z).length() < (0.35 if _way.size() == 1 else 0.7):
		_way.pop_front()
	var way := Vector2.ZERO
	if _way:
		way = Vector2(_way[0].x - here.x, _way[0].z - here.z).normalized()
	_dodge -= delta
	if _dodge > 0.0:
		way = way.rotated(1.1 * _side)
	_dummy.move_input = Vector3(way.x, 0, way.y)
	if way.length() > 0.5 and _dummy.velocity.slide(Vector3.UP).length() < 0.8:
		_slow += delta
		if _slow > 0.9:
			_slow = 0.0
			_dodge = 0.45
			_side = -_side
			_was_up = not _was_up
			_dummy.jump()
	else:
		_slow = 0.0

#endregion
#region Shooting

func _look() -> void:
	var eye := _dummy.torso.global_position + Vector3.UP * 0.6
	var best: Horde.Attacker = null
	var least := INF
	for one in battle.horde.all:
		var at := one.middle()
		var gap := at.distance_to(eye)
		if gap > SIGHT or one.is_dying:
			continue
		# Those at the gates and at the oil first.
		var worth := gap
		if one.mode == HordeLooks.Mode.SWING:
			worth *= 0.6
		if one.kind == Horde.Kind.BOMBER or one.kind == Horde.Kind.JET:
			worth *= 0.75
		if one == _foe:
			worth *= 0.7
		if worth >= least:
			continue
		if not battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + Vector3.UP * 0.3, Dummy.WORLD)).is_empty():
			continue
		least = worth
		best = one
	if best != _foe:
		_foe = best
		_seen_for = 0.0
		_until_burst = randf_range(0.1, 0.4) * lerpf(2.0, 1.0, skill)


func _shoot(me: FlagMatch.Player, delta: float) -> void:
	if _foe == null or _foe not in battle.horde.all:
		_foe = null
		battle.items.top_up(_dummy)
		if _post and not _way and not _errand.is_finite():
			# Looks out over the wall.
			var gate: FortShell.Gate = battle.shell.gates[_post[1]]
			_dummy.follows_aim = true
			_dummy.aim = Vector3(gate.out.x, -0.05, gate.out.y).normalized()
		return
	_seen_for += delta
	_until_burst -= delta
	_dummy.follows_aim = true
	var tall := Horde.TALL[_foe.kind]
	var at := _foe.at + Vector3.UP * tall * (0.8 if skill > 0.6 or _foe.kind == Horde.Kind.LID else 0.55)
	var gap := at - Aiming.eye(_dummy)
	if _use_special(me, gap, delta) or not Weapon.is_gun(_dummy.item):
		return
	var kind: Weapon.Shot = Weapon.SHOT_OF[_dummy.item]
	var seconds := gap.length() / Weapon.SPEED[kind]
	gap += Vector3(_foe.speed.x, 0, _foe.speed.y) * seconds
	gap.y += Weapon.fallen(kind, seconds)
	var straight := gap.normalized()
	_dummy.aim = (straight + straight.cross(Vector3.UP).normalized() * _miss.x + Vector3.UP * _miss.y).normalized()
	if _dummy.item in Weapon.AUTOMATIC:
		_dummy.swing_held = _until_burst < 0.0
		if _until_burst < -randf_range(BURST.x, BURST.y):
			_pause()
	elif _until_burst < 0.0:
		_pause()
		battle.items.use(_dummy)


func _use_special(me: FlagMatch.Player, gap: Vector3, delta: float) -> bool:
	_until_special -= delta
	_special_for -= delta
	var special: Item.Kind = FlagMatch.ROLES[me.role][1]
	var reach := ROCKET_RANGE if special == Item.Kind.BAZOOKA else TOSS_RANGE
	var far := gap.length()
	var is_worth_it := _foe.kind in Horde.BIG or _crowd_around(_foe.at) >= BUNCH
	if _until_special > 0.0 or not is_worth_it or far < reach.x or far > reach.y or not (_dummy.item == special or battle.items.has(_dummy, special)):
		if _dummy.item == special and _special_for <= 0.0:
			_take_gun(me)
		return false
	if _dummy.item != special and not battle.items.switch_to(_dummy, special):
		_until_special = 3.0
		return false
	_special_for = 0.6
	_dummy.aim = gap.normalized() if special == Item.Kind.BAZOOKA else (gap.slide(Vector3.UP).normalized() + Vector3.UP * (far / 26.0 - 0.35)).normalized()
	if _until_special < -0.5:
		battle.items.use(_dummy)
		_until_special = randf_range(5.0, 9.0) * lerpf(1.8, 1.0, skill)
		if special == Item.Kind.DYNAMITE:
			_until_special = -0.5 + 1.2 if battle.items.has_charge_out(_dummy) else 6.0
	return true


func _crowd_around(at: Vector3) -> int:
	return battle.horde.all.filter(func(one: Horde.Attacker) -> bool: return one.at.distance_to(at) < 4.0).size()


func _pause() -> void:
	_until_burst = randf_range(REST.x, REST.y) * lerpf(1.25, 0.55, skill)
	var error: Vector2 = ERROR[0].lerp(ERROR[1], skill)
	var off := lerpf(error.x, error.y, clampf(_seen_for / 2.0, 0.0, 1.0))
	_miss = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * off

#endregion

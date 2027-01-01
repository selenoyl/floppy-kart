class_name BridgeJob
## A robot that is about to blow up a bridge: with dynamite, waiting next to it
## until somebody drives over, or with rockets from where it stands. Only when
## that is of use to its team, and never with a friend on it.

enum Stage { PLANT, WAIT, ROCKETS }

## From when on a bridge is worth it. See worth().
const WORTH_IT := 0.45
## Dynamite may just lie there until someone comes.
const WORTH_A_TRAP := 0.2
const RIDES_FROM := 48.0
const WALKERS_FROM := 34.0
const FRIENDS_FROM := 40.0
const GIVES_UP_AFTER := {Stage.PLANT: 26.0, Stage.WAIT: 60.0, Stage.ROCKETS: 26.0}
## How long it hopes for someone to come along, before it just does it.
const HOPES_FOR := Vector2(9.0, 22.0)
## Out of the way of the bang, next to the road: beside it and from the middle.
const WAITS_AT := Vector2(6.5, 19.0)
const ROCKETS_FROM := 40.0
## Whoever is this close has to be dealt with first, or from this close while it
## hides next to the bridge.
const TOO_CLOSE := 24.0
const FOUND_FROM := 12.0

var bridge: IslandBridge
var stage := Stage.PLANT
## Where to go now, or INF to stay.
var goal := Vector3.INF

var _brain: IslandBrain
var _dummy: Dummy
var _me: FlagMatch.Player
var _clock := 0.0
var _hopes := 0.0
var _since_try := 0.0
## Which end of the bridge it goes back to: 1 or -1.
var _end := 1.0


## How much it would help that team if this bridge was gone, from 0 up.
static func worth(battle: IslandBattle, team: int, which: IslandBridge) -> float:
	if not which.is_whole():
		return 0.0
	var tip := battle.game.posts[0 if which.side < 0.0 else 4]
	var inner := battle.game.posts[1 if which.side < 0.0 else 3]
	# The flag at the tip is hard to get to without it, and hard to get away
	# from.
	var found := 0.0
	if tip.holder == team:
		found = 0.2 if inner.holder == team else 0.5 if inner.holder == 1 - team else 0.4
	elif tip.holder == 1 - team:
		found = 0.45 if inner.holder == team else 0.25 if inner.holder < 0 else 0.0
	for there in battle.game.players:
		if there.back_in >= 0.0 or not is_instance_valid(there.dummy):
			continue
		var ride := there.dummy.kart
		var drives := ride and not ride.stats.floats and not ride.stats.flies and not ride.stats.is_fixed
		var gap := which.to_local(ride.global_position if ride else there.dummy.global_position)
		var is_on := is_on_deck(gap, 0.0)
		if there.team == team:
			var brain: IslandBrain = there.dummy.get_node_or_null("Brain")
			if is_on_deck(gap, 5.0):
				return 0.0
			if drives and gap.length() < FRIENDS_FROM and not (brain and battle.bridge_between(ride.global_position, brain._post) != which):
				# They need it.
				return 0.0
			if brain and not ride and gap.length() < FRIENDS_FROM and battle.bridge_between(there.dummy.global_position, brain._post) == which:
				# They can swim.
				found -= 0.1
		elif is_on:
			found += 0.4
		elif drives and gap.length() < RIDES_FROM:
			found += 0.3
		elif not ride and gap.length() < WALKERS_FROM:
			found += 0.15
	return maxf(found, 0.0)


## Whether that is on the bridge or so close to it, as the bridge sees it.
static func is_on_deck(gap: Vector3, room: float) -> bool:
	return absf(gap.x) < IslandBridge.HALF_WIDTH + room and absf(gap.z) < IslandBridge.HALF + room and gap.y > 1.2 and gap.y < IslandBridge.top(0.0) + 6.0


## The middle of its planks.
static func middle(which: IslandBridge) -> Vector3:
	return which.to_global(Vector3.UP * IslandBridge.top(0.0))


## Whether nothing is in the way of a shot at it from there.
static func is_in_sight(which: IslandBridge, from: Vector3) -> bool:
	var to := middle(which)
	var hit := which.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to + (from - to).normalized() * 0.2, Dummy.WORLD))
	return hit.is_empty() or hit.position.distance_to(to) < IslandBridge.GAP


func _init(brain: IslandBrain, me: FlagMatch.Player, which: IslandBridge, has_dynamite: bool) -> void:
	_brain = brain
	_dummy = me.dummy
	_me = me
	bridge = which
	_hopes = randf_range(HOPES_FOR.x, HOPES_FOR.y)
	if has_dynamite:
		_go(Stage.PLANT, middle(bridge))
	else:
		_go(Stage.ROCKETS, middle(bridge))
	# Back to the side where they have a flag, or else to where it came from.
	var posts := brain.battle.game.posts
	var tip := posts[0 if bridge.side < 0.0 else 4]
	var inner := posts[1 if bridge.side < 0.0 else 3]
	var home := tip if tip.holder == me.team else inner if inner.holder == me.team else null
	_end = signf(bridge.to_local(home.at if home else _dummy.global_position).z)


func _go(next: Stage, to: Vector3) -> void:
	stage = next
	goal = to
	_clock = 0.0
	_since_try = 0.0


## Returns whether there is still something to do. Sets what the dummy does with
## its hands and eyes; the brain walks it to the goal.
func run(delta: float) -> bool:
	_clock += delta
	_since_try += delta
	if not bridge.is_whole() or _clock > GIVES_UP_AFTER[stage] or _dummy.is_afloat():
		return false
	var foe := _brain._foe
	var is_pressed := foe != null and is_instance_valid(foe) and foe.global_position.distance_to(_dummy.global_position) < TOO_CLOSE
	match stage:
		Stage.PLANT:
			return not is_pressed and _plant()
		Stage.WAIT:
			return _wait(_me.since_hurt < 1.5 and _me.health < 1.0 or is_pressed and foe.global_position.distance_to(_dummy.global_position) < FOUND_FROM and not is_on_deck(bridge.to_local(foe.global_position), 1.0))
	return not is_pressed and _shoot_rockets()


func _plant() -> bool:
	var items := _brain.battle.items
	if items.is_charge_near(_dummy, middle(bridge)):
		_go(Stage.WAIT, _brain.battle.map.free_near(bridge.to_global(Vector3(WAITS_AT.x, 0, WAITS_AT.y * _end))))
		return true
	var gap := middle(bridge) - _dummy.global_position
	if gap.slide(Vector3.UP).length() > 2.2:
		return true
	goal = _dummy.global_position
	# Right down in front of the feet.
	_dummy.follows_aim = true
	_dummy.aim = ((gap.slide(Vector3.UP) if gap.slide(Vector3.UP).length() > 0.3 else -_dummy.global_basis.z).normalized() * 0.35 + Vector3.DOWN).normalized()
	if items.switch_to(_dummy, Item.Kind.DYNAMITE) and _since_try > 0.5:
		_since_try = 0.0
		items.use(_dummy)
	return true


func _wait(is_pressed: bool) -> bool:
	var here := _dummy.global_position
	var items := _brain.battle.items
	var is_there := here.distance_to(goal) < 2.0
	if not is_there and not is_pressed:
		return true
	_dummy.follows_aim = true
	_dummy.aim = (middle(bridge) - _dummy.torso.global_position).normalized()
	_dummy.crouch_held = is_there
	if not items.has_charge_out(_dummy):
		# Somebody shot it.
		return false
	if not items.switch_to(_dummy, Item.Kind.DYNAMITE):
		return _dummy.item == Item.Kind.DYNAMITE or items.has(_dummy, Item.Kind.DYNAMITE) or _clock < 3.0
	var gain := worth(_brain.battle, _me.team, bridge)
	var is_safe := here.distance_to(middle(bridge)) > Items.BANG_RANGE + 2.0
	if is_safe and gain > 0.0 and (_has_guests() or is_pressed or _clock > _hopes and gain >= WORTH_IT) and _since_try > 0.3:
		_since_try = 0.0
		items.use(_dummy)
	return not is_pressed


## Someone from the other team right on top of it.
func _has_guests() -> bool:
	return _brain.battle.game.players.any(func(there: FlagMatch.Player) -> bool:
		return there.team != _me.team and there.back_in < 0.0 and is_instance_valid(there.dummy) and is_on_deck(bridge.to_local(there.dummy.global_position), -1.0) and absf(bridge.to_local(there.dummy.global_position).z) < IslandBridge.GAP + 1.5)


func _shoot_rockets() -> bool:
	var items := _brain.battle.items
	var from := Aiming.eye(_dummy)
	var far := from.distance_to(middle(bridge))
	if far < Items.BANG_RANGE + 3.0:
		return false
	if far > ROCKETS_FROM or not is_in_sight(bridge, from):
		goal = middle(bridge)
		return true
	goal = _dummy.global_position
	_dummy.follows_aim = true
	_dummy.aim = (middle(bridge) - from).normalized()
	if not items.switch_to(_dummy, Item.Kind.BAZOOKA):
		return _dummy.item == Item.Kind.BAZOOKA or items.has(_dummy, Item.Kind.BAZOOKA)
	if _since_try > 0.6 and worth(_brain.battle, _me.team, bridge) > 0.0:
		_since_try = 0.0
		items.top_up(_dummy)
		items.use(_dummy)
	return true

class_name Items
extends Node3D
## Runs every item in the level. The host decides what they do; other PCs only
## show what the host says.

## Something that can be seen or heard happened there.
signal shown(what: Event, where: Vector3, which: int)

enum Event { BANG, BOOST, PECK, PLUNK, POP, BONK, UNMOVED, JAB, HAYMAKER, BURST, SHOUT, WHEEL, SHOVE, SLIP, AIRBAG, STOMP, BOWLED, GLOVE, SPLAT, SPROING, FIXED, CLANG, FORE, SQUAWK, SHOT, POT, SCRATCH, TOO_SOON, ARM, LEG, DONK, GLUED, IGNITE, MALFUNCTION, SWATTED, SPLASH, HOLED, SPAT, TRAIN, TRAMPLED, GOLD, OVERBOARD, KABOOM, WRECKED, TRAFFIC, CLOSE_CALL, CRUMP, BROKE, HORN }

const CRATE_REACH := 1.7
## How often a crate holds something only this place has.
const EXTRAS_CHANCE := 0.3
const SPOTS_EVERY := 0.1
## Places of loose things are sent in steps this small, in parts of a metre.
const PLACE_STEPS := 64.0
const NO_KART := 63
const DROP_REACH := 1.5
const RACK_REACH := 1.0
const UPRIGHT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const DROPPED_SECONDS := 15.0
const SECONDS_BEFORE_DROP_IS_FREE := 1.0

const ROPE_RANGE := 40.0
const ROPE_SECONDS := 2.6
const ROPE_WALL_SECONDS := 1.0
## Sideways aim is forgiving: about 25 degrees.
const ROPE_AIM := 0.9
const ROPE_PULL := 30.0
const ROPE_DRAG := 10.0
const ROPE_ENDS_AT := 4.0
const SLINGSHOT_SECONDS := 0.5

const BLOW_SECONDS := 3.0
const BLOW_RANGE := 12.0
const BLOW_AIM := 0.7
const BLOW_PUSH := 28.0
const BLOW_RECOIL := 7.0

const FIZZ_SECONDS := 2.2
const BANG_RANGE := 7.5
const BANG_THROWS_OUT := 5.0
const BANG_SPEED := 15.0
const SODA_FALL := 18.0
const MINE_SECONDS := 14.0
const MINE_REACH := 2.4
const SECONDS_BEFORE_ARMED := 0.5

const GOOSE_SPEED := 35.0
const GOOSE_SECONDS := 14.0
const GOOSE_REACH := 2.2
const GOOSE_RANGE := 160.0
const PECKS := 4
const SECONDS_BETWEEN_PECKS := 0.55

const WRAP_SECONDS := 10.0

## From the first click. Every click until then is a boost.
const GOLDEN_SECONDS := 10.0
const GOLDEN_SPREE := 50

const PUDDLE_SECONDS := 25.0
const PUDDLE_REACH := 1.9
const AIRBAG_THROWS_OUT := 3.2
const AIRBAG_HOP := 6.5
const BOWLING_SPEED := 36.0
const BOWLING_SECONDS := 7.0
const BOWLING_REACH := 1.9
const BOWLING_SIZE := 0.62
const LEAP := 12.5
const LEAP_FORWARD := 4.0
const LEAST_LEAP_SECONDS := 0.4
const STOMP_RANGE := 7.0
const REPAIR_BOOST_SECONDS := 1.0
const REPAIR_REACH := 5.0
## Dents a freshly mended kart can take on top of the usual.
const TOUGHNESS := 1.0
const GLOVE_RANGE := 13.0
const GLOVE_AIM := 0.8
const GLOVE_SPEED := 17.0
const GLOVE_SECONDS := 0.45
const PIE_SPEED := 34.0
const PIE_RANGE := 45.0
const PIE_REACH := 1.6
const PIE_SECONDS := 4.0
const PIED_SECONDS := 5.0

const BLAST_RANGE := 8.0
const BLAST_AIM := 0.8
const BLAST_SPEED := 9.0
const BLAST_RECOIL := 8.0
const NUTS := 10
## From the driver's seat, shots look for someone this far away.
const DRIVE_BY_RANGE: Array[float] = [0.0, 38.0, 60.0, 55.0, 130.0, 70.0, 0.0, 0.0, 90.0, 0.0]
## Up there, everything is further apart.
const PLANES_FURTHER := 2.0
## The share of what hurts a bomber that a fighter feels.
const NIMBLE := 0.55
## A shot this close to a driver hits them, even if it misses the kart.
const BULLET_SHOVE := 0.35
const BULLET_RATTLE := 0.45
const SLUG_SPEED := 13.0
const SLUG_REACH := 0.95
const EYE_TO_SIGHTS := 0.17
const COVER_WITHIN := 8.0
const ROCKET_POWER := 1.0
const SHELL_POWER := 1.25
const GRENADE_POWER := 1.15
const CHARGE_POWER := 1.3
## How close to its middle a bullet has to pass, and how far off another bang
## still sets it off, a moment later.
const CHARGE_SIZE := 0.3
const CHARGE_HEARS := 4.5
const CHARGE_FUSE := 0.14
const BOMB_POWER := 1.45
const BOMBS := 2
const BOMB_RELOAD := 7.0
const BOMB_PAUSE := 0.3
const BLAMED_FOR := 8.0
const TOSS_UP := 0.3
const TOSS_BOUNCE := 0.38
const GUN_RELOAD := 0.09
const CANNON_RELOAD := 1.7
## The gun of a humvee never runs out, but gets this much hotter with each shot.
## At 1 it stops until it has cooled down all the way.
const HEAT_A_SHOT := 0.021
const FLAK_RELOAD := 0.13
const FLAK_HEAT := 0.022
## Close enough to something in the air to go off.
const FLAK_NEAR := 3.2
const FROM_TURRET := 1.2
const FLAK_IS_WORSE := 1.4
const COOLS := 0.4
const COOLS_AFTER := 0.3
const CANNON_RECOIL := 3.5
const SPREAD := 0.012
const MOST_SHOT_SOUNDS := 10
const BALL_SHOVE := 1.5
## Hits in a row that spin a kart out, and how many wear off each second.
const RATTLED_AT := 6.0
## This many bullets in a driver, and out they go.
const PEPPERED_AT := 9.0
const PEPPER_WEARS_OFF := 1.5
const RATTLES_OFF := 1.4

const JET_SECONDS := 15.0
## How it yanks a driver out: this far up at once, and this fast from there.
const JET_YANK := 1.5
const JET_YANK_SPEED := 9.0

const GLUE_RANGE := 18.0
const GLUE_AIM := 0.6
## How far apart two karts may be to get stuck to each other.
const GLUE_REACH := 16.0
const GLUE_SECONDS := 10.0
const GLUE_LENGTH := 2.7
const GLUE_SPRING := 14.0
const GLUE_DAMPING := 3.0
const GLUE_MOST := 42.0

## Something loose in the world: a dropped item, a flying soda crate or a goose.
class Thing:
	var id: int
	var kind: Item.Kind
	## Waiting to be picked up, rather than doing its job.
	var is_dropped := false
	## Lying in its own place, so it stays.
	var is_waiting := false
	## Stands in a rack on the wall.
	var is_racked := false
	var node: Node3D
	var speed := Vector3.ZERO
	var age := 0.0
	var owner: Dummy
	var target: Dummy
	var is_mine := false
	var pecks := 0
	var until_peck := 0.0
	## Bowling balls: how far along the road, which way and how far to the side.
	var way := 1.0
	var side := 0.0
	var along := -1.0
	var hits := []
	## Dropped guns: shots left in it, or -1 when it is full.
	var ammo := -1
	var loaded := -1
	## Other PCs only: where the host has it.
	var place := Vector3.ZERO
	var yaw := 0.0

## A plunger stuck to a kart, or to a point if there is no kart.
class Rope:
	var from: Dummy
	var to: Kart
	var point: Vector3
	var left: float
	var node: Node3D
	## A boxing glove instead of a plunger.
	var is_glove := false
	## Superglue between "to" and this one.
	var other: Kart
	var age := 0.0

## Anything a gun shoots, in flight. Every PC flies its own; only the host's hurt.
class Shot:
	var node: Node3D
	var speed: Vector3
	var left: float
	var kind := Weapon.Shot.NUTS
	var by: Dummy
	var bounces := 0
	## How far it has come, and where the tip of the gun was from its start.
	var flown := 0.0
	var aside := Vector3.ZERO
	## Dynamite that is about to go off, rather than being forgotten.
	var is_lit := false
	## Out of a gun that is bolted onto something, or out of a Heavy's.
	var is_big := false
	var is_spray := false
	## How much harder it hits than one of an ordinary gun.
	var power := 1.0
	## From one of a horde.
	var is_hostile := false
	## Whoever shot it, and what they sit in.
	var skips: Array[RID] = []

var road: TrackRoad
var is_host := true

var _crates: Array[ItemCrate] = []
var _things: Array[Thing] = []
var _ropes: Array[Rope] = []
var _next_id := 0
var _was_limp := {}
## Karts in the middle of a leap, and for how long.
var _leaps := {}
var _shots: Array[Shot] = []
var _shot_sounds: Array[AudioStreamPlayer3D] = []
var _next_sound := 0
## Seconds until each dummy can shoot again.
var _since_spots := 0.0
var _reloads := {}
## Shots each has left, and how badly each kart was hit lately.
## Golden wheels in use: seconds left and clicks so far.
var _golden := {}
var _ammo := {}
var _rattled := {}
var _peppered := {}
var _spots: Array[WeaponSpot] = []

static var _shot_meshes: Array[Mesh] = []

@onready var _level: Level = get_parent()


func _ready() -> void:
	is_host = multiplayer.is_server()
	add_to_group("items")
	_crates.assign(get_tree().get_nodes_in_group("item_crates"))
	_spots.assign(get_tree().get_nodes_in_group("weapon_spots"))
	for spot in _spots:
		spot.away_for = spot.seconds
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		kart.crashed.connect(_on_kart_crashed.bind(kart))
		kart.wrecked.connect(_on_wrecked.bind(kart))
		kart.lost_wheel.connect(func(at: Vector3) -> void: happen(Event.WHEEL, at + Vector3.UP * 0.6))


## Back to how everything was before anyone picked anything up.
func clear() -> void:
	for thing in _things:
		thing.node.queue_free()
	_things.clear()
	for rope in _ropes:
		rope.node.queue_free()
	_ropes.clear()
	for crate in _crates:
		crate.is_here = true
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		dummy.empty_pockets()
		dummy.is_pied = false
	_leaps.clear()
	_golden.clear()
	_pockets.clear()
	_came_with.clear()
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if not kart.obeys_host and not kart.is_puppet:
			kart.fix()


func _physics_process(delta: float) -> void:
	for shot: Shot in _shots.duplicate():
		_fly(shot, delta)
	if not is_host:
		for thing in _things:
			_glide(thing)
		for rope in _ropes:
			rope.age += delta
		_push_own_kart()
		_show_ropes()
		return
	_run_crates(delta)
	_run_spots(delta)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		_run_dummy(dummy, delta)
	for thing: Thing in _things.duplicate():
		_run_thing(thing, delta)
	for rope: Rope in _ropes.duplicate():
		rope.age += delta
		_run_rope(rope, delta)
	_run_leaps(delta)
	_cool_guns(delta)
	for driver: Variant in _peppered.keys():
		_peppered[driver] -= PEPPER_WEARS_OFF * delta
		if _peppered[driver] <= 0.0 or not is_instance_valid(driver) or driver.kart == null:
			_peppered.erase(driver)
	for kart: Variant in _rattled.keys():
		_rattled[kart] -= RATTLES_OFF * delta
		if _rattled[kart] <= 0.0 or not is_instance_valid(kart):
			_rattled.erase(kart)
	_show_ropes()


#region Picking up and dropping

func _run_crates(delta: float) -> void:
	var takers := _who_can_take()
	for crate in _crates:
		if crate.is_here:
			var taker := _who_touches(crate.global_position, CRATE_REACH, takers)
			if taker:
				taker.item = Item.draw(_level.place_share(taker), _level.malfunction_share()) if _level.crate_extras.is_empty() or randf() > EXTRAS_CHANCE else _level.crate_extras.pick_random()
				if _level.only_item != Item.Kind.NONE:
					taker.item = _level.only_item
				crate.is_here = false
				crate.away_left = ItemCrate.SECONDS_AWAY
		else:
			crate.away_left -= delta
			if crate.away_left <= 0.0:
				crate.is_here = true


## Puts lost weapons back where they belong.
func _run_spots(delta: float) -> void:
	# No hurry.
	_since_spots += delta
	if _since_spots < SPOTS_EVERY:
		return
	delta = _since_spots
	_since_spots = 0.0
	for spot in _spots:
		var is_taken := _things.any(func(thing: Thing) -> bool:
			return thing.is_waiting and thing.kind == spot.kind and thing.node.global_position.distance_to(spot.global_position) < (0.1 if spot.is_rack else 1.5))
		if is_taken:
			spot.away_for = 0.0
			continue
		if not spot.is_endless and _count(spot.kind) >= _spots.filter(func(other: WeaponSpot) -> bool: return other.kind == spot.kind).size():
			continue
		spot.away_for += delta
		if spot.away_for > spot.seconds:
			var thing := _add_thing(spot.kind, spot.global_position, true)
			thing.is_waiting = true
			thing.is_racked = spot.is_rack
			if spot.is_rack:
				thing.node.basis = UPRIGHT


## How many of a weapon there are, held or lying about.
func _count(kind: Item.Kind) -> int:
	var held := get_tree().get_nodes_in_group("dummies").filter(func(dummy: Dummy) -> bool: return dummy.item == kind and not dummy.is_in_group("golfers"))
	return held.size() + _things.filter(func(thing: Thing) -> bool: return thing.kind == kind).size()


## The closest weapon lying within reach, or null.
func weapon_near(point: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	for thing in _things:
		var gap := thing.node.global_position.distance_to(point)
		if thing.is_dropped and Weapon.is_one(thing.kind) and gap < reach:
			best = thing.node
			reach = gap
	return best


func _who_touches(point: Vector3, reach: float, takers: Dictionary) -> Dummy:
	for dummy: Dummy in takers:
		var gap: Vector3 = takers[dummy] - point
		if absf(gap.x) < reach and Vector2(gap.x, gap.z).length() < reach and absf(gap.y) < 2.0 and _has_room(dummy):
			return dummy
	return null


func _has_room(dummy: Dummy) -> bool:
	if _level.has_pockets and _pockets.has(dummy) and Weapon.is_gun(dummy.item):
		return _pockets[dummy].size() < 2
	return dummy.item == Item.Kind.NONE or dummy.item == _level.spare_gun


## Everyone with a free hand, and where they are.
func _who_can_take() -> Dictionary:
	var found := {}
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.takes_items and _has_room(dummy) and dummy.state in [Dummy.State.DRIVING, Dummy.State.ON_FOOT] and not dummy.lost & Dummy.ARM_R and not dummy.is_blowing:
			found[dummy] = dummy.kart.global_position if dummy.kart else dummy.global_position
	return found


func _run_dummy(dummy: Dummy, delta: float) -> void:
	var is_limp := dummy.state == Dummy.State.LIMP
	if _golden.has(dummy):
		_golden[dummy][0] -= delta
		if _golden[dummy][0] <= 0.0 or is_limp or dummy.item != Item.Kind.GOLDEN_WHEEL:
			_use_up_gold(dummy)
	if is_limp and not _was_limp.get(dummy, false):
		if dummy.item != Item.Kind.NONE and not _keeps(dummy):
			_drop(dummy)
		dummy.is_blowing = false
		dummy.is_wrapped = false
		dummy.is_fizzing = false
		dummy.is_jetting = false
	_was_limp[dummy] = is_limp
	if _reloads.has(dummy):
		_reloads[dummy] -= delta
		if _reloads[dummy] <= 0.0:
			_reloads.erase(dummy)
	if has_turret(dummy) and dummy.swing_held and (dummy.item == Item.Kind.NONE or Weapon.is_gun(dummy.item)):
		_fire_turret(dummy)
	if dummy.state == Dummy.State.DRIVING and dummy.spot == 0 and dummy.kart.stats.flies:
		_run_bombs(dummy, delta)
	if _pockets.has(dummy):
		_run_pockets(dummy, delta)
	if Weapon.is_gun(dummy.item):
		if not _ammo.has(dummy):
			# Just found, and whoever plays gets to know what is in it.
			fill(dummy)
		if _level.has_magazines:
			_run_magazine(dummy, delta)
		if dummy.item in Weapon.AUTOMATIC and dummy.swing_held:
			_shoot(dummy)
	else:
		_ammo.erase(dummy)
		_magazines.erase(dummy)
		dummy.is_loading = false
	if dummy.is_jetting:
		dummy.item_left -= delta
		if dummy.item_left <= 0.0 or dummy.kart:
			dummy.is_jetting = false
			happen(Event.POP, dummy.torso.global_position)
	if dummy.is_pied:
		dummy.pied_left -= delta
		dummy.is_pied = dummy.pied_left > 0.0
	if dummy.is_wrapped or dummy.is_blowing or dummy.is_fizzing:
		dummy.item_left -= delta
		if dummy.is_blowing:
			_blow(dummy, delta)
		if dummy.item_left <= 0.0 or dummy.is_fizzing and dummy.kart == null:
			dummy.is_blowing = false
			dummy.is_wrapped = false
			dummy.is_fizzing = false


## Clicks as fast as anyone can, until the time is up.
func _spin_gold(dummy: Dummy) -> void:
	if dummy.kart == null or dummy.is_blowing or dummy.is_fizzing or dummy.is_jetting:
		return
	if not _golden.has(dummy):
		_golden[dummy] = [GOLDEN_SECONDS, 0]
	_golden[dummy][1] += 1
	if _golden[dummy][1] == GOLDEN_SPREE:
		get_tree().call_group("feats", "credit", dummy, "golden_sprees")
	dummy.kart.spur()
	happen(Event.GOLD, dummy.kart.global_position + dummy.kart.global_basis.z, get_tree().get_nodes_in_group("karts").find(dummy.kart))


func _use_up_gold(dummy: Dummy) -> void:
	_golden.erase(dummy)
	if dummy.item == Item.Kind.GOLDEN_WHEEL:
		dummy.item = Item.Kind.NONE
		happen(Event.POP, dummy.torso.global_position)


func _drop(dummy: Dummy) -> void:
	if dummy.item == _level.spare_gun:
		dummy.item = Item.Kind.NONE
		return
	if _golden.has(dummy):
		_use_up_gold(dummy)
		return
	var thing := _add_thing(dummy.item, dummy.torso.global_position, true)
	thing.speed = dummy.torso.linear_velocity * 0.3 + Vector3.UP * 4.0
	if Weapon.is_gun(dummy.item):
		thing.ammo = _ammo.get(dummy, -1)
		if _magazines.has(dummy):
			thing.loaded = _magazines[dummy].shots
	_ammo.erase(dummy)
	_magazines.erase(dummy)
	dummy.item = Item.Kind.NONE


## Throws away what a dummy has, far enough that it doesn't pick it up again.
func drop_from(dummy: Dummy) -> void:
	if is_host and dummy.item != Item.Kind.NONE and not _keeps(dummy):
		_drop(dummy)


func drop(dummy: Dummy) -> void:
	if _keeps(dummy) or _has_room(dummy) or dummy.state not in [Dummy.State.DRIVING, Dummy.State.ON_FOOT]:
		return
	if _golden.has(dummy):
		_use_up_gold(dummy)
		return
	_drop(dummy)
	var thing: Thing = _things.back()
	if dummy.kart:
		# Over the back.
		thing.speed = dummy.kart.linear_velocity * 0.3 + dummy.kart.global_basis.z * 6.0 + Vector3.UP * 5.0
	else:
		thing.speed = dummy.velocity + way_of(dummy) * 6.0 + Vector3.UP * 4.0


## What people carry besides what is in their hands, as [kind, shots left, shots
## in the magazine], where the level has pockets. Host only.
var _pockets := {}
## What they each started out with.
var _came_with := {}
var _until_one_more := {}


## Nothing but these, all full, and the first one in hand.
func stock(dummy: Dummy, kinds: Array) -> void:
	_came_with[dummy] = kinds
	_pockets[dummy] = kinds.slice(1).map(func(kind: Item.Kind) -> Array: return [kind, full(kind, dummy.kit), Arsenal.magazine(kind, dummy.kit)])
	dummy.item = kinds[0]
	fill(dummy)


## Somebody who already has things on them gets more: whatever they haven't got
## yet, and everything else is full again.
func stock_up(dummy: Dummy, kinds: Array) -> void:
	if not _pockets.has(dummy):
		return
	_came_with[dummy] = kinds
	for kind: Item.Kind in kinds:
		if dummy.item != kind and not _pockets[dummy].any(func(entry: Array) -> bool: return entry[0] == kind):
			_pockets[dummy].append([kind, 0, 0])
	for entry: Array in _pockets[dummy]:
		if Weapon.is_gun(entry[0]):
			entry[1] = full(entry[0], dummy.kit)
			entry[2] = mini(entry[1], Arsenal.magazine(entry[0], dummy.kit))
	dummy.is_loading = false
	fill(dummy)


## Puts away what is in hand and takes out the next.
func swap(dummy: Dummy) -> void:
	if not is_host or not _pockets.has(dummy) or _pockets[dummy].is_empty() or dummy.is_jetting or dummy.state not in [Dummy.State.ON_FOOT, Dummy.State.DRIVING]:
		return
	var next: Array = _pockets[dummy].pop_front()
	if dummy.item != Item.Kind.NONE:
		_pockets[dummy].append(_put_away(dummy))
	_take_out(dummy, next)


## Takes out the first, second or third thing it carries. What it came with
## goes first, so that a number always means the same.
func pick(dummy: Dummy, number: int) -> void:
	if not is_host or not _pockets.has(dummy) or dummy.is_jetting or dummy.state not in [Dummy.State.ON_FOOT, Dummy.State.DRIVING]:
		return
	var carried: Array = _pockets[dummy].map(func(entry: Array) -> int: return entry[0])
	if dummy.item != Item.Kind.NONE:
		carried.append(dummy.item)
	var own: Array = _came_with.get(dummy, [])
	var all: Array = own.filter(func(kind: int) -> bool: return kind in carried) + carried.filter(func(kind: int) -> bool: return kind not in own)
	if number >= all.size() or all[number] == dummy.item:
		return
	for i in _pockets[dummy].size():
		if _pockets[dummy][i][0] == all[number]:
			var next: Array = _pockets[dummy].pop_at(i)
			if dummy.item != Item.Kind.NONE:
				_pockets[dummy].append(_put_away(dummy))
			_take_out(dummy, next)
			return


## Whether a robot has this one on it, and gets it out if so.
func switch_to(dummy: Dummy, kind: Item.Kind) -> bool:
	if dummy.item == kind:
		return true
	if _pockets.has(dummy) and _pockets[dummy].any(func(entry: Array) -> bool: return entry[0] == kind and (entry[1] > 0 or kind in Weapon.ENDLESS)):
		for tries in 2:
			if dummy.item != kind:
				swap(dummy)
	return false


## Whether that is in the pocket, with something left in it.
func has(dummy: Dummy, kind: Item.Kind) -> bool:
	return _pockets.has(dummy) and _pockets[dummy].any(func(entry: Array) -> bool: return entry[0] == kind and entry[1] > 0)


## Whether dynamite this one threw lies close to there.
func is_charge_near(dummy: Dummy, at: Vector3) -> bool:
	return _shots.any(func(shot: Shot) -> bool: return shot.kind == Weapon.Shot.CHARGE and shot.by == dummy and shot.node.global_position.distance_to(at) < 3.5)


func _put_away(dummy: Dummy) -> Array:
	var is_gun := Weapon.is_gun(dummy.item)
	var entry := [dummy.item, _shots_left(dummy) if is_gun else 0, _magazine_of(dummy).shots if is_gun and _level.has_magazines else 0]
	_ammo.erase(dummy)
	_magazines.erase(dummy)
	dummy.is_loading = false
	return entry


func _take_out(dummy: Dummy, entry: Array) -> void:
	dummy.item = entry[0]
	if Weapon.is_gun(dummy.item):
		_ammo[dummy] = entry[1]
		if _level.has_magazines:
			_magazine_of(dummy).shots = entry[2]
		_tell_ammo(dummy)


## Makes room in the hand for something found.
func _pocket(dummy: Dummy) -> void:
	if _pockets.has(dummy) and dummy.item != Item.Kind.NONE:
		_pockets[dummy].push_front(_put_away(dummy))


## Guns stay with whoever has pockets, whatever happens to them.
func _keeps(dummy: Dummy) -> bool:
	return _pockets.has(dummy) and Weapon.is_gun(dummy.item)


## Takes the gun out again after using something else up, and finds another
## rocket or grenade every now and then.
func _run_pockets(dummy: Dummy, delta: float) -> void:
	var others: Array = _pockets[dummy]
	if dummy.item == Item.Kind.NONE and not others.is_empty() and not dummy.is_jetting and dummy.state in [Dummy.State.ON_FOOT, Dummy.State.DRIVING]:
		_take_out(dummy, others.pop_front())
	for entry: Array in others:
		if entry[0] in Weapon.COMES_BACK and entry[1] < full(entry[0], dummy.kit) and _is_time_for_more(dummy, entry[0], delta):
			entry[1] += 1
			entry[2] = mini(entry[1], Arsenal.magazine(entry[0], dummy.kit))
	if dummy.item in Weapon.COMES_BACK and _shots_left(dummy) < full(dummy.item, dummy.kit) and _is_time_for_more(dummy, dummy.item, delta):
		_ammo[dummy] = _shots_left(dummy) + 1
		_tell_ammo(dummy)


func _is_time_for_more(dummy: Dummy, kind: Item.Kind, delta: float) -> bool:
	var which := [dummy, kind]
	_until_one_more[which] = _until_one_more.get(which, Arsenal.comes_back(kind, dummy.kit)) - delta
	if _until_one_more[which] > 0.0:
		return false
	_until_one_more.erase(which)
	return true


func _add_thing(kind: Item.Kind, at: Vector3, is_dropped := false) -> Thing:
	var thing := Thing.new()
	_next_id = (_next_id + 1) % 256
	thing.id = _next_id
	thing.kind = kind
	thing.is_dropped = is_dropped
	_place_thing(thing, at)
	_things.append(thing)
	return thing


func _place_thing(thing: Thing, at: Vector3) -> void:
	var is_puddle := thing.kind == Item.Kind.GREASE and not thing.is_dropped
	thing.node = (Item.PUDDLE if is_puddle else Item.MODELS[thing.kind]).instantiate()
	Welder.weld_alike(thing.node, Weapon.loose_parts(thing.kind))
	if thing.kind == Item.Kind.BOWLING and not thing.is_dropped:
		thing.node.scale = Vector3.ONE * BOWLING_SIZE / 0.28
	thing.place = at
	add_child(thing.node)
	thing.node.global_position = at


func _remove_thing(thing: Thing) -> void:
	thing.node.queue_free()
	_things.erase(thing)

#endregion
#region Using

## Uses what a dummy has, ahead of it or behind it.
func use(dummy: Dummy, backwards := false) -> void:
	if dummy.item == Item.Kind.NONE or dummy.state not in [Dummy.State.DRIVING, Dummy.State.ON_FOOT]:
		return
	var kind := dummy.item
	if kind == Item.Kind.GOLDEN_WHEEL:
		_spin_gold(dummy)
		return
	if Weapon.is_one(kind):
		if Weapon.is_gun(kind):
			_shoot(dummy)
		elif kind == Item.Kind.JETPACK and not (dummy.is_wrapped or dummy.is_blowing or dummy.is_fizzing or dummy.is_jetting):
			dummy.item = Item.Kind.NONE
			if dummy.kart:
				_yank_out(dummy)
			dummy.is_jetting = true
			dummy.item_left = JET_SECONDS
			happen(Event.IGNITE, dummy.torso.global_position)
		return
	if kind == Item.Kind.WRAP and dummy.kart == null:
		return
	if kind == Item.Kind.TOOLBOX and _kart_to_mend(dummy) == null:
		return
	if dummy.is_wrapped or dummy.is_blowing or dummy.is_fizzing or dummy.is_jetting:
		return
	var pair := _pair_to_glue(dummy) if kind == Item.Kind.GLUE else []
	if kind == Item.Kind.GLUE and pair.is_empty() or kind == Item.Kind.MALFUNCTION and Malfunction.is_on(_level):
		return
	dummy.item = Item.Kind.NONE
	dummy.aims_back = backwards
	match kind:
		Item.Kind.PLUNGER:
			_fire_plunger(dummy)
		Item.Kind.BLOWER:
			dummy.is_blowing = true
			dummy.item_left = BLOW_SECONDS
		Item.Kind.SODA:
			if dummy.kart and not backwards:
				dummy.is_fizzing = true
				dummy.item_left = FIZZ_SECONDS
				boost(dummy.kart, FIZZ_SECONDS)
			else:
				_throw_soda(dummy, backwards)
		Item.Kind.GOOSE:
			var goose := _add_thing(kind, _start_of(dummy) + way_of(dummy) * 1.8)
			goose.owner = dummy
		Item.Kind.WRAP:
			dummy.is_wrapped = true
			dummy.item_left = WRAP_SECONDS
		Item.Kind.GREASE:
			_spill(dummy)
		Item.Kind.AIRBAG:
			_set_off_airbag(dummy)
		Item.Kind.BOWLING:
			_bowl(dummy)
		Item.Kind.SPRING:
			_leap(dummy)
		Item.Kind.TOOLBOX:
			_mend(_kart_to_mend(dummy))
		Item.Kind.GLOVE:
			_punch_with_glove(dummy)
		Item.Kind.PIE:
			_throw_pie(dummy)
		Item.Kind.GLUE:
			_glue(dummy, pair)
		Item.Kind.MALFUNCTION:
			happen(Event.MALFUNCTION, _start_of(dummy))


## The kart a dummy would hit by firing now, if any.
func kart_in_sight(dummy: Dummy, reach := ROPE_RANGE, aim := ROPE_AIM) -> Kart:
	var from := _start_of(dummy)
	var way := way_of(dummy)
	var best: Kart = null
	var best_distance := reach
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position - from
		if kart != dummy.kart and gap.length() < best_distance and gap.normalized().dot(way) > aim:
			best = kart
			best_distance = gap.length()
	return best


func _start_of(dummy: Dummy) -> Vector3:
	return dummy.kart.global_position + Vector3.UP * 0.5 if dummy.kart else dummy.torso.global_position


## Where a dummy's items go: the way the kart points, or the way the dummy is
## facing on foot.
static func way_of(dummy: Dummy) -> Vector3:
	if dummy.kart == null:
		# Where they look, even if the body hasn't quite turned that way.
		return (-dummy.global_basis.z).rotated(Vector3.UP, dummy.look_wanted.y)
	return dummy.kart.global_basis.z if dummy.aims_back else -dummy.kart.global_basis.z


func _fire_plunger(dummy: Dummy) -> void:
	var rope := Rope.new()
	rope.from = dummy
	rope.to = kart_in_sight(dummy)
	rope.left = ROPE_SECONDS
	if rope.to == null:
		var from := _start_of(dummy)
		var ray := PhysicsRayQueryParameters3D.create(from, from + way_of(dummy) * ROPE_RANGE, Dummy.WORLD)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		rope.point = hit.position if hit else ray.to
		rope.left = ROPE_WALL_SECONDS if hit else 0.25
	_ropes.append(rope)
	happen(Event.PLUNK, rope.to.global_position if rope.to else rope.point)


func _run_rope(rope: Rope, delta: float) -> void:
	rope.left -= delta
	if rope.other:
		if rope.left <= 0.0 or not is_instance_valid(rope.from) or not is_instance_valid(rope.to):
			happen(Event.POP, rope.point)
			_cut(rope)
		else:
			_pull_rope(rope)
		return
	var is_gone := not is_instance_valid(rope.from) or rope.from.state not in [Dummy.State.DRIVING, Dummy.State.ON_FOOT]
	if is_gone or rope.left <= 0.0:
		_cut(rope)
		return
	if rope.is_glove:
		return
	var end := rope.to.global_position if rope.to else rope.point
	var gap := end - _start_of(rope.from)
	if gap.length() < ROPE_ENDS_AT:
		if rope.from.kart and rope.to:
			boost(rope.from.kart, SLINGSHOT_SECONDS)
		_cut(rope)
		return
	_pull_rope(rope)


func _pull_rope(rope: Rope) -> void:
	if rope.other:
		_pull_glue(rope)
		return
	var end := rope.to.global_position if rope.to else rope.point
	var pull := (end - _start_of(rope.from)).normalized()
	_push_kart(rope.from.kart, pull * ROPE_PULL)
	_push_kart(rope.to, -pull * (ROPE_DRAG if rope.from.kart else ROPE_PULL))


## Two karts that want to be one.
func _pull_glue(rope: Rope) -> void:
	var gap := rope.other.global_position - rope.to.global_position
	if gap.length() < 0.1:
		return
	var way := gap.normalized()
	var apart := (rope.other.linear_velocity - rope.to.linear_velocity).dot(way)
	var pull := clampf((gap.length() - GLUE_LENGTH) * GLUE_SPRING + apart * GLUE_DAMPING, -GLUE_MOST, GLUE_MOST)
	# The heavier one is pulled about less.
	var share := rope.other.mass / (rope.other.mass + rope.to.mass)
	_push_kart(rope.to, way * pull * share)
	_push_kart(rope.other, -way * pull * (1.0 - share))


## The jetpack goes. The kart stays.
func _yank_out(dummy: Dummy) -> void:
	var kart := dummy.kart
	dummy.place_at(kart.global_position + Vector3.UP * JET_YANK * kart.size, kart.global_rotation.y)
	dummy.velocity = kart.linear_velocity + Vector3.UP * JET_YANK_SPEED


## The kart in front, or else the closest one, and whatever is next to it.
func _pair_to_glue(dummy: Dummy) -> Array:
	var free := get_tree().get_nodes_in_group("karts").filter(func(kart: Kart) -> bool:
		return kart.is_visible_in_tree() and not _ropes.any(func(rope: Rope) -> bool: return rope.other and kart in [rope.to, rope.other]))
	var first := dummy.kart
	if first == null or first not in free:
		first = _closest(free, dummy.global_position, GLUE_REACH)
	if first == null:
		return []
	free.erase(first)
	var second := kart_in_sight(dummy, GLUE_RANGE, GLUE_AIM)
	if second == null or second not in free:
		second = _closest(free, first.global_position, GLUE_REACH)
	return [first, second] if second else []


func _closest(karts: Array, to: Vector3, reach: float) -> Kart:
	var best: Kart = null
	for kart: Kart in karts:
		var gap := kart.global_position.distance_to(to)
		if gap < reach:
			best = kart
			reach = gap
	return best


func _glue(dummy: Dummy, pair: Array) -> void:
	glue(dummy, pair[0], pair[1], GLUE_SECONDS)


## Lets go of whatever this kart is glued to.
func unglue(kart: Kart) -> void:
	for rope: Rope in _ropes.duplicate():
		if rope.other and kart in [rope.to, rope.other]:
			_cut(rope)


func glue(dummy: Dummy, one: Kart, other: Kart, seconds: float) -> void:
	var rope := Rope.new()
	rope.from = dummy
	rope.to = one
	rope.other = other
	rope.left = seconds
	_ropes.append(rope)
	happen(Event.GLUED, (rope.to.global_position + rope.other.global_position) / 2.0 + Vector3.UP)


## Karts copied from the host already move the way it says.
func _push_kart(kart: Kart, push: Vector3) -> void:
	if kart and not kart.is_puppet:
		kart.apply_central_force(push * kart.mass * kart.push_share())


## Other PCs only: what items do to the kart driven here, without waiting to be
## told by the host.
func _push_own_kart() -> void:
	for rope in _ropes:
		if is_instance_valid(rope.from) and not rope.is_glove:
			_pull_rope(rope)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.is_blowing:
			_blow_karts(dummy)


func _cut(rope: Rope) -> void:
	if rope.node:
		rope.node.queue_free()
	_ropes.erase(rope)


func _show_ropes() -> void:
	for rope in _ropes:
		if not is_instance_valid(rope.from):
			continue
		if rope.other:
			_show_glue(rope)
			continue
		if rope.node == null:
			rope.node = (preload("res://items/glove_rope.tscn") if rope.is_glove else preload("res://items/rope.tscn")).instantiate()
			add_child(rope.node)
		var from := rope.from.torso.global_position
		var to := rope.to.global_position + Vector3.UP * 0.4 if rope.to else rope.point
		if rope.is_glove:
			# Out like a shot, then back again.
			to = from.lerp(to, sin(clampf(rope.age / GLOVE_SECONDS, 0.02, 0.98) * PI))
		if from.distance_to(to) < 0.1:
			continue
		var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
		rope.node.global_transform = Transform3D(Basis.looking_at(to - from, up), from)
		rope.node.get_node("Line").scale.z = from.distance_to(to)
		rope.node.get_node("End").position.z = -from.distance_to(to)


func is_glued(kart: Kart) -> bool:
	return _ropes.any(func(rope: Rope) -> bool: return rope.other and kart in [rope.to, rope.other])


func _show_glue(rope: Rope) -> void:
	if rope.node == null:
		rope.node = preload("res://items/glue_rope.tscn").instantiate()
		add_child(rope.node)
	var from := rope.to.global_position + Vector3.UP * 0.3
	var to := rope.other.global_position + Vector3.UP * 0.3
	rope.point = (from + to) / 2.0
	if from.distance_to(to) < 0.1:
		return
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
	rope.node.global_transform = Transform3D(Basis.looking_at(to - from, up), rope.point)
	# Thinner the further it is stretched.
	var far := from.distance_to(to)
	var thick := clampf(GLUE_LENGTH / far, 0.35, 1.3)
	rope.node.scale = Vector3(thick, thick, far)


func _blow(dummy: Dummy, delta: float) -> void:
	var from := _start_of(dummy)
	var way := way_of(dummy)
	_blow_karts(dummy)
	for other: Dummy in get_tree().get_nodes_in_group("dummies"):
		var push := _blow_strength(from, way, other.torso.global_position)
		if other != dummy and other.kart == null and push > 0.25:
			if other.state == Dummy.State.LIMP:
				other.torso.linear_velocity += way * push * 40.0 * delta
			else:
				other.knock_out(way * 9.0 + Vector3.UP * 4.0)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var push := _blow_strength(from, way, prop.global_position)
		if push > 0.0:
			prop.sleeping = false
			prop.linear_velocity += (way + Vector3.UP * 0.4) * push * 50.0 * delta


func _blow_karts(dummy: Dummy) -> void:
	var from := _start_of(dummy)
	var way := way_of(dummy)
	_push_kart(dummy.kart, -way * BLOW_RECOIL)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart != dummy.kart:
			_push_kart(kart, way * _blow_strength(from, way, kart.global_position) * BLOW_PUSH)


func _blow_strength(from: Vector3, way: Vector3, at: Vector3) -> float:
	var gap := at - from
	if gap.length() > BLOW_RANGE or gap.normalized().dot(way) < BLOW_AIM:
		return 0.0
	return 1.0 - 0.6 * gap.length() / BLOW_RANGE


func boost(kart: Kart, seconds: float) -> void:
	kart.boost(Kart.Boost.ITEM, seconds)
	if _level.sync:
		happen(Event.BOOST, Vector3(seconds, 0, 0), get_tree().get_nodes_in_group("karts").find(kart))

#endregion
#region Soda, geese and things on the ground

func _throw_soda(dummy: Dummy, backwards: bool) -> void:
	var way := way_of(dummy)
	var soda := _add_thing(Item.Kind.SODA, _start_of(dummy) + way * 1.6 + Vector3.UP * 0.4)
	soda.owner = dummy
	soda.is_mine = backwards
	var speed := dummy.kart.linear_velocity if dummy.kart else dummy.velocity
	soda.speed = speed * (0.4 if backwards else 1.0) + way * (6.0 if backwards else 17.0) + Vector3.UP * 5.0


func _run_thing(thing: Thing, delta: float) -> void:
	thing.age += delta
	if thing.is_dropped:
		if not thing.is_racked:
			_fall(thing, delta)
		if thing.age > SECONDS_BEFORE_DROP_IS_FREE:
			var taker := _who_touches(thing.node.global_position, RACK_REACH if thing.is_racked else DROP_REACH, _who_can_take())
			if taker:
				_pocket(taker)
				_ammo.erase(taker)
				_magazines.erase(taker)
				taker.item = thing.kind
				if thing.ammo > 0:
					_ammo[taker] = thing.ammo
					if thing.loaded >= 0 and _level.has_magazines:
						_magazine_of(taker).shots = thing.loaded
					_tell_ammo(taker)
			if taker or thing.age > DROPPED_SECONDS and not thing.is_waiting:
				_remove_thing(thing)
	else:
		match thing.kind:
			Item.Kind.SODA:
				_run_soda(thing, delta)
			Item.Kind.GOOSE:
				_run_goose(thing, delta)
			Item.Kind.GREASE:
				_run_puddle(thing, delta)
			Item.Kind.BOWLING:
				_run_bowling_ball(thing, delta)
			Item.Kind.PIE:
				_run_pie(thing, delta)


## Moves a thing through the air. Returns what it hit, if anything.
func _fall(thing: Thing, delta: float, mask := Dummy.WORLD) -> Dictionary:
	thing.speed.y -= SODA_FALL * delta
	var from := thing.node.global_position
	var to := from + thing.speed * delta
	var ray := PhysicsRayQueryParameters3D.create(from, to + thing.speed.normalized() * 0.3, mask)
	if is_instance_valid(thing.owner) and thing.age < SECONDS_BEFORE_ARMED:
		ray.exclude = [thing.owner.get_rid()] + ([thing.owner.kart.get_rid()] if thing.owner.kart else [])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		to = hit.position + hit.normal * 0.3
		if hit.normal.y > 0.6:
			thing.speed = Vector3.ZERO
		else:
			thing.speed = thing.speed.bounce(hit.normal) * 0.4
	thing.node.global_position = to
	thing.node.rotate_y(delta * 2.0)
	return hit


func _run_soda(soda: Thing, delta: float) -> void:
	var mask := Dummy.WORLD if soda.is_mine else Dummy.WORLD | Dummy.KARTS | Dummy.PEOPLE | Dummy.PARTS
	var hit := _fall(soda, delta, mask)
	var at := soda.node.global_position
	var is_set_off := soda.age > MINE_SECONDS or at.y < -8.0
	if not soda.is_mine:
		is_set_off = is_set_off or not hit.is_empty()
	elif soda.age > SECONDS_BEFORE_ARMED:
		for kart: Kart in get_tree().get_nodes_in_group("karts"):
			is_set_off = is_set_off or kart.global_position.distance_to(at) < MINE_REACH
	if is_set_off:
		_remove_thing(soda)
		explode(at)


## Throws karts and people away from a point.
func explode(at: Vector3, by: Dummy = null, power := 1.0, what := Event.BANG) -> void:
	happen(what, at)
	get_tree().call_group("bang_sensitive", "feel_bang", at, power, by)
	for shot in _shots:
		if shot.kind == Weapon.Shot.CHARGE and not shot.is_lit and shot.node.global_position.distance_to(at) < CHARGE_HEARS:
			_light(shot, by, CHARGE_FUSE)
	var drivers := []
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var push := _bang_push(at, kart.global_position) * power
		var aboard := kart.everyone()
		if push != Vector3.ZERO and not (aboard and _level.spares(by, aboard[0])):
			for driver in aboard:
				if kart.global_position.distance_to(at) < BANG_THROWS_OUT * (1.0 - kart.stats.armor) / kart.sturdiness:
					drivers.append(driver)
					driver.knock_out(kart.linear_velocity * 0.6 + push + Vector3.UP * 4.0)
				if _level.has_health:
					_bang_hurts(by, driver, at, power * (1.0 - kart.stats.armor))
			kart.shift(Vector3.ZERO, Quaternion.IDENTITY, push * kart.push_share())
			if kart.can_blow_up:
				var gap := maxf(kart.global_position.distance_to(at) - kart.half_size().x, 0.0)
				hurt_ride(kart, Weapon.BANG_ON_RIDES * power * clampf(1.2 - 1.2 * gap / BANG_RANGE, 0.0, 1.0), true, by)
			else:
				kart.bang(0.5 * power)
			for driver in aboard:
				if by and driver != by and driver.kart == null and not _level.has_health:
					_blame(by, driver)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var push := _bang_push(at, dummy.torso.global_position)
		if dummy.kart == null and dummy not in drivers and push != Vector3.ZERO and not _level.spares(by, dummy):
			dummy.knock_out(push * power + Vector3.UP * 3.0)
			if _level.has_health:
				_bang_hurts(by, dummy, at, power)
			elif by:
				dummy.wound(2.5 * (1.0 - dummy.torso.global_position.distance_to(at) / BANG_RANGE))
				if dummy != by:
					_blame(by, dummy)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var push := _bang_push(at, prop.global_position)
		if push != Vector3.ZERO:
			prop.sleeping = false
			prop.linear_velocity += push * 1.3
			if prop.has_method("go_off"):
				prop.go_off(by, 0.25)


## Up close it is the end of anyone, and further off it only hurts. Rather less
## for whoever fired it.
func _bang_hurts(by: Dummy, victim: Dummy, at: Vector3, power: float) -> void:
	var amount := power * clampf(1.25 - 1.15 * victim.torso.global_position.distance_to(at) / BANG_RANGE, 0.0, 1.0)
	_harm(by, victim, amount * (0.55 if by == victim else 1.0))


## Takes some health off someone, and lets whoever did it know. Says so when it
## was the end of them.
func _harm(by: Dummy, victim: Dummy, amount: float) -> bool:
	if amount <= 0.0:
		return false
	var is_over := _level.hurt(by, victim, amount)
	if by and by != victim:
		tell_hit(by)
		victim.punched.emit(by)
		if is_over:
			get_tree().call_group("feats", "credit", by, "shot_down")
	return is_over


## Whoever did it hears about it, and so does the victim.
func _blame(by: Dummy, victim: Dummy) -> void:
	victim.wronged.emit(by)
	victim.punched.emit(by)
	_level.shot_down(by, victim)
	tell_hit(by)
	get_tree().call_group("feats", "credit", by, "shot_down")
	get_tree().call_group("crowd", "see_punch", by, victim)


## Only for whoever fired: a mark on the crosshair.
func tell_hit(by: Dummy) -> void:
	if by == _level.player:
		_mark_hit()
	elif _level.sync:
		var id := _level.sync.id_of(by)
		if id > 1:
			_mark_hit.rpc_id(id)


@rpc("authority", "unreliable")
func _mark_hit() -> void:
	if _level.crosshair:
		_level.crosshair.mark()


func _on_wrecked(kart: Kart) -> void:
	if kart.stats.flies:
		return
	happen(Event.WRECKED, kart.global_position + Vector3.UP)


func _bang_push(at: Vector3, where: Vector3) -> Vector3:
	var gap := where - at
	if gap.length() > BANG_RANGE:
		return Vector3.ZERO
	# Even a bang on the roof sends things up and away, never into the ground.
	gap.y = maxf(gap.y, 0.0)
	return (gap.normalized() + Vector3.UP * 0.55).normalized() * BANG_SPEED * (1.0 - 0.6 * gap.length() / BANG_RANGE)


func _on_kart_crashed(kart: Kart) -> void:
	if is_host and kart.driver and kart.driver.is_fizzing:
		kart.driver.is_fizzing = false
		kart.stop_boosting()
		explode.call_deferred(kart.global_position)


## Runs after the nearest driver, along the road if they are far away, then
## hops on and pecks.
func _run_goose(goose: Thing, delta: float) -> void:
	var is_chasing := is_instance_valid(goose.target) and goose.target.kart != null
	if not is_chasing:
		goose.pecks = 0
		goose.target = _nearest_driver(goose)
	if goose.age > GOOSE_SECONDS or goose.pecks >= PECKS:
		_remove_thing(goose)
		return
	if goose.target == null:
		return
	var kart := goose.target.kart
	var at := goose.node.global_position
	var gap := kart.global_position - at
	if goose.pecks > 0 or gap.length() < GOOSE_REACH:
		goose.node.global_position = kart.to_global(Vector3(0, 1.0, 0.85))
		goose.node.global_rotation.y = kart.global_rotation.y
		goose.until_peck -= delta
		if goose.until_peck <= 0.0:
			goose.until_peck = SECONDS_BETWEEN_PECKS
			goose.pecks += 1
			_peck(kart)
		return
	var goal := kart.global_position
	var up := road.place_on(road.distance_along(at)).basis.y if road else Vector3.UP
	if road and gap.length() > 14.0:
		var mine := road.distance_along(at)
		var ahead := fposmod(road.distance_along(goal) - mine + road.length / 2.0, road.length) - road.length / 2.0
		goal = road.place_on(mine + clampf(ahead, -10.0, 10.0)).origin
	var step := (goal - at).slide(up).limit_length(GOOSE_SPEED * delta)
	var next := at + step
	var ray := PhysicsRayQueryParameters3D.create(next + up * 2.0, next - up * 6.0, Dummy.WORLD)
	var ground := get_world_3d().direct_space_state.intersect_ray(ray)
	if ground:
		next += up * (ground.position - next).dot(up) * 0.35
	goose.node.global_position = next
	if step.length() > 0.01:
		goose.node.global_rotation.y = atan2(-step.x, -step.z)


## The nearest driver. Whoever let it go is only safe at first, or if there is
## someone else around.
func _nearest_driver(goose: Thing) -> Dummy:
	var best: Dummy = null
	var best_distance := GOOSE_RANGE
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null:
			continue
		var distance := dummy.kart.global_position.distance_to(goose.node.global_position)
		if dummy == goose.owner:
			if goose.age < 1.5:
				continue
			distance += 40.0
		if distance < best_distance:
			best = dummy
			best_distance = distance
	return best


func _peck(kart: Kart) -> void:
	happen(Event.PECK, kart.global_position, get_tree().get_nodes_in_group("karts").find(kart))


func _feel_peck(kart: Kart, where: Vector3) -> void:
	if kart.is_puppet or kart.driver and kart.driver.is_wrapped:
		return
	kart.shift(Vector3.ZERO, Quaternion.IDENTITY, kart.linear_velocity * -0.28)
	# Either way, but the same way on every PC.
	kart.angular_velocity += kart.up * (5.0 if int(absf(where.x) * 10.0) % 2 else -5.0)

#endregion
#region Grease, airbags, bowling, springs, tools, gloves and pies

## Left behind when driving, thrown ahead on foot.
func _spill(dummy: Dummy) -> void:
	var puddle := _add_thing(Item.Kind.GREASE, _start_of(dummy))
	puddle.owner = dummy
	if dummy.kart:
		puddle.node.global_position += dummy.kart.global_basis.z * 2.2
		puddle.speed = dummy.kart.linear_velocity * 0.2 + dummy.kart.global_basis.z * 4.0
	else:
		puddle.speed = way_of(dummy) * 9.0 + Vector3.UP * 4.0


func _run_puddle(puddle: Thing, delta: float) -> void:
	if not puddle.is_mine:
		var hit := _fall(puddle, delta)
		if hit and hit.normal.y > 0.6:
			puddle.is_mine = true
			puddle.age = 0.0
			puddle.node.global_position = hit.position + hit.normal * 0.03
	var at := puddle.node.global_position
	if puddle.age > PUDDLE_SECONDS or at.y < -8.0:
		_remove_thing(puddle)
		return
	if not puddle.is_mine or puddle.age < SECONDS_BEFORE_ARMED:
		return
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position - at
		if absf(gap.y) < 1.2 and gap.slide(Vector3.UP).length() < PUDDLE_REACH and kart.linear_velocity.length() > 4.0:
			if not kart.is_slipping() and not (kart.driver and kart.driver.is_wrapped):
				happen(Event.SLIP, at, get_tree().get_nodes_in_group("karts").find(kart))
				kart.slip(_slip_side(at))
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.state == Dummy.State.ON_FOOT and dummy.velocity.length() > 1.0 and dummy.global_position.distance_to(at) < PUDDLE_REACH * 0.8:
			happen(Event.SLIP, at)
			dummy.knock_out(dummy.velocity * 1.5 + Vector3.UP * 5.0)


## Either way, but the same way on every PC.
func _slip_side(at: Vector3) -> float:
	return 1.0 if int(absf(at.x) * 10.0) % 2 else -1.0


## Everyone near gets thrown off, and whoever set it off hops over the bang.
func _set_off_airbag(dummy: Dummy) -> void:
	var at := _start_of(dummy)
	happen(Event.AIRBAG, at)
	_throw_back(at, dummy, 1.15, AIRBAG_THROWS_OUT)
	if dummy.kart:
		shove(dummy.kart, dummy.kart.up * AIRBAG_HOP)
	else:
		dummy.knock_out(Vector3.UP * 11.0)


## Pushes everyone but one away from a point.
func _throw_back(at: Vector3, but: Dummy, strength: float, throws_out: float) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var push := _bang_push(at, kart.global_position) * strength
		if kart == but.kart or push == Vector3.ZERO:
			continue
		if kart.driver and kart.global_position.distance_to(at) < throws_out:
			kart.driver.knock_out(kart.linear_velocity * 0.6 + push)
		shove(kart, push)
		kart.dent(0.4)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var push := _bang_push(at, dummy.torso.global_position) * strength
		if dummy != but and dummy.kart == null and push != Vector3.ZERO:
			dummy.knock_out(push + Vector3.UP * 2.0)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var push := _bang_push(at, prop.global_position)
		if push != Vector3.ZERO:
			prop.sleeping = false
			prop.linear_velocity += push * strength


## Changes a kart's speed at once, on the PC that drives it too.
func shove(kart: Kart, push: Vector3) -> void:
	push *= kart.push_share()
	kart.shift(Vector3.ZERO, Quaternion.IDENTITY, push)
	if _level.sync:
		happen(Event.SHOVE, push, get_tree().get_nodes_in_group("karts").find(kart))


func _bowl(dummy: Dummy) -> void:
	var way := way_of(dummy)
	var ball := _add_thing(Item.Kind.BOWLING, _start_of(dummy) + way * 2.0)
	ball.owner = dummy
	ball.speed = way.slide(Vector3.UP).normalized() * BOWLING_SPEED
	ball.hits.append(dummy.kart if dummy.kart else dummy)
	if road and road.has_on_it(ball.node.global_position):
		ball.along = road.distance_along(ball.node.global_position)
		var place := road.place_on(ball.along)
		ball.way = 1.0 if (-place.basis.z).dot(way) > 0.0 else -1.0
		ball.side = (place.affine_inverse() * ball.node.global_position).x / road.width_share(ball.along)


## Follows the road if it was let go on one, and flattens whatever is in the way.
func _run_bowling_ball(ball: Thing, delta: float) -> void:
	var from := ball.node.global_position
	var to: Vector3
	if ball.along >= 0.0:
		ball.along = fposmod(ball.along + BOWLING_SPEED * ball.way * delta, road.length)
		to = road.place_on(ball.along, ball.side, BOWLING_SIZE).origin
	else:
		to = from + ball.speed * delta
		var ray := PhysicsRayQueryParameters3D.create(from, to + ball.speed.normalized() * BOWLING_SIZE, Dummy.WORLD)
		if get_world_3d().direct_space_state.intersect_ray(ray):
			ball.age = INF
		ray = PhysicsRayQueryParameters3D.create(to + Vector3.UP, to + Vector3.DOWN * 4.0, Dummy.WORLD)
		var ground := get_world_3d().direct_space_state.intersect_ray(ray)
		if ground:
			to.y = lerpf(to.y, ground.position.y + BOWLING_SIZE, 0.4)
		else:
			to.y -= 8.0 * delta
	if ball.age > BOWLING_SECONDS:
		happen(Event.PLUNK, from)
		_remove_thing(ball)
		return
	_roll(ball.node, to - from)
	ball.node.global_position = to
	_knock_pins(ball, (to - from) / delta)


func _knock_pins(ball: Thing, speed: Vector3) -> void:
	var at := ball.node.global_position
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart in ball.hits or kart.global_position.distance_to(at) > BOWLING_REACH:
			continue
		ball.hits.append(kart)
		happen(Event.BOWLED, at + Vector3.UP)
		var aside := (kart.global_position - at).slide(Vector3.UP).normalized() * 5.0
		if kart.driver and kart.driver.is_wrapped:
			kart.driver.is_wrapped = false
		else:
			kart.pop_wheel()
		shove(kart, speed * 0.25 + aside + kart.up * 6.0)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy not in ball.hits and dummy.torso.global_position.distance_to(at) < BOWLING_REACH:
			ball.hits.append(dummy)
			happen(Event.BOWLED, at + Vector3.UP)
			dummy.knock_out(speed * 0.5 + Vector3.UP * 7.0)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if prop.global_position.distance_to(at) < BOWLING_REACH:
			prop.sleeping = false
			prop.linear_velocity = speed * 0.5 + Vector3.UP * randf_range(3.0, 7.0)


func _roll(ball: Node3D, step: Vector3) -> void:
	if step.length() > 0.01:
		ball.global_rotate(Vector3.UP.cross(step).normalized() if absf(step.normalized().y) < 0.99 else Vector3.RIGHT, step.length() / BOWLING_SIZE)


## Up and over. Whoever is underneath on the way down regrets it.
func _leap(dummy: Dummy) -> void:
	happen(Event.SPROING, _start_of(dummy))
	if dummy.kart:
		shove(dummy.kart, dummy.kart.up * LEAP - dummy.kart.global_basis.z * LEAP_FORWARD)
		_leaps[dummy.kart] = 0.0
	else:
		dummy.velocity.y = LEAP
		dummy.velocity += way_of(dummy) * LEAP_FORWARD


func _run_leaps(delta: float) -> void:
	for leaper: Variant in _leaps.keys():
		if not is_instance_valid(leaper):
			_leaps.erase(leaper)
			continue
		var kart: Kart = leaper
		_leaps[kart] += delta
		if _leaps[kart] < LEAST_LEAP_SECONDS or not kart.is_on_ground() and _leaps[kart] < 4.0:
			continue
		_leaps.erase(kart)
		if kart.driver:
			happen(Event.STOMP, kart.global_position)
			_throw_back(kart.global_position, kart.driver, 0.8, AIRBAG_THROWS_OUT)


## Your own, or whichever is next to you on foot.
func _kart_to_mend(dummy: Dummy) -> Kart:
	if dummy.kart:
		return dummy.kart
	return dummy.nearest_kart(REPAIR_REACH)


func _mend(kart: Kart) -> void:
	kart.fix()
	kart.dents = -TOUGHNESS
	happen(Event.FIXED, kart.global_position + Vector3.UP)
	if kart.driver:
		boost(kart, REPAIR_BOOST_SECONDS)


func _punch_with_glove(dummy: Dummy) -> void:
	var rope := Rope.new()
	rope.is_glove = true
	rope.from = dummy
	rope.to = kart_in_sight(dummy, GLOVE_RANGE, GLOVE_AIM)
	rope.left = GLOVE_SECONDS
	var way := way_of(dummy)
	rope.point = _start_of(dummy) + way * GLOVE_RANGE * 0.7
	var victim := null if rope.to else _person_in_sight(dummy, GLOVE_RANGE, GLOVE_AIM)
	if rope.to:
		var push := ((rope.to.global_position - _start_of(dummy)).normalized() + Vector3.UP * 0.35) * GLOVE_SPEED
		if rope.to.driver:
			rope.to.driver.knock_out(rope.to.linear_velocity * 0.6 + push)
		shove(rope.to, push * 0.7)
		rope.to.dent(0.7)
		happen(Event.GLOVE, rope.to.global_position + Vector3.UP * 0.5)
	elif victim:
		rope.point = victim.torso.global_position
		victim.knock_out((way + Vector3.UP * 0.4) * GLOVE_SPEED)
		happen(Event.GLOVE, rope.point)
	else:
		happen(Event.SPROING, _start_of(dummy))
	_ropes.append(rope)


func _person_in_sight(dummy: Dummy, reach: float, aim: float) -> Dummy:
	var best: Dummy = null
	var closest := reach
	for other: Dummy in get_tree().get_nodes_in_group("dummies"):
		var gap := other.torso.global_position - _start_of(dummy)
		if other != dummy and other.kart == null and gap.length() < closest and gap.normalized().dot(way_of(dummy)) > aim:
			best = other
			closest = gap.length()
	return best


func _throw_pie(dummy: Dummy) -> void:
	var way := way_of(dummy)
	var pie := _add_thing(Item.Kind.PIE, _start_of(dummy) + way * 1.6 + Vector3.UP * 0.5)
	pie.owner = dummy
	var kart := kart_in_sight(dummy, PIE_RANGE, 0.85)
	pie.target = kart.driver if kart else _person_in_sight(dummy, PIE_RANGE * 0.5, 0.85)
	var speed := dummy.kart.linear_velocity if dummy.kart else Vector3.ZERO
	pie.speed = way * (PIE_SPEED + maxf(speed.dot(way), 0.0) * 0.6) + Vector3.UP * 2.5


## Bends towards whoever it was thrown at.
func _run_pie(pie: Thing, delta: float) -> void:
	if is_instance_valid(pie.target):
		var aim := pie.target.torso.global_position + Vector3.UP * 0.4 - pie.node.global_position
		pie.speed = pie.speed.lerp(aim.normalized() * pie.speed.length(), minf(9.0 * delta, 1.0))
		# Undoes the pull of gravity.
		pie.speed.y += SODA_FALL * delta
	var hit := _fall(pie, delta)
	var at := pie.node.global_position
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy != pie.owner and dummy.torso.global_position.distance_to(at) < PIE_REACH:
			if dummy.is_wrapped:
				dummy.is_wrapped = false
			else:
				dummy.is_pied = true
				dummy.pied_left = PIED_SECONDS
				if dummy.state == Dummy.State.ON_FOOT and not dummy.is_unmovable:
					dummy.knock_out(pie.speed * 0.25 + Vector3.UP * 4.0)
			hit = {position = at}
			break
	if hit or pie.age > PIE_SECONDS or at.y < -8.0:
		happen(Event.SPLAT, at)
		_remove_thing(pie)

#endregion
#region Guns

class Magazine:
	var gun: Item.Kind
	var shots: int
	## Seconds until the new one is in.
	var left := 0.0


## Host only: what is in the gun of each, where the level has magazines.
var _magazines := {}


## Shots in a gun that nobody has used yet, all together.
func full(kind: Item.Kind, kit := 0) -> int:
	return Arsenal.pouch(kind, kit) if _level.has_magazines else Weapon.AMMO.get(kind, 0)


func _shots_left(dummy: Dummy) -> int:
	return _ammo.get(dummy, full(dummy.item, dummy.kit))


func _magazine_of(dummy: Dummy) -> Magazine:
	var magazine: Magazine = _magazines.get(dummy)
	if magazine == null or magazine.gun != dummy.item:
		magazine = Magazine.new()
		magazine.gun = dummy.item
		magazine.shots = mini(Arsenal.magazine(dummy.item, dummy.kit), _shots_left(dummy))
		_magazines[dummy] = magazine
	return magazine


## Starts putting in a new magazine, if there is any use in that. Returns whether
## there are magazines here at all.
func reload(dummy: Dummy) -> bool:
	if not is_host or not _level.has_magazines or not Weapon.is_gun(dummy.item) or has_turret(dummy):
		return false
	var magazine := _magazine_of(dummy)
	if magazine.left <= 0.0 and magazine.shots < mini(Arsenal.magazine(dummy.item, dummy.kit), _shots_left(dummy)) and _can_load(dummy):
		magazine.left = Arsenal.loading_seconds(dummy.item, dummy.kit)
		dummy.is_loading = true
	return true


## Robots do so when nobody is about.
func top_up(dummy: Dummy) -> void:
	if _level.has_magazines and Weapon.is_gun(dummy.item) and _magazine_of(dummy).shots * 2 < Arsenal.magazine(dummy.item, dummy.kit):
		reload(dummy)


## Back to a gun nobody has used.
func fill(dummy: Dummy) -> void:
	_ammo.erase(dummy)
	_magazines.erase(dummy)
	if Weapon.is_gun(dummy.item):
		_ammo[dummy] = full(dummy.item, dummy.kit)
		_tell_ammo(dummy)


func _can_load(dummy: Dummy) -> bool:
	return dummy.state in [Dummy.State.ON_FOOT, Dummy.State.DRIVING] and not dummy.is_wrapped


func _run_magazine(dummy: Dummy, delta: float) -> void:
	var magazine := _magazine_of(dummy)
	if magazine.left > 0.0:
		if not _can_load(dummy):
			magazine.left = 0.0
		else:
			magazine.left -= delta
			if magazine.left <= 0.0:
				magazine.shots = mini(Arsenal.magazine(dummy.item, dummy.kit), _shots_left(dummy))
				_ammo[dummy] = _shots_left(dummy)
				_tell_ammo(dummy)
	elif magazine.shots <= 0:
		reload(dummy)
	dummy.is_loading = magazine.left > 0.0


func _shoot(dummy: Dummy) -> void:
	if dummy.has_gun_away():
		return
	var has_charge := dummy.item == Item.Kind.DYNAMITE and has_charge_out(dummy)
	if _level.has_magazines and not has_charge:
		var magazine := _magazine_of(dummy)
		if magazine.left > 0.0 or magazine.shots <= 0:
			return
	if dummy.state not in [Dummy.State.ON_FOOT, Dummy.State.DRIVING] or dummy.is_wrapped or _reloads.get(dummy, 0.0) > 0.0:
		return
	_reloads[dummy] = Arsenal.between(dummy.item, dummy.kit)
	if dummy.item == Item.Kind.MINE:
		if dummy.kart == null and _level.bury_mine(dummy):
			_take_shot(dummy)
		return
	var kind: Weapon.Shot = Weapon.SHOT_OF[dummy.item]
	if kind == Weapon.Shot.CHARGE and _set_off(dummy):
		return
	var aims_well := dummy.is_aiming()
	var from: Vector3
	if dummy.kart:
		from = dummy.torso.global_position + Vector3.UP * 0.35
	else:
		var ahead := way_of(dummy)
		from = dummy.global_position + Vector3.UP * 0.95 + ahead * 0.35 + ahead.cross(Vector3.UP).normalized() * 0.3
		if aims_well and _level.has_magazines:
			# From in front of the eyes.
			from = dummy.global_position + Vector3.UP * (Aiming.eye(dummy).y - dummy.global_position.y - EYE_TO_SIGHTS) + ahead * 0.35
	var way := _way_to_shoot(dummy, from, kind)
	var reach := minf(Aiming.target(dummy).distance_to(from) - 0.6, COVER_WITHIN) if dummy.follows_aim and dummy.kart == null and _level.has_magazines else 0.0
	if reach > 0.5 and _is_wall_ahead(from, way * reach):
		# Over what they can see over: out of a trench, or past sandbags.
		var ahead := way_of(dummy)
		var higher := Vector3(dummy.global_position.x, Aiming.eye(dummy).y, dummy.global_position.z) + ahead * 0.2
		var over := _way_to_shoot(dummy, higher, kind)
		if not _is_wall_ahead(higher + Vector3.UP * 0.1, over * reach):
			from = higher
			way = over
	from += way * (0.75 if dummy.kart else 0.4)
	if kind == Weapon.Shot.BULLET:
		way = _astray(way, SPREAD * (0.35 if aims_well else 1.6) * (0.6 if dummy.is_crouching() else 1.0) * Weapon.SPRAYS.get(dummy.item, 1.0))
	_take_shot(dummy)
	_fire(dummy, from, way, kind)
	if kind == Weapon.Shot.NUTS:
		_blast(dummy, from, way)


## One less in the gun.
func _take_shot(dummy: Dummy) -> void:
	if _level.has_endless_ammo:
		return
	_ammo[dummy] = _shots_left(dummy) - (0 if _pockets.has(dummy) and dummy.item in Weapon.ENDLESS else 1)
	if _level.has_magazines:
		_magazine_of(dummy).shots -= 1
	_tell_ammo(dummy)
	if _ammo[dummy] <= 0 and not _pockets.has(dummy):
		dummy.item = Item.Kind.NONE


## Whether a shot from there would only hit what the shooter hides behind.
func _is_wall_ahead(from: Vector3, way: Vector3) -> bool:
	# With some room for those that go astray.
	from.y -= 0.1
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, Dummy.WORLD)).is_empty()


## The first dynamite a shot meets on its way.
func _charge_between(from: Vector3, to: Vector3) -> Shot:
	var best: Shot = null
	var closest := INF
	for shot in _shots:
		if shot.kind != Weapon.Shot.CHARGE or shot.is_lit:
			continue
		var at := shot.node.global_position
		var near := Geometry3D.get_closest_point_to_segment(at, from, to)
		if near.distance_to(at) < CHARGE_SIZE and from.distance_to(near) < closest:
			closest = from.distance_to(near)
			best = shot
	return best


## Somebody else's doing now, and so is whatever comes of it.
func _light(charge: Shot, by: Dummy, seconds: float) -> void:
	charge.is_lit = true
	charge.left = seconds
	charge.by = by


func has_charge_out(dummy: Dummy) -> bool:
	return _shots.any(func(shot: Shot) -> bool: return shot.kind == Weapon.Shot.CHARGE and shot.by == dummy)


## All the dynamite this one has thrown. Returns whether there was any.
func _set_off(dummy: Dummy) -> bool:
	var found := _shots.filter(func(shot: Shot) -> bool: return shot.kind == Weapon.Shot.CHARGE and shot.by == dummy)
	for shot: Shot in found:
		shot.left = 0.0
		shot.is_lit = true
	return not found.is_empty()


## Shots left in the gun of whoever plays on this PC, and which gun that is. Guns
## are full, unless someone dropped them after shooting.
var my_ammo := 0
var my_gun := Item.Kind.NONE
## Of those, in the magazine.
var my_loaded := 0


func _tell_ammo(dummy: Dummy) -> void:
	var loaded := _magazine_of(dummy).shots if _level.has_magazines else 0
	if dummy == _level.player:
		my_ammo = _ammo[dummy]
		my_gun = dummy.item
		my_loaded = loaded
	elif _level.sync and _level.sync.id_of(dummy) > 1:
		_hear_ammo.rpc_id(_level.sync.id_of(dummy), dummy.item, _ammo[dummy], loaded)


@rpc("authority", "reliable")
func _hear_ammo(gun: Item.Kind, left: int, loaded: int) -> void:
	my_gun = gun
	my_ammo = left
	my_loaded = loaded


func _fire(dummy: Dummy, from: Vector3, way: Vector3, kind: Weapon.Shot) -> void:
	var has_tracers := Arsenal.perk(dummy.kit, Arsenal.Perk.TRACERS) > 0 and not has_turret(dummy)
	happen(Event.SHOT, from, _pack_shot(way, kind, dummy.kart) | int(has_tracers) << TRACER_BIT)
	dummy.fired_in = Engine.get_physics_frames()
	if kind != Weapon.Shot.NUTS:
		_shots.back().by = dummy
		_shots.back().is_big = has_turret(dummy)
		_shots.back().is_spray = dummy.item == Item.Kind.MACHINE_GUN
		_shots.back().power = 1.0 if has_turret(dummy) else Arsenal.power(dummy.item, dummy.kit)
		_shots.back().skips.append_array(Aiming.bodies(dummy))


## Out of something that isn't a dummy: one of a horde, or a gun that shoots by
## itself for someone.
func fire_from(from: Vector3, way: Vector3, kind: Weapon.Shot, by: Dummy = null, power := 1.0) -> void:
	happen(Event.SHOT, from, _pack_shot(way, kind, null))
	_shots.back().by = by
	_shots.back().is_hostile = by == null
	_shots.back().power = power


## Sitting at something with a gun on top. That goes before the one in hand.
static func has_turret(dummy: Dummy) -> bool:
	return dummy.state == Dummy.State.DRIVING and dummy.kart.gunner() == dummy


class Heat:
	var share := 0.0
	var is_over := false
	var since_shot := 0.0


## Host only: how hot the gun on each kart is.
var _heats := {}
var _next_end := 0
## The same for the one whoever plays on this PC sits at.
var my_heat := 0.0
var is_my_gun_over := false
var _until_heat_told := 0.0
var _my_gun: Kart


func _cool_guns(delta: float) -> void:
	var mine := _level.player.kart if is_instance_valid(_level.player) else null
	if mine != _my_gun or mine and mine.gunner() != _level.player:
		# Another gun, or none. What the last one was like doesn't matter.
		_my_gun = mine
		my_heat = 0.0
		is_my_gun_over = false
	_until_heat_told -= delta
	var tells := _until_heat_told <= 0.0
	if tells:
		_until_heat_told = 0.1
	for kart: Variant in _heats.keys():
		if not is_instance_valid(kart):
			_heats.erase(kart)
			continue
		var heat: Heat = _heats[kart]
		heat.since_shot += delta
		if heat.since_shot > COOLS_AFTER:
			heat.share = maxf(heat.share - COOLS * delta, 0.0)
		if heat.share == 0.0:
			heat.is_over = false
		var driver: Dummy = kart.gunner()
		if driver == null:
			continue
		if driver == _level.player:
			_hear_heat(heat.share, heat.is_over)
		elif tells and _level.sync and _level.sync.id_of(driver) > 1:
			_hear_heat.rpc_id(_level.sync.id_of(driver), heat.share, heat.is_over)


@rpc("authority", "unreliable_ordered")
func _hear_heat(share: float, is_over: bool) -> void:
	if is_over and not is_my_gun_over:
		_level.player.item_view.sizzle()
	my_heat = share
	is_my_gun_over = is_over


## Where a shot out of the gun on top would come down if it went off now. The
## camera is above the barrel, so only this is where it looks like it lands. Of a
## plane it is where its guns meet.
func turret_lands_at(kart: Kart) -> Vector3:
	var kind := Weapon.shot_of_big(kart.stats.gun)
	var at := kart.muzzle()
	var speed := kart.way_of_gun() * Weapon.SPEED[kind] + kart.linear_velocity
	var left := at.distance_to(Aiming.sighted(kart.gunner())) if kart.stats.flies and kart.gunner() else INF
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = Dummy.WORLD | Dummy.PEOPLE | Dummy.PROPS | Dummy.KARTS | Dummy.KART_SHELLS
	ray.exclude = [kart.get_rid(), kart.shell.get_rid()]
	var step := LOOK_AHEAD / LOOK_STEPS / Weapon.SPEED[kind]
	var time := 0.0
	for i in LOOK_STEPS:
		time += step
		if time > Weapon.FALLS_AFTER.get(kind, 0.0):
			speed.y -= Weapon.FALL[kind] * step
		ray.from = at
		ray.to = at + (speed * step).limit_length(left)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit:
			return hit.position
		at = ray.to
		left -= speed.length() * step
		if left <= 0.0:
			break
	return at


## The gun on top of a humvee, or a tank's.
func _fire_turret(dummy: Dummy) -> void:
	if dummy.is_wrapped or _reloads.get(dummy, 0.0) > 0.0:
		return
	var kart := dummy.kart
	var is_cannon := kart.stats.gun == KartStats.Gun.CANNON
	var is_flak := kart.stats.gun == KartStats.Gun.FLAK
	if not is_cannon:
		var heat: Heat = _heats.get_or_add(kart, Heat.new())
		if heat.is_over:
			return
		heat.since_shot = 0.0
		heat.share = minf(heat.share + (FLAK_HEAT if is_flak else HEAT_A_SHOT), 1.0)
		heat.is_over = heat.share == 1.0
	_reloads[dummy] = CANNON_RELOAD if is_cannon else FLAK_RELOAD if is_flak else GUN_RELOAD
	var kind := Weapon.shot_of_big(kart.stats.gun)
	var from := kart.muzzle()
	var ends := kart.muzzle_ends()
	if ends.size() > 1:
		# Two barrels take turns.
		_next_end = (_next_end + 1) % ends.size()
		from = ends[_next_end].global_position
	# The ones in the wings are far apart, and shoot at the same spot.
	var way := Aiming.way_to(kart, from, turret_lands_at(kart)) if kart.stats.flies else kart.way_of_gun()
	way = _bend(dummy, from, way, kind, Weapon.HELP_DRIVING[kind])
	if is_cannon:
		kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -way.slide(kart.up) * CANNON_RECOIL)
	else:
		way = _astray(way, SPREAD)
	_fire(dummy, from, way, kind)


class Bay:
	var left := BOMBS
	var reload := 0.0
	var pause := 0.0
	var was_held := true
	var told := -1
	var told_to: Dummy


## Host only: the bombs under each plane.
var _bays := {}
var my_bombs := 0
## How far to follow a shot that hasn't been fired, in metres and steps.
const LOOK_AHEAD := 150.0
const LOOK_STEPS := 30


## The button for drifting lets one go.
func _run_bombs(dummy: Dummy, delta: float) -> void:
	var plane := dummy.kart
	var bay: Bay = _bays.get_or_add(plane, Bay.new())
	bay.pause -= delta
	if bay.left < BOMBS:
		bay.reload -= delta
		if bay.reload <= 0.0:
			bay.left += 1
			bay.reload = BOMB_RELOAD
	var is_pressed := plane.drift_held and not bay.was_held
	bay.was_held = plane.drift_held
	if is_pressed and plane.is_aloft and bay.left > 0 and bay.pause <= 0.0:
		if bay.left == BOMBS:
			bay.reload = BOMB_RELOAD
		bay.left -= 1
		bay.pause = BOMB_PAUSE
		_fire(dummy, plane.global_position - plane.global_basis.y * 1.3, Vector3.DOWN, Weapon.Shot.BOMB)
	if bay.told != bay.left or bay.told_to != dummy:
		bay.told = bay.left
		bay.told_to = dummy
		if dummy == _level.player:
			_hear_bombs(bay.left)
		elif _level.sync and _level.sync.id_of(dummy) > 1:
			_hear_bombs.rpc_id(_level.sync.id_of(dummy), bay.left)


@rpc("authority", "reliable")
func _hear_bombs(left: int) -> void:
	my_bombs = left


## Who hit each plane last, and when. They get the credit when it goes down.
var _plane_hits := {}


func hit_plane(plane: Kart, kind: Weapon.Shot, by: Dummy) -> void:
	if by:
		tell_hit(by)
		_plane_hits[plane] = [by, Time.get_ticks_msec()]
	plane.dent(Weapon.HURTS_PLANES[kind] * (NIMBLE if kind in Weapon.SMALL else 1.0))


## The same for something on wheels. A bang is told apart from bullets, which
## thick armor hardly feels.
func hurt_ride(ride: Kart, amount: float, is_bang: bool, by: Dummy) -> void:
	if not ride.can_blow_up:
		return
	if by:
		tell_hit(by)
		_plane_hits[ride] = [by, Time.get_ticks_msec()]
	ride.dent(amount * (1.0 - ride.stats.armor * (0.75 if is_bang else 1.0)))


func who_downed(plane: Kart) -> Dummy:
	var hit: Array = _plane_hits.get(plane, [])
	_plane_hits.erase(plane)
	return hit[0] if hit and is_instance_valid(hit[0]) and Time.get_ticks_msec() - hit[1] < BLAMED_FOR * 1000.0 else null


func _astray(way: Vector3, most: float) -> Vector3:
	return (way + Vector3(randf_range(-most, most), randf_range(-most, most), randf_range(-most, most))).normalized()


## At what the crosshair is on, or for robots, where they face.
func _way_to_shoot(dummy: Dummy, from: Vector3, kind: Weapon.Shot) -> Vector3:
	var helps := Weapon.HELP_DRIVING if dummy.kart else Weapon.HELP
	if not dummy.follows_aim or dummy.aim.length() < 0.1:
		return _bend(dummy, from, (way_of(dummy).slide(Vector3.UP).normalized() + Vector3.UP * 0.05).normalized(), kind, Weapon.HELP_DRIVING[kind])
	var gap := Aiming.target(dummy) - from
	if kind in Weapon.TOSSED:
		return (dummy.aim.normalized() + Vector3.UP * TOSS_UP).normalized()
	var way := gap.normalized() if gap.length() > 1.5 else dummy.aim.normalized()
	var bent := _bend(dummy, from, way, kind, helps[kind])
	if bent != way:
		return bent
	# Up a little, for what falls.
	var seconds := gap.length() / Weapon.SPEED[kind]
	if kind in Weapon.SIGHTED_IN:
		var near: float = minf(seconds, Weapon.SIGHTED_IN[kind])
		way = (gap.normalized() * near * Weapon.SPEED[kind] + Vector3.UP * Weapon.fallen(kind, near)).normalized() if near > 0.0 else way
	elif seconds < 1.5:
		way = (gap + Vector3.UP * Weapon.fallen(kind, seconds)).normalized()
	return way


## Bends a shot towards whoever is about there, and to where they will be by
## then.
func _bend(dummy: Dummy, from: Vector3, way: Vector3, kind: Weapon.Shot, help: float) -> Vector3:
	var best := help
	var found := way
	var mine := dummy.kart.linear_velocity if dummy.kart else Vector3.ZERO
	for other: Dummy in get_tree().get_nodes_in_group("dummies"):
		if other == dummy or other.state == Dummy.State.LIMP and other.is_in_pieces or _level.spares(dummy, other):
			continue
		var gap := (Aiming.middle_of(other) if other.kart else other.torso.global_position) - from
		var straight := gap.normalized().dot(way)
		if gap.length() > DRIVE_BY_RANGE[kind] * (PLANES_FURTHER if other.kart and other.kart.is_aloft else 1.0) or straight < best:
			continue
		best = straight
		var speed := (other.kart.linear_velocity if other.kart else other.velocity) - mine
		var seconds := gap.length() / Weapon.SPEED[kind]
		found = (gap + speed * seconds + Vector3.UP * Weapon.fallen(kind, seconds)).normalized()
		if dummy.kart == null and seconds > Weapon.SIGHTED_IN.get(kind, INF):
			# Only sideways. How high to aim is for the shooter to judge.
			var flat := found.slide(Vector3.UP).normalized()
			found = flat * way.slide(Vector3.UP).length() + Vector3.UP * way.y
	return found


## Everyone in front of the blunderbuss leaves, and so does whoever fired it.
func _blast(dummy: Dummy, from: Vector3, way: Vector3) -> void:
	_level.blast_crowd(dummy, from, way)
	for other: Dummy in get_tree().get_nodes_in_group("dummies"):
		var gap := other.torso.global_position - from
		if other == dummy or gap.length() > BLAST_RANGE or gap.length() > 0.8 and gap.normalized().dot(way) < BLAST_AIM or _level.spares(dummy, other):
			continue
		var near := 1.0 - gap.length() / BLAST_RANGE
		if other.blocks(way):
			happen(Event.CLANG, other.torso.global_position + Vector3.UP * 0.5)
			other.reel(way.slide(Vector3.UP).normalized(), 0.6)
		elif other.is_unmovable:
			happen(Event.UNMOVED, other.torso.global_position + Vector3.UP * 0.7)
		else:
			var was_limp := other.state == Dummy.State.LIMP
			other.knock_out(way * BLAST_SPEED * (1.0 + near) + Vector3.UP * (3.0 + 3.0 * near))
			other.wound(1.5 + 2.0 * near)
			other.punched.emit(dummy)
			get_tree().call_group("feats", "judge", dummy, other, was_limp, other.is_in_pieces)
			if _level.has_health:
				_harm(dummy, other, (0.3 + 0.95 * near) * Arsenal.power(dummy.item, dummy.kit) * Arsenal.gets_through(other.kit))
			else:
				_level.shot_down(dummy, other)
			get_tree().call_group("crowd", "see_punch", dummy, other)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var gap := prop.global_position - from
		if gap.length() < BLAST_RANGE and gap.normalized().dot(way) > BLAST_AIM:
			prop.sleeping = false
			prop.linear_velocity += way * BLAST_SPEED + Vector3.UP * 3.0
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position - from
		if kart != dummy.kart and gap.length() < BLAST_RANGE and gap.normalized().dot(way) > BLAST_AIM:
			shove(kart, way * BLAST_SPEED * 0.6)
			kart.dent(0.5)
	if dummy.kart:
		shove(dummy.kart, -way * BLAST_RECOIL * 0.6)
		return
	dummy.velocity -= way * BLAST_RECOIL
	dummy.velocity.y += 2.0


## See _pack_shot.
const TRACER_BIT := 44


## Hundredths of degrees left and up, what kind of shot, and the kart it came
## from. Whoever has tracers sets one more bit.
func _pack_shot(way: Vector3, kind: Weapon.Shot, kart: Kart) -> int:
	var turn := posmod(roundi(rad_to_deg(atan2(-way.x, -way.z)) * 100.0), 36000)
	var rise := roundi((rad_to_deg(asin(clampf(way.y, -1.0, 1.0))) + 90.0) * 100.0)
	var seat := get_tree().get_nodes_in_group("karts").find(kart) + 1 if kart else 0
	return turn | rise << 16 | kind << 32 | seat << 36


static func shot_kind(packed: int) -> Weapon.Shot:
	return (packed >> 32 & 15) as Weapon.Shot


## Whether that came out of a machine gun someone carries.
func _is_big_gun(from: Vector3) -> bool:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.item == Item.Kind.MACHINE_GUN and dummy.torso.global_position.distance_squared_to(from) < 3.0:
			return true
	return false


func _show_shot(from: Vector3, packed: int) -> void:
	var turn := Basis.from_euler(Vector3(deg_to_rad((packed >> 16 & 65535) / 100.0 - 90.0), deg_to_rad((packed & 65535) / 100.0), 0.0))
	var seat := (packed >> 36 & 255) - 1
	var kart: Kart = get_tree().get_nodes_in_group("karts")[seat] if seat >= 0 else null
	var speed := kart.linear_velocity if kart else Vector3.ZERO
	var kind := shot_kind(packed)
	var fast := Weapon.SPEED[kind]
	if _is_from_turret(kart, from):
		kart.kick_gun(1.0 if kind == Weapon.Shot.SHELL else 0.25)
	if kind != Weapon.Shot.NUTS:
		_add_shot(kind, from, -turn.z * fast + speed)
		if packed >> TRACER_BIT & 1:
			ShotLooks.light_up(_shots.back().node, kind)
		if not _is_from_turret(kart, from) and kind not in Weapon.TOSSED:
			_lead_from_tip(_shots.back())
		if kart and kart.everyone():
			_shots.back().skips.append_array(Aiming.bodies(kart.everyone()[0]))
		return
	for i in NUTS:
		var spread := Vector3(randf_range(-0.22, 0.22), randf_range(-0.16, 0.16), -1.0).normalized()
		_add_shot(kind, from, turn * spread * fast * randf_range(0.7, 1.0) + speed)


func _lead_from_tip(shot: Shot) -> void:
	var from := shot.node.global_position
	var gun := _gun_near(from)
	if gun == null:
		return
	var aside: Vector3 = gun.tip() - from
	if aside.length() < 2.5:
		shot.aside = aside
		ShotLooks.lead(shot.node, shot.kind, aside, 0.0)
		shot.node.get_node("Look").reset_physics_interpolation()


## Passengers shoot past the gun on top.
func _is_from_turret(kart: Kart, from: Vector3) -> bool:
	return kart != null and kart.barrel != null and kart.muzzle_ends().any(func(end: Node3D) -> bool: return from.distance_to(end.global_position) < FROM_TURRET * kart.size)


func _sound_shot(from: Vector3, kind: Weapon.Shot) -> void:
	if _shot_sounds.size() < MOST_SHOT_SOUNDS:
		var new_sound := AudioStreamPlayer3D.new()
		new_sound.unit_size = 14.0
		new_sound.max_distance = 220.0
		add_child(new_sound)
		_shot_sounds.append(new_sound)
	_next_sound = (_next_sound + 1) % _shot_sounds.size()
	var sound := _shot_sounds[_next_sound]
	sound.stream = ShotLooks.SOUNDS[kind]
	sound.volume_db = ShotLooks.LOUDNESS[kind]
	sound.pitch_scale = randf_range(0.93, 1.08)
	if kind == Weapon.Shot.BULLET and _is_big_gun(from):
		sound.pitch_scale *= 0.72
		sound.volume_db += 2.0
	sound.global_position = from
	sound.play()


## Bullets come too fast for the whole circus, so they only make a noise and a
## flash.
func _show_gunfire(from: Vector3, kind: Weapon.Shot, seat: int) -> void:
	_sound_shot(from, kind)
	var kart: Kart = get_tree().get_nodes_in_group("karts")[seat] if seat >= 0 else null
	if _is_from_turret(kart, from):
		var ends := kart.muzzle_ends()
		for end in ends:
			var fire := ShotLooks.flash(Vector3.ZERO, kind)
			if ends.size() > 1 and kind == Weapon.Shot.FLAK:
				# Side by side, so that it's two of them.
				fire.scale *= 0.55
			fire.position = Vector3.FORWARD * ShotLooks.FLASH_AHEAD * fire.scale.x
			end.add_child(fire)
		return
	var flash := ShotLooks.flash(from, kind)
	var gun := _gun_near(from)
	if gun:
		gun.light_up(flash)
	else:
		add_child(flash)


## Whose shot that was, going by who stands there with a gun.
func _gun_near(from: Vector3) -> Node3D:
	var nearest: Node3D
	var best := 2.5
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var view: Node3D = dummy.get_node_or_null("Parts/Torso/ItemView")
		var gap := dummy.torso.global_position.distance_to(from)
		if gap < best and view and view.shows_gun():
			best = gap
			nearest = view
	return nearest


func _add_shot(kind: Weapon.Shot, from: Vector3, speed: Vector3) -> void:
	var shot := Shot.new()
	shot.kind = kind
	shot.speed = speed
	shot.left = Weapon.SECONDS[kind]
	shot.node = ShotLooks.new_shot(kind)
	add_child(shot.node)
	shot.node.global_position = from
	ShotLooks.point(shot.node, kind, speed)
	if kind not in Weapon.TOSSED:
		ShotLooks.lead(shot.node, kind, Vector3.ZERO, 0.0)
	shot.node.reset_physics_interpolation()
	_shots.append(shot)


func _fly(shot: Shot, delta: float) -> void:
	shot.left -= delta
	if shot.kind in Weapon.TOSSED:
		_tumble(shot, delta)
		return
	if shot.left <= 0.0:
		if shot.kind == Weapon.Shot.FLAK:
			add_child(ShotLooks.sky_puff(shot.node.global_position))
		_end_shot(shot)
		return
	if Weapon.SECONDS[shot.kind] - shot.left > Weapon.FALLS_AFTER.get(shot.kind, 0.0):
		shot.speed.y -= Weapon.FALL[shot.kind] * delta
	var is_new := shot.bounces == 0 and shot.kind != Weapon.Shot.NUTS
	var from := shot.node.global_position
	var step := shot.speed * delta
	var mask := Dummy.WORLD | (Dummy.PEOPLE | Dummy.PARTS | Dummy.PROPS | Dummy.KARTS if is_new else 0)
	var is_military := shot.kind > Weapon.Shot.BALL
	if is_military:
		mask |= Dummy.KART_SHELLS
	var ray := PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * 0.09, mask)
	if shot.bounces == 0:
		ray.exclude = shot.skips
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if is_military:
		var end: Vector3 = hit.position if hit else ray.to
		var driver := Aiming.driver_between(get_tree(), shot.by if is_instance_valid(shot.by) else null, from, end, shot.skips)
		if driver:
			hit = {position = Geometry3D.get_closest_point_to_segment(driver.torso.global_position, from, end), normal = -step.normalized(), collider = driver}
	var in_crowd := _level.hit_crowd(from, hit.position if hit else ray.to, shot) if is_new else Vector3.INF
	if in_crowd != Vector3.INF:
		shot.node.global_position = in_crowd
		if shot.kind in [Weapon.Shot.ROCKET, Weapon.Shot.SHELL]:
			if is_host:
				_land_shot(shot, null)
		else:
			add_child(ShotLooks.puff(in_crowd, -step.normalized()))
		_end_shot(shot)
		return
	var charge := _charge_between(from, hit.position if hit else ray.to) if is_new else null
	if charge:
		add_child(ShotLooks.puff(charge.node.global_position, Vector3.UP))
		if is_host:
			var by: Dummy = shot.by if is_instance_valid(shot.by) else null
			_light(charge, by, 0.0)
			if by:
				tell_hit(by)
		_end_shot(shot)
		return
	var mine := _level.hit_mine(from, hit.position if hit else ray.to, shot.by if is_instance_valid(shot.by) else null) if is_new else Vector3.INF
	if mine != Vector3.INF:
		add_child(ShotLooks.puff(mine, Vector3.UP))
		if is_host and is_instance_valid(shot.by):
			tell_hit(shot.by)
		_end_shot(shot)
		return
	if is_military and not hit:
		# Something in the air is always the island's business.
		var in_sky := _level.hit_sky(from, ray.to, shot.kind, shot.by if is_instance_valid(shot.by) else null)
		if in_sky != Vector3.INF:
			add_child(ShotLooks.sky_puff(in_sky) if shot.kind == Weapon.Shot.FLAK else ShotLooks.puff(in_sky, Vector3.UP))
			if shot.kind in [Weapon.Shot.ROCKET, Weapon.Shot.SHELL] and is_host:
				explode(in_sky, shot.by if is_instance_valid(shot.by) else null, 1.0, Event.KABOOM)
			_end_shot(shot)
			return
	if not hit:
		shot.node.global_position = from + step
		ShotLooks.point(shot.node, shot.kind, shot.speed)
		shot.flown += step.length()
		ShotLooks.lead(shot.node, shot.kind, shot.aside, shot.flown)
		return
	shot.node.global_position = hit.position + hit.normal * 0.09
	if is_host and is_new:
		_land_shot(shot, hit.collider)
	if is_military:
		if shot.kind in [Weapon.Shot.BULLET, Weapon.Shot.SLUG, Weapon.Shot.FLAK]:
			add_child(ShotLooks.puff(hit.position, hit.normal))
		_end_shot(shot)
		return
	shot.bounces += 1
	shot.speed = shot.speed.bounce(hit.normal) * 0.55


## Bounces along until its time is up. Dynamite stays where it lands.
func _tumble(shot: Shot, delta: float) -> void:
	var is_charge := shot.kind == Weapon.Shot.CHARGE
	if shot.left <= 0.0:
		var at := shot.node.global_position
		_end_shot(shot)
		if is_host and shot.is_hostile:
			_level.hostile_bang(at + Vector3.UP * 0.3, shot.kind)
		elif is_host and (not is_charge or shot.is_lit):
			explode(at + Vector3.UP * 0.3, shot.by if is_instance_valid(shot.by) else null, CHARGE_POWER if is_charge else GRENADE_POWER, Event.KABOOM)
		return
	if shot.speed == Vector3.ZERO:
		return
	shot.speed.y -= Weapon.FALL[shot.kind] * delta
	var from := shot.node.global_position
	var step := shot.speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * 0.1, Dummy.WORLD))
	if hit:
		shot.node.global_position = hit.position + hit.normal * 0.1
		shot.speed = shot.speed.bounce(hit.normal) * TOSS_BOUNCE
		if is_charge or shot.speed.length() < 1.2 and hit.normal.y > 0.6:
			shot.speed = Vector3.ZERO
		return
	shot.node.global_position = from + step
	shot.node.rotate(Vector3(0.6, 0.3, 0.74).normalized(), delta * 11.0)


func _end_shot(shot: Shot) -> void:
	shot.node.queue_free()
	_shots.erase(shot)


func _land_shot(shot: Shot, what: Node) -> void:
	var way := shot.speed.slide(Vector3.UP).normalized()
	var by: Dummy = shot.by if is_instance_valid(shot.by) else null
	if shot.kind == Weapon.Shot.BOMB:
		explode(shot.node.global_position + Vector3.UP * 0.3, by, BOMB_POWER, Event.KABOOM)
		return
	if shot.kind == Weapon.Shot.WRIST:
		_level.hostile_bang(shot.node.global_position + Vector3.UP * 0.2, shot.kind)
		return
	if shot.kind == Weapon.Shot.ROCKET or shot.kind == Weapon.Shot.SHELL:
		# Off the ground a little, or everything behind the smallest bump is safe.
		explode(shot.node.global_position + Vector3.UP * 0.2, by, ROCKET_POWER * shot.power if shot.kind == Weapon.Shot.ROCKET else SHELL_POWER, Event.KABOOM)
		return
	if what is AnimatableBody3D and what.get_parent() is Kart:
		what = what.get_parent()
	if _is_spared(by, what):
		return
	var ride: Kart = what if what is Kart else what.kart if what is Dummy else null
	if ride and shot.kind in Weapon.SMALL + [Weapon.Shot.SLUG] and not ride.stats.flies:
		hurt_ride(ride, Weapon.BIG_GUN_ON_RIDES if shot.is_big and shot.kind == Weapon.Shot.BULLET else Weapon.HURTS_RIDES[shot.kind], false, by)
	if ride and (ride.is_aloft or ride.stats.flies and ride.can_blow_up):
		hit_plane(ride, shot.kind, by)
		return
	if what is Dummy and what.kart:
		if shot.kind == Weapon.Shot.SLUG:
			_snipe(shot, what, way)
			return
		if shot.kind in Weapon.SMALL:
			var kart: Kart = what.kart
			_pepper(what, way, by, 1.0 if shot.kind == Weapon.Shot.BULLET else FLAK_IS_WORSE, _worth(shot, what))
			_rattle(kart, way, shot)
			return
		what = what.kart
	if what is Kart:
		if shot.kind == Weapon.Shot.SLUG:
			var driver: Dummy = what.driver
			if driver and driver.torso.global_position.distance_to(shot.node.global_position) < SLUG_REACH:
				_snipe(shot, driver, way)
				return
			happen(Event.CLANG, shot.node.global_position)
			shove(what, way * 3.0)
			what.bang(0.5)
			if by:
				tell_hit(by)
			return
		if shot.kind in Weapon.SMALL and what.driver:
			_pepper(what.driver, way, by, 0.5, _worth(shot, null) * 0.5)
		_rattle(what, way, shot)
		return
	var person := (what if what is Dummy else what.owner) as Dummy
	if person == null:
		if what.has_method("go_off"):
			what.go_off(by)
		elif what is RigidBody3D:
			what.sleeping = false
			what.linear_velocity += way * (3.0 if shot.kind != Weapon.Shot.SLUG else 9.0) + Vector3.UP
	elif person.blocks(way):
		happen(Event.CLANG, shot.node.global_position)
	elif shot.kind == Weapon.Shot.SLUG:
		_snipe(shot, person, way)
	elif by and _level.has_health and not person.is_unmovable:
		person.pelt(by, way)
		_harm(by, person, _worth(shot, person))
	elif by:
		var was_up := person.state != Dummy.State.LIMP
		person.pelt(by, way, 0.8 if shot.kind == Weapon.Shot.BULLET else 1.0)
		if shot.kind == Weapon.Shot.BULLET and not person.is_unmovable:
			tell_hit(by)
			if was_up and person.state == Dummy.State.LIMP:
				person.wound(2.0)
				_blame(by, person)


## Friends are bulletproof, and so is what they drive.
func _is_spared(by: Dummy, what: Node) -> bool:
	var aboard: Array = what.everyone() if what is Kart else []
	var victim: Dummy = (aboard[0] if aboard else null) if what is Kart else what if what is Dummy else what.owner if what.owner is Dummy else null
	return victim != null and _level.spares(by, victim)


func _is_in_head(shot: Shot, victim: Dummy) -> bool:
	return shot.node.global_position.y > victim.torso.global_position.y + 0.36


## What a shot takes off somebody's health. Small ones do less from further away.
func _worth(shot: Shot, victim: Dummy) -> float:
	var through := Arsenal.gets_through(victim.kit) if victim else 1.0
	if shot.kind != Weapon.Shot.BULLET:
		return Weapon.HURTS[shot.kind] * shot.power * (through if shot.kind == Weapon.Shot.BALL else 1.0)
	if victim and _is_in_head(shot, victim):
		return Weapon.BIG_IN_THE_HEAD if shot.is_big else Weapon.IN_THE_HEAD
	if shot.is_big:
		return Weapon.BIG_GUN_HURTS
	var worth := Weapon.SPRAY_HURTS if shot.is_spray else Weapon.HURTS[Weapon.Shot.BULLET]
	return worth * shot.power * through * lerpf(1.0, Weapon.FADED, clampf(inverse_lerp(Weapon.FADES.x, Weapon.FADES.y, shot.flown), 0.0, 1.0))


## Bullets only sting, but they add up.
func _pepper(driver: Dummy, way: Vector3, by: Dummy, how_much: float, worth: float) -> void:
	if _level.has_health:
		_harm(by, driver, worth * (1.0 - driver.kart.stats.armor))
		return
	_peppered[driver] = _peppered.get(driver, 0.0) + how_much * (1.0 - 0.5 * driver.kart.stats.armor)
	if _peppered[driver] < PEPPERED_AT:
		return
	_peppered.erase(driver)
	happen(Event.HAYMAKER, driver.torso.global_position + Vector3.UP * 0.6)
	driver.knock_out(driver.kart.linear_velocity * 0.6 + way * 6.0 + Vector3.UP * 6.0)
	if by:
		_blame(by, driver)


## The long one. Nobody stays sitting.
func _snipe(shot: Shot, victim: Dummy, way: Vector3) -> void:
	var at := victim.torso.global_position + Vector3.UP * 0.6
	if victim.is_unmovable:
		happen(Event.UNMOVED, at)
		return
	happen(Event.HAYMAKER, at)
	victim.knock_out(way * SLUG_SPEED + Vector3.UP * 5.5)
	victim.wound(2.0)
	if is_instance_valid(shot.by):
		if _level.has_health:
			# One in the head is enough.
			var is_head := _is_in_head(shot, victim)
			if not _harm(shot.by, victim, 1.0 if is_head else Weapon.HURTS[Weapon.Shot.SLUG]):
				return
		else:
			_blame(shot.by, victim)
		get_tree().call_group("feats", "credit", shot.by, "sniped")
		if shot.by.global_position.distance_to(victim.global_position) > 100.0:
			get_tree().call_group("feats", "credit", shot.by, "long_shots")


## One ball is nothing, but a driver can only take so many.
func _rattle(kart: Kart, way: Vector3, shot: Shot) -> void:
	var is_bullet := shot.kind in Weapon.SMALL
	if is_bullet:
		if is_instance_valid(shot.by):
			tell_hit(shot.by)
	else:
		happen(Event.DONK, shot.node.global_position)
	if not is_bullet and _level.feats and is_instance_valid(shot.by):
		_level.feats.credit(shot.by, "kart_balls")
	if kart.driver and kart.driver.is_wrapped:
		return
	shove(kart, way * (BULLET_SHOVE if is_bullet else BALL_SHOVE))
	if kart.driver == null:
		return
	_rattled[kart] = _rattled.get(kart, 0.0) + (BULLET_RATTLE if is_bullet else 1.0) * (1.0 - kart.stats.armor)
	if _rattled[kart] < RATTLED_AT or kart.is_slipping():
		return
	_rattled.erase(kart)
	happen(Event.SLIP, kart.global_position, get_tree().get_nodes_in_group("karts").find(kart))
	kart.slip(_slip_side(kart.global_position))
	if is_instance_valid(shot.by):
		kart.driver.punched.emit(shot.by)

#endregion
#region Shown to everyone

## Something everyone should see and hear. Host only.
func happen(what: Event, where: Vector3, which := -1) -> void:
	_show_event(what, where, which)
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				_show_event.rpc_id(id, what, where, which)


@rpc("authority", "reliable")
func _show_event(what: Event, where: Vector3, which: int) -> void:
	if what == Event.BOOST:
		# Other PCs run their own kart, so they need telling.
		var boosted: Kart = get_tree().get_nodes_in_group("karts")[which]
		if not is_host and not boosted.is_puppet:
			boosted.boost(Kart.Boost.ITEM, where.x)
		return
	if what == Event.GOLD:
		var spurred: Kart = get_tree().get_nodes_in_group("karts")[which]
		if not is_host and not spurred.is_puppet:
			spurred.spur()
	if what == Event.SHOT:
		_show_shot(where, which)
		if shot_kind(which) in Weapon.TOSSED:
			_sound_shot(where, shot_kind(which))
			return
		if shot_kind(which) > Weapon.Shot.BALL:
			_show_gunfire(where, shot_kind(which), (which >> 36 & 255) - 1)
			return
		var gun := _gun_near(where)
		if gun:
			where = gun.tip()
	if what == Event.MALFUNCTION:
		Malfunction.start(_level)
		return
	if which >= 0 and what in [Event.SHOVE, Event.SLIP]:
		var hit: Kart = get_tree().get_nodes_in_group("karts")[which]
		if not is_host and not hit.is_puppet:
			if what == Event.SHOVE:
				hit.shift(Vector3.ZERO, Quaternion.IDENTITY, where)
			else:
				hit.slip(_slip_side(where))
		if what == Event.SHOVE:
			return
	if what == Event.PECK:
		_feel_peck(get_tree().get_nodes_in_group("karts")[which], where)
	elif what in [Event.BANG, Event.KABOOM] and not is_host:
		for near: Kart in get_tree().get_nodes_in_group("karts"):
			if not near.is_puppet:
				near.shift(Vector3.ZERO, Quaternion.IDENTITY, _bang_push(where, near.global_position) * near.push_share())
	elif what in [Event.JAB, Event.SQUAWK] and not is_host:
		@warning_ignore("integer_division")
		_show_reeling(where, deg_to_rad(which % 1000), (which / 1000) / 10.0)
	if what in [Event.BANG, Event.KABOOM]:
		get_tree().call_group("cameras", "shake", where, 1.0)
	if what == Event.KABOOM and not is_host:
		# This PC's own idea of what went off there.
		for shot: Shot in _shots.duplicate():
			if shot.kind in Weapon.TOSSED and shot.node.global_position.distance_to(where) < 2.5:
				_end_shot(shot)
	add_effect(what, where, which)
	shown.emit(what, where, which)


## Only what there is to see and hear.
func add_effect(what: Event, where: Vector3, which: int) -> void:
	var effect: Node3D = preload("res://items/effect.tscn").instantiate()
	add_child(effect)
	effect.global_position = where
	effect.show_event(what, which)


## Online: the host only says where a punch landed, which way it went and how
## hard it was.
func _show_reeling(where: Vector3, turn: float, charge: float) -> void:
	var victim: Dummy = null
	var closest := 1.5
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var gap := dummy.torso.global_position.distance_to(where + Vector3.DOWN * 0.7)
		if gap < closest and dummy.state == Dummy.State.ON_FOOT:
			closest = gap
			victim = dummy
	if victim:
		victim.reel(Vector3(sin(turn), 0, cos(turn)), charge)


## Online: writes everything about items into an update.
func pack(out: StreamPeerBuffer, id_of: Callable) -> void:
	var here := 0
	for i in _crates.size():
		here |= int(_crates[i].is_here) << i
	out.put_u64(here)
	out.put_u8(_things.size())
	for thing in _things:
		out.put_u8(thing.id)
		out.put_u8(thing.kind | int(thing.is_racked) << 6 | int(thing.is_dropped) << 7)
		for axis in 3:
			out.put_16(clampi(roundi(thing.node.global_position[axis] * PLACE_STEPS), -32768, 32767))
		out.put_half(thing.node.global_rotation.y)
	out.put_u8(_ropes.size())
	var karts := get_tree().get_nodes_in_group("karts")
	for rope in _ropes:
		out.put_32(id_of.call(rope.from))
		out.put_u8((karts.find(rope.to) if rope.to else NO_KART) | int(rope.other != null) << 6 | int(rope.is_glove) << 7)
		if rope.other:
			out.put_u8(karts.find(rope.other))
			continue
		for axis in 3:
			out.put_float(rope.point[axis])


## Online: reads what pack wrote and shows it.
func unpack(from: StreamPeerBuffer, dummy_of: Callable) -> void:
	var here := from.get_u64()
	for i in _crates.size():
		var is_here := bool(here >> i & 1)
		if _crates[i].is_here != is_here:
			_crates[i].is_here = is_here
	var seen := []
	for i in from.get_u8():
		var id := from.get_u8()
		var kind := from.get_u8()
		var place := Vector3(from.get_16(), from.get_16(), from.get_16()) / PLACE_STEPS
		var yaw := from.get_half()
		seen.append(id)
		var known := _things.filter(func(thing: Thing) -> bool: return thing.id == id and thing.kind == kind & 63 and thing.is_dropped == bool(kind & 128) and thing.is_racked == bool(kind & 64))
		var thing: Thing = known[0] if known else Thing.new()
		if known.is_empty():
			thing.id = id
			thing.kind = kind & 63 as Item.Kind
			thing.is_dropped = kind & 128
			thing.is_racked = kind & 64
			_place_thing(thing, place)
			if thing.is_racked:
				thing.node.basis = UPRIGHT
			_things.append(thing)
		thing.place = place
		thing.yaw = yaw
	for thing: Thing in _things.duplicate():
		if thing.id not in seen:
			_remove_thing(thing)
	var ropes: Array[Rope] = []
	var karts := get_tree().get_nodes_in_group("karts")
	for i in from.get_u8():
		var rope := Rope.new()
		rope.from = dummy_of.call(from.get_32())
		var kart := from.get_u8()
		rope.is_glove = kart & 128
		var is_glue := bool(kart & 64)
		kart &= 63
		rope.to = karts[kart] if kart < karts.size() else null
		if is_glue:
			rope.other = karts[from.get_u8()]
		else:
			rope.point = Vector3(from.get_float(), from.get_float(), from.get_float())
		if i < _ropes.size() and _ropes[i].is_glove == rope.is_glove and (_ropes[i].other == null) == (rope.other == null):
			rope.node = _ropes[i].node
			rope.age = _ropes[i].age
			_ropes[i].node = null
		if rope.from:
			ropes.append(rope)
	for rope in _ropes:
		if rope.node:
			rope.node.queue_free()
	_ropes = ropes


func _glide(thing: Thing) -> void:
	if thing.is_racked:
		return
	if thing.kind == Item.Kind.BOWLING and not thing.is_dropped:
		_roll(thing.node, thing.place - thing.node.global_position)
		thing.node.global_position = thing.node.global_position.lerp(thing.place, 0.35)
		return
	var is_far := thing.node.global_position.distance_to(thing.place) > 6.0
	thing.node.global_position = thing.place if is_far else thing.node.global_position.lerp(thing.place, 0.35)
	thing.node.global_rotation.y = lerp_angle(thing.node.global_rotation.y, thing.yaw, 0.35)

#endregion

class_name RacerBrain
extends Node
## Drives the dummy above it in a race. When thrown out, it runs for a kart, and
## isn't fussy about whether somebody is already in it. When it's stuck, it
## solves that with a crate of shaken soda.

const JUMP_NOTICED := 90.0
const JUMP_LANE := 2.6
const TRICK_CHANCE := 0.5
## How far to the side of the middle it will drive.
const WIDEST_LANE := 5.2
## Looks for traffic once in this many steps.
const STEPS_BETWEEN_LOOKS := 4
const NUISANCE_NOTICED := 32.0
const KART_GAP := 13.0
const KART_WIDTH := 2.0
const STUCK_SPEED := 1.5
const SECONDS_BEFORE_REVERSING := 1.2
const REVERSE_SECONDS := 1.0
## Stuck in a kart this long, out comes the soda. It fizzes before it goes off.
const SECONDS_BEFORE_SODA := 3.0
const FUSE_SECONDS := 1.1
## With no kart in reach for this long, it blows itself towards one.
const MOST_SECONDS_ON_FOOT := 5.0
const LONGEST_FLIGHT := 110.0
## Karts further than this are delivered instead, if nobody would see one go.
const DELIVER_FROM := 50.0
## A replacement kart lands this far ahead, from this high up.
const DELIVERY_DISTANCE := 8.0
const DELIVERY_HEIGHT := 11.0
## The same when it can't seem to get any closer to one.
const SECONDS_BEFORE_GIVING_UP := 4.0
## Room needed overhead to fly anywhere.
const HEADROOM := 12.0
## Occupied karts going faster than this aren't worth grabbing at.
const CATCHABLE_SPEED := 9.0
const GRAB_REACH := 2.6
## Karts further off than this aren't worth running to.
const RUNNING_DISTANCE := 45.0
const FRANTIC := 1.35
## Someone who was rough with it gets the same back, if both are on foot.
const REVENGE_DISTANCE := 25.0
const REVENGE_SECONDS := 12.0
const HOLD_SECONDS := 0.9
const GLOAT_SECONDS := 1.3
## Leading the players by this many metres makes it ease off.
const COMFORTABLE_LEAD := 50.0
## Every so often, one stops to have it out with another driver over nothing at
## all, if a player is near enough to enjoy it. Only one fight at a time.
const LEAST_CALM := 70.0
const MOST_CALM := 240.0
const DISPUTE_REACH := 16.0
const DISPUTE_SEEN_FROM := 90.0
const DISPUTE_SECONDS := 13.0
const DISPUTE_DISTANCE := 60.0
const SECONDS_TO_PULL_OVER := 4.0
const WALKING_PACE := 3.0
const GUN_RANGE := 45.0
const BURST_SECONDS := 1.4

var level: Level
var road: TrackRoad
var race: Race
## Share of the kart's top speed it aims for.
var skill := 0.92
## How clever it is, from 0 to 1. The clever ones slip up less, keep a tighter
## line, do more tricks and wait for the right moment to use what they have.
var wits := 0.3

var _until_item := -1.0
var _item_patience := 0.0
var _was_flying := false
var _calm_left := 0.0
## Who it is having words with, and for how much longer.
var _rival: Dummy
var _dispute_left := 0.0
var _has_stopped := false
var _lane := 0.0
var _lane_time := 0.0
var _reaction := 0.0
var _stuck_time := 0.0
var _reverse_time := 0.0
var _slow_time := 0.0
var _foot_time := 0.0
var _grab_time := 0.0
var _fuse := -1.0
## The closest it has been to the kart it is after, and for how long it has not
## got any closer.
var _closest_yet := INF
var _no_closer_time := 0.0
## How often it has flown since it last had a kart.
var _flights := 0
var _enemy: Dummy
var _until_shot := 2.0
var _revenge_time := 0.0
var _hold_time := 0.0
var _gloat_time := 0.0
var _mistake_time := 0.0
var _until_mistake := 0.0
var _mistake_side := 1.0

@onready var _dummy: Dummy = get_parent()
@onready var _brawler := Brawler.new(_dummy)


func _ready() -> void:
	_dummy.wronged.connect(_on_wronged)
	get_ready()


## Forgets the last race.
func get_ready() -> void:
	_reaction = randf_range(0.0, 0.45) * lerpf(1.2, 0.2, wits)
	_until_mistake = randf_range(8.0, 40.0) * lerpf(0.7, 2.6, wits)
	_calm_left = randf_range(LEAST_CALM, MOST_CALM) * 0.6
	_rival = null
	_lane_time = 0.0
	_slow_time = 0.0
	_stuck_time = 0.0
	_reverse_time = 0.0
	_mistake_time = 0.0
	_foot_time = 0.0
	_fuse = -1.0
	_enemy = null
	_gloat_time = 0.0


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.grab_held = false
	_dummy.is_holding = false
	_dummy.swing_held = false
	_dummy.catches_rides = false
	_dummy.pace = 1.0
	_dispute_left -= delta
	if _rival and (_dispute_left < 0.0 or not is_instance_valid(_rival)):
		_make_peace()
	if race.phase not in [Race.Phase.RACING, Race.Phase.RESULTS]:
		if _dummy.state == Dummy.State.DRIVING:
			_dummy.kart.release_controls()
		return
	if race.phase == Race.Phase.RACING and race.clock < _reaction:
		return
	match _dummy.state:
		Dummy.State.DRIVING:
			_foot_time = 0.0
			_flights = 0
			if not _pull_over(_dummy.kart, delta):
				_drive(_dummy.kart, delta)
		Dummy.State.ON_FOOT:
			_foot_time += delta
			if not _settle_score(delta):
				_find_kart(delta)
		Dummy.State.LIMP:
			_foot_time += delta
			if _dummy.hanging_on:
				_hang_on(delta)


## Starts a dispute now and then, and stops to settle it. Returns whether it is
## busy with that.
func _pull_over(kart: Kart, delta: float) -> bool:
	if _rival == null:
		_calm_left -= delta
		if _calm_left < 0.0 and race.phase == Race.Phase.RACING:
			_calm_left = 1.0
			_pick_a_fight()
	if _rival == null:
		return false
	if _has_stopped or _dispute_left < DISPUTE_SECONDS - SECONDS_TO_PULL_OVER:
		_make_peace()
		return false
	kart.steer = clampf(road.turn_needed(kart, _lane) * 2.5, -1.0, 1.0)
	kart.throttle = -1.0 if kart.forward_speed() > WALKING_PACE * 0.7 else 0.0
	if kart.linear_velocity.length() < WALKING_PACE:
		_dummy.interact()
	return true


func _pick_a_fight() -> void:
	var me := race.racer_for(_dummy)
	if me == null or me.finished_at >= 0.0 or not _is_good_spot(_dummy.kart):
		return
	var others := race.present()
	var is_watched := others.any(func(racer: Race.Racer) -> bool:
		return racer.id > 0 and racer.dummy.global_position.distance_to(_dummy.global_position) < DISPUTE_SEEN_FROM)
	if not is_watched:
		return
	for racer: Race.Racer in others:
		var brain := racer.dummy.get_node_or_null("Brain") as RacerBrain
		if brain and brain._rival:
			return
	for racer: Race.Racer in others:
		var other := racer.dummy
		var brain := other.get_node_or_null("Brain") as RacerBrain
		if brain == null or brain == self or racer.finished_at >= 0.0 or other.state != Dummy.State.DRIVING:
			continue
		if other.global_position.distance_to(_dummy.global_position) < DISPUTE_REACH and _is_good_spot(other.kart):
			_fall_out_with(other)
			brain._fall_out_with(_dummy)
			level.items.happen(Items.Event.SHOUT, _dummy.torso.global_position + Vector3.UP)
			return


func _fall_out_with(other: Dummy) -> void:
	_rival = other
	_enemy = other
	_revenge_time = 0.0
	_has_stopped = false
	_dispute_left = DISPUTE_SECONDS
	_calm_left = randf_range(LEAST_CALM, MOST_CALM)


func _make_peace() -> void:
	if _enemy == _rival:
		_enemy = null
	_rival = null


func _is_good_spot(kart: Kart) -> bool:
	var distance := road.distance_along(kart.global_position)
	var ahead := distance + 50.0
	return kart.wheels_on_ground > 2 and not road.is_near_jump(distance, 110.0) and not road.is_in_stunt(distance) and not road.is_in_stunt(ahead)


func _drive(kart: Kart, delta: float) -> void:
	var speed := kart.linear_velocity.length()
	var distance := road.distance_along(kart.global_position)
	if (Engine.get_physics_frames() + _dummy.get_instance_id()) % STEPS_BETWEEN_LOOKS == 0:
		_choose_lane(kart, distance, delta * STEPS_BETWEEN_LOOKS)
	var angle := road.turn_needed(kart, _lane)
	kart.steer = clampf(angle * 2.5, -1.0, 1.0)
	kart.throttle = _wanted_speed() * (1.0 if absf(angle) < 0.5 else 0.5)
	if road.is_near_jump(distance, JUMP_NOTICED):
		# Lines up with the boost pads and doesn't fool around.
		_lane = clampf(_lane, -JUMP_LANE, JUMP_LANE)
	elif not road.is_in_stunt(distance):
		_make_mistakes(kart, delta)
	_do_tricks(kart)
	_get_unstuck(kart, speed, delta)
	_use_item(delta)


## Shows off now and then when leaving a ramp.
func _do_tricks(kart: Kart) -> void:
	var is_flying := kart.wheels_on_ground == 0
	if is_flying and not _was_flying and randf() < lerpf(TRICK_CHANCE * 0.7, 0.95, wits):
		kart.wish_for_trick()
	_was_flying = is_flying


## Wanders between lanes, and moves over for karts in front.
func _choose_lane(kart: Kart, distance: float, delta: float) -> void:
	_lane_time -= delta
	if _lane_time < 0.0:
		_lane_time = randf_range(2.5, 6.0)
		_lane = randf_range(-WIDEST_LANE, WIDEST_LANE) * lerpf(1.0, 0.45, wits)
	var here := road.place_on(distance).affine_inverse()
	var me := here * kart.global_position
	for other: Kart in get_tree().get_nodes_in_group("karts"):
		if other == kart:
			continue
		var them := here * other.global_position
		var ahead := me.z - them.z
		var is_in_way := absf(them.x - _lane) < KART_WIDTH and absf(them.y - me.y) < 2.0
		if ahead > 0.0 and ahead < KART_GAP and is_in_way and other.linear_velocity.length() < kart.linear_velocity.length() + 1.0:
			var side := 1.0 if them.x < 0.0 else -1.0
			_lane = clampf(them.x + side * (KART_WIDTH + 0.6), -WIDEST_LANE, WIDEST_LANE)
			_lane_time = 1.0
	for nuisance in road.nuisances:
		if fposmod(nuisance.x - distance, road.length) < NUISANCE_NOTICED and absf(_lane - nuisance.y) < nuisance.z + KART_WIDTH / 2.0:
			# Past it on the roomier side.
			_lane = clampf(nuisance.y + (nuisance.z + KART_WIDTH) * (1.0 if nuisance.y < 0.0 else -1.0), -WIDEST_LANE, WIDEST_LANE)
			_lane_time = 1.0
	# Even robots know better than to hit Subject Zero.
	for person in level.crowd.people:
		if person.is_unmovable:
			var them := here * person.global_position
			var ahead := me.z - them.z
			if ahead > 0.0 and ahead < 40.0 and absf(them.y - me.y) < 2.0 and absf(them.x - _lane) < 2.6:
				_lane = them.x + (3.2 if them.x < 0.0 else -3.2)
				_lane_time = 1.0
	if road.traffic:
		var clear: float = road.traffic.clear_lane(kart, distance, _lane)
		if clear != _lane:
			_lane = clear
			_lane_time = maxf(_lane_time, 0.6)


## Waits a little after getting an item, then for a good moment, but not forever.
func _use_item(delta: float) -> void:
	if _dummy.kart.barrel and (_dummy.item == Item.Kind.NONE or Weapon.is_gun(_dummy.item)):
		_man_the_gun(delta)
		return
	if _dummy.item == Item.Kind.NONE:
		_dummy.swing_held = false
		_until_item = randf_range(1.5, 6.0) * lerpf(1.2, 0.4, wits)
		_item_patience = randf_range(8.0, 16.0) * lerpf(0.7, 2.0, wits)
		return
	_until_item -= delta
	_item_patience -= delta
	if _until_item > 0.0:
		return
	_dummy.aims_back = false
	var ahead := level.items.kart_in_sight(_dummy)
	var gap := ahead.global_position.distance_to(_dummy.global_position) if ahead else INF
	var is_good := true
	match _dummy.item:
		Item.Kind.PLUNGER:
			is_good = gap > 8.0 and ahead != null
		Item.Kind.BLOWER:
			is_good = gap < 9.0
		Item.Kind.SODA:
			_dummy.aims_back = true
			var chaser := level.items.kart_in_sight(_dummy, 12.0)
			_dummy.aims_back = false
			if chaser and chaser.driver:
				level.items.use(_dummy, true)
				return
			is_good = absf(_dummy.kart.steer) < 0.25
		Item.Kind.GREASE:
			_dummy.aims_back = true
			var follower := level.items.kart_in_sight(_dummy, 22.0)
			_dummy.aims_back = false
			is_good = follower != null and follower.driver != null
		Item.Kind.AIRBAG:
			is_good = _is_crowded(6.0)
		Item.Kind.BOWLING:
			is_good = gap > 6.0 and ahead != null
		Item.Kind.SPRING:
			is_good = gap < 12.0 and not road.is_in_stunt(road.distance_along(_dummy.kart.global_position))
		Item.Kind.TOOLBOX:
			is_good = _dummy.kart.wheels_off != 0
		Item.Kind.GLOVE:
			is_good = gap < 10.0
		Item.Kind.PIE:
			is_good = gap < 32.0
		Item.Kind.GLUE:
			is_good = gap < 10.0
		Item.Kind.TENNIS:
			_dummy.swing_held = gap < 30.0
			return
		Item.Kind.RIFLE, Item.Kind.MACHINE_GUN:
			_dummy.swing_held = gap < 40.0
			return
		Item.Kind.BAZOOKA:
			if gap > 9.0 and gap < 50.0:
				level.items.use(_dummy)
				_until_item = randf_range(2.0, 5.0)
			return
		Item.Kind.SNIPER:
			if gap < 75.0:
				level.items.use(_dummy)
				_until_item = randf_range(2.5, 6.0)
			return
		Item.Kind.BLUNDERBUSS:
			if gap < 7.0:
				level.items.use(_dummy)
				_until_item = randf_range(1.5, 4.0)
			return
		Item.Kind.GOLDEN_WHEEL:
			if absf(_dummy.kart.steer) < 0.6:
				level.items.use(_dummy)
				_until_item = randf_range(0.14, 0.32)
			return
		Item.Kind.JETPACK:
			is_good = absf(_dummy.kart.steer) < 0.15 and _dummy.kart.is_on_ground()
	if is_good or _item_patience < 0.0:
		level.items.use(_dummy)


## Shoots at whoever is close, in bursts, with a rest in between.
func _man_the_gun(delta: float) -> void:
	_until_shot -= delta
	if _until_shot < -BURST_SECONDS:
		_until_shot = randf_range(1.5, 4.0)
	var target := _nearest_driver(GUN_RANGE)
	var kart := _dummy.kart
	var way := -kart.global_basis.z
	if target:
		var gap := target.torso.global_position + target.kart.linear_velocity * 0.4 - kart.muzzle()
		way = gap.normalized()
		_dummy.swing_held = _until_shot < 0.0 and kart.way_of_gun().dot(way) > 0.97
	_dummy.aim = way


func _nearest_driver(reach: float) -> Dummy:
	var best: Dummy = null
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var distance := kart.global_position.distance_to(_dummy.global_position)
		if kart.driver and kart != _dummy.kart and distance < reach:
			best = kart.driver
			reach = distance
	return best


func _is_crowded(reach: float) -> bool:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart != _dummy.kart and kart.driver and kart.global_position.distance_to(_dummy.global_position) < reach:
			return true
	return false


## Eases off when far ahead of the players, and tries harder when behind.
func _wanted_speed() -> float:
	if race.phase == Race.Phase.RESULTS:
		return 0.4
	var mine := race.racer_for(_dummy)
	var best := race.best_player_progress()
	if mine == null or best < 0.0:
		return skill
	if mine.finished_at >= 0.0:
		return 0.6
	var lead := (mine.progress - best) * road.length / Race.PARTS
	if lead > 0.0:
		return skill - lerpf(0.11, 0.06, wits) * clampf(lead / COMFORTABLE_LEAD - 0.5, 0.0, 1.0)
	return minf(skill + 0.08 * clampf(-lead / COMFORTABLE_LEAD, 0.0, 1.0), 1.0)


## Every so often, yanks the wheel for no good reason.
func _make_mistakes(kart: Kart, delta: float) -> void:
	_until_mistake -= delta
	if _until_mistake < 0.0:
		_until_mistake = randf_range(20.0, 50.0) * lerpf(0.6, 3.0, wits)
		_mistake_time = randf_range(0.3, 0.8)
		_mistake_side = 1.0 if randf() < 0.5 else -1.0
	if _mistake_time > 0.0:
		_mistake_time -= delta
		kart.steer = _mistake_side
	elif _dummy.is_pied:
		# Can't see a thing.
		kart.steer = clampf(kart.steer + 0.45 * sin(_dummy.pied_left * 6.0), -1.0, 1.0)


func _get_unstuck(kart: Kart, speed: float, delta: float) -> void:
	if _fuse >= 0.0:
		_fuse -= delta
		kart.throttle = 0.0
		if _fuse < 0.0:
			_blast_off(road.place_on(race.rescue_distance(_dummy) + 6.0, 0.0, 0.6).origin)
		return
	var is_lost := not road.has_on_it(kart.global_position)
	_slow_time = _slow_time + delta if speed < STUCK_SPEED * 2.0 or is_lost else 0.0
	if _slow_time > SECONDS_BEFORE_SODA and kart.wheels_on_ground > 0:
		_slow_time = 0.0
		_fuse = FUSE_SECONDS
		_dummy.is_fizzing = true
		_dummy.item_left = FUSE_SECONDS
	elif _reverse_time > 0.0:
		_reverse_time -= delta
		kart.throttle = -0.8
		kart.steer = -kart.steer
	elif speed < STUCK_SPEED:
		_stuck_time += delta
		if _stuck_time > SECONDS_BEFORE_REVERSING:
			_stuck_time = 0.0
			_reverse_time = REVERSE_SECONDS
	else:
		_stuck_time = 0.0


## Sets off a crate of soda underneath, to land roughly on a point. In a kart,
## the kart goes too.
func _blast_off(point: Vector3) -> void:
	var from := _dummy.kart.global_position if _dummy.kart else _dummy.torso.global_position
	var speed := _speed_to_cover((point - from).limit_length(LONGEST_FLIGHT))
	if not _has_headroom(from):
		# Out from under the road first, low and to the side.
		var here := road.place_on(road.distance_along(from))
		var side := 1.0 if (here.affine_inverse() * from).x > 0.0 else -1.0
		speed = (here.basis.x * side).slide(Vector3.UP).normalized() * 20.0 + Vector3.UP * 5.0
	level.items.happen(Items.Event.BANG, from)
	_dummy.is_fizzing = false
	if _dummy.kart:
		_dummy.kart.shift(Vector3.ZERO, Quaternion.IDENTITY, speed - _dummy.kart.linear_velocity)
		# One barrel roll on the way.
		_dummy.kart.angular_velocity = _dummy.kart.global_basis.z * (4.0 if randf() < 0.5 else -4.0)
	else:
		_dummy.go_limp(speed)


func _has_headroom(from: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.8, from + Vector3.UP * HEADROOM, Dummy.WORLD)
	return _dummy.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## How fast to set off to land that far away.
func _speed_to_cover(way: Vector3) -> Vector3:
	var seconds := clampf(0.55 * sqrt(way.length()) + maxf(way.y, 0.0) * 0.05, 1.0, 2.8)
	# Air slows things down a little.
	var damping: float = ProjectSettings.get_setting("physics/3d/default_linear_damp")
	var slowed := (1.0 - exp(-damping * seconds)) / damping
	return (way - _dummy.get_gravity() * (seconds - slowed) / damping) / slowed


func _on_wronged(by: Dummy) -> void:
	var racer := race.racer_for(by)
	# Robots forgive each other, or they'd never get round.
	if racer and racer.id > 0:
		_enemy = by
		_revenge_time = 0.0


## Grabs whoever was rough with it and throws them down the road, if both are on
## foot. Returns whether it is busy with that.
func _settle_score(delta: float) -> bool:
	if _gloat_time > 0.0:
		_gloat_time -= delta
		_dummy.is_holding = true
		_dummy.jump()
		return true
	if _dummy.held:
		_throw_them(delta)
		return true
	_hold_time = 0.0
	if not is_instance_valid(_enemy):
		_enemy = null
		return false
	var way := (_enemy.global_position - _dummy.global_position).slide(Vector3.UP)
	if _enemy == _rival:
		_has_stopped = true
		if way.length() > DISPUTE_DISTANCE:
			_make_peace()
			return false
		if _enemy.kart or way.length() > REVENGE_DISTANCE:
			# Storms over, and waits for them to climb out, hopping mad.
			_dummy.pace = FRANTIC
			_dummy.move_input = way.normalized() if way.length() > 3.0 else Vector3.ZERO
			_dummy.jump()
			return true
	if _enemy.kart or _enemy.is_carried or way.length() > REVENGE_DISTANCE:
		return false
	_revenge_time += delta
	if _revenge_time > REVENGE_SECONDS:
		_enemy = null
		return false
	_dummy.pace = FRANTIC
	# Knocks them down first, then picks up what is left.
	if _enemy.state == Dummy.State.LIMP or _enemy.is_gripped:
		_dummy.grab_held = way.length() < 1.6
		if _enemy.is_gripped:
			return true
		_dummy.move_input = way.normalized() * minf(way.length(), 1.0)
	else:
		# Fists need free hands.
		level.items.drop(_dummy)
		_brawler.fight(_enemy, delta)
	_hop_over_things()
	return true


func _throw_them(delta: float) -> void:
	_hold_time += delta
	var is_them := _dummy.held.owner == _enemy
	if is_them and _brawler.wants_overboard(road):
		if _brawler.haul(road, delta):
			level.items.happen(Items.Event.OVERBOARD, _dummy.global_position + Vector3.UP * 2.0)
			_enemy = null
			_gloat_time = GLOAT_SECONDS
		return
	# Back the way they came. Anything else it picked up gets thrown at them.
	var way := road.place_on(road.distance_along(_dummy.global_position)).basis.z
	if not is_them and is_instance_valid(_enemy):
		way = _enemy.global_position - _dummy.global_position
	_dummy.aim = way.slide(Vector3.UP).normalized()
	_dummy.move_input = _dummy.aim * 0.5
	if _hold_time > HOLD_SECONDS:
		_dummy.use_item()
		if is_them:
			_enemy = null
			_gloat_time = GLOAT_SECONDS


## Runs for a kart, or along the road until one comes past to jump onto. With
## no way to get to either, it flies.
func _find_kart(delta: float) -> void:
	_dummy.pace = FRANTIC
	_dummy.catches_rides = true
	var here := _dummy.global_position
	var beside := road.place_on(road.distance_along(here)).affine_inverse() * here
	var kart := _closest_worth_having()
	var is_walled_off := absf(beside.x) > road.edge and not road.is_open(road.distance_along(here), beside.x) and (kart == null or not _is_outside(kart.global_position))
	if not is_walled_off and kart and kart.global_position.distance_to(here) < RUNNING_DISTANCE and absf(kart.global_position.y - here.y) < 2.5:
		_run_to(kart, delta)
	elif is_walled_off or beside.y < -1.5:
		# Stuck down below or behind the barrier. Get clear of the road, then fly.
		var way := road.place_on(road.distance_along(here)).basis.x * (1.0 if beside.x > 0.0 else -1.0)
		_dummy.move_input = way.slide(Vector3.UP).normalized() if absf(beside.x) < road.edge + 4.0 or not _has_headroom(here) else Vector3.ZERO
		if _foot_time > MOST_SECONDS_ON_FOOT * 0.5 and _has_headroom(here):
			_fly_to_kart()
	else:
		_no_closer_time = 0.0
		_closest_yet = INF
		if road.has_on_it(here):
			_thumb_a_ride()
		else:
			_dummy.move_input = (road.place_on(road.distance_along(here)).origin - here).slide(Vector3.UP).normalized()
		if _foot_time > MOST_SECONDS_ON_FOOT:
			_fly_to_kart()
	_hop_over_things()


func _is_outside(point: Vector3) -> bool:
	return absf((road.place_on(road.distance_along(point)).affine_inverse() * point).x) > road.edge


func _run_to(kart: Kart, delta: float) -> void:
	var way := (kart.global_position - _dummy.global_position).slide(Vector3.UP)
	if kart.driver:
		_dummy.grab_held = way.length() < GRAB_REACH
		_grab_time = 0.0
	elif kart.global_position.distance_to(_dummy.global_position) < Dummy.REACH * 0.8:
		_dummy.interact()
		if _dummy.state != Dummy.State.ON_FOOT:
			return
	if way.length() > 0.3:
		_dummy.move_input = way.normalized()
	_no_closer_time += delta
	if way.length() < _closest_yet - 0.5:
		_closest_yet = way.length()
		_no_closer_time = 0.0
	elif _no_closer_time > SECONDS_BEFORE_GIVING_UP:
		_fly_to_kart()


## Lands near the closest empty kart, or on the road if there isn't one. If that
## kart is a long way off and nobody is looking at it, it drops in from above.
func _fly_to_kart() -> void:
	# Unless it has been wedged between things for a long time.
	if not _dummy.is_on_floor() and _foot_time < MOST_SECONDS_ON_FOOT * 3.0:
		return
	_foot_time = 0.0
	_no_closer_time = 0.0
	_closest_yet = INF
	_flights += 1
	var here := _dummy.global_position
	var empty := _closest_empty()
	var is_far := empty != null and empty.global_position.distance_to(here) > DELIVER_FROM
	# When that didn't help, there must be a wall in between. Try from the road.
	var is_no_use := _flights % 2 == 0
	if empty and not is_no_use and not (is_far and not level.crowd.is_watched(empty.global_position)):
		_blast_off(empty.global_position)
	elif road.has_on_it(here):
		if empty and is_far:
			_deliver(empty)
		else:
			_blast_off(road.place_on(road.distance_along(here) + 8.0, 0.0, 1.0).origin)
	else:
		_blast_off(road.place_on(race.rescue_distance(_dummy), 0.0, 1.0).origin)


func _deliver(kart: Kart) -> void:
	var distance := road.before_stunts(road.distance_along(_dummy.global_position) + DELIVERY_DISTANCE)
	var place := road.place_on(distance, 0.0, 1.0)
	if _has_headroom(place.origin):
		place.origin.y += DELIVERY_HEIGHT
	kart.place_at(place.origin, place.basis.get_euler().y)


## Keeps racing on foot, moving over to be in the way of whoever is coming.
func _thumb_a_ride() -> void:
	var here := road.place_on(road.distance_along(_dummy.global_position))
	var me := here.affine_inverse() * _dummy.global_position
	var side := 0.0
	var nearest := RUNNING_DISTANCE
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var them := here.affine_inverse() * kart.global_position
		if kart.driver and them.z > 0.0 and them.z < nearest and absf(them.x) < road.half_width:
			nearest = them.z
			side = them.x
	_dummy.move_input = (here.basis * Vector3(clampf(side - me.x, -2.0, 2.0), 0.0, -1.0 if nearest > 12.0 else 0.0)).slide(Vector3.UP).limit_length()


func _hop_over_things() -> void:
	if _dummy.move_input.length() > 0.5 and _foot_time > 0.7 and _dummy.velocity.slide(Vector3.UP).length() < 1.0:
		_dummy.jump()


func _closest_empty() -> Kart:
	var best: Kart = null
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.stats in level.MOTOR_POOL and kart.global_position.distance_to(_dummy.global_position) > RUNNING_DISTANCE:
			# Nobody delivers tanks.
			continue
		if kart.driver == null and (best == null or kart.global_position.distance_squared_to(_dummy.global_position) < best.global_position.distance_squared_to(_dummy.global_position)):
			best = kart
	return best


## The nearest kart, counting ones with a driver as a bit further away.
func _closest_worth_having() -> Kart:
	var best: Kart = null
	var best_distance := INF
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var distance := kart.global_position.distance_to(_dummy.global_position)
		if kart.driver:
			if kart.linear_velocity.length() > CATCHABLE_SPEED:
				continue
			distance += 6.0
		if distance < best_distance:
			best = kart
			best_distance = distance
	return best


func _hang_on(delta: float) -> void:
	_grab_time += delta
	if _dummy.hanging_on.driver == null:
		_dummy.interact()
	else:
		_dummy.grab_held = _grab_time < Dummy.PULL_OUT_SECONDS + 1.0

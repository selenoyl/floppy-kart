class_name RacerBrain
extends Node
## Drives the dummy above it in a race. When thrown out, it looks for another
## kart, and isn't fussy about whether somebody is already in it.

## How far to the side of the middle it will drive.
const WIDEST_LANE := 5.2
const KART_GAP := 13.0
const KART_WIDTH := 2.0
const STUCK_SPEED := 1.5
const SECONDS_BEFORE_REVERSING := 1.2
const REVERSE_SECONDS := 1.0
const SECONDS_BEFORE_RESET := 5.0
## Occupied karts going faster than this aren't worth grabbing at.
const CATCHABLE_SPEED := 9.0
const GRAB_REACH := 2.6
## Out of a kart longer than this, it gets put back in one.
const MOST_SECONDS_ON_FOOT := 8.0
## Leading the players by this many metres makes it ease off.
const COMFORTABLE_LEAD := 50.0

var level: Level
var road: TrackRoad
var race: Race
## Share of the kart's top speed it aims for.
var skill := 0.92

var _until_item := -1.0
var _item_patience := 0.0
var _lane := 0.0
var _lane_time := 0.0
var _reaction := 0.0
var _stuck_time := 0.0
var _reverse_time := 0.0
var _slow_time := 0.0
var _foot_time := 0.0
var _grab_time := 0.0
var _mistake_time := 0.0
var _until_mistake := 0.0
var _mistake_side := 1.0

@onready var _dummy: Dummy = get_parent()


func _ready() -> void:
	get_ready()


## Forgets the last race.
func get_ready() -> void:
	_reaction = randf_range(0.0, 0.45)
	_until_mistake = randf_range(8.0, 40.0)
	_lane_time = 0.0
	_slow_time = 0.0
	_stuck_time = 0.0
	_reverse_time = 0.0
	_mistake_time = 0.0
	_foot_time = 0.0


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.grab_held = false
	if race.phase not in [Race.Phase.RACING, Race.Phase.RESULTS]:
		if _dummy.state == Dummy.State.DRIVING:
			_dummy.kart.release_controls()
		return
	if race.phase == Race.Phase.RACING and race.clock < _reaction:
		return
	match _dummy.state:
		Dummy.State.DRIVING:
			_foot_time = 0.0
			_drive(_dummy.kart, delta)
		Dummy.State.ON_FOOT:
			_find_kart(delta)
		Dummy.State.LIMP:
			_foot_time += delta
			if _dummy.hanging_on:
				_hang_on(delta)


func _drive(kart: Kart, delta: float) -> void:
	var speed := kart.linear_velocity.length()
	var distance := road.distance_along(kart.global_position)
	_choose_lane(kart, distance, delta)
	var angle := road.turn_needed(kart, _lane)
	kart.steer = clampf(angle * 2.5, -1.0, 1.0)
	kart.throttle = _wanted_speed() * (1.0 if absf(angle) < 0.5 else 0.5)
	if not road.is_in_corkscrew(distance):
		_make_mistakes(kart, delta)
	_get_unstuck(kart, speed, delta)
	_use_item(delta)


## Wanders between lanes, and moves over for karts in front.
func _choose_lane(kart: Kart, distance: float, delta: float) -> void:
	_lane_time -= delta
	if _lane_time < 0.0:
		_lane_time = randf_range(2.5, 6.0)
		_lane = randf_range(-WIDEST_LANE, WIDEST_LANE)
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
	# Even robots know better than to hit Subject Zero.
	for person in level.crowd.people:
		if person.is_unmovable:
			var them := here * person.global_position
			var ahead := me.z - them.z
			if ahead > 0.0 and ahead < 40.0 and absf(them.y - me.y) < 2.0 and absf(them.x - _lane) < 2.6:
				_lane = them.x + (3.2 if them.x < 0.0 else -3.2)
				_lane_time = 1.0


## Waits a little after getting an item, then for a good moment, but not forever.
func _use_item(delta: float) -> void:
	if _dummy.item == Item.Kind.NONE:
		_until_item = randf_range(1.5, 6.0)
		_item_patience = randf_range(8.0, 16.0)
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
	if is_good or _item_patience < 0.0:
		level.items.use(_dummy)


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
		return skill - 0.1 * clampf(lead / COMFORTABLE_LEAD - 0.5, 0.0, 1.0)
	return minf(skill + 0.08 * clampf(-lead / COMFORTABLE_LEAD, 0.0, 1.0), 1.0)


## Every so often, yanks the wheel for no good reason.
func _make_mistakes(kart: Kart, delta: float) -> void:
	_until_mistake -= delta
	if _until_mistake < 0.0:
		_until_mistake = randf_range(20.0, 50.0)
		_mistake_time = randf_range(0.3, 0.8)
		_mistake_side = 1.0 if randf() < 0.5 else -1.0
	if _mistake_time > 0.0:
		_mistake_time -= delta
		kart.steer = _mistake_side


func _get_unstuck(kart: Kart, speed: float, delta: float) -> void:
	var is_lost := not road.has_on_it(kart.global_position)
	_slow_time = _slow_time + delta if speed < STUCK_SPEED * 2.0 or is_lost else 0.0
	if _slow_time > SECONDS_BEFORE_RESET:
		_slow_time = 0.0
		level.give_kart(_dummy)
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


func _find_kart(delta: float) -> void:
	_foot_time += delta
	if _foot_time > MOST_SECONDS_ON_FOOT:
		_foot_time = 0.0
		level.give_kart(_dummy)
		return
	var kart := _closest_worth_having()
	if kart == null:
		return
	var way := (kart.global_position - _dummy.global_position).slide(Vector3.UP)
	if kart.driver:
		_dummy.grab_held = way.length() < GRAB_REACH
		_grab_time = 0.0
	elif way.length() < Dummy.REACH * 0.8:
		_dummy.interact()
		return
	_dummy.move_input = way.normalized()
	# Hop over whatever is in the way, such as the wall beside the road.
	if _foot_time > 1.0 and _dummy.velocity.slide(Vector3.UP).length() < 1.0:
		_dummy.jump()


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

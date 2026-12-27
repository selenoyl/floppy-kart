class_name PedestrianBrain
extends Node
## Walks the dummy above it about beside the track, usually with bad timing.
## Someone knocked down by the same driver often enough comes after them.

enum Job {
	## Wanders back and forth across the road.
	CROSS,
	## Rolls out to look at crashes.
	MEASURE,
	## Crosses very slowly and stops for nobody.
	CREEP,
}

## They walk this far from the road.
const KERB_TO_PATH := 1.2
const PACES: Array[float] = [0.36, 0.7, 0.13]
const HURRY := 0.85
const FURIOUS := 1.5
const CLOSE_ENOUGH := 0.6
## Seconds before being hit that people notice a kart.
const NOTICE_SECONDS := 1.1
const DIVE_SECONDS := 0.55
const MISS_DISTANCE := 1.7
const DIVE_SPEED := 6.5
const FUMING_SECONDS := 2.6
const HITS_BEFORE_GRUDGE := 3
const SECONDS_BETWEEN_HITS := 1.0
const JOYRIDE_SECONDS := 6.0
const MEASURE_SECONDS := 4.0
const PUNCH_REACH := 1.3
const LIFT_REACH := 1.6
const FIGHT_SECONDS := 14.0
const FIGHT_DISTANCE := 30.0
## Worn out for this long after a fight. Only a player can start another.
const TIRED_SECONDS := 15.0
## When a brawl starts nearby, this many join in, and this many cheer.
const JOINS_CHANCE := 0.5
const CHEERS_CHANCE := 0.3
const CHEER_SECONDS := 6.0
const SECONDS_BETWEEN_BRAWLS := 40.0
## People this far from where they belong go back unseen, if nobody is looking.
const LOST_DISTANCE := 25.0
const SECONDS_BEFORE_GOING_BACK := 6.0

@export var job := Job.CROSS

var crowd: Crowd
var road: TrackRoad
## Goes before anything else this one had in mind, as long as it is set.
## Only soldiers get any, but saying so here would go round in circles.
var orders: RefCounted

## Where on the road this one belongs.
var home := 0.0
var _side := 0.0
var _wait := 0.0
var _pause_at := INF
var _danger: Kart
var _is_diver := false
var _is_freezer := false
var _fuming := 0.0
var _blocked := 0.0
var _lost_time := 0.0
var _joyride := 0.0
## How many times each driver has launched this one.
var _hits := {}
var _since_hit := INF
var _crash_site := Vector3.INF
var _culprit: Dummy
var _foe: Dummy
var _fight_left := 0.0
var _foe_down_for := 0.0
var _wants_to_lift := false
var _tired := 0.0
var _cheer_left := 0.0
var _brawl_at := Vector3.ZERO
## Whether to join a brawl is only decided once in a while.
var _until_next_brawl := 0.0

@onready var _dummy: Dummy = get_parent()
@onready var _brawler := Brawler.new(_dummy)


func _ready() -> void:
	_dummy.launched.connect(_on_launched)
	_dummy.punched.connect(_on_punched)


func settle_in() -> void:
	home = road.distance_along(_dummy.global_position)
	_side = _sidewalk() if _across() > 0.0 else -_sidewalk()
	_wait = randf_range(0.0, 3.0)


## Back to its place, in case it ended up somewhere silly. Grudges are kept.
func go_home() -> void:
	_side = _sidewalk() if randf() < 0.5 else -_sidewalk()
	var place := road.place_on(home, _side, 0.2)
	_dummy.place_at(place.origin, place.basis.get_euler().y + signf(_side) * PI / 2.0)
	_wait = randf_range(0.0, 3.0)
	_pause_at = INF
	_fuming = 0.0
	_lost_time = 0.0
	_crash_site = Vector3.INF
	_foe = null
	_tired = 0.0
	_cheer_left = 0.0
	_dummy.is_angry = _dummy.grudge != null


## Asks to have a look at a crash. Returns whether it will.
func measure(point: Vector3) -> bool:
	if job != Job.MEASURE or _crash_site != Vector3.INF or _dummy.state != Dummy.State.ON_FOOT:
		return false
	_crash_site = point
	_wait = 0.0
	return true


func _physics_process(delta: float) -> void:
	_since_hit += delta
	_until_next_brawl -= delta
	_tired -= delta
	_dummy.move_input = Vector3.ZERO
	_dummy.grab_held = false
	_dummy.is_holding = false
	_dummy.swing_held = false
	_dummy.pace = 1.0
	if _dummy.grudge and not is_instance_valid(_dummy.grudge):
		_dummy.grudge = null
	if orders and orders.run(delta):
		return
	match _dummy.state:
		Dummy.State.ON_FOOT:
			if _dummy.held:
				_carry_off(delta)
			elif _foe:
				_fight(delta)
			elif _fuming > 0.0:
				_fume(delta)
			elif _dummy.grudge:
				_hunt(delta)
			elif _cheer_left > 0.0:
				_cheer(delta)
			elif not _mind_the_karts():
				_wander(delta)
		Dummy.State.LIMP:
			_dummy.grab_held = _dummy.hanging_on != null
			_joyride = 0.0
		Dummy.State.DRIVING:
			_go_joyriding(delta)


#region Normal behaviour

func _wander(delta: float) -> void:
	_dummy.is_angry = false
	_go_back_unseen(delta)
	if _wait > 0.0:
		_wait -= delta
		return
	if _crash_site != Vector3.INF:
		if _walk_to(_crash_site, HURRY, delta):
			_crash_site = Vector3.INF
			_wait = MEASURE_SECONDS
		return
	var across := _across()
	if is_finite(_pause_at) and (across - _pause_at) * signf(_side) > 0.0:
		# Something interesting in the middle of the road.
		_pause_at = INF
		_wait = randf_range(1.0, 2.8)
		return
	var is_far := absf(across) > _sidewalk() + 2.0 or absf(_along()) > 6.0
	if _walk_to(road.place_on(home, _side).origin, HURRY if is_far else PACES[job], delta):
		_side = -_side
		_wait = 0.5 if job == Job.CREEP else randf_range(1.0, 6.0) * (3.0 if job == Job.MEASURE else 1.0)
		_pause_at = randf_range(-5.0, 5.0) if job == Job.CROSS and randf() < 0.4 else INF


## Where it is on its own bit of road, in metres to the right of the middle.
func _across() -> float:
	return (road.place_on(home).affine_inverse() * _dummy.global_position).x


func _along() -> float:
	return (road.place_on(home).affine_inverse() * _dummy.global_position).z


## Returns true once there. Hops over whatever is in the way.
func _walk_to(point: Vector3, pace: float, delta: float) -> bool:
	var way := (point - _dummy.global_position).slide(Vector3.UP)
	if way.length() < CLOSE_ENOUGH:
		return true
	_dummy.move_input = way.normalized() * minf(pace, 1.0)
	_dummy.pace = maxf(pace, 1.0)
	_blocked = _blocked + delta if _dummy.velocity.slide(Vector3.UP).length() < 0.3 else 0.0
	if _blocked > 0.4:
		_blocked = 0.0
		_dummy.jump()
	return false


func _go_back_unseen(delta: float) -> void:
	var is_lost := _dummy.global_position.distance_to(road.place_on(home).origin) > LOST_DISTANCE
	_lost_time = _lost_time + delta if is_lost else 0.0
	if _lost_time > SECONDS_BEFORE_GOING_BACK and not crowd.is_watched(_dummy.global_position):
		go_home()


## Reacts to a kart about to hit. Returns true if busy doing that.
func _mind_the_karts() -> bool:
	if job != Job.CROSS:
		return false
	var kart := _incoming()
	if kart == null:
		_danger = null
		return false
	if kart != _danger:
		_danger = kart
		var mood := randf()
		_is_diver = mood < 0.45
		_is_freezer = mood > 0.7
	if not (_is_diver or _is_freezer):
		return false
	_dummy.is_holding = true
	var gap := _dummy.global_position - kart.global_position
	var speed := kart.linear_velocity.length()
	if _is_diver and gap.length() / speed < DIVE_SECONDS:
		var right := kart.linear_velocity.cross(Vector3.UP).normalized()
		var side := right if gap.dot(right) > 0.0 else -right
		_dummy.is_holding = false
		_dummy.go_limp(side * DIVE_SPEED + Vector3.UP * 4.0)
	return true


func _incoming() -> Kart:
	for kart in crowd.karts:
		var speed := kart.linear_velocity.length()
		if speed < 7.0:
			continue
		var gap := _dummy.global_position - kart.global_position
		if absf(gap.y) > 3.0:
			continue
		var ahead := gap.dot(kart.linear_velocity / speed)
		if ahead > 0.0 and ahead < speed * NOTICE_SECONDS and gap.cross(kart.linear_velocity / speed).length() < MISS_DISTANCE:
			return kart
	return null

#endregion
#region After being hit

func _on_launched(by: Dummy) -> void:
	if _dummy.is_unmovable:
		return
	_culprit = by
	_fuming = FUMING_SECONDS
	_dummy.is_angry = true
	_crash_site = Vector3.INF
	if by == null or _since_hit < SECONDS_BETWEEN_HITS:
		return
	_since_hit = 0.0
	_hits[by] = _hits.get(by, 0) + 1
	if _hits[by] >= HITS_BEFORE_GRUDGE:
		_dummy.grudge = by


## Hops up and down, shaking both fists at whoever did it.
func _fume(delta: float) -> void:
	_fuming -= delta
	_dummy.is_holding = true
	_dummy.is_angry = true
	if is_instance_valid(_culprit):
		var way := (_culprit.global_position - _dummy.global_position).slide(Vector3.UP)
		if way.length() > 1.0:
			# Barely moving, just enough to turn round.
			_dummy.move_input = way.normalized() * 0.11
	if fmod(_fuming, 0.65) < delta:
		_dummy.jump()


## Gets in front of the one driver it can't stand. Touching their kart is
## enough to hang on to it.
func _hunt(delta: float) -> void:
	var enemy := _dummy.grudge
	_dummy.is_angry = true
	if enemy.kart == null:
		if enemy.global_position.distance_to(_dummy.global_position) < PUNCH_REACH:
			_start_fight(enemy)
			_make_peace()
		else:
			_walk_to(enemy.global_position, FURIOUS, delta)
		return
	var kart := enemy.kart
	var gap := kart.global_position.distance_to(_dummy.global_position)
	if gap < 30.0 and kart.linear_velocity.length() < Dummy.RUN_SPEED * FURIOUS:
		_dummy.grab_held = gap < Dummy.REACH
		_walk_to(kart.global_position, FURIOUS, delta)
		return
	# Too fast to catch, so wait in its path.
	var mine := road.distance_along(_dummy.global_position)
	var side := clampf((road.place_on(mine).affine_inverse() * kart.global_position).x, -6.0, 6.0) if gap < 80.0 else 0.0
	_walk_to(road.place_on(mine, side).origin, FURIOUS, delta)


## Takes the stolen kart for a short spin, then jumps out.
func _go_joyriding(delta: float) -> void:
	var kart := _dummy.kart
	_joyride += delta
	_make_peace()
	_dummy.is_angry = false
	kart.steer = clampf(road.turn_needed(kart, sin(_joyride * 2.0) * 4.0) * 2.5, -1.0, 1.0)
	kart.throttle = 0.8
	if _joyride > JOYRIDE_SECONDS and not road.is_in_stunt(road.distance_along(kart.global_position)):
		_dummy.flop()


#endregion
#region Fist fights

func _on_punched(by: Dummy) -> void:
	if _dummy.is_unmovable or _tired > 0.0 and by.is_in_group("pedestrians"):
		return
	if _foe:
		_foe = by
	else:
		_start_fight(by)


func _start_fight(foe: Dummy) -> void:
	_foe = foe
	_fight_left = FIGHT_SECONDS
	_foe_down_for = 0.0
	_fuming = 0.0
	_cheer_left = 0.0
	_until_next_brawl = SECONDS_BETWEEN_BRAWLS


## Decides what to do about a brawl. Returns whether it joins in.
func hear_brawl(place: Vector3, must_join: bool) -> bool:
	if job == Job.CREEP or _foe or _until_next_brawl > 0.0 or _dummy.state != Dummy.State.ON_FOOT:
		return false
	_until_next_brawl = SECONDS_BETWEEN_BRAWLS
	_brawl_at = place
	var mood := randf()
	if must_join or mood < JOINS_CHANCE:
		var foe := crowd.fighter_near(place, _dummy)
		if foe:
			_start_fight(foe)
			return true
	elif mood < JOINS_CHANCE + CHEERS_CHANCE:
		_cheer_left = CHEER_SECONDS
	return false


func _fight(delta: float) -> void:
	_fight_left -= delta
	var is_over := not is_instance_valid(_foe) or _foe.kart or _fight_left < 0.0
	if is_over or _foe.global_position.distance_to(_dummy.global_position) > FIGHT_DISTANCE:
		_foe = null
		_tired = TIRED_SECONDS
		_until_next_brawl = SECONDS_BETWEEN_BRAWLS
		return
	_dummy.is_angry = true
	if _foe.state == Dummy.State.LIMP and _foe_down_for == 0.0:
		_wants_to_lift = not _foe.is_unmovable and _brawler.is_near_edge(road) and randf() < Brawler.OVERBOARD_CHANCE
	if _wants_to_lift and not _foe.is_carried and (_foe.state == Dummy.State.LIMP or _foe.is_gripped):
		_foe_down_for += delta
		var way := (_foe.torso.global_position - _dummy.global_position).slide(Vector3.UP)
		_dummy.grab_held = way.length() < LIFT_REACH
		if not _foe.is_gripped:
			_dummy.move_input = way.limit_length()
		return
	_foe_down_for = _foe_down_for + delta if _foe.state == Dummy.State.LIMP else 0.0
	if _foe_down_for > 0.8:
		# Next!
		_foe_down_for = 0.0
		var next := crowd.fighter_near(_dummy.global_position, _dummy)
		if next:
			_foe = next
	if _foe.global_position.distance_to(_dummy.global_position) > 3.0:
		_walk_to(_foe.global_position, FURIOUS, delta)
	else:
		_brawler.fight(_foe, delta)


## Off the track with them, or down it if there is no edge worth using.
func _carry_off(delta: float) -> void:
	_dummy.is_angry = true
	if _brawler.wants_overboard(road) or _wants_to_lift:
		if _brawler.haul(road, delta):
			crowd.cheer_overboard(_dummy.global_position)
			_wants_to_lift = false
			_foe = null
			_cheer_left = 2.0
			_brawl_at = _dummy.global_position
			_tired = TIRED_SECONDS
	else:
		_dummy.use_item()


## Watches from a distance, arms in the air.
func _cheer(delta: float) -> void:
	_cheer_left -= delta
	_dummy.is_holding = true
	var way := (_brawl_at - _dummy.global_position).slide(Vector3.UP)
	if way.length() > 7.0:
		_walk_to(_brawl_at, HURRY, delta)
	elif way.length() > 0.1:
		_dummy.move_input = way.normalized() * 0.11
	if fmod(_cheer_left, 0.8) < delta:
		_dummy.jump()


func _make_peace() -> void:
	_hits.erase(_dummy.grudge)
	_dummy.grudge = null

#endregion


## Metres from the middle of the road to where they walk.
func _sidewalk() -> float:
	return road.half_width + KERB_TO_PATH

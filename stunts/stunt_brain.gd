class_name StuntBrain
extends Node
## Drives from one stunt to the next, and up the walls. Thrown out, it gets back
## in, or fights whoever did it.

const REACHES := 4.5
const REACHES_ON_STUNT := 3.2
const RUN_UP := 16.0
const LOST_AT := 26.0
const SAMPLE := 3
const STUCK_SPEED := 1.5
const SECONDS_BEFORE_REVERSING := 1.0
const REVERSE_SECONDS := 0.9
const SECONDS_BEFORE_HOPPING := 6.0
const SECONDS_BEFORE_CALLING := 3.0
const RUNNING_DISTANCE := 14.0
const FIGHT_SECONDS := 6.0
## Robots already at a stunt make it seem this much further away.
const CROWD := 45.0
const LOOKS_AHEAD := 9.0
const WALL_SHARE := 0.25
const PIN_SHARE := 0.12

var level: StuntBowl
## Where it starts.
var slot := 0
## The one it is on its way to, or on.
var at_stunt: StuntShell.Stunt

var _way: Array[Vector3] = []
var _next := 0
var _slow_time := 0.0
var _reverse_time := 0.0
var _been_at := Vector3.ZERO
var _been_for := 0.0
var _foot_time := 0.0
var _until_item := 3.0
var _foe: Dummy
var _fight_left := 0.0
var _pause := 0.0

@onready var _dummy: Dummy = get_parent()
@onready var _brawler := Brawler.new(_dummy)


func _ready() -> void:
	_pause = randf_range(0.6, 3.5)
	_dummy.wronged.connect(func(by: Dummy) -> void:
		_foe = by
		_fight_left = FIGHT_SECONDS)


func _physics_process(delta: float) -> void:
	_dummy.move_input = Vector3.ZERO
	_dummy.grab_held = false
	_dummy.swing_held = false
	_dummy.pace = 1.0
	if _dummy.state == Dummy.State.DRIVING:
		_foot_time = 0.0
		_dummy.kart.drift_held = false
		if not level.holds_back(slot):
			_pause -= delta
		if _pause > 0.0:
			_dummy.kart.release_controls()
		else:
			_drive(_dummy.kart, delta)
	elif _dummy.state == Dummy.State.ON_FOOT:
		_foot_time += delta
		_get_back_in(delta)


func _drive(kart: Kart, delta: float) -> void:
	if _next >= _way.size():
		_pick_way(kart)
	var goal := _way[_next]
	var gap := kart.global_position.distance_to(goal)
	var here := kart.global_transform.affine_inverse() * goal
	var is_on_stunt := _next > 1
	if gap < (REACHES_ON_STUNT if is_on_stunt else REACHES) or is_on_stunt and here.z > 0.0 and gap < 9.0:
		_next += 1
		return
	if is_on_stunt and gap > LOST_AT:
		_next = _way.size()
		return
	# Positive steers left.
	var angle := atan2(-here.x, -here.z)
	kart.steer = clampf(angle * (3.0 if is_on_stunt else 2.2), -1.0, 1.0)
	if not is_on_stunt and gap > 6.0:
		angle = _way_round(kart, angle)
		kart.steer = clampf(angle * 2.2, -1.0, 1.0)
	kart.throttle = 1.0 if absf(angle) < 0.5 else 0.7 if absf(angle) < 1.3 else 0.45
	if kart.wheels_on_ground == 0:
		kart.steer = 0.0
		if kart.trick == 0 and randf() < 0.02:
			kart.wish_for_trick()
	if _dummy.is_pied:
		kart.steer = clampf(kart.steer + 0.5 * sin(_dummy.pied_left * 6.0), -1.0, 1.0)
	_get_unstuck(kart, delta)
	_use_item(delta)


## Steers past whatever stands in the way.
func _way_round(kart: Kart, angle: float) -> float:
	if kart.wheels_on_ground < 2:
		return angle
	var clear := [_room(kart, 0.0), _room(kart, 0.45), _room(kart, -0.45)]
	if clear[0] >= 1.0 and clear[1] >= 0.5 and clear[2] >= 0.5:
		return angle
	return 0.8 if clear[1] > clear[2] or clear[1] == clear[2] and angle > 0.0 else -0.8


## How far it can go that way before something steep, from 0 to 1.
func _room(kart: Kart, turn: float) -> float:
	var from := kart.global_position + Vector3.UP * 0.25
	var way := (-kart.global_basis.z).slide(Vector3.UP).normalized().rotated(Vector3.UP, turn)
	var ray := PhysicsRayQueryParameters3D.create(from, from + way * LOOKS_AHEAD, 1)
	var hit := kart.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y > 0.6:
		return 1.0
	return from.distance_to(hit.position) / LOOKS_AHEAD


## Something nearby more often than something at the other end.
func _pick_way(kart: Kart) -> void:
	_way.clear()
	_next = 0
	at_stunt = null
	var roll := randf()
	if roll < WALL_SHARE:
		_go_up_wall(kart)
		return
	if roll < WALL_SHARE + PIN_SHARE and not level.pins.is_empty():
		_way = [Vector3(randf_range(-4, 4), 0.5, 30), StuntBowl.PINS_AT, StuntBowl.PINS_AT + Vector3.BACK * 10.0]
		return
	var least := INF
	for stunt in level.shell.stunts:
		for is_back: bool in [false, true]:
			# Two ways through a loop only makes for a pile of karts.
			if is_back and stunt.name != "Camel humps":
				continue
			var frames: Array[Transform3D] = stunt.frames.duplicate()
			if is_back:
				frames.reverse()
			var ahead := (frames[1].origin - frames[0].origin).normalized()
			var start := frames[0].origin - ahead * RUN_UP
			var cost := start.distance_to(kart.global_position) * randf_range(0.4, 1.6) + CROWD * level.robots_at(stunt)
			if cost >= least:
				continue
			least = cost
			at_stunt = stunt
			_way = [start, frames[0].origin - ahead * 5.0]
			for i in range(0, frames.size(), SAMPLE):
				_way.append(frames[i].origin + frames[i].basis.y * 0.4)
			_way.append(frames[-1].origin + (frames[-1].origin - frames[-2].origin).normalized() * 9.0)


func _go_up_wall(kart: Kart) -> void:
	var here := kart.global_position
	var goal := here + Vector3(randf_range(-40, 40), 0, randf_range(-40, 40))
	var core := level.shell.bowl - Vector2.ONE * level.shell.bend
	var middle := Vector2(clampf(goal.x, -core.x, core.x), clampf(goal.z, -core.y, core.y))
	var out := (Vector2(goal.x, goal.z) - middle)
	if out.length() < 1.0:
		# In the middle: whichever side wall is closer.
		out = Vector2(signf(here.x) if here.x else 1.0, 0.0)
		middle.x = core.x * out.x
	out = out.normalized()
	for spot: Vector2 in [Vector2(-26, 0.5), Vector2(-13, 0.5), Vector2(-6, 1.0), Vector2(-3, 3.0), Vector2(-0.8, 6.0)]:
		var at := middle + out * (level.shell.bend + spot.x)
		_way.append(Vector3(at.x, spot.y, at.y))


func _get_unstuck(kart: Kart, delta: float) -> void:
	if _reverse_time > 0.0:
		_reverse_time -= delta
		kart.throttle = -0.9
		kart.steer = -kart.steer
		return
	# Properly wedged: jump out of it.
	if kart.global_position.distance_to(_been_at) > 4.0:
		_been_at = kart.global_position
		_been_for = 0.0
	_been_for += delta
	if _been_for > SECONDS_BEFORE_HOPPING:
		_been_for = 0.0
		_next = _way.size()
		kart.flip_upright()
		kart.shift(Vector3.UP * 0.3, Quaternion.IDENTITY, Vector3(randf_range(-5, 5), 9.0, randf_range(-5, 5)))
		return
	_slow_time = _slow_time + delta if kart.linear_velocity.length() < STUCK_SPEED else 0.0
	if _slow_time > SECONDS_BEFORE_REVERSING:
		_slow_time = 0.0
		_next = _way.size()
		if kart.is_tipped():
			kart.flip_upright()
		else:
			_reverse_time = REVERSE_SECONDS


func _use_item(delta: float) -> void:
	# Not at people who are still watching the film.
	if _dummy.item == Item.Kind.NONE or level.is_opening():
		_until_item = randf_range(2.0, 7.0)
		return
	_until_item -= delta
	if _until_item > 0.0:
		return
	_dummy.aims_back = false
	if level.items.kart_in_sight(_dummy) or _until_item < -8.0:
		level.items.use(_dummy, false)
		_until_item = 0.4


## On foot: settles the score, runs for a kart, or waves for one.
func _get_back_in(delta: float) -> void:
	_fight_left -= delta
	if is_instance_valid(_foe) and _fight_left > 0.0 and _foe.kart == null and _foe.global_position.distance_to(_dummy.global_position) < 12.0:
		_brawler.fight(_foe, delta)
		return
	_foe = null
	_dummy.pace = 1.35
	var best: Kart = null
	var nearest := RUNNING_DISTANCE
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var distance := kart.global_position.distance_to(_dummy.global_position)
		if kart.driver == null and distance < nearest and absf(kart.global_position.y - _dummy.global_position.y) < 3.0 and kart.stats not in Level.MOTOR_POOL:
			best = kart
			nearest = distance
	if best:
		if nearest < Dummy.REACH * 0.8:
			_dummy.interact()
			if _dummy.state != Dummy.State.ON_FOOT:
				_next = _way.size()
				return
		_dummy.move_input = (best.global_position - _dummy.global_position).slide(Vector3.UP).normalized()
		if _foot_time > 0.7 and _dummy.velocity.slide(Vector3.UP).length() < 1.0:
			_dummy.jump()
	if _foot_time > (SECONDS_BEFORE_CALLING if best else 1.2):
		_foot_time = 0.0
		level.give_kart(_dummy)

class_name Soldier
extends RefCounted
## One of the base's people while the alarm is on. See Alert.

const SIGHT := 60.0
const RIFLE_RANGE := 42.0
## Off the road, but not so far that it needs climbing back.
const POST := 8.4
const BURST_SECONDS := 0.7
const REST := Vector2(1.2, 2.6)
const ROCKET_REST := Vector2(3.5, 6.0)
const GUN_RANGE := 60.0
const CANNON_RANGE := 75.0
## Crews stop this close to whoever they are after, in the middle of the road.
const BLOCKS_AT := 26.0
const LANES := 3.5
const STUCK_SECONDS := 1.6
const REVERSE_SECONDS := 1.3
const LOOK_AHEAD := 12.0
## Someone this little ahead is chased. Anyone further comes round by themselves.
const CHASES := 45.0

var dummy: Dummy
var gun: Item.Kind
var starts_at := 0.0
var is_crew := false

var _alert: Alert
var _until_shot := 0.0
var _has_given := false
var _lane := randf_range(-LANES, LANES)
var _stuck := 0.0
var _reverse := 0.0


func _init(who: Dummy, alert: Alert) -> void:
	dummy = who
	_alert = alert
	_until_shot = randf_range(0.2, 1.5)


## On every PC. The host's soldiers can lose theirs, or run out.
func hold_gun(time: float) -> void:
	if time < starts_at or is_crew or dummy.kart:
		return
	if dummy.obeys_host:
		dummy.item = gun if dummy.state == Dummy.State.ON_FOOT else Item.Kind.NONE
	elif dummy.state == Dummy.State.ON_FOOT and dummy.item == Item.Kind.NONE and dummy.held == null:
		dummy.item = gun


func stand_down() -> void:
	if dummy.item == gun:
		dummy.item = Item.Kind.NONE
	dummy.follows_aim = false
	dummy.swing_held = false
	dummy.is_angry = false


## Runs instead of whatever else the brain had in mind. Returns whether it did.
func run(delta: float) -> bool:
	if dummy.state == Dummy.State.DRIVING:
		_drive(delta)
		return true
	dummy.follows_aim = false
	if dummy.state != Dummy.State.ON_FOOT or dummy.item != gun or dummy.held:
		return false
	var target := _alert.target_near(dummy.global_position, SIGHT)
	if target == null:
		return false
	_until_shot -= delta
	dummy.is_angry = true
	dummy.follows_aim = true
	var gap := Aiming.middle_of(target) - Aiming.eye(dummy)
	dummy.aim = gap.normalized()
	_find_a_post(gap.length())
	if gap.length() > RIFLE_RANGE:
		return true
	if gun == Item.Kind.RIFLE:
		dummy.swing_held = _until_shot < 0.0
		if _until_shot < -BURST_SECONDS:
			_until_shot = randf_range(REST.x, REST.y)
	elif _until_shot < 0.0:
		_until_shot = randf_range(ROCKET_REST.x, ROCKET_REST.y)
		_alert.level.items.use(dummy)
	return true


## Beside the road, and closer if they are too far to hit.
func _find_a_post(gap: float) -> void:
	var road := _alert.level.items.road
	var along := road.distance_along(dummy.global_position)
	var across := (road.place_on(along).affine_inverse() * dummy.global_position).x
	var way := Vector3.ZERO
	if absf(across) < POST - 1.0 or absf(across) > POST + 4.0:
		way = road.place_on(along, POST if across > 0.0 else -POST).origin - dummy.global_position
	elif gap > RIFLE_RANGE * 0.8:
		way = dummy.aim
	dummy.move_input = way.slide(Vector3.UP).limit_length()


#region Crews

func _drive(delta: float) -> void:
	var kart := dummy.kart
	var road := _alert.level.items.road
	var along := road.distance_along(kart.global_position)
	var here := road.place_on(along)
	var across := (here.affine_inverse() * kart.global_position).x
	var target := _next_one(along)
	_aim(target, delta)
	var goal: Vector3
	var pace := 1.0
	if absf(across) > road.edge + 1.0:
		goal = road.place_on(along - LOOK_AHEAD * 0.5, _lane).origin
	else:
		var gap := wrapf(road.distance_along(target.global_position) - along, -road.length / 2.0, road.length / 2.0)
		var way := 1.0 if gap > 0.0 and gap < CHASES else -1.0
		goal = road.place_on(along + way * LOOK_AHEAD, _lane).origin
		if absf(gap) < BLOCKS_AT and target.global_position.distance_to(kart.global_position) < BLOCKS_AT:
			pace = 0.0
		if road.is_near_jump(along, 30.0) or road.is_near_jump(along - LOOK_AHEAD, 0.0):
			pace = 0.0
	var angle := (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to((goal - kart.global_position).slide(Vector3.UP), Vector3.UP)
	kart.steer = clampf(angle * 2.0, -1.0, 1.0)
	kart.throttle = pace * (1.0 if absf(angle) < 0.6 else 0.55)
	if _reverse > 0.0:
		_reverse -= delta
		kart.throttle = -0.8
		kart.steer = -kart.steer
	elif pace > 0.0 and kart.linear_velocity.length() < 1.0:
		_stuck += delta
		if _stuck > STUCK_SECONDS:
			_stuck = 0.0
			_reverse = REVERSE_SECONDS
	else:
		_stuck = 0.0


## Whoever gets here first. Those just ahead can be chased, and the rest still
## has a lap to go.
func _next_one(along: float) -> Dummy:
	var road := _alert.level.items.road
	var best: Dummy = null
	var least := INF
	for racer in _alert.targets():
		var gap := fposmod(road.distance_along(racer.global_position) - along, road.length)
		var cost := gap * 2.0 if gap < CHASES else road.length - gap
		cost *= 1.0 if racer.has_node("Brain") else Alert.ANY_HUMAN
		if cost < least:
			least = cost
			best = racer
	return best


func _aim(target: Dummy, delta: float) -> void:
	var kart := dummy.kart
	dummy.aim = -kart.global_basis.z
	if kart.barrel == null:
		return
	_until_shot -= delta
	if _until_shot < -BURST_SECONDS * 1.5:
		_until_shot = randf_range(REST.x, REST.y)
	var speed := target.kart.linear_velocity if target.kart else target.velocity
	var gap := Aiming.middle_of(target) + speed * 0.3 - kart.muzzle()
	var reach := CANNON_RANGE if kart.stats.gun == KartStats.Gun.CANNON else GUN_RANGE
	if gap.length() < reach:
		dummy.aim = gap.normalized()
		dummy.swing_held = _until_shot < 0.0 and kart.way_of_gun().dot(dummy.aim) > 0.98

#endregion

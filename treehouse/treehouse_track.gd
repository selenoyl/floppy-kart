class_name TreehouseTrack
extends RaceTrack
## The Treehouse: a lap through one enormous tree, most of it without a rail.
## Falling out takes a while, and then the tree puts you back.

const FLIGHTS := [
	{from = Vector3(300, 34, 46), to = Vector3(350, 26, 30), look_from = Vector3(816, 0, 0), look_to = Vector3(816, 4, 0)},
	{from = Vector3(1515, 14, -22), to = Vector3(1560, 8, -15), look_from = Vector3(1602, 2, 0), look_to = Vector3(1640, 8, 0)},
	{from = Vector3(2000, 22, -34), to = Vector3(2050, 12, -24), look_from = Vector3(1940, 2, 0), look_to = Vector3(2006, -1, 0)},
]
## Landing on another part of the lap further off than this is not a shortcut
## but an accident, and gets undone.
const FURTHEST_CUT := 380.0
const STEPS_BETWEEN_LOOKS := 6
## Lying this far below the road for so long, on some limb, nobody gets back up.
const TOO_LOW := 1.5
const SECONDS_ON_A_LIMB := 3.0
const LYING_STILL := 2.0
## Nothing gets this far between two looks by itself.
const TELEPORT := 14.0
## The treetops below.
const TREETOPS := 5.0
const POOFS := 4
const FALLEN := 9.0
const SIGHT_BELOW := 75.0
const WIDE_VIEW := 62.0
const FAR_VIEW := 17.0
const PARKED_IN_A_ROW := 10

## How much the tree moves, compared to usual.
var sway := 1.0

## Host only: where on the road everyone was last, in metres, and where they were
## at the last look.
var _last_on := {}
var _seen_at := {}
var _low_for := {}
var _step := 0
## How high everything that can fall was a step ago.
var _heights := {}
var _poofs: Array[CPUParticles3D] = []
var _poof := 0
var _fall_camera := Camera3D.new()
var _stood_at := Vector3.ZERO

@onready var _follow_camera: FollowCamera = $FollowCamera


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	_fall_camera.name = "FallCamera"
	_fall_camera.far = 750.0
	_fall_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_fall_camera)
	for i in POOFS:
		var poof: CPUParticles3D = $Poof.duplicate()
		add_child(poof)
		_poofs.append(poof)
	super()


## The clock for things drawn between two steps.
func drawn_time() -> float:
	return time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second


## It is a wild one.
func malfunction_share() -> float:
	return 0.35


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "Somebody brought a chainsaw"


func malfunction_seconds() -> float:
	return 14.0


func begin_malfunction(malfunction: Malfunction) -> void:
	var timber := TreeTimber.new()
	timber.level = self
	timber.seconds = malfunction_seconds()
	malfunction.add_child(timber)


## Things only seen later on, for the loading screen to draw. See WarmUp.
func hidden_looks() -> Array[Node3D]:
	var looks: Array[Node3D] = [$Poof.duplicate(0), $Lumberjack/Saw/Dust.duplicate(0)]
	return looks


func _jump_coins() -> Array:
	var found := []
	for i in 6:
		found.append([$Catapult.flight_at(0.35 + i * 0.42) + Vector3.UP * 0.8, Coins.RED if i == 3 else Coins.GOLD])
	return found


## Behind the rail at the start, on a platform of their own.
func _park_spares() -> void:
	for slot in _karts.size():
		if _karts[slot].driver == null:
			@warning_ignore("integer_division")
			var place := _road.place_on(-5.0 - slot % PARKED_IN_A_ROW * PARKING_GAP, 14.5 + slot / PARKED_IN_A_ROW * 4.0, 0.7)
			_karts[slot].place_at(place.origin, place.basis.get_euler().y - PI / 2.0)


func _start_race() -> void:
	_last_on.clear()
	_seen_at.clear()
	_low_for.clear()
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	_step += 1
	var is_host := multiplayer.is_server()
	for kart in _karts:
		if is_host and (_step + kart.get_index()) % STEPS_BETWEEN_LOOKS == 0:
			_keep_track(kart, kart.wheels_on_ground > 1)
		_watch_height(kart, kart.global_position)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy.process_mode == PROCESS_MODE_DISABLED:
			continue
		if is_host and (_step + dummy.get_index()) % STEPS_BETWEEN_LOOKS == 0 and not dummy.is_in_group("pedestrians"):
			_keep_track(dummy, dummy.state == Dummy.State.ON_FOOT and dummy.is_on_floor())
		_watch_height(dummy, dummy.torso.global_position)


# ---- falling, and coming back

## Remembers where on the road they were, and puts back whoever fell onto some
## other part of the lap.
func _keep_track(who: Node3D, is_down: bool) -> void:
	var at := who.global_position
	var was_put_here: bool = who not in _seen_at or at.distance_to(_seen_at[who] as Vector3) > TELEPORT
	_seen_at[who] = at
	if was_put_here:
		_last_on.erase(who)
	if _road.has_on_it(at):
		_low_for.erase(who)
	elif _is_on_a_limb(who):
		_send_back(who)
		return
	if not is_down or not _road.has_on_it(at):
		return
	var distance := _road.distance_along(at)
	if who in _last_on:
		var before: float = _last_on[who]
		var gap := absf(wrapf(distance - before, -_road.length / 2.0, _road.length / 2.0))
		if gap > FURTHEST_CUT:
			items.happen(Items.Event.SPAT, at + Vector3.UP)
			_send_back(who)
			return
	_last_on[who] = distance
	if who is Kart and who.driver:
		# Thrown out from here, perhaps.
		_last_on[who.driver] = distance
		_seen_at[who.driver] = at


func _is_on_a_limb(who: Node3D) -> bool:
	var speed: Vector3 = who.linear_velocity if who is Kart else (who as Dummy).torso.linear_velocity if (who as Dummy).state == Dummy.State.LIMP else Vector3.ZERO
	var last: float = _last_on.get(who, _road.distance_along(who.global_position))
	if speed.length() > LYING_STILL or who.global_position.y > _road.place_on(last).origin.y - TOO_LOW:
		_low_for.erase(who)
		return false
	_low_for[who] = _low_for.get(who, 0.0) + float(STEPS_BETWEEN_LOOKS) / Engine.physics_ticks_per_second
	return _low_for[who] > SECONDS_ON_A_LIMB


func _send_back(who: Node3D) -> void:
	_low_for.erase(who)
	if who is Kart:
		_rescue_kart(who)
	else:
		_rescue_dummy(who)


func _way_back(who: Node3D, otherwise: float) -> float:
	var last: float = _last_on.get(who, otherwise)
	return _road.before_stunts(last)


func _rescue_kart(kart: Kart) -> void:
	var place := _road.place_on(_way_back(kart, _road.distance_along(kart.global_position)), 0.0, 1.4)
	kart.place_at(place.origin, place.basis.get_euler().y)
	_seen_at[kart] = place.origin


func _rescue_dummy(dummy: Dummy) -> void:
	if dummy.is_in_group("pedestrians"):
		dummy.get_node("Brain").go_home()
		return
	var place := _road.place_on(_way_back(dummy, _race.rescue_distance(dummy)), 0.0, 1.0)
	dummy.place_at(place.origin, place.basis.get_euler().y)
	_seen_at[dummy] = place.origin


## A puff of leaves far below for everyone who goes through the treetops.
func _watch_height(who: Node3D, at: Vector3) -> void:
	var before: float = _heights.get(who, at.y)
	_heights[who] = at.y
	if at.y >= TREETOPS or before < TREETOPS:
		return
	var poof := _poofs[_poof]
	_poof = (_poof + 1) % POOFS
	poof.global_position = Vector3(at.x, TREETOPS + 1.0, at.z)
	poof.restart()
	poof.get_node("Rustle").play()
	var dummy: Dummy = who if who is Dummy else who.driver
	if dummy and multiplayer.is_server():
		get_tree().call_group("feats", "credit", dummy, "tree_falls")


func _process(delta: float) -> void:
	super(delta)
	_film_the_fall()


## Whoever falls out is watched from the edge, getting smaller.
func _film_the_fall() -> void:
	var at := player.torso.get_global_transform_interpolated().origin
	var is_down := player.kart.wheels_on_ground > 0 if player.kart else player.state == Dummy.State.ON_FOOT and player.is_on_floor()
	if is_down:
		_stood_at = at
	var fallen := _stood_at.y - at.y
	var is_filming := _fall_camera.current
	if is_filming:
		if is_down or fallen < FALLEN * 0.5 or $RaceCamera.mode != RaceCamera.Mode.OFF:
			_follow_camera.snap()
			_follow_camera.make_current()
			return
	elif fallen < FALLEN or not _follow_camera.current or player.is_jetting or not _is_nothing_below(at):
		return
	else:
		var out := (at - _stood_at).slide(Vector3.UP).normalized()
		_fall_camera.global_position = _stood_at + out * 7.0 + Vector3.UP * 3.5
		_fall_camera.make_current()
	_fall_camera.fov = lerpf(WIDE_VIEW, FAR_VIEW, smoothstep(FALLEN, 80.0, fallen))
	var up := Vector3.UP if absf((at - _fall_camera.global_position).normalized().y) < 0.98 else -_follow_camera.global_basis.z
	_fall_camera.look_at(at, up)


func _is_nothing_below(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * SIGHT_BELOW, Dummy.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

class_name HighwayTraffic
extends Node3D
## Everybody else on the highway. Four lanes come towards the race and one goes
## along with it. Every PC works out the same cars from the race's clock, and only
## the host's hurt. Where the road is missing, they jump.

enum Kind { SEDAN, HATCH, PICKUP, VAN, BUS, SEMI, TANKER, CARRIER }

## Half its length, half its width, and its height.
const SIZES: Array[Vector3] = [
	Vector3(2.3, 0.93, 1.45), Vector3(1.75, 0.86, 1.6), Vector3(2.65, 1.0, 1.9), Vector3(2.7, 1.02, 2.4),
	Vector3(5.5, 1.25, 3.2), Vector3(8.4, 1.27, 4.1), Vector3(8.4, 1.25, 3.7), Vector3(9.0, 1.5, 4.0),
]
## How often each comes along. Car carriers have their own places.
const SHARES: Array[float] = [5.0, 4.0, 3.0, 2.5, 1.2, 2.6, 1.4]
const PAINTS: Array[Color] = [
	Color(0.62, 0.07, 0.05), Color(0.08, 0.2, 0.5), Color(0.8, 0.8, 0.76), Color(0.05, 0.05, 0.06), Color(0.42, 0.44, 0.47),
	Color(0.85, 0.52, 0.05), Color(0.06, 0.32, 0.26), Color(0.45, 0.62, 0.7), Color(0.38, 0.12, 0.3), Color(0.55, 0.3, 0.14),
]
const TRAILERS := 7
const HEAVY: Array[Kind] = [Kind.BUS, Kind.SEMI, Kind.TANKER]
## From the middle of a semi to those of its cab and its trailer.
const CAB_AT := -5.0
const TRAILER_AT := 2.9

const LANES: Array[float] = [-8.0, -4.0, 0.0, 4.0, 8.0]
const SPEEDS: Array[float] = [15.0, 17.0, 14.0, 16.0, 9.0]
## The last lane goes our way.
const WITH_US := 4
const CLOSEST := 85.0
const FURTHEST := 215.0
const GAP_WITH_US := 1.6
## None of them start this close to the grid, before or behind it.
const CLEAR_AHEAD := 135.0
const CLEAR_BEHIND := 150.0
const CARRIERS_AT: Array[float] = [230.0, 930.0, 1500.0]
## While everyone is lined up they go round the grid, somehow.
const GRID_FROM := -80.0
const GRID_TO := 24.0
const SEED := 11

const STEP := 2.0
const LEAP := 4.4
const KART_WIDTH := 0.75
const KART_LENGTH := 0.9
const LOOK_AROUND := 14.0
## Long enough to get going again after one.
const SECONDS_BETWEEN_HITS := 3.2
## Racers on foot are only shoved off the road for this long, so that they reach
## their kart some time.
const SECONDS_TO_GET_BACK := 9.0
## Until then nobody drives through them. They get pushed out of the way.
const SECONDS_BETWEEN_NUDGES := 0.12
const SECONDS_BETWEEN_SHOVES := 0.7
const CAR_LIFT := 6.5
const TRUCK_LIFT := 9.0
const CAR_DENT := 0.3
const TRUCK_DENT := 0.75
const CAR_THROWS_OUT := 0.1
const TRUCK_THROWS_OUT := 0.35
## Getting past this narrowly, at this speed, is worth a boost.
const CLOSE := 1.25
const CLOSE_SPEED := 22.0
const CLOSE_BOOST := 0.55
const SECONDS_BETWEEN_CLOSE := 1.2
const STEPS_BETWEEN_PLACES := 20
const PEOPLE_SEEN_FROM := 90.0

## Racers look this many seconds ahead.
const FORESIGHT := 3.4
## How fast they get across the road, as a share of their speed.
const SIDEWAYS := 0.17
const LANE_STEP := 1.5
const WIDEST := 9.0
const ELBOW_ROOM := 1.35
const NUISANCE_NOTICED := 45.0

const SWERVE := 3.4
const SWERVE_EASE := 1.5
const PASS_HEARD := 9.0
const HORN_FROM := 62.0
const HORN_LANE := 1.9
const SECONDS_BETWEEN_HORNS := 1.6

@export var road: TrackRoad
@export var words: Texture2D

class Vehicle:
	var kind: Kind
	var lane: int
	## Metres along the road when the race starts.
	var start: float
	var paint: Color
	var words := 0
	var size: Vector3
	var number := 0

var _lanes: Array[Array] = []
var _starts: Array[PackedFloat32Array] = []
var _carriers: Array[CarCarrier] = []
var _carrier_vehicles: Array[Vehicle] = []
## The road, once every STEP metres.
var _frames: Array[Transform3D] = []
var _meshes := {}
## Each thing that gets drawn: its mesh, number in there, vehicle and how far
## behind the vehicle's middle it is.
var _drawn: Array[Array] = []
var _clock := 0.0
var _asleep := 0.0
var _sleeping_until := -INF
var _slept_since := -INF
var _hit_lately := {}
var _nudged := {}
var _close_lately := {}
var _along := {}
var _step := 0
var _until_horn := 0.0
var _was_ahead := {}
var _paint := ShaderMaterial.new()
var _sounds: Array[AudioStreamPlayer3D] = []
var _next_sound := 0

@onready var _level: RaceTrack = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	parts.assign(get_children())
	return parts


func _ready() -> void:
	road.traffic = self
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in ceili(road.length / STEP):
		_frames.append(road.global_transform.affine_inverse() * road.place_on(i * STEP))
	_frames.append(_frames[0])
	_paint.shader = preload("res://highway/paint.gdshader")
	_paint.set_shader_parameter("words", words)
	_fill_lanes()
	_make_meshes()
	for i in 6:
		var sound := AudioStreamPlayer3D.new()
		sound.unit_size = 14.0
		sound.max_distance = 130.0
		sound.attenuation_filter_cutoff_hz = 20500.0
		add_child(sound)
		_sounds.append(sound)
	_place_carriers()


# ---- where everyone is

func _fill_lanes() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = SEED
	for lane in LANES.size():
		var found: Array[Vehicle] = []
		var at := CLEAR_AHEAD + luck.randf_range(0.0, 40.0)
		while at < road.length - CLEAR_BEHIND:
			var one := Vehicle.new()
			one.lane = lane
			one.start = at
			one.kind = luck.rand_weighted(PackedFloat32Array(SHARES)) as Kind
			one.paint = PAINTS[luck.randi_range(0, PAINTS.size() - 1)]
			if one.kind == Kind.BUS:
				one.paint = Color(0.85, 0.5, 0.04)
			one.words = luck.randi_range(0, TRAILERS - 1)
			one.size = SIZES[one.kind]
			at += luck.randf_range(CLOSEST, FURTHEST) * (GAP_WITH_US if lane == WITH_US else 1.0)
			if lane != WITH_US or CARRIERS_AT.all(func(spot: float) -> bool: return absf(spot - one.start) > 34.0):
				found.append(one)
		if lane == WITH_US:
			for spot in CARRIERS_AT:
				var carrier := Vehicle.new()
				carrier.kind = Kind.CARRIER
				carrier.lane = lane
				carrier.start = spot
				carrier.size = SIZES[Kind.CARRIER]
				found.append(carrier)
				_carrier_vehicles.append(carrier)
			found.sort_custom(func(a: Vehicle, b: Vehicle) -> bool: return a.start < b.start)
		var starts := PackedFloat32Array()
		for i in found.size():
			found[i].number = i
			starts.append(found[i].start)
		_lanes.append(found)
		_starts.append(starts)


static func way_of(lane: int) -> float:
	return 1.0 if lane == WITH_US else -1.0


func _travelled(lane: int, clock: float) -> float:
	return way_of(lane) * SPEEDS[lane] * clock


func along_of(one: Vehicle, clock: float) -> float:
	return fposmod(one.start + _travelled(one.lane, clock), road.length)


func side_of(one: Vehicle, _clock_then: float) -> float:
	var side := LANES[one.lane]
	if _asleep > 0.0 and one.kind != Kind.CARRIER:
		var time := _clock * 1.1 + one.number * 2.3 + one.lane * 1.7
		side += _asleep * SWERVE * sin(time)
		side = clampf(side, -9.4, 9.4)
	return side


## Facing the way it goes, on its wheels.
func place_of(one: Vehicle, clock: float, behind := 0.0) -> Transform3D:
	var way := way_of(one.lane)
	var along := fposmod(one.start + _travelled(one.lane, clock) - way * behind, road.length)
	var step := along / STEP
	var i := int(step)
	var place := _frames[i].interpolate_with(_frames[mini(i + 1, _frames.size() - 1)], step - i)
	var side := side_of(one, clock)
	place.origin += place.basis.x * side
	if road.has_jump():
		var share := (along - road.jump_from + 4.0) / (road.jump_to - road.jump_from + 8.0)
		if share > 0.0 and share < 1.0:
			place.origin.y += LEAP * 4.0 * share * (1.0 - share)
			place.basis = place.basis * Basis(Vector3.RIGHT, 0.32 * (1.0 - 2.0 * share))
	if way < 0.0:
		place.basis = Basis(-place.basis.x, place.basis.y, -place.basis.z)
	if _asleep > 0.0 and one.kind != Kind.CARRIER:
		var time := _clock * 1.1 + one.number * 2.3 + one.lane * 1.7
		place.basis = place.basis * Basis(Vector3.UP, -way * _asleep * 0.22 * cos(time))
	return place


## Those in one lane with their middle this close to somewhere along the road.
func _near(lane: int, along: float, reach: float, clock: float) -> Array[Vehicle]:
	var found: Array[Vehicle] = []
	var all := _lanes[lane]
	var starts := _starts[lane]
	var from := fposmod(along - reach - _travelled(lane, clock), road.length)
	var first := starts.bsearch(from)
	for i in all.size():
		var one: Vehicle = all[(first + i) % all.size()]
		if fposmod(one.start - from, road.length) > reach * 2.0:
			break
		found.append(one)
	return found


## Whether they matter yet, or are only driving by before the race.
func _is_real() -> bool:
	# There is no race yet while the level is being put together.
	return _level._race != null and _level._race.phase in [Race.Phase.RACING, Race.Phase.RESULTS]


func _is_hidden(one: Vehicle, clock: float) -> bool:
	if _is_real():
		return false
	var along := wrapf(along_of(one, clock), -road.length / 2.0, road.length / 2.0)
	return along > GRID_FROM and along < GRID_TO


func _run_clock(delta: float) -> void:
	var race: Race = _level._race
	_clock += delta
	match race.phase:
		Race.Phase.COUNTDOWN:
			_clock = -race.clock
		Race.Phase.RACING:
			var gap := race.clock - _clock
			_clock += gap if absf(gap) > 1.0 else gap * 0.8 * delta


# ---- how they look

func _make_meshes() -> void:
	var shapes := {
		"sedan": VehicleShapes.sedan(), "hatch": VehicleShapes.hatch(), "pickup": VehicleShapes.pickup(), "van": VehicleShapes.van(),
		"bus": VehicleShapes.bus(), "cab": VehicleShapes.cab(), "box": VehicleShapes.box_trailer(), "tank": VehicleShapes.tank_trailer(),
	}
	var lists := {}
	for lane in _lanes:
		for one: Vehicle in lane:
			match one.kind:
				Kind.CARRIER:
					pass
				Kind.SEMI:
					_list(lists, "cab", one, CAB_AT)
					_list(lists, "box", one, TRAILER_AT)
				Kind.TANKER:
					_list(lists, "cab", one, CAB_AT)
					_list(lists, "tank", one, TRAILER_AT)
				_:
					_list(lists, ["sedan", "hatch", "pickup", "van", "bus"][one.kind], one, 0.0)
	for shape: String in lists:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		# White. Without them, corners lose their own colors.
		many.use_colors = true
		many.mesh = shapes[shape]
		many.mesh.surface_set_material(0, _paint)
		many.instance_count = lists[shape].size()
		many.custom_aabb = AABB(Vector3(-320.0, -20.0, -320.0), Vector3(640.0, 80.0, 640.0))
		var node := MultiMeshInstance3D.new()
		node.name = shape.to_pascal_case()
		node.multimesh = many
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
		_meshes[shape] = many
		for i in lists[shape].size():
			var one: Vehicle = lists[shape][i][0]
			many.set_instance_color(i, Color.WHITE)
			many.set_instance_custom_data(i, Color(one.paint, one.words))
			_drawn.append([many, i, one, lists[shape][i][1]])


func _list(lists: Dictionary, shape: String, one: Vehicle, behind: float) -> void:
	if shape not in lists:
		lists[shape] = []
	lists[shape].append([one, behind])


func _process(_delta: float) -> void:
	var clock := _clock + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	for drawn in _drawn:
		var place := place_of(drawn[2], clock, drawn[3])
		if _is_hidden(drawn[2], clock):
			place = place.scaled_local(Vector3.ONE * 0.001)
		(drawn[0] as MultiMesh).set_instance_transform(drawn[1], place)


# ---- what they do to people

func _physics_process(delta: float) -> void:
	_step += 1
	_run_clock(delta)
	var is_on := _clock < _sleeping_until and _clock > _slept_since
	var was_asleep := _asleep
	_asleep = move_toward(_asleep, 1.0 if is_on else 0.0, delta / SWERVE_EASE)
	if was_asleep != _asleep:
		_paint.set_shader_parameter("asleep", _asleep)
	_place_carriers()
	_make_noise(delta)
	if not multiplayer.is_server() or not _is_real():
		return
	for list: Dictionary in [_hit_lately, _close_lately, _nudged]:
		for who: Variant in list.keys():
			list[who] -= delta
			if list[who] <= 0.0 or not is_instance_valid(who):
				list.erase(who)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart not in _nudged and (kart.driver or road.has_on_it(kart.global_position)):
			_meet_kart(kart)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy not in _nudged and dummy.process_mode != PROCESS_MODE_DISABLED:
			_meet_dummy(dummy)


func _meet_kart(kart: Kart) -> void:
	var along := road.distance_along(kart.global_position)
	for lane in LANES.size():
		for one in _near(lane, along, LOOK_AROUND, _clock):
			if one.kind == Kind.CARRIER:
				continue
			var place := place_of(one, _clock)
			var at := place.affine_inverse() * kart.global_position
			if at.y < -1.2 or at.y > one.size.z + 0.5 or absf(at.z) > one.size.x + KART_LENGTH:
				continue
			var room := absf(at.x) - one.size.y - KART_WIDTH
			if room < 0.0:
				if kart in _hit_lately:
					_nudge_kart(kart, one, place, at)
				else:
					_hit_kart(kart, one, place, at)
				return
			var closing := (-place.basis.z * SPEEDS[lane] - kart.linear_velocity).dot(-place.basis.z)
			if room < CLOSE and closing > CLOSE_SPEED and kart not in _close_lately and kart.driver:
				_close_lately[kart] = SECONDS_BETWEEN_CLOSE
				_level.items.boost(kart, CLOSE_BOOST)
				var racer: Race.Racer = _level._race.racer_for(kart.driver)
				if racer and racer.id > 0:
					_level.items.happen(Items.Event.CLOSE_CALL, kart.global_position + Vector3.UP * 1.6)
					get_tree().call_group("feats", "credit", kart.driver, "close_calls")


## As if it ran into something solid: along with the car, or off its side.
func _nudge_kart(kart: Kart, one: Vehicle, place: Transform3D, at: Vector3) -> void:
	_nudged[kart] = SECONDS_BETWEEN_NUDGES
	var forward := -place.basis.z.normalized()
	var aside := place.basis.x.normalized() * (1.0 if at.x > 0.0 else -1.0)
	var push := aside * maxf(5.0 - kart.linear_velocity.dot(aside), 0.0)
	if at.z < -one.size.x + 1.0:
		push += forward * maxf(SPEEDS[one.lane] + 2.0 - kart.linear_velocity.dot(forward), 0.0)
	if push.length() > 0.5:
		_level.items.shove(kart, push)


func _hit_kart(kart: Kart, one: Vehicle, place: Transform3D, at: Vector3) -> void:
	_hit_lately[kart] = SECONDS_BETWEEN_HITS
	# Time to take off, or the next nudge would hold it down.
	_nudged[kart] = SECONDS_BETWEEN_NUDGES * 2.0
	var is_heavy := one.kind in HEAVY
	var push := _push(one, place, at, kart.linear_velocity)
	_level.items.happen(Items.Event.TRAFFIC, kart.global_position + Vector3.UP)
	if kart.driver:
		get_tree().call_group("feats", "credit", kart.driver, "roadkills")
		if is_heavy:
			get_tree().call_group("feats", "credit", kart.driver, "semis")
		if at.z < -one.size.x * 0.5 and randf() < (TRUCK_THROWS_OUT if is_heavy else CAR_THROWS_OUT):
			_hit_lately[kart.driver] = SECONDS_TO_GET_BACK
			kart.driver.knock_out(push * 0.8)
	kart.dent(TRUCK_DENT if is_heavy else CAR_DENT)
	_level.items.shove(kart, push - kart.linear_velocity)


func _meet_dummy(dummy: Dummy) -> void:
	var is_passer_by := dummy.is_in_group("pedestrians")
	if is_passer_by and not _level.crowd.is_awake(dummy):
		return
	var point := dummy.torso.global_position
	if dummy not in _along or (_step + dummy.get_index()) % STEPS_BETWEEN_PLACES == 0:
		_along[dummy] = road.curve.get_closest_offset(road.to_local(point))
	for lane in LANES.size():
		for one in _near(lane, _along[dummy], LOOK_AROUND + 6.0, _clock):
			var place := place_of(one, _clock)
			var at := place.affine_inverse() * point
			if one.kind == Kind.CARRIER:
				# Only its front. The rest is something to climb on.
				if at.z > -one.size.x + 1.0:
					continue
			if at.y < -0.5 or at.y > one.size.z + 0.4 or absf(at.z) > one.size.x + 0.4 or absf(at.x) > one.size.y + 0.35:
				continue
			_nudged[dummy] = SECONDS_BETWEEN_SHOVES
			if dummy in _hit_lately:
				# To the nearer side of the road, and out of harm's way.
				var frame := road.place_on(_along[dummy])
				var side := signf((point - frame.origin).dot(frame.basis.x))
				dummy.knock_out(frame.basis.x * side * 8.0 - place.basis.z.normalized() * SPEEDS[one.lane] * 0.4 + Vector3.UP * 5.0)
				return
			_hit_lately[dummy] = SECONDS_BETWEEN_HITS if is_passer_by else SECONDS_TO_GET_BACK
			_level.items.happen(Items.Event.TRAFFIC, point + Vector3.UP)
			dummy.knock_out(_push(one, place, at, Vector3.ZERO))
			return


func _push(one: Vehicle, place: Transform3D, at: Vector3, speed: Vector3) -> Vector3:
	var forward := -place.basis.z.normalized()
	var aside := place.basis.x.normalized() * (1.0 if at.x > 0.0 else -1.0)
	var lift := TRUCK_LIFT if one.kind in HEAVY else CAR_LIFT
	if at.z < -one.size.x + 2.0:
		# Mostly up and over, or one hit would only lead to the next.
		return forward * SPEEDS[one.lane] * 0.5 + Vector3.UP * lift + aside * randf_range(3.0, 7.0)
	# Drove into the side or the back of it.
	return forward * lerpf(speed.dot(forward), SPEEDS[one.lane], 0.5) + aside * 8.0 + Vector3.UP * lift * 0.4


# ---- for the racers

## The best place on the road to be, near where a robot wanted to be anyway.
func clear_lane(kart: Kart, distance: float, wanted: float) -> float:
	var frame := road.place_on(distance)
	var me := (kart.global_position - frame.origin).dot(frame.basis.x)
	var speed := kart.linear_velocity.length()
	# What is coming: where across the road, how wide, how soon, and for how long.
	var coming: Array[Vector4] = []
	for lane in LANES.size():
		var closing := speed - way_of(lane) * SPEEDS[lane]
		if closing < 2.0:
			continue
		var reach := closing * FORESIGHT * 0.5 + 6.0
		for one in _near(lane, distance + reach, reach + 6.0, _clock):
			var gap := wrapf(along_of(one, _clock) - distance, -road.length / 2.0, road.length / 2.0)
			if gap > -one.size.x - 2.0:
				coming.append(Vector4(side_of(one, _clock), one.size.y + ELBOW_ROOM, maxf(gap - one.size.x - 1.0, 0.0) / closing, (one.size.x * 2.0 + 2.0) / closing))
	for nuisance in road.nuisances:
		var gap := fposmod(nuisance.x - distance, road.length)
		if gap < NUISANCE_NOTICED:
			coming.append(Vector4(nuisance.y, nuisance.z + ELBOW_ROOM, gap / maxf(speed, 8.0), 0.3))
	if coming.is_empty():
		return wanted
	var best := wanted
	var least := INF
	var drift := clampf(speed * SIDEWAYS, 1.0, 5.0)
	for i in roundi(WIDEST * 2.0 / LANE_STEP) + 1:
		var side := -WIDEST + i * LANE_STEP
		var cost := absf(side - wanted) * 0.05 + absf(side - me) * 0.3
		for threat in coming:
			# Where moving over would have got it by the time they meet.
			var then := move_toward(me, side, drift * threat.z)
			var after := move_toward(me, side, drift * (threat.z + threat.w))
			var room := minf(absf(then - threat.x), absf(after - threat.x))
			if room < threat.y or (then - threat.x) * (after - threat.x) < 0.0:
				cost += 6.0 + 12.0 * (1.0 - minf(threat.z / FORESIGHT, 1.0))
		if cost < least:
			least = cost
			best = side
	return best


## Whether somebody is about to go through this lane there.
func is_coming(lane: int, along: float, reach: float) -> bool:
	return not _near(lane, along - way_of(lane) * reach * 0.6, reach, _clock).is_empty()


# ---- car carriers, which are solid

func _place_carriers() -> void:
	if _carriers.is_empty():
		for one in _carrier_vehicles:
			var carrier := CarCarrier.new()
			carrier.name = "Carrier%d" % _carriers.size()
			carrier.paint = _paint
			add_child(carrier)
			_carriers.append(carrier)
	for i in _carriers.size():
		var one := _carrier_vehicles[i]
		_carriers[i].go_to(place_of(one, _clock), _is_hidden(one, _clock))


# ---- a malfunction: nobody is awake at the wheel

func nod_off(seconds: float) -> void:
	_slept_since = _clock - 0.01
	_sleeping_until = _clock + seconds - SWERVE_EASE


# ---- horns, and the wind of whatever just went past

func _make_noise(delta: float) -> void:
	_until_horn -= delta
	var camera := get_viewport().get_camera_3d()
	if camera == null or _level.is_show or _step % 2:
		return
	var ear := camera.global_position
	var along := road.distance_along(ear)
	var frame := road.place_on(along)
	var side := (ear - frame.origin).dot(frame.basis.x)
	if absf((ear - frame.origin).dot(frame.basis.y)) > 14.0 or absf(side) > 22.0:
		_was_ahead.clear()
		return
	var is_ahead := {}
	for lane in WITH_US:
		for one in _near(lane, along + HORN_FROM * 0.5, HORN_FROM * 0.5 + 6.0, _clock):
			var gap := wrapf(along_of(one, _clock) - along, -road.length / 2.0, road.length / 2.0)
			var is_heavy := one.kind in HEAVY
			if gap > 0.0:
				is_ahead[one] = true
				if _until_horn < 0.0 and gap > 20.0 and absf(side_of(one, _clock) - side) < HORN_LANE and _is_real():
					_until_horn = SECONDS_BETWEEN_HORNS
					_play(preload("res://highway/sounds/horn_truck.wav") if is_heavy else preload("res://highway/sounds/horn_car.wav"), one, 2.0)
			elif one in _was_ahead and absf(side_of(one, _clock) - side) < PASS_HEARD:
				_play(preload("res://highway/sounds/pass_truck.wav") if is_heavy else preload("res://highway/sounds/pass_car.wav"), one, -5.0)
	_was_ahead = is_ahead


func _play(sound: AudioStream, one: Vehicle, loud: float) -> void:
	var player := _sounds[_next_sound]
	_next_sound = (_next_sound + 1) % _sounds.size()
	player.stream = sound
	player.volume_db = loud
	player.pitch_scale = 0.9 + 0.05 * (one.number * 7 % 5)
	player.global_position = place_of(one, _clock).origin + Vector3.UP
	player.play()

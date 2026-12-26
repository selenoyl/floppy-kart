class_name MineTrack
extends RaceTrack
## Crumple Mine: up and up round the great shaft, and then all the way back down
## it at once.

const FLIGHTS := [
	{from = Vector3(395, 7, 24), to = Vector3(330, 13, 20), look_from = Vector3(290, 3, 0), look_to = Vector3(262, 4, 0)},
	{from = Vector3(520, 11, 6), to = Vector3(585, 16, 20), look_from = Vector3(1500, 0, 0), look_to = Vector3(1440, 4, 0)},
	{from = Vector3(2076, 6, 4), to = Vector3(2102, 3.5, 0), look_from = Vector3(2102, 3, 0), look_to = Vector3(2196, 0, 0)},
]
## Everything that goes dark when the power does.
const ON_THE_WIRE: Array[ShaderMaterial] = [
	preload("res://mine/rock.tres"), preload("res://mine/road.tres"), preload("res://mine/kerb.tres"), preload("res://mine/walk.tres"),
	preload("res://mine/wall.tres"), preload("res://mine/beam.tres"), preload("res://mine/lamp.tres"),
]
const HEADLIGHT := 1.6
const HEADLIGHT_IN_THE_DARK := 7.0
const AMBIENT_IN_THE_DARK := 0.4
const SUN_IN_THE_DARK := 0.25
## Off the road and this far below it, there is no way back but this.
const SECONDS_LOST := 1.6
const LOST_BELOW := 2.5
const STEPS_BETWEEN_LOOKS := 10
const RAILS_REACH := 5.0
const BOTTOM := 1.0

## How well the lamps burn. 1 is as usual.
var power := 1.0:
	set(value):
		power = value
		for paint in ON_THE_WIRE:
			paint.set_shader_parameter("power", power)
		_environment.ambient_light_energy = _ambient * lerpf(AMBIENT_IN_THE_DARK, 1.0, power)
		$Sun.light_energy = _sun * lerpf(SUN_IN_THE_DARK, 1.0, power)
		_headlight.light_energy = lerpf(HEADLIGHT_IN_THE_DARK, HEADLIGHT, power)

var _lost := {}
var _steps := 0
var _ambient := 1.0
var _sun := 1.0
## Whether the player took to the rails, and from which end.
var _rail_from := 0.0

@onready var drop: MineDrop = $Shaft
@onready var _environment: Environment = $Environment.environment
@onready var _headlight: SpotLight3D = $Headlight


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	_ambient = _environment.ambient_light_energy
	_sun = $Sun.light_energy
	power = 1.0
	super()


## The looks are shared with the next race here.
func _exit_tree() -> void:
	for paint in ON_THE_WIRE:
		paint.set_shader_parameter("power", 1.0)


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "Power cut. Carts loose"


func malfunction_seconds() -> float:
	return MineBlackout.SECONDS


func begin_malfunction(malfunction: Malfunction) -> void:
	var blackout := MineBlackout.new()
	blackout.level = self
	malfunction.add_child(blackout)


func _jump_coins() -> Array:
	return drop.coin_spots()


func _process(delta: float) -> void:
	super(delta)
	# Everyone's own kart has a lamp, which only they need.
	var kart := player.kart
	_headlight.visible = kart != null and not is_show
	if kart:
		var place := kart.get_global_transform_interpolated()
		var way := (-place.basis.z).slide(Vector3.UP)
		if way.length() > 0.2:
			_headlight.look_at_from_position(place.origin + Vector3.UP * 1.5, place.origin + way.normalized() * 14.0)


func _physics_process(delta: float) -> void:
	super(delta)
	_watch_rails()
	_steps += 1
	if _steps % STEPS_BETWEEN_LOOKS or not multiplayer.is_server():
		return
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if _is_lost_there(kart, kart.global_position):
			_lost[kart] = _lost.get(kart, 0.0) + delta * STEPS_BETWEEN_LOOKS
			if _lost[kart] > SECONDS_LOST:
				_lost.erase(kart)
				_rescue_kart(kart)
		else:
			_lost.erase(kart)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and not dummy.is_carried and dummy not in crowd.people and _is_lost_there(dummy, dummy.torso.global_position):
			_lost[dummy] = _lost.get(dummy, 0.0) + delta * STEPS_BETWEEN_LOOKS
			if _lost[dummy] > SECONDS_LOST * 2.0:
				_lost.erase(dummy)
				_rescue_dummy(dummy)
		else:
			_lost.erase(dummy)


## Down among the rocks, or in the shaft without having earned it. Karts parked
## beside the start don't count.
func _is_lost_there(who: Node3D, at: Vector3) -> bool:
	if drop.is_busy_with(who):
		return false
	var is_in_shaft := Vector2(at.x, at.z).length() < SHAFT_REACH
	if is_in_shaft and at.y < BOTTOM and at.z < 52.0:
		return true
	if who is Kart and who.driver == null or rail_share(at) >= 0.0:
		return false
	var local := _road.place_on(_road.distance_along(at)).affine_inverse() * at
	return local.y < -LOST_BELOW or absf(local.x) > _road.edge + 3.0


const SHAFT_REACH := 74.0


## How far over the bridge in the shaft someone is, from 0 to 1, or -1 for not on it.
func rail_share(at: Vector3) -> float:
	var points: PackedVector3Array = $Runaways.points
	var from := points[3]
	var to := points[2]
	var share := (at - from).dot(to - from) / (to - from).length_squared()
	var spot := from.lerp(to, share)
	return share if share > -0.02 and share < 1.02 and absf(at.y - spot.y) < RAILS_REACH and Vector2(at.x - spot.x, at.z - spot.z).length() < 3.2 else -1.0


func _watch_rails() -> void:
	if player.kart == null or is_show:
		_rail_from = 0.0
		return
	var share := rail_share(player.kart.global_position)
	if share >= 0.0 and share < 0.15:
		_rail_from = 1.0
	elif share > 0.93 and _rail_from == 1.0:
		_rail_from = 0.0
		Feats.add("rail_rides")
	elif share < 0.0:
		_rail_from = 0.0


## Nobody gets further by falling. Drivers go back to where they had got to.
func _rescue_kart(kart: Kart) -> void:
	var distance := _road.before_stunts(_road.distance_along(kart.global_position))
	if kart.driver:
		distance = _road.jump_to + 8.0 if _is_past_the_drop(kart.driver) else _race.rescue_distance(kart.driver)
	var place := _road.place_on(distance, 0.0, 1.0)
	kart.place_at(place.origin, place.basis.get_euler().y)


func _rescue_dummy(dummy: Dummy) -> void:
	var distance := _road.jump_to + 8.0 if _is_past_the_drop(dummy) else _race.rescue_distance(dummy)
	var place := _road.place_on(distance, 0.0, 0.5)
	dummy.place_at(place.origin, place.basis.get_euler().y)


func _is_past_the_drop(dummy: Dummy) -> bool:
	var racer := _race.racer_for(dummy)
	return racer != null and drop.has_earned_it(dummy) and racer.part >= floori(_road.jump_from / _road.length * Race.PARTS) and dummy.torso.global_position.y < 40.0

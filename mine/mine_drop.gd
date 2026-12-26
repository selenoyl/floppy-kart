class_name MineDrop
extends Node3D
## The road ends at the lip of the shaft. Everyone goes over it, falls past all
## they have climbed and lands on a very big whoopee cushion, which throws them
## out onto the last bit of road. Every PC does this for its own karts, the same
## way. The host only sends back those who fell in from somewhere else.

enum Part { FALLING, SQUASHING, FLYING }

## Of the cushion, which is an egg lying flat.
const RADIUS := 17.0
const HIGH := 5.5
const MIDDLE := Vector3(0.0, -0.5, 7.0)
## Falling any faster than this, the wind holds people back.
const FASTEST_FALL := 33.0
## How firmly the wind steers people to the middle.
const STEERING := 2.4
const WIDEST_LANDING := 8.0
## Barrel rolls on the way down, and the last bit without any.
const ROLLS: Array[int] = [2, -2, 3, -3, 1]
const NOSE_DOWN := 0.75
const STEADY_SHARE := 0.8
const SQUASH_SECONDS := 0.34
const SQUASH_SPEED := 22.0
## Seconds in the air on the way out, and how far past the end of the road.
const FLIGHT_SECONDS := 2.0
const LANDS_PAST := 14.0
const WIDEST_OUT := 3.6
## The last bit down is cushioned, or half of them would break on landing.
const SOFT_FROM := 3.0
const SOFTEST := -7.0
const LONGEST_FLIGHT := 5.0
const BOOST_SECONDS := 1.0
## Someone who fell in without having climbed all the way up goes back.
const PARTS_TO_SPARE := 3
const SECONDS_BETWEEN_NOISES := 0.09
const JIGGLE_SECONDS := 1.6
## The camera of whoever falls looks down past them.
const CAMERA_SECONDS := 0.55
const CAMERA_OFFSET := Vector3(0.0, 7.0, -3.6)

@export var road: TrackRoad
@export var cushion: MeshInstance3D

class Fall:
	var part := Part.FALLING
	var age := 0.0
	var goal := Vector3.ZERO
	var rolls := 1
	var top := 0.0

## Karts and people on their way down, and out again.
var _falls := {}
var _rubber: ShaderMaterial
var _lip := Transform3D.IDENTITY
var _pressed := 0.0
var _jiggle := 0.0
var _since_noise := 1.0
var _was_on_it := {}
var _looks_down := 0.0

@onready var _level: RaceTrack = owner
@onready var _race: Race = owner.get_node("Race")
@onready var _wind: AudioStreamPlayer = $Wind
@onready var _streaks: CPUParticles3D = $Streaks


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [cushion]


func _ready() -> void:
	_lip = road.place_on(road.jump_from)
	_rubber = cushion.mesh.surface_get_material(0)
	# After the karts have done their own steering.
	process_physics_priority = 10
	process_priority = 10


## How high the cushion is there, or -INF beside it.
func top_at(point: Vector3) -> float:
	var out := Vector2(point.x - MIDDLE.x, point.z - MIDDLE.z).length() / RADIUS
	return MIDDLE.y + HIGH * sqrt(1.0 - out * out) if out < 1.0 else -INF


func is_busy_with(who: Node3D) -> bool:
	return who in _falls


## Coins on the way down, and a red one before the cushion.
func coin_spots() -> Array:
	var found := []
	for i in 9:
		var share := (i + 1) / 10.0
		found.append([Vector3(sin(i * 1.3) * 3.5, lerpf(_lip.origin.y, 12.0, share), lerpf(_lip.origin.z, MIDDLE.z, minf(share * 1.7, 1.0))), Coins.RED if i == 8 else Coins.GOLD])
	return found


## Whether this one climbed all the way up, or has no race to cheat in.
func has_earned_it(who: Node3D) -> bool:
	var driver: Dummy = who.driver if who is Kart else who as Dummy
	var racer := _race.racer_for(driver) if driver else null
	if racer == null or _race.phase != Race.Phase.RACING or racer.finished_at >= 0.0:
		return true
	return racer.part >= floori(road.jump_from / road.length * Race.PARTS) - PARTS_TO_SPARE


func _physics_process(delta: float) -> void:
	for who: Variant in _falls.keys():
		if not is_instance_valid(who) or not who.is_inside_tree():
			_falls.erase(who)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.is_puppet:
			_falls.erase(kart)
		elif kart in _falls:
			_go_on(kart, _falls[kart], delta)
		else:
			_watch(kart, kart.global_position, kart.linear_velocity)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy.is_carried or dummy.is_puppet or dummy.obeys_host:
			_falls.erase(dummy)
		elif dummy in _falls:
			_go_on(dummy, _falls[dummy], delta)
		else:
			_watch(dummy, dummy.torso.global_position, _speed_of(dummy))


## Sees who goes over the edge, or lands on the cushion some other way.
func _watch(who: Node3D, at: Vector3, speed: Vector3) -> void:
	var is_over := at.z > _lip.origin.z + 0.4 and at.z < 40.0 and absf(at.x) < road.edge + 3.0 and at.y < _lip.origin.y + 7.0 and at.y > _lip.origin.y - 12.0
	var is_on_cushion := at.y < top_at(at) + 0.7 and speed.y < 1.0
	if not is_over and not is_on_cushion or not has_earned_it(who):
		return
	var fall := Fall.new()
	fall.top = at.y
	# Always the same for the same place, so every PC agrees.
	var luck := absi(roundi(at.x * 100.0))
	fall.rolls = ROLLS[luck % ROLLS.size()]
	fall.goal = MIDDLE + Vector3(clampf(at.x, -WIDEST_LANDING, WIDEST_LANDING), 0.0, (luck % 7) - 3.0)
	_falls[who] = fall
	if who is Kart:
		if is_over:
			who.wish_for_trick()
	elif who.state == Dummy.State.ON_FOOT:
		who.go_limp(speed + Vector3.UP * 3.0)


func _go_on(who: Node3D, fall: Fall, delta: float) -> void:
	fall.age += delta
	var at := _place_of(who)
	var speed := _speed_of(who)
	match fall.part:
		Part.FALLING:
			var floor_ := top_at(fall.goal) + 0.6
			if at.y <= maxf(top_at(at), floor_ - 1.5) + 0.6:
				fall.part = Part.SQUASHING
				fall.age = 0.0
				if multiplayer.is_server():
					_level.items.happen(Items.Event.SPAT, at + Vector3.UP * 2.0)
					get_tree().call_group("feats", "credit", who if who is Dummy else who.driver, "shafts")
				return
			var left := clampf((at.y - floor_) / maxf(-speed.y, 14.0), 0.1, 6.0)
			var wanted := ((fall.goal - at) / left).slide(Vector3.UP).limit_length(28.0)
			var flat := speed.slide(Vector3.UP).lerp(wanted, 1.0 - exp(-STEERING * delta))
			_set_speed(who, flat + Vector3.UP * maxf(speed.y, -FASTEST_FALL))
			if who is Kart:
				_tumble(who, fall, clampf((fall.top - at.y) / (fall.top - floor_), 0.0, 1.0))
		Part.SQUASHING:
			var share := fall.age / SQUASH_SECONDS
			if share >= 1.0:
				_throw_out(who, at)
				fall.part = Part.FLYING
				fall.age = 0.0
				return
			_set_speed(who, speed.slide(Vector3.UP) * 0.9 + Vector3.DOWN * SQUASH_SPEED * (1.0 - share))
			if who is Kart:
				_tumble(who, fall, 1.0)
		Part.FLYING:
			var is_down: bool = who is Kart and who.wheels_on_ground > 1 and fall.age > 0.4
			if is_down or fall.age > LONGEST_FLIGHT or who is Dummy and fall.age > FLIGHT_SECONDS:
				_falls.erase(who)
			elif who is Kart:
				_tumble(who, fall, 1.0)
				if at.z > 50.0 and at.y < SOFT_FROM and speed.y < SOFTEST:
					_set_speed(who, Vector3(speed.x, SOFTEST, speed.z))


## Rolls over and over with the nose down, and levels out in time to land.
func _tumble(kart: Kart, fall: Fall, share: float) -> void:
	var turning := smoothstep(0.03, STEADY_SHARE, share)
	var nose := sin(clampf(share / STEADY_SHARE, 0.0, 1.0) * PI) * NOSE_DOWN
	var wanted := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -nose) * Basis(Vector3.BACK, turning * TAU * fall.rolls)
	var turn := (wanted.get_rotation_quaternion() * kart.global_basis.get_rotation_quaternion().inverse()).normalized()
	if turn.w < 0.0:
		turn = -turn
	kart.angular_velocity = (turn.get_axis() * turn.get_angle() * 9.0).limit_length(14.0) if turn.get_angle() > 0.001 else Vector3.ZERO


func _throw_out(who: Node3D, at: Vector3) -> void:
	var goal := road.place_on(road.jump_to + LANDS_PAST, clampf((at.x - MIDDLE.x) * 0.6, -WIDEST_OUT, WIDEST_OUT), 0.7).origin
	# Air slows things down a little.
	var damping: float = ProjectSettings.get_setting("physics/3d/default_linear_damp")
	var slowed := (1.0 - exp(-damping * FLIGHT_SECONDS)) / damping
	var gravity := Vector3.DOWN * float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	_set_speed(who, (goal - at - gravity * (FLIGHT_SECONDS - slowed) / damping) / slowed)
	if who is Kart:
		who.boost(Kart.Boost.TRICK, BOOST_SECONDS + FLIGHT_SECONDS)


func _place_of(who: Node3D) -> Vector3:
	return who.global_position if who is Kart else (who as Dummy).torso.global_position


func _speed_of(who: Node3D) -> Vector3:
	if who is Kart:
		return who.linear_velocity
	return who.torso.linear_velocity if who.state == Dummy.State.LIMP else who.velocity


func _set_speed(who: Node3D, speed: Vector3) -> void:
	if who is Kart:
		who.shift(Vector3.ZERO, Quaternion.IDENTITY, speed - who.linear_velocity)
	elif who.state == Dummy.State.LIMP:
		var push: Vector3 = speed - who.torso.linear_velocity
		for part: RigidBody3D in who._parts.values():
			part.linear_velocity += push


# ---- what everyone sees and hears

func _process(delta: float) -> void:
	_press(delta)
	_look_down(delta)


## Wherever something sits on it, it goes in.
func _press(delta: float) -> void:
	var deepest := 0.0
	_since_noise += delta
	var on_it := {}
	for group: String in ["karts", "dummies"]:
		for who: Node3D in get_tree().get_nodes_in_group(group):
			if who is Dummy and who.kart:
				continue
			var at := _place_of(who)
			var deep := top_at(at) - at.y + 0.5
			if deep <= 0.0 or deep > HIGH + 3.0:
				continue
			on_it[who] = true
			if deep > deepest:
				deepest = deep
				_rubber.set_shader_parameter("pressed_at", at - cushion.global_position)
			if who not in _was_on_it and _since_noise > SECONDS_BETWEEN_NOISES:
				_since_noise = 0.0
				$Raspberry.pitch_scale = randf_range(0.8, 1.35) * (1.0 if who is Kart else 1.5)
				$Raspberry.play()
				$Gas.restart()
	_was_on_it = on_it
	if deepest > 0.0:
		_jiggle = 1.0
	_pressed = maxf(deepest, lerpf(_pressed, 0.0, 1.0 - exp(-9.0 * delta)))
	_jiggle = maxf(_jiggle - delta / JIGGLE_SECONDS, 0.0)
	_rubber.set_shader_parameter("pressed", _pressed)
	_rubber.set_shader_parameter("jiggle", _jiggle * _jiggle)


func _look_down(delta: float) -> void:
	var kart := _level.player.kart
	var is_falling := false
	if kart:
		var at := kart.global_position
		var is_high := at.y > top_at(at) + 9.0 and at.y < _lip.origin.y - 1.0
		var fall: Fall = _falls.get(kart)
		is_falling = top_at(at) > -INF and is_high or fall != null and fall.part == Part.FALLING
	if kart == null or _level.is_show:
		is_falling = false
	_looks_down = move_toward(_looks_down, 1.0 if is_falling else 0.0, delta / CAMERA_SECONDS)
	_streaks.emitting = is_falling
	if is_falling and not _wind.playing:
		_wind.play()
	_wind.volume_db = linear_to_db(maxf(_looks_down, 0.001)) - 5.0
	if _looks_down <= 0.0:
		_wind.stop()
		return
	var camera := get_viewport().get_camera_3d() as FollowCamera
	if camera == null or kart == null:
		return
	var seen := kart.get_global_transform_interpolated().origin
	_streaks.global_position = seen + Vector3.DOWN * 14.0
	# Straight down would leave the view without an up.
	var view := Transform3D(Basis.IDENTITY, seen + CAMERA_OFFSET).looking_at(seen + Vector3(0.0, -4.0, 1.2), Vector3.BACK)
	camera.global_transform = camera.global_transform.interpolate_with(view, smoothstep(0.0, 1.0, _looks_down))

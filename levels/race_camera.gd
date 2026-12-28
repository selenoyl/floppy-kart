class_name RaceCamera
extends Camera3D
## Takes over from the camera behind the player: a flight around the track
## before the race, whoever is still racing after finishing, and the winners
## once it's all over.

enum Mode {
	## The camera behind the player is in charge.
	OFF,
	TOUR,
	SPECTATE,
	WINNERS,
}
enum Shot { TRACKSIDE, FRONT, ABOVE, CIRCLE }

const FOV := 62.0
## Moves the winners over to make room for the results.
const ROOM_FOR_RESULTS := -2.6
const ROOM_FOR_MENU := -1.1
## Flights before the grid is shown. Places are metres along the road, height
## above it, and metres to the right of its middle.
var flights: Array = [
	{from = Vector3(22, 6.5, 6), to = Vector3(84, 2.4, -3), look_from = Vector3(58, 1, 0), look_to = Vector3(125, 1.5, 0)},
	{from = Vector3(1150, 7, -5), to = Vector3(1172, 9, 6), look_from = Vector3(1210, 3, 0), look_to = Vector3(1240, 3, 0)},
	{from = Vector3(812, 2, 8), to = Vector3(838, 7, 7), look_from = Vector3(850, 2, -3), look_to = Vector3(880, 1, -2)},
]
## The last part of the tour goes round the player's kart instead.
const GRID_SHARE := 0.3
const BACK_TO_PLAYER_SECONDS := 0.9
## After finishing, stay with the player this long.
const LAP_OF_HONOUR_SECONDS := 4.0
const SHOT_SECONDS := 5.0
const TRACKSIDE_SECONDS := 8.0
const WINNER_SECONDS := 4.5
const WINNERS := 3
## Someone who has just finished stays in the picture this long.
const SECONDS_AFTER_THEIR_FINISH := 2.0
const SHOTS_EACH := 3
const BLOCKED_SECONDS := 0.5
## Trackside shots are from beside the road, this far from the wall.
const INSIDE_WALL := 1.0

@export var road: TrackRoad
@export var race: Race
@export var player: Dummy
@export var behind_player: FollowCamera

var mode := Mode.OFF
## Whoever is being watched.
var target: Dummy

var _shot := Shot.CIRCLE
var _shot_time := 0.0
var _shots_of_target := 0
var _blocked_time := 0.0
var _seconds_done := 0.0
var _look := Vector3.ZERO
var _heading := Vector3.FORWARD
var _angle := 0.0
var _from := Transform3D.IDENTITY
var _from_fov := FOV
var _back := 1.0
var _winner := -1


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	if WarmUp.is_looking:
		return
	var wanted := _wanted_mode()
	if wanted != mode:
		_change_to(wanted)
	elif mode == Mode.TOUR and not current:
		make_current()
	_shot_time += delta
	match mode:
		Mode.OFF:
			_go_back_to_player(delta)
		Mode.TOUR:
			_fly()
		Mode.SPECTATE:
			_spectate(delta)
		Mode.WINNERS:
			_show_winners(delta)


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.SPECTATE and _seconds_done > 1.0:
		for action: String in ["steer_left", "steer_right"]:
			if event.is_action_pressed(action):
				_watch(_next_target(-1 if action == "steer_left" else 1))


func _wanted_mode() -> Mode:
	if owner.is_show:
		return Mode.WINNERS if race.phase == Race.Phase.RESULTS else Mode.SPECTATE
	# Already before the flight sets off, so that it is the first thing anyone sees.
	if race.is_touring() or race.phase == Race.Phase.WAITING and owner.starts_by_itself and race.tour_seconds > 0.0:
		return Mode.TOUR
	var mine := race.racer_for(player)
	if mine and race.phase == Race.Phase.RACING and mine.finished_at >= 0.0:
		return Mode.SPECTATE
	if mine and race.phase == Race.Phase.RESULTS:
		return Mode.WINNERS
	return Mode.OFF


func _change_to(wanted: Mode) -> void:
	if wanted == Mode.OFF:
		behind_player.snap()
		_from = global_transform
		_from_fov = fov
		# A glide from the far side of the track would go through everything.
		_back = 0.0 if _from.origin.distance_to(player.global_position) < 20.0 else 1.0
	else:
		if mode == Mode.OFF:
			fov = FOV
		make_current()
	h_offset = ROOM_FOR_MENU if owner.is_show else ROOM_FOR_RESULTS if wanted == Mode.WINNERS else 0.0
	mode = wanted
	_seconds_done = 0.0
	_winner = -1
	if mode == Mode.SPECTATE:
		_watch(player)


func _go_back_to_player(delta: float) -> void:
	if not current:
		return
	_back = minf(_back + delta / BACK_TO_PLAYER_SECONDS, 1.0)
	var share := smoothstep(0.0, 1.0, _back)
	global_transform = _from.interpolate_with(behind_player.global_transform, share)
	fov = lerpf(_from_fov, behind_player.fov, share)
	if _back >= 1.0:
		behind_player.make_current()


#region Before the race

func _fly() -> void:
	var share := race.tour_share() if race.phase == Race.Phase.COUNTDOWN else 0.0
	var flying := share / (1.0 - GRID_SHARE) * flights.size()
	if flying < flights.size():
		var flight: Dictionary = flights[int(flying)]
		var part := fmod(flying, 1.0)
		var from := on_road(flight.from).lerp(on_road(flight.to), part)
		look_at_from_position(from, on_road(flight.look_from).lerp(on_road(flight.look_to), part))
		return
	# Round from in front of the kart to behind it, ending where the camera
	# behind the player will be.
	var turn := smoothstep(0.0, 1.0, (share - 1.0 + GRID_SHARE) / GRID_SHARE)
	var focus := _focus_on(player)
	var yaw := player.global_rotation.y + (1.0 - turn) * PI * 0.85
	var way := Basis(Vector3.UP, yaw)
	look_at_from_position(focus + way * Vector3(0, lerpf(1.4, 2.6, turn), lerpf(7.5, 5.5, turn)), focus + way * Vector3(0, 0.4, -2.0 * turn))


func on_road(at: Vector3) -> Vector3:
	return road.place_on(at.x, at.z).origin + Vector3.UP * at.y

#endregion
#region After finishing

func _spectate(delta: float) -> void:
	_seconds_done += delta
	if target == player and _seconds_done > LAP_OF_HONOUR_SECONDS:
		_watch(_next_target(0))
	elif not is_instance_valid(target):
		_watch(_next_target(0))
	var racer := race.racer_for(target)
	if target != player and (racer == null or racer.finished_at >= 0.0 and race.clock > racer.finished_at + SECONDS_AFTER_THEIR_FINISH):
		_watch(_next_target(0))
	elif target != player and _is_shot_over(delta):
		_shots_of_target += 1
		if _shots_of_target >= SHOTS_EACH:
			_watch(_next_target(1))
		else:
			_choose_shot()
	_film(delta)


## The one so many places further along among those still racing. 0 is the best
## placed, with people before robots.
func _next_target(step: int) -> Dummy:
	var racing := race.racers.filter(func(racer: Race.Racer) -> bool:
		return racer.finished_at < 0.0 and is_instance_valid(racer.dummy))
	if racing.is_empty():
		return player
	var dummies := racing.map(func(racer: Race.Racer) -> Dummy: return racer.dummy)
	var now := dummies.find(target)
	if step == 0 or now < 0:
		for racer: Race.Racer in racing:
			if racer.id > 0:
				return racer.dummy
		return dummies[0]
	return dummies[posmod(now + step, dummies.size())]


func _watch(who: Dummy) -> void:
	target = who
	_shots_of_target = 0
	if target == player:
		_start(Shot.CIRCLE)
	else:
		_choose_shot()


func _is_shot_over(delta: float) -> bool:
	_blocked_time = _blocked_time + delta if not _can_see(global_position) else 0.0
	if _blocked_time > BLOCKED_SECONDS:
		return true
	if _shot != Shot.TRACKSIDE:
		return _shot_time > SHOT_SECONDS
	var way := (target.global_position - global_position).slide(Vector3.UP)
	var has_passed := way.length() > 16.0 and way.dot(target.velocity) > 0.0
	return has_passed or _shot_time > TRACKSIDE_SECONDS

#endregion
#region Shots

func _choose_shot() -> void:
	if target.kart == null:
		_start(Shot.CIRCLE)
		return
	var distance := road.distance_along(target.global_position)
	var ahead := distance + clampf(target.velocity.length() * 1.8, 14.0, 42.0)
	var shots: Array[Shot] = [Shot.FRONT]
	if not road.is_in_stunt(distance) and not road.is_in_stunt(ahead):
		shots = [Shot.TRACKSIDE, Shot.TRACKSIDE, Shot.FRONT, Shot.ABOVE]
	shots.shuffle()
	for shot in shots:
		if shot != _shot or shots.size() == 1:
			_start(shot)
			if shot == Shot.TRACKSIDE:
				var side := (road.edge - INSIDE_WALL) * (1.0 if randf() < 0.5 else -1.0)
				global_position = on_road(Vector3(ahead, [0.8, 1.6, 4.5].pick_random(), side))
			elif shot == Shot.ABOVE:
				global_position = _above()
			if shot == Shot.FRONT or _can_see(global_position):
				return
	_start(Shot.FRONT)


func _start(shot: Shot) -> void:
	_shot = shot
	_shot_time = 0.0
	_blocked_time = 0.0
	_look = _focus_on(target)
	_heading = _ahead_of(target)
	_angle = atan2(-_heading.x, -_heading.z) + PI * 0.8
	fov = FOV if shot != Shot.TRACKSIDE else 30.0


func _film(delta: float) -> void:
	var focus := _focus_on(target)
	var kart := target.kart
	var up := kart.up if kart else Vector3.UP
	_heading = _heading.slerp(_ahead_of(target), 1.0 - exp(-5.0 * delta)).normalized()
	match _shot:
		Shot.TRACKSIDE:
			_look = _look.lerp(focus, 1.0 - exp(-14.0 * delta))
			# Zooms to keep the kart about the same size.
			var fitting := rad_to_deg(2.0 * atan(3.4 / maxf(global_position.distance_to(focus), 1.0)))
			fov = lerpf(fov, clampf(fitting, 14.0, 65.0), 1.0 - exp(-8.0 * delta))
			look_at(_look)
		Shot.FRONT:
			var right := _heading.cross(up).normalized()
			look_at_from_position(behind_player.clear_of_walls(focus, focus + _heading * 4.4 + up * 0.7 + right * 1.7), focus, up)
		Shot.ABOVE:
			look_at_from_position(_above(), focus + _heading * 2.0)
		Shot.CIRCLE:
			var around := Basis(Vector3.UP, _angle + _shot_time * 0.45)
			look_at_from_position(behind_player.clear_of_walls(focus, focus + around * Vector3(0, 1.3, 4.8)), focus)


func _above() -> Vector3:
	return _focus_on(target) - _heading.slide(Vector3.UP).normalized() * 9.0 + Vector3.UP * 7.0


func _can_see(from: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, _focus_on(target), Dummy.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _focus_on(who: Dummy) -> Vector3:
	if who.kart:
		return who.kart.get_global_transform_interpolated().origin + who.kart.up * 0.4
	return who.torso.get_global_transform_interpolated().origin


func _ahead_of(who: Dummy) -> Vector3:
	var facing: Node3D = who.kart if who.kart else who
	return -facing.get_global_transform_interpolated().basis.z

#endregion

## Everyone on the podium in turn, then round again.
func _show_winners(delta: float) -> void:
	if _winner < 0 or _shot_time > WINNER_SECONDS or not is_instance_valid(target):
		var there := race.racers.filter(func(racer: Race.Racer) -> bool: return is_instance_valid(racer.dummy))
		if there.is_empty():
			return
		_winner = (_winner + 1) % mini(there.size(), WINNERS)
		target = there[_winner].dummy
		_start(Shot.CIRCLE)
	_film(delta)

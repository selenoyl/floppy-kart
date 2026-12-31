class_name FollowCamera
extends Camera3D
## Chases the dummy's kart from behind, or orbits the dummy on foot.
## On foot, the mouse or right stick looks around.

## How far the view stretches for each number of stacked boosts.
const RUSHES: Array[float] = [0.0, 1.0, 1.5, 1.9, 2.2, 2.4]
## Every new boost gives it an extra tug.
const BOOST_KICK := 0.3
const WIDEST_FOV := 125.0
const STICK_SPEED := 3.0
## How long the view takes to glide between a kart and walking.
const BLEND_SECONDS := 0.55
const PULL_SPEED := 1.1
const POOL_PITCH := -0.6
## Along the lane rather than down on the ball, and how much further back and up.
const GOLF_PITCH := Vector2(-0.4, -0.2)
const GOLF_BACK := 1.05
const GOLF_UP := 0.45
const LEAN_SECONDS := 0.45
const LOOK_BACK_SECONDS := 1.6
## With a gun, the view goes over the shoulder to where the gun points.
const ARM_SECONDS := 0.22
const ZOOM_SECONDS := 0.13
const ZOOMED_DISTANCE := 1.5
## Behind the gun of a humvee or a tank, aiming only brings things a bit closer.
const TURRET_ZOOM := 0.68
## Seen from a big thing, the gun looks back to the front later.
const TURRET_LOOK_BACK_SECONDS := 4.0
const SHAKE_REACH := 45.0
const PLANE_DISTANCE := 10.5
const TAKES_OFF_LOOKING_UP := 0.12

@export var target: Dummy
@export var kart_distance := 5.5
@export var kart_height := 2.6
@export var foot_distance := 4.2
@export var follow_speed := 7.0
@export var normal_fov := 70.0
@export var fast_fov := 86.0
## Added on top while boosting.
@export var boost_fov := 20.0
## How much further back the camera falls while boosting.
@export var boost_distance := 1.1

## Something drivers want to keep an eye on, if there is such a thing here. The
## view then turns towards it a bit.
var watched: Node3D
static var keeps_watching := true
## Set where karts drive up walls that can't be seen from behind: the closest
## place this far away from the walls. Up there, the view steps back through the
## wall and looks down over the kart, instead of getting stuck against it.
var room := Callable()
const WALL_CLOSE := 3.5
const WALL_FROM := 1.6
const WALL_BACK := 1.7
const WALL_UP := 3.8
const WALL_BEHIND := 3.6
const WALL_SECONDS := 0.45
const WALL_GLANCE := 4.0
const WATCH_FROM := 5.0
const WATCH_SPEED := 5.0
## Never further to the side than this, or drivers can't see where they go. When
## it is behind them, the view stays straight.
const MOST_ASIDE := 0.5
const LETS_GO_FROM := 1.5
const LETS_GO_TO := 2.4

## Out of the dummy's own eyes, where the level has that. Only on foot: falling
## over is better seen from outside.
static var uses_eyes := true
const EYES := Vector3(0.0, 0.26, -0.14)
## Added to the usual view from in there.
const EYES_WIDER := 11.0
## Further from the rungs, or a ladder is all there is to see.
const LADDER_BACK := 0.3
## The sea people see is this much above what holds the boats up.
const SEA_ABOVE := 0.7

var yaw := 0.0
## Where the kart points, the last time that could be told.
var _heading := 0.0
var _watching := 0.0
## 1 while up a wall.
var _on_wall := 0.0
var _watched_at := Vector3.ZERO

## The kart's idea of up, which rolls over in a corkscrew.
var _up := Vector3.UP
var _forward := Vector3.FORWARD
## 0 normally, 1 in the middle of a boost and more when boosts are stacked.
var _boosts := 0
var _rush := 0.0
var _base_fov := 70.0
var _pitch := -0.3
var _off_ladder := Vector3.ZERO
var _focus := Vector3.ZERO
var _walk_focus := Vector3.ZERO
## How far it leans over the pool table, and to where.
var _lean := 0.0
## How far a driver with a gun looks away from the road, and since when.
var _aside := Vector2.ZERO
var _since_look := 0.0
var _leans_to := Vector3.ZERO
var _is_golf := false
## How far it is over the shoulder, and zoomed in.
var _armed := 0.0
var _zoom := 0.0
var _shake := 0.0
var _was_in_kart := false
var _was_at_gun := false
## How far the mouse is dragged back for a shot at pool or golf.
var pull := 0.0
var _blend := 1.0
var _blend_from := Transform3D.IDENTITY


func _ready() -> void:
	add_to_group("cameras")
	# This moves every drawn frame, so it must not be interpolated as well.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Behind the start menu, the mouse is for the menu.
	if owner is Level and owner.is_show:
		set_process_unhandled_input(false)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	snap.call_deferred()


## Jumps straight behind the target.
func snap() -> void:
	yaw = target.global_rotation.y
	_focus = _target_point()
	_walk_focus = _focus
	_lean = 0.0
	_was_in_kart = target.kart != null
	_blend = 1.0


## Something big went off there.
func shake(where: Vector3, amount: float) -> void:
	_shake = maxf(_shake, amount * clampf(1.0 - global_position.distance_to(where) / SHAKE_REACH, 0.0, 1.0))


func _has_eyes() -> bool:
	return owner is Level and owner.has_first_person


func is_first_person() -> bool:
	return uses_eyes and _has_eyes() and target == owner.player and target.kart == null and target.state in [Dummy.State.ON_FOOT, Dummy.State.GETTING_UP]


## Which way to shoot to hit what is in the middle of the screen. Shots know
## nothing of the eyes, and look over the shoulder. See Aiming.
func way_of_aim() -> Vector3:
	var straight := -global_basis.z
	if not is_first_person():
		return straight
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + straight * Aiming.FAR, Dummy.WORLD | Dummy.KARTS | Dummy.KART_SHELLS | Dummy.PEOPLE | Dummy.PARTS)
	ray.exclude = Aiming.bodies(target)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var end: Vector3 = hit.position if hit else ray.to
	if end.distance_to(global_position) < 3.0:
		return straight
	return (end - Aiming.eye(target)).normalized()


## Whether shots go to the middle of the screen.
func is_armed() -> bool:
	if target.kart:
		return target.state == Dummy.State.DRIVING and _can_look_about() and (target.kart.gunner() == target or not target.has_gun_away())
	return target.state == Dummy.State.ON_FOOT and Weapon.is_gun(target.item)


func is_scoped() -> bool:
	return target.is_aiming() and target.item == Item.Kind.SNIPER and _zoom > (0.95 if is_first_person() else 0.6)


func _is_turret_aimed() -> bool:
	return Items.has_turret(target) and target.grab_held


## Looking down the sights of the gun itself, so nothing else has to mark the middle.
func is_down_the_sights() -> bool:
	return is_first_person() and target.is_aiming() and _zoom > 0.4


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(-event.relative * Settings.mouse_speed * 0.003 * minf(fov / normal_fov, 1.0))
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("watch_ball") and watched:
		keeps_watching = not keeps_watching
	elif event.is_action_pressed("change_view") and _has_eyes():
		uses_eyes = not uses_eyes


## Gently at first, and slower down the sights, for aiming.
func _look_with_stick(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_look(-stick * stick.length() * STICK_SPEED * Settings.mouse_speed * minf(fov / normal_fov, 1.0) * delta)


func _process(delta: float) -> void:
	_follow(delta)
	if not current:
		target.shows_body = true
	target.item_view.eye = global_transform


func _follow(delta: float) -> void:
	if _has_eyes():
		target.looks_out = is_first_person()
		target.item_view.is_at_eye = _zoom if target.looks_out and Weapon.is_gun(target.item) else 0.0
		target.item_view.is_scoped = target.looks_out and is_scoped()
	if not target.fists.is_pulling:
		pull = 0.0
	var in_kart := target.kart != null
	_armed = move_toward(_armed, 1.0 if is_armed() else 0.0, delta / ARM_SECONDS)
	_zoom = move_toward(_zoom, 1.0 if target.is_aiming() or _is_turret_aimed() else 0.0, delta / ZOOM_SECONDS)
	var at_gun := Aiming.is_at_gun(target)
	if in_kart != _was_in_kart or at_gun != _was_at_gun:
		_was_in_kart = in_kart
		_was_at_gun = at_gun
		_blend = 0.0
		_blend_from = global_transform
		_focus = _target_point()
		_walk_focus = _focus
		_lean = 0.0
	var weight := 1.0 - exp(-follow_speed * delta)
	var wide := 0.0
	var offset: Vector3
	var look_ahead := Vector3.ZERO
	var look := Basis.IDENTITY
	if target.kart and target.kart.stats.flies:
		target.shows_body = true
		_up = Vector3.UP
		_look_with_stick(delta)
		_rush = lerpf(_rush, 0.0, weight)
		wide = clampf((target.kart.forward_speed() - Kart.LIFT_SPEED) / (target.kart.stats.top_speed - Kart.LIFT_SPEED), 0.0, 1.0)
		_focus = _target_point()
	elif target.kart:
		target.shows_body = true
		var forward := -target.kart.get_global_transform_interpolated().basis.z
		# Pointing straight up or down has no heading, so keep the last one.
		if watched:
			_watch(delta)
		if _watching > 0.5:
			var gap := _watched_at - _target_point()
			if Vector2(forward.x, forward.z).length() > 0.2:
				_heading = atan2(-forward.x, -forward.z)
			var aside := angle_difference(_heading, atan2(-gap.x, -gap.z))
			var share := 1.0 - smoothstep(LETS_GO_FROM, LETS_GO_TO, absf(aside))
			yaw = lerp_angle(yaw, _heading + clampf(aside, -MOST_ASIDE, MOST_ASIDE) * share, 1.0 - exp(-WATCH_SPEED * delta))
		elif Vector2(forward.x, forward.z).length() > 0.2:
			yaw = lerp_angle(yaw, atan2(-forward.x, -forward.z), weight)
		var heading := _roll_with(target.kart, Basis(Vector3.UP, yaw), delta)
		# Kicks in fast and eases off slowly.
		var is_boosting := target.kart.is_boosting
		if target.kart.boosts_shown > _boosts:
			_rush += BOOST_KICK
		_boosts = target.kart.boosts_shown
		_rush = lerpf(_rush, RUSHES[_boosts], 1.0 - exp(-(9.0 if is_boosting else 2.5) * delta))
		_since_look += delta
		_look_with_stick(delta)
		if not _can_look_about() or not target.kart.stats.is_fixed and target.spot == 0 and _since_look > (TURRET_LOOK_BACK_SECONDS if target.kart.barrel else LOOK_BACK_SECONDS) and not target.swing_held:
			_aside = _aside.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * delta))
		heading *= Basis.from_euler(Vector3(_aside.y, _aside.x, 0.0))
		look = heading
		# Big ones fill the view without going twice as far back.
		var size := pow(target.kart.size, 0.7)
		offset = heading * Vector3(0, kart_height, kart_distance + boost_distance * _rush) * size
		look_ahead = heading * Vector3(0, 0.4, -2.0)
		if _watching > 0.0:
			# Up a bit, when it flies.
			var above := clampf((_watched_at.y - 2.0) * 0.16, 0.0, 1.6)
			look_ahead.y += above * smoothstep(0.0, 1.0, _watching)
			offset.y -= above * 0.5 * smoothstep(0.0, 1.0, _watching)
		if _armed > 0.0:
			# Straight behind the crosshair, a bit above the driver.
			var share := smoothstep(0.0, 1.0, _armed)
			var over := heading * Aiming.DRIVER * target.kart.size
			offset = offset.lerp(over + heading * Vector3(0, 0, kart_distance + boost_distance * _rush) * size, share)
			look_ahead = look_ahead.lerp(over + heading * Vector3(0, 0, -20.0), share)
		if room.is_valid():
			var here := _target_point()
			var is_up_there: bool = here.y > WALL_FROM and here.distance_to(room.call(here, WALL_CLOSE)) > 0.3
			_on_wall = move_toward(_on_wall, 1.0 if is_up_there else 0.0, delta / WALL_SECONDS)
			var share := smoothstep(0.0, 1.0, _on_wall)
			offset += heading * Vector3(0, WALL_UP, kart_distance * (WALL_BACK - 1.0)) * size * share
			if _watching > 0.0:
				look_ahead += (_watched_at - here).limit_length(WALL_GLANCE) * _watching * share
		wide = 0.0 if at_gun else clampf(target.kart.forward_speed() / target.kart.stats.top_speed, 0.0, 1.0)
		_focus = _target_point()
	else:
		_on_wall = 0.0
		_rush = 0.0
		_up = Vector3.UP
		_look_with_stick(delta)
		# Leans over the table for a shot, and only then.
		var is_shooting := PoolTable.is_shooting(target)
		if is_shooting:
			_leans_to = target.pool_ball
			_is_golf = target.item == Item.Kind.CLUB
		_lean = move_toward(_lean, 1.0 if is_shooting else 0.0, delta / LEAN_SECONDS)
		var lean := smoothstep(0.0, 1.0, _lean)
		if target.aboard:
			# Along with the boat, and only smoothed inside it.
			_walk_focus += target.aboard.linear_velocity * delta
			yaw = wrapf(yaw + target.aboard.angular_velocity.y * delta, -PI, PI)
		_walk_focus = _walk_focus.lerp(_target_point(), 1.0 - exp(-20.0 * delta))
		if is_first_person():
			_look_out_of_eyes(delta)
			return
		target.shows_body = true
		_focus = _walk_focus.lerp(_leans_to, lean)
		var pitch := lerpf(_pitch, clampf(_pitch, GOLF_PITCH.x, GOLF_PITCH.y) if _is_golf else minf(_pitch, POOL_PITCH), lean)
		if _is_golf:
			_focus += Vector3.UP * GOLF_UP * lean
		offset = Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, foot_distance * lerpf(1.0, GOLF_BACK if _is_golf else 0.8, lean))
	if not in_kart and _armed > 0.0:
		_look_over_shoulder(delta)
		return
	_base_fov = lerpf(_base_fov, lerpf(normal_fov, fast_fov, wide), weight)
	fov = minf(_base_fov + boost_fov * _rush, WIDEST_FOV)
	if at_gun:
		# Right over the gun. From further back, whoever looks up at a plane would
		# have the camera in the ground or under water.
		target.shows_body = _blend < 0.7
		var turret := target.kart.turret.get_global_transform_interpolated()
		if target.kart.stats.is_fixed:
			global_transform = Transform3D(Basis.from_euler(Vector3(_aside.y, yaw + _aside.x, 0.0)), turret * Aiming.GUNNER)
		else:
			fov += EYES_WIDER
			global_transform = Transform3D(look, target.kart.gunner_eye(turret.origin, -look.z))
		fov *= lerpf(1.0, TURRET_ZOOM, smoothstep(0.0, 1.0, _zoom))
		_go_there(delta)
		return
	if in_kart and target.kart.stats.flies:
		_look_after_plane(delta)
		return
	if in_kart:
		fov *= lerpf(1.0, TURRET_ZOOM, smoothstep(0.0, 1.0, _zoom))
	# The view may lean over the table, but what it must not be cut off from is the head.
	var from := _focus if in_kart else _walk_focus
	var to := _focus + offset
	var place := clear_of_walls(from, to)
	if _on_wall > 0.0:
		var behind: Vector3 = room.call(to, -WALL_BEHIND)
		# Below the rim of the walls.
		behind.y = clampf(to.y, 1.0, room.call(Vector3.UP * 1000.0, 2.0).y)
		place = place.lerp(behind, smoothstep(0.0, 1.0, _on_wall))
	global_position = place
	look_at(_focus + look_ahead, _up)
	_go_there(delta)


## The mouse turns the view and the plane follows, so the view is not tied to it.
## On the ground it stays behind.
func _look_after_plane(delta: float) -> void:
	var plane := target.kart
	if not plane.is_aloft:
		var ahead := -plane.get_global_transform_interpolated().basis.z
		yaw = lerp_angle(yaw, atan2(-ahead.x, -ahead.z), 1.0 - exp(-4.0 * delta))
		_pitch = lerpf(_pitch, TAKES_OFF_LOOKING_UP, 1.0 - exp(-3.0 * delta))
	fov *= lerpf(1.0, TURRET_ZOOM, smoothstep(0.0, 1.0, _zoom))
	var look := Basis.from_euler(Vector3(_pitch, yaw, 0.0))
	var over := plane.get_global_transform_interpolated().origin + look * Aiming.PILOT
	global_transform = Transform3D(look, clear_of_walls(over, over + look.z * PLANE_DISTANCE))
	_go_there(delta)


## Glides over from what it showed before.
func _go_there(delta: float) -> void:
	if _blend < 1.0:
		_blend = minf(_blend + delta / BLEND_SECONDS, 1.0)
		global_transform = _blend_from.interpolate_with(global_transform, smoothstep(0.0, 1.0, _blend))
	_shake_about(delta)


func _look_out_of_eyes(delta: float) -> void:
	target.shows_body = _blend < 0.8
	var close := smoothstep(0.0, 1.0, _zoom)
	var eyes := _walk_focus + Basis(Vector3.UP, yaw) * EYES
	_off_ladder = _off_ladder.lerp(target.off_ladder() * LADDER_BACK, 1.0 - exp(-9.0 * delta))
	if _off_ladder.length() > 0.01:
		eyes = clear_of_walls(eyes, eyes + _off_ladder)
	global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, yaw, 0.0)), eyes)
	_focus = _walk_focus
	_base_fov = lerpf(_base_fov, normal_fov + EYES_WIDER, 1.0 - exp(-follow_speed * delta))
	# Through a scope, only once the gun is up.
	if target.item == Item.Kind.SNIPER:
		close = 1.0 if is_scoped() else close * 0.25
	fov = lerpf(_base_fov, Weapon.SIGHTS_FOV.get(target.item, _base_fov), close)
	if _blend < 1.0:
		_blend = minf(_blend + delta / BLEND_SECONDS, 1.0)
		global_transform = _blend_from.interpolate_with(global_transform, smoothstep(0.0, 1.0, _blend))
	_shake_about(delta)


func _shake_about(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 2.0)
	h_offset = randf_range(-0.25, 0.25) * _shake * _shake
	v_offset = randf_range(-0.25, 0.25) * _shake * _shake


## On foot with a gun. The line of sight is the one Aiming works with.
func _look_over_shoulder(delta: float) -> void:
	var share := smoothstep(0.0, 1.0, _armed)
	var close := smoothstep(0.0, 1.0, _zoom)
	var look := Basis.from_euler(Vector3(_pitch, yaw, 0.0))
	var eye := _walk_focus.lerp(_walk_focus + Vector3.DOWN * 0.4 + Basis(Vector3.UP, yaw) * Aiming.SHOULDER, share)
	eye = clear_of_walls(_walk_focus, eye)
	var is_scope := target.item == Item.Kind.SNIPER
	var distance := lerpf(foot_distance * lerpf(1.0, 0.72, share), 0.0 if is_scope else ZOOMED_DISTANCE, close)
	global_transform = Transform3D(look, clear_of_walls(eye, eye + look.z * distance))
	_base_fov = lerpf(_base_fov, normal_fov, 1.0 - exp(-follow_speed * delta))
	fov = lerpf(_base_fov, Weapon.ZOOMED_FOV.get(target.item, _base_fov), close)
	if _blend < 1.0:
		_blend = minf(_blend + delta / BLEND_SECONDS, 1.0)
		global_transform = _blend_from.interpolate_with(global_transform, smoothstep(0.0, 1.0, _blend))
	_shake_about(delta)


## Lets go when it is out of play or right on top of the kart.
func _watch(delta: float) -> void:
	var is_there := keeps_watching and watched.visible and not is_armed()
	if is_there:
		_watched_at = watched.get_global_transform_interpolated().origin
		var gap := (_watched_at - _target_point()).slide(Vector3.UP).length()
		# Not back and forth when it is just about there.
		is_there = gap > (WATCH_FROM if _watching > 0.5 else WATCH_FROM + 2.0)
	_watching = move_toward(_watching, 1.0 if is_there else 0.0, delta * 3.0)


## Turns the view over along with a kart on sticky road. On normal road it
## leaves the heading alone.
func _roll_with(kart: Kart, heading: Basis, delta: float) -> Basis:
	if kart.up == Vector3.UP and _up.y > 0.999:
		_up = Vector3.UP
		_forward = -heading.z
		return heading
	var weight := 1.0 - exp(-follow_speed * 1.4 * delta)
	_up = (_up + (kart.up - _up) * weight).normalized()
	_forward = (_forward - (kart.get_global_transform_interpolated().basis.z + _forward) * weight).slide(_up).normalized()
	yaw = atan2(-_forward.x, -_forward.z)
	return Basis.looking_at(_forward, _up)


## With a gun, drivers can look where they shoot.
func _can_look_about() -> bool:
	return target.kart != null and (Weapon.is_gun(target.item) or target.kart.gunner() == target or target.spot > 0)


func _look(turn: Vector2) -> void:
	if target.fists.is_pulling:
		# Back is harder, and to the sides still aims.
		pull = clampf(pull - turn.y * PULL_SPEED, 0.0, 1.0)
		turn = Vector2(turn.x * 0.5, 0.0)
	if Settings.flip_look:
		turn.y = -turn.y
	if target.kart and target.kart.stats.flies:
		yaw = wrapf(yaw + turn.x, -PI, PI)
		_pitch = clampf(_pitch + turn.y, -Kart.STEEPEST, Kart.STEEPEST)
		return
	if _can_look_about() and turn != Vector2.ZERO:
		_since_look = 0.0
		var highest := maxf(target.kart.stats.barrel_up - 0.1, 0.65) if Aiming.is_at_gun(target) else 0.65
		_aside = Vector2(wrapf(_aside.x + turn.x, -PI, PI), clampf(_aside.y + turn.y, -0.5, highest))
	if target.kart == null:
		yaw = wrapf(yaw + turn.x, -PI, PI)
		_pitch = clampf(_pitch + turn.y, -1.4 if is_first_person() else -1.2, 1.1 if is_armed() or is_first_person() else 0.6)


func _target_point() -> Vector3:
	if target.kart:
		return target.kart.get_global_transform_interpolated().origin + _up * 0.4
	return target.torso.get_global_transform_interpolated().origin + Vector3.UP * 0.4


func clear_of_walls(from: Vector3, to: Vector3) -> Vector3:
	# With some room around it, or the view cuts into the ground.
	var ball := SphereShape3D.new()
	ball.radius = 0.25
	var path := PhysicsShapeQueryParameters3D.new()
	path.shape = ball
	path.transform.origin = from
	path.motion = to - from
	path.collision_mask = Dummy.WORLD
	var space := get_world_3d().direct_space_state
	var share := space.cast_motion(path)[0]
	# Not under water either. What boats float on is a bit below what you see.
	path.collision_mask = Dummy.WATER
	path.transform.origin.y -= SEA_ABOVE
	var dry := space.cast_motion(path)[0]
	if dry == 0.0:
		# Looked at from right above it, by someone who swims.
		return from + Vector3(path.motion.x, maxf(path.motion.y, 0.0), path.motion.z) * share
	return from + path.motion * minf(share, dry)

class_name PoolTable
extends Node3D
## A game of pool. Stand by the table with a cue, look where the white ball
## should go, hold to take a swing at it and let go. The balls roll on the host's
## PC and are only shown on the others.

const LENGTH := 3.8
const WIDTH := 2.0
const RADIUS := 0.075
const POCKET := 0.15
const POCKET_DEPTH := 0.22
const FELT := 0.88
const COLORS: Array[Color] = [
	Color(0.96, 0.95, 0.9), Color(1.0, 0.8, 0.1), Color(0.1, 0.3, 0.9), Color(0.9, 0.12, 0.1), Color(0.05, 0.05, 0.06),
	Color(0.5, 0.15, 0.7), Color(1.0, 0.45, 0.05), Color(0.05, 0.55, 0.25), Color(0.55, 0.08, 0.12), Color(0.95, 0.5, 0.7), Color(0.2, 0.75, 0.8),
]
const WHITE := 0
const BLACK := 4
const SUNK := Vector2(99, 99)
const HEAD_SPOT := Vector2(-LENGTH / 4.0, 0)
const SLOWS := 0.42
const DRAG := 0.3
const STEPS := 4
const BALL_BOUNCE := 0.95
const EDGE_BOUNCE := 0.78
const SHOT_SPEED := Vector2(1.2, 6.8)
## How close to the table a player must be.
const STAND_BACK := 1.3
const SECONDS_BETWEEN_UPDATES := 0.05
const RACK_SECONDS := 3.0
const PAY := 5
const CLEAR_PAY := 25
const SCRATCH_COSTS := 5

var _places: Array[Vector2] = []
var _speeds: Array[Vector2] = []
var _balls: Array[MeshInstance3D] = []
## How fast each ball is falling into a pocket.
var _falls: Array[float] = []
var _was_winding := {}
var _is_moving := false
var _until_update := 0.0
var _until_rack := 0.0
## Host only: who shot last.
var _shooter: Dummy
## Balls sunk by each player's slot.
var _scores := {}

var _line := MeshInstance3D.new()
var _ghost := MeshInstance3D.new()
var _click := AudioStreamPlayer3D.new()

@onready var _level: BreakRoom = owner
@onready var _board: Label3D = $Board/Scores


func _ready() -> void:
	for color in COLORS:
		var ball := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = RADIUS
		shape.height = RADIUS * 2.0
		shape.radial_segments = 14
		shape.rings = 7
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.12
		shape.material = paint
		ball.mesh = shape
		ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(ball)
		_balls.append(ball)
		_places.append(Vector2.ZERO)
		_speeds.append(Vector2.ZERO)
		_falls.append(0.0)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1, 1, 1, 0.55)
	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.018, 0.004, 1.0)
	_line.mesh = stripe
	var ring := TorusMesh.new()
	ring.inner_radius = RADIUS - 0.012
	ring.outer_radius = RADIUS + 0.006
	ring.rings = 16
	ring.ring_segments = 4
	_ghost.mesh = ring
	for mark: MeshInstance3D in [_line, _ghost]:
		mark.material_override = glow
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mark)
	_click.stream = preload("res://sounds/pool.wav")
	_click.max_polyphony = 5
	_click.unit_size = 5.0
	add_child(_click)
	rack()


## Puts all the balls back.
func rack() -> void:
	_speeds.fill(Vector2.ZERO)
	_places[WHITE] = HEAD_SPOT
	var next := 1
	for row in 4:
		for i in row + 1:
			_places[next] = Vector2(LENGTH / 5.0 + row * RADIUS * 1.76, (i - row / 2.0) * RADIUS * 2.03)
			next += 1
	_until_rack = 0.0


func is_still() -> bool:
	return not _is_moving and _until_rack <= 0.0


func white_place() -> Vector3:
	return _to_world(_places[WHITE])


## Where the coloured ones still on the table are.
func balls_left() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i in range(1, _places.size()):
		if _places[i] != SUNK:
			found.append(_to_world(_places[i]))
	return found


func _to_world(place: Vector2) -> Vector3:
	return to_global(Vector3(place.x, FELT + RADIUS, place.y))


func _to_table(way: Vector3) -> Vector2:
	var local := global_basis.inverse() * way
	return Vector2(local.x, local.z).normalized()


## Whether this one could take a shot now: a cue in hand, beside the table and
## facing it.
func can_shoot(dummy: Dummy) -> bool:
	if dummy.item != Item.Kind.CUE or dummy.state != Dummy.State.ON_FOOT or not is_still():
		return false
	var local := to_local(dummy.global_position)
	var gap := Vector2(maxf(absf(local.x) - LENGTH / 2.0, 0.0), maxf(absf(local.z) - WIDTH / 2.0, 0.0)).length()
	return gap < STAND_BACK and absf(local.y) < 1.2 and _to_table(dummy.aim).dot(-Vector2(local.x, local.z).normalized()) > 0.05


func _physics_process(delta: float) -> void:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.item != Item.Kind.CUE:
			if dummy.pool_ball.is_finite():
				dummy.pool_ball = Vector3.INF
			continue
		var is_winding := dummy.fists.mode == Fists.Mode.WINDING
		var can := can_shoot(dummy)
		if multiplayer.is_server() and can and _was_winding.get(dummy, false) and dummy.fists.mode == Fists.Mode.SWINGING:
			shoot(dummy, _to_table(dummy.aim), dummy.fists.charge)
			can = false
		_was_winding[dummy] = is_winding
		dummy.pool_ball = white_place() if can else Vector3.INF
	if not multiplayer.is_server():
		return
	if _until_rack > 0.0:
		_until_rack -= delta
		if _until_rack <= 0.0:
			rack()
			_tell(_show, [_packed()])
	_feel_bodies()
	if _is_moving:
		for i in STEPS:
			_roll(delta / STEPS)
		_is_moving = _speeds.any(func(speed: Vector2) -> bool: return speed != Vector2.ZERO)
		_until_update -= delta
		if not _is_moving:
			_come_to_rest()
		elif _until_update <= 0.0:
			_until_update = SECONDS_BETWEEN_UPDATES
			_send(_show_rolling, [_packed()])


func shoot(dummy: Dummy, way: Vector2, charge: float) -> void:
	_shooter = dummy
	_speeds[WHITE] = way * lerpf(SHOT_SPEED.x, SHOT_SPEED.y, charge)
	_is_moving = true
	_tell(_knock, [_places[WHITE], 0.5 + 0.5 * charge])


func _roll(delta: float) -> void:
	for i in _places.size():
		if _speeds[i] == Vector2.ZERO:
			continue
		var speed := _speeds[i].length()
		var slower := maxf(speed - (SLOWS + DRAG * speed) * delta, 0.0)
		_speeds[i] = _speeds[i] * slower / speed if slower > 0.02 else Vector2.ZERO
		_places[i] += _speeds[i] * delta
		if _is_over_pocket(_places[i]):
			_sink(i)
			continue
		for axis: int in 2:
			var most := (LENGTH if axis == 0 else WIDTH) / 2.0 - RADIUS
			if absf(_places[i][axis]) > most:
				_places[i][axis] = signf(_places[i][axis]) * most
				_speeds[i][axis] *= -EDGE_BOUNCE
	for i in _places.size():
		for j in range(i + 1, _places.size()):
			if _places[i] == SUNK or _places[j] == SUNK:
				continue
			var gap := _places[j] - _places[i]
			var near := gap.length()
			if near >= RADIUS * 2.0 or near == 0.0:
				continue
			var way := gap / near
			_places[i] -= way * (RADIUS - near / 2.0)
			_places[j] += way * (RADIUS - near / 2.0)
			var closing := (_speeds[i] - _speeds[j]).dot(way)
			if closing > 0.0:
				var push := way * closing * (1.0 + BALL_BOUNCE) / 2.0
				_speeds[i] -= push
				_speeds[j] += push
				if closing > 0.25:
					_tell(_knock, [_places[i], clampf(closing / 4.0, 0.1, 1.0)])


func _is_over_pocket(place: Vector2) -> bool:
	return place.distance_to(_pocket_near(place)) < POCKET


func _pocket_near(place: Vector2) -> Vector2:
	var x := roundf(clampf(place.x / (LENGTH / 2.0), -1.0, 1.0))
	return Vector2(x * LENGTH, (-1.0 if place.y < 0.0 else 1.0) * (WIDTH + (0.1 if x == 0.0 else 0.0))) / 2.0


func _sink(ball: int) -> void:
	var at := _to_world(_places[ball])
	_speeds[ball] = Vector2.ZERO
	_places[ball] = SUNK
	var has_shooter := is_instance_valid(_shooter)
	if ball == WHITE:
		_level.items.happen(Items.Event.SCRATCH, at)
		if has_shooter:
			_level.coins.reward(_shooter, -SCRATCH_COSTS)
		return
	var is_last := range(1, _places.size()).all(func(i: int) -> bool: return _places[i] == SUNK)
	if ball == BLACK and not is_last:
		_level.items.happen(Items.Event.TOO_SOON, at)
		_until_rack = RACK_SECONDS
		return
	_level.items.happen(Items.Event.POT, at)
	if has_shooter:
		_level.coins.reward(_shooter, PAY + (CLEAR_PAY if is_last else 0))
		var slot := _slot_of(_shooter)
		_scores[slot] = _scores.get(slot, 0) + 1
		_tell(_show_scores, [_scores])
	if is_last:
		_until_rack = RACK_SECONDS


func _slot_of(dummy: Dummy) -> int:
	if _level.sync:
		for id: int in _level.sync.players:
			if _level.sync.players[id].dummy == dummy:
				return _level.sync.players[id].slot
	return 0


func _come_to_rest() -> void:
	if _places[WHITE] == SUNK:
		var spot := HEAD_SPOT
		while range(1, _places.size()).any(func(i: int) -> bool: return _places[i].distance_to(spot) < RADIUS * 2.1):
			spot.x -= RADIUS
		_places[WHITE] = spot
	_tell(_show, [_packed()])


## Anyone thrown across the table takes the balls with them.
func _feel_bodies() -> void:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.state != Dummy.State.LIMP:
			continue
		var local := to_local(dummy.torso.global_position)
		if absf(local.x) > LENGTH / 2.0 or absf(local.z) > WIDTH / 2.0 or local.y < FELT or local.y > FELT + 0.45:
			continue
		var speed := global_basis.inverse() * dummy.torso.linear_velocity
		for i in _places.size():
			var gap := _places[i] - Vector2(local.x, local.z)
			if _places[i] != SUNK and gap.length() < 0.34:
				_speeds[i] = (gap.normalized() * 0.8 + Vector2(speed.x, speed.z) * 0.6).limit_length(SHOT_SPEED.y)
				_is_moving = true


#region Shown to everyone

func _packed() -> PackedVector2Array:
	return PackedVector2Array(_places)


func _tell(what: Callable, about: Array) -> void:
	what.callv(about)
	_send(what, about)


func _send(what: Callable, about: Array) -> void:
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				rpc_id.callv([id, what.get_method()] + about)


## Host only: someone has just come in.
func show_to(id: int) -> void:
	_show.rpc_id(id, _packed())
	_show_scores.rpc_id(id, _scores)


@rpc("authority", "reliable")
func _show(places: PackedVector2Array) -> void:
	_places.assign(places)
	if not multiplayer.is_server():
		_is_moving = false


@rpc("authority", "unreliable_ordered")
func _show_rolling(places: PackedVector2Array) -> void:
	_places.assign(places)
	_is_moving = true


@rpc("authority", "unreliable")
func _knock(at: Vector2, how_hard: float) -> void:
	_click.global_position = _to_world(at)
	_click.volume_db = linear_to_db(how_hard) - 2.0
	_click.pitch_scale = randf_range(0.94, 1.08)
	_click.play()


@rpc("authority", "reliable")
func _show_scores(scores: Dictionary) -> void:
	_scores = scores
	var lines: Array[String] = []
	for slot: int in scores:
		lines.append("%s:  %d" % [Online.name_of(slot), scores[slot]])
	_board.text = "\n".join(lines)


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-(60.0 if multiplayer.is_server() else 25.0) * delta)
	for i in _balls.size():
		var ball := _balls[i]
		if _places[i] == SUNK:
			if ball.visible:
				_drop(i, delta)
			continue
		if not ball.visible:
			ball.position = Vector3(_places[i].x, FELT + RADIUS, _places[i].y)
			ball.show()
		_falls[i] = 0.0
		var goal := Vector3(_places[i].x, FELT + RADIUS, _places[i].y)
		var step := (goal - ball.position) * weight
		if step.length() > 0.5:
			step = goal - ball.position
		ball.position += step
	_show_aim()


## Over the edge and down the hole.
func _drop(which: int, delta: float) -> void:
	var ball := _balls[which]
	var pocket := _pocket_near(Vector2(ball.position.x, ball.position.z))
	var weight := 1.0 - exp(-9.0 * delta)
	ball.position.x = lerpf(ball.position.x, pocket.x, weight)
	ball.position.z = lerpf(ball.position.z, pocket.y, weight)
	_falls[which] += 5.0 * delta
	ball.position.y -= _falls[which] * delta
	if ball.position.y < FELT - POCKET_DEPTH + RADIUS:
		ball.hide()


## Where the white ball would go, for whoever is about to hit it.
func _show_aim() -> void:
	var me := _level.player
	var is_aiming := me != null and me.pool_ball.is_finite()
	_line.visible = is_aiming
	_ghost.visible = is_aiming
	if not is_aiming:
		return
	var from := _places[WHITE]
	var way := _to_table(me.aim)
	var far := INF
	for axis: int in 2:
		var most := (LENGTH if axis == 0 else WIDTH) / 2.0 - RADIUS
		if absf(way[axis]) > 0.001:
			far = minf(far, (most * signf(way[axis]) - from[axis]) / way[axis])
	for i in range(1, _places.size()):
		var gap := _places[i] - from
		var along := gap.dot(way)
		var aside := absf(gap.cross(way))
		if _places[i] != SUNK and along > 0.0 and aside < RADIUS * 2.0:
			far = minf(far, along - sqrt(4.0 * RADIUS * RADIUS - aside * aside))
	far = maxf(far, 0.02)
	var end := from + way * far
	_ghost.position = Vector3(end.x, FELT + 0.012, end.y)
	var middle := from + way * far / 2.0
	_line.position = Vector3(middle.x, FELT + 0.01, middle.y)
	_line.rotation.y = atan2(way.x, way.y)
	_line.scale = Vector3(1, 1, far)

#endregion

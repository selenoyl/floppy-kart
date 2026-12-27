class_name PoolTable
extends Node3D
## A game of pool. Stand by the table with a cue, look where the white ball
## should go, click to get in position, drag back and let go. With two or more playing,
## the first ball sunk decides who has solids and who has stripes, and the black
## one comes last. The balls roll on the host's PC and are only shown on the
## others.

enum Group { SOLIDS, STRIPES }

const LENGTH := 3.8
const WIDTH := 2.0
const RADIUS := 0.075
const POCKET := 0.15
const POCKET_DEPTH := 0.22
const FELT := 0.88
const COLORS: Array[Color] = [
	Color(1.0, 0.74, 0.05), Color(0.06, 0.2, 0.8), Color(0.85, 0.07, 0.06), Color(0.34, 0.1, 0.55),
	Color(1.0, 0.36, 0.03), Color(0.03, 0.42, 0.18), Color(0.42, 0.05, 0.09), Color(0.03, 0.03, 0.035),
]
const COUNT := 16
const WHITE := 0
const BLACK := 8
## From the front of the triangle to the back.
const RACK: Array[int] = [1, 9, 2, 10, 8, 3, 4, 11, 12, 5, 13, 6, 14, 15, 7]
const ROWS := 5
const GROUP_NAMES: Array[String] = ["solids", "stripes"]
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
## A bit further is fine for those who are playing already, so that nothing
## flickers on the edge. A shot that has begun is only called off by leaving.
const STEP_BACK := 0.4
const WALKED_OFF := 2.6
## Those taking a shot stand this far from the edge, with the cue in line.
const STANCE := 0.62
const STANCE_ASIDE := 0.27
## They walk around the table to get there, not through it.
const MOST_AROUND := 0.4
## Room for the names on the board, and how big they are if they fit.
const BOARD_SIZE := Vector2(2.4, 0.95)
const BOARD_PIXEL := 0.006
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
## Who has had a shot since the balls were racked, and which ones they are after.
var _playing := {}
var _groups := {}

var _line := MeshInstance3D.new()
var _ghost := MeshInstance3D.new()
## Red over the wrong ball.
var _mark := StandardMaterial3D.new()
var _click := AudioStreamPlayer3D.new()

@onready var _level: BreakRoom = owner
@onready var _board: Label3D = $Board/Scores


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _ready() -> void:
	for i in COUNT:
		var ball := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = RADIUS
		shape.height = RADIUS * 2.0
		shape.radial_segments = 18
		shape.rings = 9
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://breakroom/ball.gdshader")
		paint.set_shader_parameter("number", i)
		paint.set_shader_parameter("numbers", preload("res://breakroom/numbers.png"))
		if i != WHITE:
			paint.set_shader_parameter("color", COLORS[(i - 1) % COLORS.size()])
		shape.material = paint
		ball.mesh = shape
		ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(ball)
		_balls.append(ball)
		_places.append(Vector2.ZERO)
		_speeds.append(Vector2.ZERO)
		_falls.append(0.0)
	_mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
		mark.material_override = _mark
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
	_playing.clear()
	_groups.clear()
	var next := 0
	for row in ROWS:
		for i in row + 1:
			_places[RACK[next]] = Vector2(LENGTH / 6.0 + row * RADIUS * 1.76, (i - row / 2.0) * RADIUS * 2.03)
			next += 1
	_until_rack = 0.0
	# Numbers up, every which way.
	for ball in _balls:
		ball.basis = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.BACK, randf_range(0.9, 1.9))


func is_still() -> bool:
	return not _is_moving and _until_rack <= 0.0


func white_place() -> Vector3:
	return _to_world(_places[WHITE])


## Where the ones to aim for are. The black one comes last.
func balls_left() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i in _still_to_sink():
		found.append(_to_world(_places[i]))
	if found.is_empty() and _places[BLACK] != SUNK:
		found.append(_to_world(_places[BLACK]))
	return found


## The balls a player must sink before the black one.
func _still_to_sink(slot := -1) -> Array:
	return range(1, COUNT).filter(func(i: int) -> bool: return i != BLACK and _places[i] != SUNK and _is_for(slot, i))


## Without groups, they are for everyone.
func _is_for(slot: int, ball: int) -> bool:
	return slot not in _groups or _groups[slot] == (Group.SOLIDS if ball < BLACK else Group.STRIPES)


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
	if is_shooting(dummy):
		return dummy.ball_belongs_to == self and gap < WALKED_OFF
	var is_playing := dummy.ball_belongs_to == self
	var facing := _to_table(dummy.aim).dot(-Vector2(local.x, local.z).normalized())
	return absf(local.y) < 1.2 and gap < STAND_BACK + (STEP_BACK if is_playing else 0.0) and facing > (-0.2 if is_playing else 0.05)


## Whether this one is drawing the cue back for a shot.
static func is_shooting(dummy: Dummy) -> bool:
	return dummy.pool_ball.is_finite() and dummy.fists.mode == Fists.Mode.WINDING


func _physics_process(delta: float) -> void:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.item != Item.Kind.CUE:
			dummy.stand_at_ball(self, Vector3.INF)
			continue
		var is_winding := dummy.fists.mode == Fists.Mode.WINDING
		var can := can_shoot(dummy)
		if multiplayer.is_server() and can and _was_winding.get(dummy, false) and dummy.fists.mode == Fists.Mode.SWINGING:
			shoot(dummy, _to_table(dummy.aim), dummy.fists.charge)
			can = false
		_was_winding[dummy] = is_winding
		dummy.stand_at_ball(self, white_place() if can else Vector3.INF)
		if can and is_winding and not dummy.is_puppet:
			dummy.shot_spot = _stance_for(dummy)
	if not multiplayer.is_server():
		return
	if _until_rack > 0.0:
		_until_rack -= delta
		if _until_rack <= 0.0:
			rack()
			_tell(_show, [_packed()])
			_tell(_show_scores, [_scores, _groups])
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


## Behind the ball, or on the way around to there.
func _stance_for(dummy: Dummy) -> Vector3:
	var ball := _places[WHITE]
	var local := to_local(dummy.global_position)
	var now := (Vector2(local.x, local.z) - ball).angle()
	var way := _to_table(dummy.aim)
	var behind := Vector2.from_angle(rotate_toward(now, (-way).angle(), MOST_AROUND))
	var far := INF
	for axis: int in 2:
		var edge := (LENGTH if axis == 0 else WIDTH) / 2.0 + STANCE
		if absf(behind[axis]) > 0.001:
			far = minf(far, (edge * signf(behind[axis]) - ball[axis]) / behind[axis])
	var spot := ball + behind * far + behind.rotated(PI / 2.0) * STANCE_ASIDE
	return to_global(Vector3(spot.x, local.y, spot.y))


func shoot(dummy: Dummy, way: Vector2, charge: float) -> void:
	_shooter = dummy
	_playing[_slot_of(dummy)] = true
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
			if _places[i] == SUNK or _places[j] == SUNK or _speeds[i] == Vector2.ZERO and _speeds[j] == Vector2.ZERO:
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


func _credit(what: String) -> void:
	if _level.feats:
		_level.feats.credit(_shooter, what)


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
	var slot := _slot_of(_shooter) if has_shooter else -1
	if ball == BLACK:
		var is_won := _still_to_sink(slot).is_empty()
		_level.items.happen(Items.Event.POT if is_won else Items.Event.TOO_SOON, at)
		if is_won and has_shooter:
			_level.coins.reward(_shooter, CLEAR_PAY)
			_credit("pool_wins")
		_until_rack = RACK_SECONDS
		return
	_level.items.happen(Items.Event.POT, at)
	if has_shooter:
		_pick_group(slot, ball)
		if _is_for(slot, ball):
			_level.coins.reward(_shooter, PAY)
			_credit("balls_sunk")
			_scores[slot] = _scores.get(slot, 0) + 1
	_tell(_show_scores, [_scores, _groups])


## The first one sunk settles it. Anyone who joins later helps the smaller side.
func _pick_group(slot: int, ball: int) -> void:
	if _playing.size() < 2 or slot in _groups:
		return
	if _groups.is_empty():
		_groups[slot] = Group.SOLIDS if ball < BLACK else Group.STRIPES
	for other: int in _playing:
		if other not in _groups:
			var solids := _groups.values().count(Group.SOLIDS)
			_groups[other] = Group.STRIPES if solids * 2 > _groups.size() else Group.SOLIDS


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
	_show_scores.rpc_id(id, _scores, _groups)


@rpc("authority", "reliable")
func _show(places: PackedVector2Array) -> void:
	_places.assign(places)
	if not multiplayer.is_server():
		_is_moving = false
	_write_board()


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
func _show_scores(scores: Dictionary, groups: Dictionary) -> void:
	_scores = scores
	_groups = groups
	_write_board()


func _write_board() -> void:
	if _board == null:
		return
	var lines: Array[String] = []
	for slot: int in _scores.merged(_groups):
		var line := "%s:  %d" % [Online.name_of(slot), _scores.get(slot, 0)]
		if slot in _groups:
			var left := _still_to_sink(slot).size()
			line += "   (%s, %s)" % [GROUP_NAMES[_groups[slot]], "%d left" % left if left else "now the 8"]
		lines.append(line)
	_board.text = "\n".join(lines)
	var font := _board.font if _board.font else ThemeDB.fallback_font
	var wide := font.get_multiline_string_size(_board.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _board.font_size)
	_board.pixel_size = minf(BOARD_PIXEL, minf(BOARD_SIZE.x / maxf(wide.x, 1.0), BOARD_SIZE.y / maxf(wide.y, 1.0)))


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
		if step.length_squared() > 1e-8:
			ball.basis = (Basis(Vector3.UP.cross(step).normalized(), step.length() / RADIUS) * ball.basis).orthonormalized()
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
	var is_aiming := me != null and me.ball_belongs_to == self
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
	var is_wrong := false
	var slot := _slot_of(me)
	for i in range(1, _places.size()):
		var gap := _places[i] - from
		var along := gap.dot(way)
		var aside := absf(gap.cross(way))
		if _places[i] != SUNK and along > 0.0 and aside < RADIUS * 2.0:
			var touch := along - sqrt(4.0 * RADIUS * RADIUS - aside * aside)
			if touch < far:
				far = touch
				is_wrong = not _is_for(slot, i) if i != BLACK else not _still_to_sink(slot).is_empty()
	_mark.albedo_color = Color(1.0, 0.3, 0.2, 0.7) if is_wrong else Color(1, 1, 1, 0.55)
	far = maxf(far, 0.02)
	var end := from + way * far
	_ghost.position = Vector3(end.x, FELT + 0.012, end.y)
	var middle := from + way * far / 2.0
	_line.position = Vector3(middle.x, FELT + 0.01, middle.y)
	_line.rotation.y = atan2(way.x, way.y)
	_line.scale = Vector3(1, 1, far)

#endregion

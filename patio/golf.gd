class_name Golf
extends Node3D
## Mini golf behind the Break Room. Everybody with a club in hand has a ball of
## their own. Stand by it, look where it should go, hold to swing and let go. As
## with pool, the balls roll on the host's PC and are only shown on the others.

## Balls sinking and splashing stay that way for a moment.
enum Lie { ON_TEE, ON_FELT, IN_CUP, IN_WATER }

const SHOT_SPEED := Vector2(0.7, 11.5)
## Small shots are easier to get right than they would be otherwise.
const SHOT_CURVE := 1.35
## A swing harder than this lifts the ball off the ground, up to this fast.
const LIFTS_FROM := 0.62
const MOST_LIFT := 3.1
const STEPS := 4
const BALL_BOUNCE := 0.9
const HANDS_OFF := 14.0
## How close to the ball a player must be, a bit more once they are, and even
## more in the middle of a swing. See PoolTable.
const REACH := 1.5
const STEP_BACK := 0.35
const WALKED_OFF := 2.4
## Where golfers stand, beside the ball.
const STANCE := 0.62
## Nobody steps off the bridge for a better swing.
const DEEPEST_STANCE := 0.2
const SUNK_SECONDS := 1.3
const SPLASH_SECONDS := 1.0
const SECONDS_BETWEEN_UPDATES := 0.05
const PAY := 5
const PAR_PAY := 10
const ACE_PAY := 40
const ROUND_PAY := 25
## Balls of the regulars come after those of the players.
const FIRST_GOLFER := 100
const GOLFER_NAMES: Array[String] = ["Chip", "Bunker", "Mulligan"]
const GOLFER_COLORS: Array[Color] = [Color(0.98, 0.98, 0.95), Color(1.0, 0.62, 0.75), Color(0.72, 0.9, 0.3)]
const MOST_BALLS := 32
const HOLES := 12
const DOTS := 14
const DOT_GAP := 0.24
const BOARD_ROWS := 12
const BOARD_SIZE := Vector2(6.1, 2.2)
const COLUMNS := HOLES + 2
## Lower than this is under the ground, and lower still is no height at all.
const NO_HEIGHT := -9.0

class Ball extends GolfHole.Roll:
	var key := 0
	var dummy: Dummy
	var hole := 0
	var lie := Lie.ON_TEE
	## Where it lay before the last stroke.
	var before := Vector2.ZERO
	var strokes := 0
	## Strokes for each hole of this round, 0 where there are none yet.
	var card := PackedByteArray()
	## Until it is somewhere it can be hit again.
	var waits := 0.0
	var rolled := 0.0
	## Only for show.
	var shown := Vector3.INF
	var drop := 0.0

	func _init() -> void:
		card.resize(HOLES)

	func has_done_any() -> bool:
		return card.count(0) < card.size()

	func is_still() -> bool:
		return speed == Vector2.ZERO and waits <= 0.0

var holes: Array[GolfHole] = []
var balls := {}
## Runs the windmill, the same for everyone.
var clock := 0.0

var _was_winding := {}
var _until_update := 0.0
var _until_look := 0.0
var _blades: Node3D
## Every toy kart that drives, as its view, its body, its hole and what it does.
var _toys := []
var _batch := MultiMesh.new()
var _dots := MultiMesh.new()
var _dots_view := MultiMeshInstance3D.new()
var _columns: Array[Label3D] = []
var _click := AudioStreamPlayer3D.new()

@onready var _level: BreakRoom = get_parent().get_parent()


func _ready() -> void:
	for i in GolfHole.ALL.size():
		holes.append(GolfHole.new(i))
	_blades = GolfCourse.build(self, holes)
	_blades.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_toys = GolfCourse.build_toys(self, holes)
	var shape := SphereMesh.new()
	shape.radius = GolfHole.RADIUS
	shape.height = GolfHole.RADIUS * 2.0
	shape.radial_segments = 14
	shape.rings = 7
	shape.material = ball_paint()
	_fill_batch(_batch, shape, MOST_BALLS)
	var view := MultiMeshInstance3D.new()
	view.multimesh = _batch
	view.custom_aabb = AABB(Vector3(-14, -1, 20), Vector3(38, 4, 38))
	add_child(view)
	var dot := PlaneMesh.new()
	dot.size = Vector2(0.05, 0.11)
	var chalk := StandardMaterial3D.new()
	chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chalk.vertex_color_use_as_albedo = true
	dot.material = chalk
	_fill_batch(_dots, dot, DOTS)
	_dots_view.multimesh = _dots
	_dots_view.custom_aabb = view.custom_aabb
	_dots_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dots_view)
	for own: Node3D in [view, _dots_view]:
		own.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_click.stream = preload("res://sounds/pool.wav")
	_click.max_polyphony = 5
	_click.unit_size = 5.0
	add_child(_click)
	_make_board()


static func ball_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.35
	return paint


func _fill_batch(batch: MultiMesh, shape: Mesh, count: int) -> void:
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = count
	batch.visible_instance_count = 0


func ball_of(dummy: Dummy) -> Ball:
	for ball: Ball in balls.values():
		if ball.dummy == dummy:
			return ball
	return null


func world_place(ball: Ball) -> Vector3:
	var ground := ball.high if ball.flies else holes[ball.hole].height(ball.place)
	return Vector3(ball.place.x, ground + GolfCourse.FELT + GolfHole.RADIUS, ball.place.y)


static func speed_of(charge: float) -> float:
	return lerpf(SHOT_SPEED.x, SHOT_SPEED.y, pow(charge, SHOT_CURVE))


static func lift_of(charge: float) -> float:
	return MOST_LIFT * maxf(charge - LIFTS_FROM, 0.0) / (1.0 - LIFTS_FROM)


static func _flat(way: Vector3) -> Vector2:
	return Vector2(way.x, way.z).normalized()


## Which way this one is about to putt. Others' eyes aren't known on every PC,
## but golfers stand with their left side to the hole.
func _way_of(dummy: Dummy) -> Vector2:
	return _flat(-dummy.global_basis.x) if dummy.is_puppet else _flat(dummy.aim)


## Whether this one could putt now: a club in hand, by their own ball and facing
## it.
func can_putt(dummy: Dummy, ball: Ball) -> bool:
	if dummy.item != Item.Kind.CLUB or dummy.state != Dummy.State.ON_FOOT or ball == null or not ball.is_still():
		return false
	var gap := ball.place - Vector2(dummy.global_position.x, dummy.global_position.z)
	if absf(dummy.global_position.y - holes[ball.hole].height(ball.place)) > 1.2:
		return false
	if PoolTable.is_shooting(dummy):
		return dummy.ball_belongs_to == self and gap.length() < WALKED_OFF
	var is_there := dummy.ball_belongs_to == self
	if dummy.fists.mode != Fists.Mode.IDLE and not is_there:
		# That swing is for somebody.
		return false
	var facing := _way_of(dummy).dot(gap.normalized()) if not dummy.is_puppet else 1.0
	return gap.length() < REACH + (STEP_BACK if is_there else 0.0) and (facing > (-0.2 if is_there else 0.05) or gap.length() < STANCE * 1.3)


func _physics_process(delta: float) -> void:
	clock += delta
	for toy: Array in _toys:
		toy[1].position = _toy_spot(toy, clock)
	if _level.is_show:
		return
	if multiplayer.is_server():
		_hand_out_balls()
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var ball := ball_of(dummy)
		if dummy.item != Item.Kind.CLUB:
			dummy.stand_at_ball(self, Vector3.INF)
			dummy.stance = 0.0
			continue
		var is_winding := dummy.fists.mode == Fists.Mode.WINDING
		var can := can_putt(dummy, ball)
		if multiplayer.is_server() and can and _was_winding.get(dummy, false) and dummy.fists.mode == Fists.Mode.SWINGING:
			putt(ball, _flat(dummy.aim), dummy.fists.charge)
			can = false
		_was_winding[dummy] = is_winding
		dummy.stand_at_ball(self, world_place(ball) if can else Vector3.INF)
		var is_putting := can and is_winding
		# Also while the club still swings.
		dummy.stance = PI / 2.0 if is_putting or dummy.fists.is_putt and dummy.fists.mode == Fists.Mode.SWINGING else 0.0
		if is_putting and not dummy.is_puppet:
			dummy.shot_spot = _stance_for(dummy, ball)
	if not multiplayer.is_server():
		return
	_feel_bodies()
	var rolling: Array[Ball] = []
	for ball: Ball in balls.values():
		if ball.waits > 0.0:
			ball.waits -= delta
			if ball.waits <= 0.0:
				_put_back(ball)
		elif ball.speed != Vector2.ZERO:
			rolling.append(ball)
		elif ball.lie == Lie.ON_FELT and holes[ball.hole].nudge(ball, clock):
			ball.rolled = 0.0
			rolling.append(ball)
	for i in STEPS:
		for ball in rolling:
			if ball.waits <= 0.0 and ball.speed != Vector2.ZERO:
				_roll(ball, delta / STEPS)
	_until_update -= delta
	if rolling and _until_update <= 0.0:
		_until_update = SECONDS_BETWEEN_UPDATES
		_send(_show_rolling, [clock, PackedByteArray(rolling.map(func(ball: Ball) -> int: return ball.key)), PackedVector2Array(rolling.map(func(ball: Ball) -> Vector2: return ball.place)), PackedFloat32Array(rolling.map(func(ball: Ball) -> float: return ball.high if ball.flies else NO_HEIGHT))])


## Where the ball can be hit from.
func _stance_for(dummy: Dummy, ball: Ball) -> Vector3:
	var way := _flat(dummy.aim)
	# Facing the ball, with the left side towards the hole.
	var spot := ball.place - way.rotated(PI / 2.0) * STANCE
	var gap := Vector3(spot.x - dummy.global_position.x, 0.0, spot.y - dummy.global_position.z)
	var next := dummy.global_position + gap.limit_length(0.2)
	var below := PhysicsRayQueryParameters3D.create(next + Vector3.UP * 0.4, next + Vector3.DOWN * DEEPEST_STANCE, Dummy.WORLD)
	return dummy.global_position + gap if get_world_3d().direct_space_state.intersect_ray(below) else dummy.global_position


#region The game itself, on the host

## Anyone who comes out with a club gets a ball, and takes it with them when
## they leave the game.
func _hand_out_balls() -> void:
	for key: int in balls.keys():
		if not is_instance_valid(balls[key].dummy) or balls[key].dummy.is_queued_for_deletion() or key < FIRST_GOLFER and _dummy_for(key) != balls[key].dummy:
			_tell(_take_away, [key])
	for key in _players():
		var dummy: Dummy = _players()[key]
		if key not in balls and dummy.item == Item.Kind.CLUB and Patio.is_outside(dummy.global_position):
			_start(key, 0)


## Those who play, by the number of their ball.
func _players() -> Dictionary:
	var found := {}
	if _level.sync == null:
		found[0] = _level.player
	else:
		for id: int in _level.sync.people():
			found[_level.sync.players[id].slot] = _level.sync.players[id].dummy
	return found


func _dummy_for(key: int) -> Dummy:
	if key < FIRST_GOLFER:
		return _players().get(key)
	return _level.golfers[key - FIRST_GOLFER] if key - FIRST_GOLFER < _level.golfers.size() else null


## Host only: a new ball by the tee of this hole.
func _start(key: int, hole: int) -> Ball:
	var ball := Ball.new()
	ball.key = key
	ball.dummy = _dummy_for(key)
	balls[key] = ball
	_tee_up(ball, hole)
	_share(ball)
	return ball


## Host only: one of the regulars starts playing here.
func join(golfer: int, hole: int) -> Ball:
	return _start(FIRST_GOLFER + golfer, hole)


func _tee_up(ball: Ball, hole: int) -> void:
	ball.hole = hole
	ball.lie = Lie.ON_TEE
	ball.strokes = 0
	ball.speed = Vector2.ZERO
	ball.set_off(ball.place, Vector2.ZERO)
	ball.place = holes[hole].tee_spot(ball.key % FIRST_GOLFER + (20 if ball.key >= FIRST_GOLFER else 0))
	ball.before = ball.place


func putt(ball: Ball, way: Vector2, charge: float) -> void:
	if ball.lie == Lie.ON_TEE and ball.card[ball.hole]:
		# Here again, so this is another round.
		ball.card.fill(0)
	ball.before = ball.place
	ball.lie = Lie.ON_FELT
	ball.strokes += 1
	ball.rolled = 0.0
	ball.set_off(ball.place, way * speed_of(charge), lift_of(charge), holes[ball.hole].height(ball.place))
	_share(ball)
	_tell(_knock, [world_place(ball), 0.45 + 0.5 * charge])


func _roll(ball: Ball, delta: float) -> void:
	ball.rolled += delta
	ball.knock = 0.0
	var fate := holes[ball.hole].roll(ball, delta, clock)
	if ball.knock > 0.4:
		_tell(_knock, [world_place(ball), clampf(ball.knock / 5.0, 0.1, 0.8)])
	if fate == GolfHole.Fate.SINKS:
		_sink(ball)
	elif fate == GolfHole.Fate.LEAVES:
		_lose(ball)
	elif fate == GolfHole.Fate.STOPS or ball.rolled > HANDS_OFF:
		ball.speed = Vector2.ZERO
		_share(ball)
	else:
		_meet_others(ball)


## Balls that have not been hit yet are out of the way.
func _meet_others(ball: Ball) -> void:
	if ball.flies:
		return
	for other: Ball in balls.values():
		if other == ball or other.hole != ball.hole or other.lie != Lie.ON_FELT or ball.lie != Lie.ON_FELT or other.flies:
			continue
		var gap := other.place - ball.place
		var near := gap.length()
		if near >= GolfHole.RADIUS * 2.0 or near == 0.0:
			continue
		var way := gap / near
		var push := way * (GolfHole.RADIUS - near / 2.0)
		for pair: Array in [[ball, -push], [other, push]]:
			if holes[ball.hole].has_on_it(pair[0].place + pair[1]):
				pair[0].place += pair[1]
		var closing := (ball.speed - other.speed).dot(way)
		if closing <= 0.0:
			continue
		if other.speed == Vector2.ZERO:
			other.rolled = 0.0
			other.before = other.place
		ball.speed -= way * closing * (1.0 + BALL_BOUNCE) / 2.0
		other.speed += way * closing * (1.0 + BALL_BOUNCE) / 2.0
		_tell(_knock, [world_place(ball), clampf(closing / 4.0, 0.15, 1.0)])
		if closing > 0.7:
			_annoy(other, ball.dummy)


## Regulars don't like other people near their ball.
func _annoy(ball: Ball, by: Dummy) -> void:
	if ball.key >= FIRST_GOLFER and is_instance_valid(by) and by != ball.dummy:
		ball.dummy.get_node("Brain").see_ball_hit(by)


func _sink(ball: Ball) -> void:
	var hole := holes[ball.hole]
	ball.place = hole.cup
	ball.speed = Vector2.ZERO
	ball.flies = false
	ball.rise = 0.0
	ball.lie = Lie.IN_CUP
	ball.waits = SUNK_SECONDS
	ball.card[ball.hole] = mini(ball.strokes, 99)
	_level.items.happen(Items.Event.POT if ball.strokes > 1 else Items.Event.HOLED, world_place(ball) + Vector3.UP * 0.5)
	_share(ball)
	if ball.key >= FIRST_GOLFER:
		ball.dummy.get_node("Brain").see_result(ball.strokes, hole.par)
		return
	_level.coins.reward(ball.dummy, ACE_PAY if ball.strokes == 1 else PAR_PAY if ball.strokes <= hole.par else PAY)
	_credit(ball.dummy, "putts")
	if ball.strokes == 1:
		_credit(ball.dummy, "aces")
	if not 0 in ball.card:
		_level.coins.reward(ball.dummy, ROUND_PAY)
		_credit(ball.dummy, "golf_rounds")


func _credit(who: Dummy, what: String) -> void:
	if _level.feats:
		_level.feats.credit(who, what)


## Into the pond, or somewhere it shouldn't have got to at all.
func _lose(ball: Ball) -> void:
	ball.speed = Vector2.ZERO
	ball.flies = false
	ball.rise = 0.0
	if ball.hole != Patio.POND_HOLE or not Patio.POND.has_point(ball.place):
		# Everyone gets to see where it went first.
		ball.waits = SPLASH_SECONDS
		_share(ball)
		return
	ball.lie = Lie.IN_WATER
	ball.strokes += 1
	ball.waits = SPLASH_SECONDS
	_level.items.happen(Items.Event.SPLASH, Vector3(ball.place.x, 0.0, ball.place.y))
	_share(ball)
	if ball.key >= FIRST_GOLFER:
		ball.dummy.get_node("Brain").see_splash()


## A regular has had enough of this hole.
func pick_up(ball: Ball) -> void:
	ball.card[ball.hole] = ball.strokes
	_tee_up(ball, (ball.hole + 1) % holes.size())
	_share(ball)


func _put_back(ball: Ball) -> void:
	if ball.lie == Lie.IN_CUP:
		_tee_up(ball, (ball.hole + 1) % holes.size())
	else:
		ball.lie = Lie.ON_FELT
		ball.place = ball.before
	_share(ball)


## Anyone thrown across a lane takes the balls with them.
func _feel_bodies() -> void:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.state != Dummy.State.LIMP or not Patio.is_outside(dummy.torso.global_position):
			continue
		var there := Vector2(dummy.torso.global_position.x, dummy.torso.global_position.z)
		for ball: Ball in balls.values():
			var gap := ball.place - there
			if ball.waits > 0.0 or ball.lie != Lie.ON_FELT or gap.length() > 0.45 or dummy.torso.global_position.y - holes[ball.hole].height(ball.place) > 0.6:
				continue
			var push := Vector2(dummy.torso.linear_velocity.x, dummy.torso.linear_velocity.z)
			if push.length() < 0.8:
				continue
			if ball.speed == Vector2.ZERO:
				ball.rolled = 0.0
				ball.before = ball.place
				ball.rise = 0.0
			ball.speed = (gap.normalized() * 0.8 + push * 0.6).limit_length(SHOT_SPEED.y)
			_annoy(ball, dummy)

#endregion
#region Shown to everyone

func _tell(what: Callable, about: Array) -> void:
	what.callv(about)
	_send(what, about)


func _send(what: Callable, about: Array) -> void:
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				rpc_id.callv([id, what.get_method()] + about)


func _share(ball: Ball) -> void:
	_send(_show, _about(ball))
	_write_board()


func _about(ball: Ball) -> Array:
	return [ball.key, ball.hole, ball.lie, ball.place, ball.strokes, ball.card]


## Host only: someone has just come in.
func show_to(id: int) -> void:
	_show_rolling.rpc_id(id, clock, PackedByteArray(), PackedVector2Array(), PackedFloat32Array())
	for ball: Ball in balls.values():
		rpc_id.callv([id, &"_show"] + _about(ball))


@rpc("authority", "reliable")
func _show(key: int, hole: int, lie: int, place: Vector2, strokes: int, card: PackedByteArray) -> void:
	var ball: Ball = balls.get_or_add(key, Ball.new())
	ball.key = key
	if ball.hole != hole or ball.lie == Lie.IN_WATER and lie == Lie.ON_FELT:
		ball.shown = Vector3.INF
	ball.hole = clampi(hole, 0, holes.size() - 1)
	ball.lie = lie as Lie
	ball.place = place
	ball.strokes = strokes
	ball.card = card
	# Not to be hit until the host says how it lies.
	ball.waits = 1.0 if lie in [Lie.IN_CUP, Lie.IN_WATER] else 0.0
	ball.flies = false
	ball.speed = Vector2.ZERO
	_write_board()


@rpc("authority", "unreliable_ordered")
func _show_rolling(host_clock: float, keys: PackedByteArray, places: PackedVector2Array, highs: PackedFloat32Array) -> void:
	# A bit at a time, so that the windmill doesn't twitch.
	clock = host_clock if absf(host_clock - clock) > 0.3 else lerpf(clock, host_clock, 0.1)
	for i in keys.size():
		if keys[i] in balls and balls[keys[i]].waits <= 0.0:
			balls[keys[i]].place = places[i]
			balls[keys[i]].flies = highs[i] > NO_HEIGHT
			balls[keys[i]].high = highs[i]
			# Any speed will do.
			balls[keys[i]].speed = Vector2.ONE


@rpc("authority", "reliable")
func _take_away(key: int) -> void:
	balls.erase(key)
	_write_board()


@rpc("authority", "unreliable")
func _knock(at: Vector3, how_hard: float) -> void:
	_click.global_position = at
	_click.volume_db = linear_to_db(how_hard) - 3.0
	_click.pitch_scale = randf_range(0.72, 0.84)
	_click.play()


## On the wall by the door: a column of names, then one for each hole.
func _make_board() -> void:
	for i in COLUMNS:
		var column := Label3D.new()
		column.name = "Column%d" % i
		column.font = preload("res://menu/fonts/lilita_one.woff2")
		column.font_size = 40
		column.outline_size = 0
		column.modulate = Color(0.93, 0.92, 0.84)
		column.double_sided = false
		column.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		column.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		column.visibility_range_end = 40.0
		_columns.append(column)
		get_parent().get_node("Board").add_child(column)
	_write_board()


## Whoever has played something, best first by how far they got.
func _write_board() -> void:
	if _columns.is_empty():
		return
	var rows: Array[Ball] = []
	for ball: Ball in balls.values():
		if ball.strokes or ball.has_done_any():
			rows.append(ball)
	rows.sort_custom(func(a: Ball, b: Ball) -> bool: return _over_par(a) < _over_par(b) if _over_par(a) != _over_par(b) else a.key < b.key)
	var lines: Array[Array] = [[""]]
	for hole in holes:
		lines[0].append(str(hole.number + 1))
	lines[0].append("+/-")
	for ball in rows.slice(0, BOARD_ROWS - 1):
		var line := [_name_of(ball)]
		for i in holes.size():
			line.append(str(ball.card[i]) if ball.card[i] else str(ball.strokes) + "*" if i == ball.hole and ball.strokes else "")
		var over := _over_par(ball)
		line.append("" if not ball.has_done_any() else "%+d" % over if over else "E")
		lines.append(line)
	# Small writing only when there are many.
	var high := BOARD_SIZE.y / maxf(lines.size(), 9.0)
	for i in COLUMNS:
		var column := _columns[i]
		column.text = "\n".join(lines.map(func(line: Array) -> String: return line[i]))
		column.pixel_size = high / column.font.get_height(column.font_size)
		var across := -BOARD_SIZE.x / 2.0 if i == 0 else BOARD_SIZE.x * (0.26 + 0.0525 * i - 0.5 + (0.0 if i < COLUMNS - 1 else 0.015))
		column.position = Vector3(across, BOARD_SIZE.y / 2.0, 0.045)


## Only counting the holes that are done.
func _over_par(ball: Ball) -> int:
	var over := 0
	for i in holes.size():
		if ball.card[i]:
			over += ball.card[i] - holes[i].par
	return over


func _name_of(ball: Ball) -> String:
	return GOLFER_NAMES[(ball.key - FIRST_GOLFER) % GOLFER_NAMES.size()] if ball.key >= FIRST_GOLFER else Online.name_of(ball.key).left(12)


func color_of(ball: Ball) -> Color:
	if ball.key >= FIRST_GOLFER:
		return GOLFER_COLORS[(ball.key - FIRST_GOLFER) % GOLFER_COLORS.size()]
	var dummy := _dummy_for(ball.key)
	return dummy.skin_color() if dummy else Color.WHITE


func _process(delta: float) -> void:
	var between := (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	_blades.rotation.x = (clock + between) * GolfHole.BLADE_SPEED
	for toy: Array in _toys:
		toy[0].position = _toy_spot(toy, clock + between)
	var weight := 1.0 - exp(-(60.0 if multiplayer.is_server() else 25.0) * delta)
	var count := 0
	for ball: Ball in balls.values():
		if not multiplayer.is_server():
			ball.dummy = _dummy_for(ball.key)
		if count >= MOST_BALLS:
			break
		var goal := world_place(ball)
		if ball.lie in [Lie.IN_CUP, Lie.IN_WATER]:
			ball.drop += 1.6 * delta
			goal.y -= ball.drop
		else:
			ball.drop = 0.0
		if not ball.shown.is_finite() or ball.shown.distance_to(goal) > 1.5:
			ball.shown = goal
		ball.shown = ball.shown.lerp(goal, weight)
		if ball.drop > GolfHole.RADIUS * 3.0:
			continue
		_batch.set_instance_transform(count, Transform3D(Basis.IDENTITY, ball.shown))
		_batch.set_instance_color(count, color_of(ball))
		count += 1
	_batch.visible_instance_count = count
	_show_aim()


func _toy_spot(toy: Array, when: float) -> Vector3:
	var hole: GolfHole = holes[toy[2]]
	var there := hole.toy_place(toy[3], when)
	return Vector3(there.x, hole.height(there) + GolfCourse.FELT if hole.has_on_it(there) else 0.0, there.y)


## Dots along the felt to where the ball goes first, for whoever is about to putt.
func _show_aim() -> void:
	var me := _level.player
	var ball := ball_of(me)
	_dots_view.visible = me.ball_belongs_to == self and ball != null
	if not _dots_view.visible:
		return
	var hole := holes[ball.hole]
	var way := _flat(me.aim)
	# A hard swing goes up, and over what is low enough.
	var lift := lift_of(me.fists.charge) if me.fists.mode == Fists.Mode.WINDING else 0.0
	var fast := speed_of(me.fists.charge)
	var far := hole.free_way(ball.place, way, DOT_GAP * (DOTS + 0.5)) if lift == 0.0 else INF
	var count := mini(int(minf(far, 99.0) / DOT_GAP), DOTS)
	for i in count:
		var at := ball.place + way * DOT_GAP * (i + 1.0)
		var up := hole.slope(at)
		var ground := hole.height(at) if hole.has_on_it(at) else 0.0
		var there := Vector3(at.x, ground + GolfCourse.FELT + 0.02, at.y)
		if lift > 0.0:
			var after := DOT_GAP * (i + 1.0) / fast
			there.y = maxf(there.y, hole.height(ball.place) + GolfCourse.FELT + GolfHole.RADIUS + lift * after - GolfHole.PULL * after * after / 2.0)
		_dots.set_instance_transform(i, Transform3D(Basis.looking_at(Vector3(way.x, up.dot(way), way.y)), there))
		_dots.set_instance_color(i, Color(1.0, 1.0, 0.95).lerp(hole.color * 1.6, float(i) / DOTS))
	_dots.visible_instance_count = count

#endregion

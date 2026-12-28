extends SceneTree
## Checks the patio behind the Break Room: the way out, the mini golf, the
## regulars who play it and that nobody gets away.
## Run: godot --headless --path . -s tests/patio_test.gd

const CLUB := 15
const LIMP := 4

var _failures := 0
var _room: Node
var _golf: Node
var _patio: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	seed(3)
	_room = load("res://breakroom/break_room.tscn").instantiate()
	root.add_child(_room)
	_patio = _room.get_node("Patio")
	_golf = _patio.get_node("Golf")
	await _wait(1.0)
	_check("three golfers with clubs", _room.golfers.size() == 3 and _room.golfers.all(func(golfer: Node) -> bool: return golfer.item == CLUB))
	_room.player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	# ONLY=holes, door, putting, bodies, golfers or walls for a part.
	for part: String in ["holes", "tricks", "door", "putting", "bodies", "golfers", "walls"]:
		if OS.get_environment("ONLY") in ["", part]:
			await call("_test_" + part)
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


## Hits hundreds of balls from everywhere, and looks where they end up.
func _test_holes() -> void:
	var hole_type: GDScript = load("res://patio/golf_hole.gd")
	for hole: RefCounted in _golf.holes:
		var ends := [0, 0, 0, 0]
		var off := 0
		var longest := 0.0
		var ball: RefCounted = hole_type.Roll.new()
		var place: Vector2 = hole.tee
		var clock := 0.0
		for shot in 400:
			var charge := randf()
			ball.set_off(place, Vector2.from_angle(randf() * TAU) * _golf.speed_of(charge), _golf.lift_of(charge), hole.height(place))
			var fate := 0
			var seconds := 0.0
			while fate == 0 and seconds < 40.0:
				fate = hole.roll(ball, 1.0 / 240.0, clock)
				seconds += 1.0 / 240.0
				clock += 1.0 / 240.0
			longest = maxf(longest, seconds)
			ends[fate] += 1
			if fate == 1:
				place = ball.place
				off += int(not hole.has_on_it(place))
			else:
				place = hole.tee
		var name := "hole %d: " % (hole.number + 1)
		_check(name + "every ball comes to rest on the felt", ends[0] == 0 and off == 0, "%d stop, %d sink, %d leave, longest %.1f s" % [ends[1], ends[2], ends[3], longest])
		_check(name + "can be done", ends[2] > 0)
		# Softly, nothing gets over a bumper.
		var lost := 0
		for shot in 200:
			ball.set_off(hole.tee, Vector2.from_angle(randf() * TAU) * _golf.speed_of(randf() * 0.4))
			var fate := 0
			while fate == 0:
				fate = hole.roll(ball, 1.0 / 240.0, clock)
			lost += int(fate == 3)
		_check(name + "a soft one stays on it", lost == 0 or hole.number == 3, str(lost))
	# Over the red block on the second hole, straight for the cup.
	var second: RefCounted = _golf.holes[1]
	var flier: RefCounted = hole_type.Roll.new()
	for charge: float in [0.5, 1.0]:
		flier.set_off(Vector2(17.2, 27.2), Vector2(1, 0) * _golf.speed_of(charge) * 0.7, _golf.lift_of(charge))
		var farthest := 0.0
		var highest := 0.0
		for i in 120:
			second.roll(flier, 1.0 / 240.0, 0.0)
			farthest = maxf(farthest, flier.place.x)
			highest = maxf(highest, flier.high)
		_check("a hard one goes over a block" if charge == 1.0 else "a softer one bounces off it", (farthest > 19.0 and highest > 0.3) == (charge == 1.0), "to %.1f, %.2f m up" % [farthest, highest])


## One shot from the tee, and how it went: where it ends, how high it got and
## whether it was in the loop or a pipe.
func _shoot(number: int, way: Vector2, charge: float, from := Vector2.INF) -> Dictionary:
	var hole: RefCounted = _golf.holes[number]
	var ball: RefCounted = load("res://patio/golf_hole.gd").Roll.new()
	var start: Vector2 = from if from.is_finite() else hole.tee
	ball.set_off(start, way.normalized() * _golf.speed_of(charge), _golf.lift_of(charge), hole.height(start))
	var went := {fate = 0, high = 0.0, loop = 0.0, pipe = -1, out = Vector2.INF}
	var clock := 0.0
	while went.fate == 0 and clock < 20.0:
		went.fate = hole.roll(ball, 1.0 / 240.0, clock)
		clock += 1.0 / 240.0
		went.high = maxf(went.high, ball.high)
		if ball.loops:
			went.loop = maxf(went.loop, ball.turn)
		if ball.pipe >= 0:
			went.pipe = ball.pipe
		elif went.pipe >= 0 and not went.out.is_finite():
			went.out = ball.place
	went.at = ball.place
	return went


func _test_tricks() -> void:
	var short := _shoot(6, Vector2.RIGHT, 0.45)
	var long := _shoot(6, Vector2.RIGHT, 0.6)
	var full := _shoot(6, Vector2.RIGHT, 1.0)
	_check("hole 7: a hard one jumps the karts", long.at.x > -0.6 and full.at.x > -0.6 and long.fate in [1, 2], "%s and %s" % [long, full])
	_check("and a softer one doesn't", short.at.x < -0.6, str(short))
	short = _shoot(9, Vector2.LEFT, 0.35)
	long = _shoot(9, Vector2.LEFT, 0.58)
	full = _shoot(9, Vector2.LEFT, 1.0)
	_check("hole 10: round the loop and out on the other lane", long.loop > 6.0 and long.at.x < 14.8 and full.loop > 6.0, "%s and %s" % [long, full])
	_check("too slow, and it comes back down", short.loop > 0.3 and short.loop < 4.0 and short.at.x > 14.9 and short.fate == 1, str(short))
	var good := false
	for tenth in range(20, 62, 2):
		for turn in range(0, 26, 2):
			var went := _shoot(10, Vector2.LEFT.rotated(-turn / 100.0), tenth / 100.0)
			good = good or went.pipe == 2 and went.fate == 2
	_check("hole 11: the white pipe can be a hole in one", good)
	for pipe in 3:
		var hole: RefCounted = _golf.holes[10]
		var went := _shoot(10, Vector2.LEFT, 0.12, hole.pipes[pipe][0] + Vector2(0.5, 0))
		_check("pipe %d leads to the lower green" % (pipe + 1), went.pipe == pipe and went.out.distance_to(hole.pipes[pipe][1]) < 0.1 and went.at.x < -4.0, str(went))
	# A ball in the way of a kart gets pushed.
	var last: RefCounted = _golf.holes[11]
	var lying: RefCounted = load("res://patio/golf_hole.gd").Roll.new()
	lying.set_off(Vector2(0.6, 53.4), Vector2.ZERO)
	var hits := 0
	for i in 1200:
		hits += int(last.nudge(lying, i / 60.0))
		if lying.speed:
			last.roll(lying, 1.0 / 60.0, i / 60.0)
	_check("hole 12: karts push balls out of their way", hits > 0 and last.has_on_it(lying.place), "%d times, to %s" % [hits, lying.place])
	# How good is a decent player? The best of many first shots.
	for number in range(6, 12):
		var best := INF
		for i in 150:
			var hole: RefCounted = _golf.holes[number]
			var went := _shoot(number, hole.away.rotated(randf_range(-0.35, 0.35)), randf_range(0.2, 1.0))
			if went.fate != 3:
				best = minf(best, 0.0 if went.fate == 2 else hole.to_go(went.at))
		_check("hole %d: a good first shot gets close" % (number + 1), best < 3.0, "%.1f m to go" % best)


func _test_door() -> void:
	var me: Node = _room.player
	me.place_at(Vector3(11, 0.05, 8), PI)
	await _wait(0.5)
	var lamps: Node = _room.get_node("Lamps")
	var inside: Color = lamps.light_color
	me.move_input = Vector3.BACK
	await _wait(2.2)
	me.move_input = Vector3.ZERO
	_check("one can walk out of the door", me.global_position.z > 14.0, "%.1f" % me.global_position.z)
	await _wait(1.0)
	_check("the sun is out there", lamps.light_color != inside and lamps.light_energy > 1.0, str(lamps.light_color))
	me.move_input = Vector3.FORWARD
	await _wait(2.6)
	me.move_input = Vector3.ZERO
	await _wait(1.0)
	_check("and back in, where the lamps are on", me.global_position.z < 10.0 and lamps.light_color == inside, "%.1f" % me.global_position.z)
	var follows := root.get_camera_3d()
	var elsewhere := Camera3D.new()
	root.add_child(elsewhere)
	elsewhere.global_position = Vector3(5, 3, 34)
	elsewhere.make_current()
	await _wait(0.3)
	_check("the player is never hidden, or the camera gets lost", me.get_node("Parts").visible and not _room.get_node("Patrons").get_child(0).get_node("Parts").visible)
	follows.make_current()
	elsewhere.free()
	await _wait(0.5)
	_check("and it finds its way back", follows.global_position.distance_to(me.torso.global_position) < 6.0, "%.1f m" % follows.global_position.distance_to(me.torso.global_position))
	# A regular who was thrown out finds the way back to the bar.
	var patron: Node = _room.get_node("Patrons").get_child(0)
	patron.place_at(Vector3(4, 0.05, 16.5), 0)
	var walked := 0.0
	var farthest := 0.0
	var last: Vector3 = patron.global_position
	while patron.global_position.z > 9.0 and walked < 12.0:
		await physics_frame
		walked += 1.0 / 60.0
		farthest = maxf(farthest, last.distance_to(patron.global_position))
		last = patron.global_position
	_check("a regular walks back in through the door", patron.global_position.z < 9.0 and farthest < 1.0, "%.1f s, biggest step %.2f m" % [walked, farthest])


func _test_putting() -> void:
	var me: Node = _room.player
	# The regulars would play into the balls that lie here, as they may.
	for golfer: Node in _room.golfers:
		golfer.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
		golfer.move_input = Vector3.ZERO
	_check("no ball without a club", _golf.ball_of(me) == null)
	me.place_at(Vector3(13.5, 0.05, 20.6), PI)
	me.takes_items = true
	await _until(func() -> bool: return me.item == CLUB, 0.5)
	if me.item != CLUB:
		me.move_input = Vector3(0.6, 0, -1).normalized()
		await _until(func() -> bool: return me.item == CLUB, 2.0)
		me.move_input = Vector3.ZERO
	_check("a club from the rack", me.item == CLUB)
	me.item = CLUB
	await _wait(0.1)
	var ball: RefCounted = _golf.ball_of(me)
	_check("brings a ball", ball != null and ball.hole == 0)
	await _wait(2.0)
	_check("the rack is full again", _room.items._things.filter(func(thing: RefCounted) -> bool: return thing.kind == CLUB and thing.node.global_position.z > 12.0).size() == 5)

	var spot := _by(ball, Vector2.DOWN)
	me.place_at(spot, PI)
	me.aim = Vector3(0, -0.3, 1).normalized()
	await _wait(0.3)
	_check("standing by it", me.ball_belongs_to == _golf)
	# As players do it: a click to get in position, then drag back and let go.
	me.pull = 0.0
	me.swing_held = true
	me.fists.wind_up()
	await _wait(0.2)
	me.pull = 0.9
	await _wait(0.2)
	_check("the first click only gets in position", me.fists.is_in_position and me.fists.charge == 0.0 and me.stance > 1.0)
	me.swing_held = false
	me.pull = 0.0
	await _wait(1.0)
	_check("and stays there", me.fists.is_in_position and ball.strokes == 0)
	me.swing_held = true
	await _wait(0.1)
	me.pull = 0.6
	await _wait(0.1)
	_check("dragging back is how hard", is_equal_approx(me.fists.charge, 0.6), "%.2f" % me.fists.charge)
	me.pull = 0.0
	await _wait(0.1)
	me.swing_held = false
	await _wait(0.2)
	_check("dragging it back to nothing is no shot", me.fists.is_in_position and ball.strokes == 0)
	me.move_input = Vector3.LEFT
	await _wait(0.1)
	me.move_input = Vector3.ZERO
	_check("walking off is out of position", not me.fists.is_in_position and me.fists.mode == 0)
	me.pull = -1.0
	me.place_at(spot, PI)
	await _wait(0.3)
	await _swing(me, 0.52)
	_check("the club hits the ball", ball.strokes == 1 and ball.place.y > 22.4, "%d strokes, at %.1f" % [ball.strokes, ball.place.y])
	await _until(func() -> bool: return ball.is_still(), 15.0)
	_check("someone who hits it once has it on the board", "*" in _golf._columns[1].text, _golf._columns[1].text.c_escape())

	# Right by the cup of the first hole, then all the others.
	var purse: int = load("res://coins/wallet.gd").coins
	for i in 12:
		_check("on to hole %d" % (i + 1), ball.hole == i, str(ball.hole))
		var hole: RefCounted = _golf.holes[i]
		if i == 1:
			# This one in a single stroke.
			ball.strokes = 0
		ball.place = hole.cup - hole.away * 0.7
		if i == 5:
			ball.place = hole.cup + Vector2(0, 0.9)
		ball.lie = 1
		var way: Vector2 = ball.place.direction_to(hole.cup)
		me.place_at(_by(ball, way), atan2(-way.x, -way.y))
		me.aim = Vector3(way.x, -0.3, way.y).normalized()
		await _wait(0.4)
		await _swing(me, {4: 1.15, 5: 1.0, 11: 1.15}.get(i, 0.6))
		await _until(func() -> bool: return ball.card[i] > 0, 8.0)
		_check("sinks it", ball.card[i] > 0, "%s, %d strokes, at %s, %.1f high" % [Array(ball.card), ball.strokes, ball.place, ball.high])
		await _wait(1.5)
	var paid: int = load("res://coins/wallet.gd").coins - purse
	_check("and gets paid", paid >= 5 * 12 + 25, str(paid))
	_check("and starts all over", ball.hole == 0 and not 0 in ball.card)

	# Into the pond.
	_golf._tee_up(ball, 3)
	_golf.putt(ball, Vector2(-1, 0.25).normalized(), 0.6)
	await _until(func() -> bool: return ball.lie == 3, 5.0)
	_check("the pond swallows balls", ball.lie == 3)
	await _wait(1.5)
	_check("and gives them back for a stroke", ball.lie == 1 and ball.strokes == 2 and ball.place.x > 6.0, "%d, %s" % [ball.strokes, ball.place])
	_golf._tee_up(ball, 0)

	# Away from the ball it is a weapon.
	var victim: Node = _room.get_node("Patrons").get_child(1)
	victim.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	victim.move_input = Vector3.ZERO
	victim.place_at(Vector3(7, 0.05, 21.0), PI / 2)
	me.place_at(Vector3(8, 0.05, 21.0), PI / 2)
	me.aim = Vector3(-1, -0.2, 0).normalized()
	await _wait(0.4)
	await _swing(me, 1.2)
	await _wait(0.3)
	_check("elsewhere the club still hits people", victim.state == LIMP and ball.strokes == 0)
	victim.get_node("Brain").process_mode = Node.PROCESS_MODE_INHERIT
	for golfer: Node in _room.golfers:
		golfer.get_node("Brain").process_mode = Node.PROCESS_MODE_INHERIT


func _test_bodies() -> void:
	var me: Node = _room.player
	var ball: RefCounted = _golf.ball_of(me)
	ball.lie = 1
	ball.place = Vector2(12, 23.0)
	me.place_at(Vector3(12, 0.2, 21.4), PI)
	await _wait(0.2)
	me.go_limp(Vector3(0, 1.0, 7))
	await _wait(1.2)
	_check("somebody sliding along a lane takes the ball with them", ball.place.distance_to(Vector2(12, 23.0)) > 0.3, "%.1f m" % ball.place.distance_to(Vector2(12, 23.0)))
	_check("and it stays on the felt", _golf.holes[0].has_on_it(ball.place))


func _test_golfers() -> void:
	var me: Node = _room.player
	# Out of their way.
	await _until(func() -> bool: return me.state == 0, 10.0)
	me.place_at(Vector3(0, 0.05, 0), 0)
	var finished := {}
	var strokes := {}
	var moved := 0.0
	var jumps := 0
	var lasts: Array = _room.golfers.map(func(golfer: Node) -> Vector3: return golfer.global_position)
	var holes_seen := {}
	for i in 60 * 150:
		await physics_frame
		for j in 3:
			var golfer: Node = _room.golfers[j]
			var ball: RefCounted = _golf.ball_of(golfer)
			var step: float = golfer.global_position.distance_to(lasts[j])
			lasts[j] = golfer.global_position
			moved = maxf(moved, step)
			if golfer.is_angry and i % 300 == 0:
				print("      %d s: golfer %d is angry at %s" % [i / 60, j, golfer.global_position])
			if step > 1.0:
				jumps += 1
				print("      %d s: golfer %d skips a walk on hole %d, to %s, angry %s" % [i / 60, j, ball.hole + 1, golfer.global_position, golfer.is_angry])
			if ball.lie == 2 and not finished.get([j, ball.hole]):
				finished[[j, ball.hole]] = ball.strokes
			strokes[[j, ball.hole]] = maxi(strokes.get([j, ball.hole], 0), ball.strokes)
			holes_seen[ball.hole] = true
	print("      in 150 s: finished %s, strokes %s" % [finished, strokes])
	_check("they play on", finished.size() >= 5 and strokes.size() >= 8, "%d done" % finished.size())
	_check("nobody has to skip a walk", jumps <= 1, str(jumps))
	var victim: Node = _room.golfers[0]
	await _until(func() -> bool: return victim.state == 0 and victim.is_on_floor(), 10.0)
	me.item = CLUB
	victim.punched.emit(me)
	await _wait(0.2)
	_check("they mind being hit", victim.is_angry)
	victim.get_node("Brain")._calm_down()
	await _wait(0.2)
	_check("and play on with the club still in hand", not victim.is_angry and victim.item == CLUB, "angry %s, item %d, state %d" % [victim.is_angry, victim.item, victim.state])
	me.item = 0
	await _wait(0.2)


## Throws somebody at everything.
func _test_walls() -> void:
	var me: Node = _room.player
	var out := 0
	var lowest := 0.0
	for i in 14:
		me.place_at(Vector3(randf_range(-14, 22), 0.3, randf_range(16, 55)), 0)
		await _wait(0.15)
		var way := Vector2.from_angle(TAU * i / 14.0)
		me.go_limp(Vector3(way.x * 45.0, randf_range(4, 22), way.y * 45.0))
		for j in 200:
			await physics_frame
			var at: Vector3 = me.torso.global_position
			lowest = minf(lowest, at.y)
			if at.z > 12.5 and (at.x < -18 or at.x > 26 or at.z > 59.5) or at.y > 20 or at.y < -3:
				out += 1
				print("      out at %s" % at)
				break
		await _until(func() -> bool: return me.state == 0, 8.0)
	_check("nobody gets away over the hedges", out == 0, "%d of 14, lowest %.1f" % [out, lowest])
	# Out of the pond on foot.
	me.place_at(Vector3(2.4, 0.2, 35.6), 0)
	await _wait(0.6)
	var deep: float = me.global_position.y
	me.move_input = Vector3.BACK
	await _wait(2.5)
	me.move_input = Vector3.ZERO
	_check("one can wade out of the pond", deep < -0.3 and me.global_position.y > -0.1, "%.2f, then %.2f" % [deep, me.global_position.y])


## Where to stand to hit it that way.
func _by(ball: RefCounted, way: Vector2) -> Vector3:
	var spot: Vector2 = ball.place - way * 0.8
	return Vector3(spot.x, _golf.world_place(ball).y + 0.02, spot.y)


func _swing(dummy: Node, seconds: float) -> void:
	dummy.swing_held = true
	_room.press(dummy, 8)
	await _wait(seconds)
	dummy.swing_held = false
	await _wait(0.25)


func _until(done: Callable, seconds: float) -> void:
	var steps := 0
	while not done.call() and steps < seconds * 60.0:
		await physics_frame
		steps += 1


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await physics_frame


func _check(what: String, is_good: bool, detail := "") -> void:
	print("ok    " if is_good else "FAIL  ", what, "  ", detail)
	if not is_good:
		_failures += 1

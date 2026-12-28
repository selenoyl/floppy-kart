class_name GolfHole
extends RefCounted
## One hole of the mini golf course: where its felt lies, what is in the way and
## how high the ground is, and how a ball rolls over it. Everything is seen from
## above, in meters, with z as the second number.

enum Hump { RIDGE, RAMP, MOUND }
enum Fate { ROLLS, STOPS, SINKS, LEAVES }

const RADIUS := 0.07
const CUP := 0.17
## Faster than this, a ball jumps right over the cup.
const CUP_SPEED := 3.3
const SLOWS := 0.74
const DRAG := 0.29
const PULL := 9.0
## In the air. A ball that comes down harder than the last one bounces.
const AIR_DRAG := 0.06
const HOP := 0.42
const HOPS_FROM := 0.9
const LANDS := 0.93
## A ball higher than this above the felt goes right over a bumper, a red block,
## or whatever has a tunnel or a mouth to go into.
const RAIL_TOP := 0.13
const BLOCK_TOP := 0.26
const TUNNEL_TOP := 0.5
const BOUNCE := 0.74
const SLOWEST := 0.03
## A ball that trembles against a bumper for this long has come to rest.
const IDLE_SECONDS := 0.8
const GETS_ANYWHERE := 0.03
const BLADES := 4
const BLADE_SPEED := 0.95
## The share of the time a blade is in front of the tunnel.
const BLADE_SHARE := 0.34

## Felt is made of `rects` as x, z, width and length. `walls` are the bumpers,
## each a line of points. `open` ones aren't there, so a ball can roll off. The
## `path` is the way to the cup, for those who can't see it themselves.
const ALL := [
	{
		par = 2, color = Color(0.05, 0.33, 0.13), tee = Vector2(12, 22.3), cup = Vector2(12, 27.4), away = Vector2(0, 1),
		rects = [[11.2, 21.2, 1.6, 7.0]],
		walls = [[[11.2, 21.2], [12.8, 21.2], [12.8, 28.2], [11.2, 28.2], [11.2, 21.2]]],
		humps = [[Hump.RIDGE, Vector2(12, 24.9), Vector2(0, 1), 1.0, 0.24]],
		path = [Vector2(12, 22.3), Vector2(12, 27.4)],
	},
	{
		par = 2, color = Color(0.05, 0.36, 0.2), tee = Vector2(15.8, 22.6), cup = Vector2(20.4, 27.7), away = Vector2(0, 1),
		rects = [[15.0, 21.5, 1.6, 7.0], [16.6, 26.9, 4.6, 1.6]],
		# The corner is cut off, for a bank shot.
		walls = [[[15.0, 21.5], [16.6, 21.5], [16.6, 26.9], [21.2, 26.9], [21.2, 28.5], [16.3, 28.5], [15.0, 27.2], [15.0, 21.5]]],
		blocks = [[[18.35, 26.9], [18.65, 26.9], [18.65, 27.5], [18.35, 27.5]]],
		humps = [],
		path = [Vector2(15.8, 22.6), Vector2(15.8, 27.5), Vector2(20.4, 27.7)],
	},
	{
		par = 3, color = Color(0.05, 0.3, 0.3), tee = Vector2(20.0, 32.3), cup = Vector2(11.8, 32.3), away = Vector2(-1, 0),
		rects = [[11.0, 31.5, 10.1, 1.6]],
		walls = [[[11.0, 31.5], [21.1, 31.5], [21.1, 33.1], [11.0, 33.1], [11.0, 31.5]]],
		# The windmill stands on these, with the tunnel in between.
		blocks = [[[15.0, 31.5], [16.5, 31.5], [16.5, 32.03], [15.0, 32.03]], [[15.0, 32.57], [16.5, 32.57], [16.5, 33.1], [15.0, 33.1]]],
		humps = [[Hump.RIDGE, Vector2(18.1, 32.3), Vector2(1, 0), 0.8, 0.12]],
		gate = [Vector2(16.62, 32.0), Vector2(16.62, 32.6)], solid = Vector3(15.75, 32.3, 0.8),
		path = [Vector2(20.0, 32.3), Vector2(14.6, 32.3), Vector2(11.8, 32.3)],
	},
	{
		par = 3, color = Color(0.08, 0.34, 0.1), tee = Vector2(6.5, 33.8), cup = Vector2(-0.6, 33.8), away = Vector2(-1, 0),
		rects = [[5.4, 33.0, 2.2, 1.6], [0.8, 33.35, 4.6, 0.9], [-1.4, 33.0, 2.2, 1.6]],
		walls = [
			[[5.4, 33.35], [5.4, 33.0], [7.6, 33.0], [7.6, 34.6], [5.4, 34.6], [5.4, 34.25]],
			[[0.8, 34.25], [0.8, 34.6], [-1.4, 34.6], [-1.4, 33.0], [0.8, 33.0], [0.8, 33.35]],
		],
		humps = [[Hump.RIDGE, Vector2(3.1, 33.8), Vector2(1, 0), 2.3, 0.3]],
		path = [Vector2(6.5, 33.8), Vector2(-0.6, 33.8)],
	},
	{
		par = 3, color = Color(0.42, 0.09, 0.07), tee = Vector2(-4.2, 38.4), cup = Vector2(-9.9, 38.4), away = Vector2(-1, 0),
		rects = [[-7.9, 37.6, 4.8, 1.6], [-11.9, 36.4, 4.0, 4.0]],
		walls = [[[-7.9, 37.6], [-3.1, 37.6], [-3.1, 39.2], [-7.9, 39.2], [-7.9, 39.4], [-8.9, 40.4], [-10.9, 40.4], [-11.9, 39.4], [-11.9, 37.4], [-10.9, 36.4], [-8.9, 36.4], [-7.9, 37.4], [-7.9, 37.6]]],
		humps = [[Hump.MOUND, Vector2(-9.9, 38.4), 0.4, 1.7, 0.42]],
		path = [Vector2(-4.2, 38.4), Vector2(-9.9, 38.4)],
	},
	{
		par = 4, color = Color(0.2, 0.14, 0.4), tee = Vector2(-12.4, 33.2), cup = Vector2(-10.2, 22.15), away = Vector2(0, -1),
		rects = [[-13.2, 27.3, 1.6, 7.0], [-11.6, 27.3, 2.2, 1.6], [-11.0, 22.4, 1.6, 4.9], [-10.6, 21.9, 0.8, 0.5]],
		walls = [
			[[-10.6, 22.4], [-11.0, 22.4], [-11.0, 27.3], [-12.0, 27.3], [-13.2, 28.5], [-13.2, 34.3], [-11.6, 34.3], [-11.6, 28.9], [-10.6, 28.9], [-9.4, 27.7], [-9.4, 22.4], [-9.8, 22.4]],
			[[-10.6, 22.4], [-10.6, 21.9], [-9.8, 21.9], [-9.8, 22.4]],
		],
		# Up the tongue and into the mouth.
		humps = [[Hump.RAMP, Vector2(-10.2, 24.2), Vector2(0, -1), 1.5, 0.3]],
		cup_radius = 0.36, cup_speed = 99.0, cup_high = 0.45, tall = [1], solid = Vector3(-10.2, 20.95, 1.25),
		path = [Vector2(-12.4, 33.2), Vector2(-12.4, 28.1), Vector2(-10.2, 28.1), Vector2(-10.2, 22.15)],
	},
]

## A ball on its way, for real or only in somebody's head.
class Roll:
	var place := Vector2.ZERO
	var speed := Vector2.ZERO
	## Set when it hits a bumper, to how hard.
	var knock := 0.0
	## Where it was when it last got anywhere, and how long ago.
	var mark := Vector2.INF
	var idle := 0.0
	## Off the ground: how high above the lawn, and how fast it goes up. While it
	## rolls, only the last one counts.
	var flies := false
	var high := 0.0
	var rise := 0.0

	func set_off(from: Vector2, way: Vector2, lift := 0.0, ground := 0.0) -> void:
		place = from
		speed = way
		rise = lift
		high = ground
		flies = lift > 0.0

var number := 0
var par := 0
var color := Color.WHITE
var tee := Vector2.ZERO
var cup := Vector2.ZERO
## Which way to go from the tee.
var away := Vector2.ZERO
var cup_radius := CUP
var cup_speed := CUP_SPEED
## How far off the ground a ball may be and still go in.
var cup_high := 0.03
## Something big and round on top of the lane: x, z and how wide, or nothing.
var solid := Vector3.ZERO
var rects: Array[Rect2] = []
## Lines of points, and closed ones in the middle of a lane.
var walls: Array[PackedVector2Array] = []
var blocks: Array[PackedVector2Array] = []
var humps := []
var path: Array[Vector2] = []
## Where the windmill's blades pass, or empty.
var gate := PackedVector2Array()
## Room for everything.
var bounds := Rect2()

## Every bumper as a point, a way and a length.
var _from := PackedVector2Array()
var _way := PackedVector2Array()
var _long := PackedFloat32Array()
## And how high it is.
var _tops := PackedFloat32Array()


func _init(which: int) -> void:
	var plan: Dictionary = ALL[which]
	number = which
	par = plan.par
	color = plan.color
	tee = plan.tee
	cup = plan.cup
	away = plan.away
	humps = plan.humps
	path.assign(plan.path)
	cup_radius = plan.get("cup_radius", CUP)
	cup_speed = plan.get("cup_speed", CUP_SPEED)
	cup_high = plan.get("cup_high", cup_high)
	solid = plan.get("solid", solid)
	gate = PackedVector2Array(plan.get("gate", []))
	for rect: Array in plan.rects:
		rects.append(Rect2(rect[0], rect[1], rect[2], rect[3]))
	bounds = rects[0]
	for rect in rects:
		bounds = bounds.merge(rect)
	for wall: Array in plan.walls:
		walls.append(_points(wall))
	for block: Array in plan.get("blocks", []):
		blocks.append(_points(block + [block[0]]))
	var lines := walls + blocks
	for which_line in lines.size():
		var line := lines[which_line]
		var top := BLOCK_TOP if which_line >= walls.size() else RAIL_TOP
		if which_line in plan.get("tall", []) or gate and which_line >= walls.size():
			top = INF
		for i in line.size() - 1:
			_tops.append(top)
			_from.append(line[i])
			_way.append(line[i].direction_to(line[i + 1]))
			_long.append(line[i].distance_to(line[i + 1]))


static func _points(list: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in list:
		points.append(Vector2(point[0], point[1]))
	return points


## A place of its own by the tee for everybody.
func tee_spot(key: int) -> Vector2:
	var across: float = [0.0, 1.0, -1.0, 2.0, -2.0][key % 5]
	@warning_ignore("integer_division")
	return tee + away.orthogonal() * across * 0.24 - away * (key / 5) * 0.17


func has_on_it(point: Vector2) -> bool:
	for rect in rects:
		if point.x >= rect.position.x and point.y >= rect.position.y and point.x <= rect.end.x and point.y <= rect.end.y:
			return true
	return false


## Corners of this rectangle that are cut off by a slanting bumper: a point on
## each and the way out.
func cuts(rect: Rect2) -> Array[Transform2D]:
	var found: Array[Transform2D] = []
	for i in _from.size():
		var middle := _from[i] + _way[i] * _long[i] / 2.0
		if absf(_way[i].x) < 0.05 or absf(_way[i].y) < 0.05 or not rect.grow(-0.1).has_point(middle):
			continue
		var out := _way[i].orthogonal()
		if out.dot(middle - rect.get_center()) < 0.0:
			out = -out
		found.append(Transform2D(out, out.orthogonal(), middle))
	return found


func height(point: Vector2) -> float:
	var high := 0.0
	for hump: Array in humps:
		match hump[0]:
			Hump.RIDGE:
				var along: float = absf((point - hump[1]).dot(hump[2])) / hump[3]
				if along < 1.0:
					high += hump[4] * 0.5 * (1.0 + cos(PI * along))
			Hump.RAMP:
				high += hump[4] * smoothstep(0.0, hump[3], (point - hump[1]).dot(hump[2]))
			Hump.MOUND:
				# Its flat top is a shallow bowl, so that some of them stay.
				var out: float = point.distance_to(hump[1])
				high += hump[4] * (1.0 - smoothstep(hump[2], hump[3], out)) - 0.05 * (1.0 - smoothstep(0.0, hump[2], out))
	return high


## Uphill, and how steep.
func slope(point: Vector2) -> Vector2:
	const NEAR := 0.02
	return Vector2(height(point + Vector2(NEAR, 0)) - height(point - Vector2(NEAR, 0)), height(point + Vector2(0, NEAR)) - height(point - Vector2(0, NEAR))) / (NEAR * 2.0)


## Whether one of the windmill's blades is in front of the tunnel.
static func is_shut(clock: float) -> bool:
	return absf(fposmod(clock * BLADE_SPEED / TAU * BLADES + 0.5, 1.0) - 0.5) < BLADE_SHARE / 2.0


## Moves a ball a little, and says what became of it.
func roll(ball: Roll, delta: float, clock: float) -> Fate:
	if ball.flies:
		return _fly(ball, delta, clock)
	ball.idle += delta
	if ball.place.distance_to(ball.mark) > GETS_ANYWHERE:
		ball.mark = ball.place
		ball.idle = 0.0
	var pull := Vector2.ZERO
	if humps:
		pull = slope(ball.place) * -PULL
		ball.speed += pull * delta
	var fast := ball.speed.length()
	var slower := fast - (SLOWS + DRAG * fast) * delta
	if slower < SLOWEST and pull.length() < SLOWS or ball.idle > IDLE_SECONDS:
		ball.speed = Vector2.ZERO
		ball.idle = 0.0
		return Fate.SINKS if ball.place.distance_to(cup) < cup_radius else Fate.STOPS
	ball.speed *= maxf(slower, 0.0) / maxf(fast, 0.0001)
	var from := ball.place
	ball.place += ball.speed * delta
	if humps and _leaves_ground(ball, from, delta):
		return Fate.ROLLS
	if ball.place.distance_to(cup) < cup_radius:
		if slower < cup_speed:
			return Fate.SINKS
		ball.speed *= 1.0 - 2.0 * delta
	for i in _from.size():
		_bounce(ball, _from[i], _way[i], _long[i])
	if gate and is_shut(clock):
		_bounce(ball, gate[0], gate[0].direction_to(gate[1]), gate[0].distance_to(gate[1]))
	return Fate.ROLLS if has_on_it(ball.place) else Fate.LEAVES


## Over the top of a hill the ground can drop away faster than a ball falls.
func _leaves_ground(ball: Roll, from: Vector2, delta: float) -> bool:
	if not has_on_it(ball.place):
		return false
	var before := height(from)
	var rise := (height(ball.place) - before) / delta
	var falls := ball.rise - PULL * delta
	ball.rise = rise
	if falls < rise + 0.05:
		return false
	ball.flies = true
	ball.rise = falls
	ball.high = before + falls * delta
	return true


func _fly(ball: Roll, delta: float, clock: float) -> Fate:
	ball.idle = 0.0
	ball.rise -= PULL * delta
	ball.high += ball.rise * delta
	ball.speed *= 1.0 - AIR_DRAG * delta
	ball.place += ball.speed * delta
	for i in _from.size():
		_bounce(ball, _from[i], _way[i], _long[i], _tops[i])
	if gate and is_shut(clock):
		_bounce(ball, gate[0], gate[0].direction_to(gate[1]), gate[0].distance_to(gate[1]))
	var is_over := has_on_it(ball.place)
	var ground := height(ball.place) if is_over else 0.0
	if solid and (not is_over or ball.high > ground + TUNNEL_TOP):
		var gap := ball.place - Vector2(solid.x, solid.y)
		if gap.length() < solid.z + RADIUS:
			_push_off(ball, gap.normalized(), solid.z + RADIUS - gap.length())
	if is_over and ball.high < ground + cup_high and ball.place.distance_to(cup) < cup_radius and ball.speed.length() < cup_speed:
		return Fate.SINKS
	if ball.high > ground:
		return Fate.ROLLS
	if not is_over:
		return Fate.LEAVES
	var climb := slope(ball.place).dot(ball.speed) if humps else 0.0
	var into := climb - ball.rise
	ball.high = ground
	ball.rise = climb
	if into > HOPS_FROM:
		ball.rise += into * HOP
		ball.speed *= LANDS
		ball.knock = maxf(ball.knock, into * 0.6)
	else:
		ball.flies = false
	return Fate.ROLLS


func _bounce(ball: Roll, from: Vector2, way: Vector2, long: float, top := INF) -> void:
	var gap := ball.place - from
	gap -= way * clampf(gap.dot(way), 0.0, long)
	var near := gap.length_squared()
	if near >= RADIUS * RADIUS or near == 0.0:
		return
	if ball.flies and top != INF and ball.high > height(ball.place - gap) + top:
		return
	_push_off(ball, gap / sqrt(near), RADIUS - sqrt(near))


func _push_off(ball: Roll, out: Vector2, deep: float) -> void:
	ball.place += out * deep
	var into := -ball.speed.dot(out)
	if into > 0.0:
		ball.speed += out * into * (1.0 + BOUNCE)
		ball.knock = maxf(ball.knock, into)


## How far a ball could go this way before it meets something, at most `far`.
func free_way(from: Vector2, way: Vector2, far: float) -> float:
	for i in _from.size():
		var across := way.cross(_way[i])
		if absf(across) < 0.001:
			continue
		var gap := _from[i] - from
		var along := gap.cross(_way[i]) / across
		var there := gap.cross(way) / across
		if along > 0.0 and there > -RADIUS and there < _long[i] + RADIUS:
			far = minf(far, along - RADIUS / absf(across))
	return maxf(far, 0.0)


## How far it still is to the cup, going round the corners.
func to_go(point: Vector2) -> float:
	var best := INF
	var rest := 0.0
	for i in range(path.size() - 1, 0, -1):
		var on := Geometry2D.get_closest_point_to_segment(point, path[i - 1], path[i])
		best = minf(best, point.distance_to(on) * 1.2 + on.distance_to(path[i]) + rest)
		rest += path[i - 1].distance_to(path[i])
	return best


## The furthest corner or cup that can be seen from here.
func next_goal(point: Vector2) -> Vector2:
	for i in range(path.size() - 1, 0, -1):
		if free_way(point, point.direction_to(path[i]), INF) > point.distance_to(path[i]) - 0.1:
			return path[i]
	return path[1]

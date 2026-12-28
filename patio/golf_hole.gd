class_name GolfHole
extends RefCounted
## One hole of the mini golf course: where its felt lies, what is in the way and
## how high the ground is, and how a ball rolls over it. Everything is seen from
## above, in meters, with z as the second number.

enum Hump { RIDGE, RAMP, MOUND, KICK }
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
## Round bumpers push back harder than that.
const KICKER := 0.24
const KICKS_BACK := 0.85
const KICK_SPEED := 0.75
const KICKER_TOP := 0.3
## Toy karts: half of how long and wide they are, and how high.
const TOY := Vector2(0.37, 0.24)
const TOY_TOP := 0.36
## The loop, up to the middle of a ball in it. Things weigh less in there, or
## only the hardest shots would get round.
const LOOP := 0.45
const LOOP_PULL := 6.5
const PIPE := 0.21
const PIPE_SPEED := 4.6
const PIPE_SECONDS := 0.9
## Lower than any lawn: out of sight.
const DOWN_THERE := -0.7
## Where felt ends higher up than this, a ball flies on.
const CLIFF := 0.06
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
## `path` is the way to the cup, for those who can't see it themselves. `cliffs`
## are open ends high up, and `bare` lines are only drawn by GolfCourse.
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
	# Off a ramp, over three parked karts.
	{
		par = 3, color = Color(0.5, 0.22, 0.04), tee = Vector2(-6.5, 21.4), cup = Vector2(3.6, 21.4), away = Vector2(1, 0),
		rects = [[-7.4, 20.6, 4.6, 1.6], [-0.6, 20.2, 5.6, 2.4]],
		walls = [
			[[-2.8, 20.6], [-7.4, 20.6], [-7.4, 22.2], [-2.8, 22.2]],
			[[-0.6, 20.2], [4.3, 20.2], [5.0, 20.9], [5.0, 21.9], [4.3, 22.6], [-0.6, 22.6]],
		],
		cliffs = [[[-2.8, 20.6], [-2.8, 22.2]], [[-0.6, 20.2], [-0.6, 22.6]]],
		humps = [[Hump.KICK, Vector2(-4.3, 21.4), Vector2(1, 0), 1.5, 0.42], [Hump.RIDGE, Vector2(-0.6, 21.4), Vector2(1, 0), 1.3, 0.22]],
		toys = [[Vector2(-2.3, 21.4), Vector2(0, 1), 0.0, 0.0, 0.0], [Vector2(-1.7, 21.4), Vector2(0, -1), 0.0, 0.0, 0.0], [Vector2(-1.1, 21.4), Vector2(0, 1), 0.0, 0.0, 0.0]],
		path = [Vector2(-6.5, 21.4), Vector2(3.6, 21.4)],
	},
	# Pinball.
	{
		par = 3, color = Color(0.36, 0.05, 0.26), tee = Vector2(11.9, 37.2), cup = Vector2(19.3, 37.2), away = Vector2(1, 0),
		rects = [[11.0, 36.4, 2.6, 1.6], [13.6, 35.3, 6.6, 3.8]],
		walls = [[[13.6, 36.4], [11.0, 36.4], [11.0, 38.0], [13.6, 38.0], [13.6, 38.3], [14.4, 39.1], [19.4, 39.1], [20.2, 38.3], [20.2, 36.1], [19.4, 35.3], [14.4, 35.3], [13.6, 36.1], [13.6, 36.4]]],
		kickers = [Vector2(15.0, 37.2), Vector2(16.2, 36.2), Vector2(16.2, 38.2), Vector2(17.5, 37.2), Vector2(18.5, 36.1), Vector2(18.5, 38.3)],
		humps = [],
		path = [Vector2(11.9, 37.2), Vector2(14.2, 36.4), Vector2(17.4, 36.4), Vector2(19.3, 37.2)],
	},
	# Up the hill and down the stairs.
	{
		par = 3, color = Color(0.05, 0.2, 0.42), tee = Vector2(21.6, 43.4), cup = Vector2(21.6, 54.3), away = Vector2(0, 1),
		rects = [[20.8, 42.4, 1.6, 13.0]], fine = 0.08,
		walls = [[[20.8, 42.4], [22.4, 42.4], [22.4, 55.4], [20.8, 55.4], [20.8, 42.4]]],
		blocks = [[[20.8, 50.0], [21.45, 50.0], [21.45, 50.3], [20.8, 50.3]]],
		humps = [[Hump.RAMP, Vector2(21.6, 44.4), Vector2(0, 1), 2.1, 0.66], [Hump.RAMP, Vector2(21.6, 47.6), Vector2(0, 1), 0.4, -0.22], [Hump.RAMP, Vector2(21.6, 49.2), Vector2(0, 1), 0.4, -0.22], [Hump.RAMP, Vector2(21.6, 51.0), Vector2(0, 1), 0.4, -0.22]],
		path = [Vector2(21.6, 43.4), Vector2(21.9, 50.1), Vector2(21.6, 54.3)],
	},
	# In on one lane, round the loop, and out on the other.
	{
		par = 3, color = Color(0.42, 0.3, 0.03), tee = Vector2(18.2, 55.0), cup = Vector2(9.0, 54.06), away = Vector2(-1, 0),
		rects = [[16.6, 54.2, 2.5, 1.6], [14.9, 54.65, 1.7, 0.7], [13.2, 53.71, 1.7, 0.7], [8.0, 52.8, 5.2, 2.5]],
		walls = [
			[[14.9, 54.65], [16.6, 54.65], [17.05, 54.2], [19.1, 54.2], [19.1, 55.8], [17.05, 55.8], [16.6, 55.35], [14.9, 55.35]],
			[[14.9, 54.41], [13.2, 54.41], [13.2, 54.7], [12.6, 55.3], [8.0, 55.3], [8.0, 52.8], [12.6, 52.8], [13.2, 53.4], [13.2, 53.71], [14.9, 53.71]],
		],
		humps = [],
		loop = [Vector2(14.9, 55.0), Vector2(-1, 0), Vector2(0, -0.94), 0.35],
		path = [Vector2(18.2, 55.0), Vector2(14.9, 55.0), Vector2(14.9, 54.06), Vector2(9.0, 54.06)],
	},
	# Three ways down, and only one of them is a good one.
	{
		par = 3, color = Color(0.03, 0.3, 0.26), tee = Vector2(4.1, 47.0), cup = Vector2(-9.0, 45.8), away = Vector2(-1, 0),
		rects = [[1.6, 46.2, 3.4, 1.6], [-3.0, 45.0, 4.6, 4.0], [-10.0, 45.0, 6.6, 4.0]],
		walls = [
			[[1.6, 46.2], [5.0, 46.2], [5.0, 47.8], [1.6, 47.8], [1.6, 49.0], [-3.0, 49.0], [-3.0, 45.0], [1.6, 45.0], [1.6, 46.2]],
			[[-3.4, 45.0], [-9.4, 45.0], [-10.0, 45.6], [-10.0, 48.4], [-9.4, 49.0], [-3.4, 49.0]],
		],
		bare = [[[-3.4, 45.0], [-3.4, 49.0]]],
		humps = [[Hump.RAMP, Vector2(3.1, 47.0), Vector2(-1, 0), 1.4, 0.5], [Hump.RAMP, Vector2(-3.1, 47.0), Vector2(-1, 0), 0.2, -0.5]],
		pipes = [[Vector2(-2.2, 45.8), Vector2(-3.55, 47.0)], [Vector2(-2.2, 47.0), Vector2(-3.55, 48.2)], [Vector2(-2.2, 48.2), Vector2(-3.55, 45.8)]],
		pipe_speed = 4.3,
		path = [Vector2(4.1, 47.0), Vector2(-2.2, 48.2), Vector2(-3.5, 45.8), Vector2(-9.0, 45.8)],
	},
	# Mind the traffic, then down the drain.
	{
		par = 3, color = Color(0.3, 0.05, 0.08), tee = Vector2(3.9, 53.4), cup = Vector2(-10.2, 53.4), away = Vector2(-1, 0),
		rects = [[-5.6, 52.2, 10.4, 2.4], [-12.8, 51.3, 7.2, 4.2]],
		walls = [[[-5.6, 52.2], [4.8, 52.2], [4.8, 54.6], [-5.6, 54.6], [-5.6, 54.8], [-6.3, 55.5], [-12.0, 55.5], [-12.8, 54.7], [-12.8, 52.1], [-12.0, 51.3], [-6.3, 51.3], [-5.6, 52.0], [-5.6, 52.2]]],
		humps = [[Hump.RAMP, Vector2(-6.1, 53.4), Vector2(-1, 0), 1.6, 0.35], [Hump.MOUND, Vector2(-10.2, 53.4), 0.25, 1.6, -0.27]],
		toys = [[Vector2(0.6, 53.4), Vector2(0, 1), 0.62, 1.5, 0.0], [Vector2(-2.9, 53.4), Vector2(0, -1), 0.62, 1.9, 1.0]],
		path = [Vector2(3.9, 53.4), Vector2(-10.2, 53.4)],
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
	## In a loop: how far round, and how fast. Aside is how far off its middle.
	var loops := false
	var turn := 0.0
	var turning := 0.0
	var aside := 0.0
	var is_way_back := false
	## In a pipe: which one, and for how much longer.
	var pipe := -1
	var inside := 0.0

	func set_off(from: Vector2, way: Vector2, lift := 0.0, ground := 0.0) -> void:
		place = from
		speed = way
		rise = lift
		high = ground
		flies = lift > 0.0
		loops = false
		pipe = -1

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
var kickers: Array[Vector2] = []
## Each as its middle, its way, how far it goes to both sides, how fast, and
## where it starts. Some are only parked.
var toys := []
## Where it begins, the way in, how far aside it comes out, and how wide the lane
## is to both sides. Or empty.
var loop := []
## In and out.
var pipes := []
var pipe_speed := 0.0
var cliffs := []
## Hilly felt is cut into squares of this size.
var fine := 0.16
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
	kickers.assign(plan.get("kickers", []))
	toys = plan.get("toys", [])
	loop = plan.get("loop", [])
	pipes = plan.get("pipes", [])
	pipe_speed = plan.get("pipe_speed", 0.0)
	cliffs = plan.get("cliffs", [])
	fine = plan.get("fine", fine)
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
	for line: Array in plan.get("bare", []):
		lines.append(_points(line))
	for which_line in lines.size():
		var line := lines[which_line]
		var top := BLOCK_TOP if which_line >= walls.size() else RAIL_TOP
		if which_line >= walls.size() + blocks.size():
			top = CLIFF * 10.0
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
			Hump.KICK:
				# Steeper and steeper, and a bit further than the felt.
				var along: float = (point - hump[1]).dot(hump[2]) / hump[3]
				if along > 0.0 and along < 1.15:
					high += hump[4] * along * along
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
	if ball.loops:
		return _go_round(ball, delta)
	if ball.pipe >= 0:
		return _go_down(ball, delta)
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
	if loop and _enters_loop(ball, from):
		return Fate.ROLLS
	if humps and _leaves_ground(ball, from, delta):
		return Fate.ROLLS
	for i in pipes.size():
		if slower < PIPE_SPEED and ball.place.distance_to(pipes[i][0]) < PIPE:
			ball.pipe = i
			ball.inside = PIPE_SECONDS
			ball.high = height(ball.place)
			ball.knock = 1.2
			return Fate.ROLLS
	if ball.place.distance_to(cup) < cup_radius:
		if slower < cup_speed:
			return Fate.SINKS
		ball.speed *= 1.0 - 2.0 * delta
	for i in _from.size():
		_bounce(ball, _from[i], _way[i], _long[i])
	if gate and is_shut(clock):
		_bounce(ball, gate[0], gate[0].direction_to(gate[1]), gate[0].distance_to(gate[1]))
	_meet_things(ball, clock)
	return Fate.ROLLS if has_on_it(ball.place) else Fate.LEAVES


## Over the top of a hill the ground can drop away faster than a ball falls.
func _leaves_ground(ball: Roll, from: Vector2, delta: float) -> bool:
	var before := height(from)
	if not has_on_it(ball.place):
		# Off the end of a ramp or the side of a bridge.
		if before < CLIFF:
			return false
		ball.flies = true
		ball.high = before + ball.rise * delta
		return true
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
	var from := ball.place
	ball.rise -= PULL * delta
	ball.high += ball.rise * delta
	ball.speed *= 1.0 - AIR_DRAG * delta
	ball.place += ball.speed * delta
	if loop and _enters_loop(ball, from):
		return Fate.ROLLS
	for i in _from.size():
		_bounce(ball, _from[i], _way[i], _long[i], _tops[i])
	if gate and is_shut(clock):
		_bounce(ball, gate[0], gate[0].direction_to(gate[1]), gate[0].distance_to(gate[1]))
	_meet_things(ball, clock)
	var is_over := has_on_it(ball.place)
	var ground := height(ball.place) if is_over else 0.0
	if is_over and ball.high < ground - CLIFF * 1.5 and not has_on_it(from):
		# Against the front of it.
		ball.place = from
		ball.speed *= -0.35
		ball.knock = maxf(ball.knock, 1.5)
		return Fate.ROLLS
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


func _enters_loop(ball: Roll, from: Vector2) -> bool:
	var before: float = (from - loop[0]).dot(loop[1])
	var after: float = (ball.place - loop[0]).dot(loop[1])
	if ball.flies and ball.high > RADIUS:
		return _lands_in_loop(ball, before, after)
	if before * after > 0.0 or before == after:
		return false
	# In at the front, or back in where it came out.
	var is_front := after > before
	var aside: float = (ball.place - loop[0]).dot(loop[2].normalized()) - (0.0 if is_front else loop[2].length())
	if absf(aside) > loop[3]:
		return false
	ball.loops = true
	ball.is_way_back = not is_front
	ball.flies = true
	ball.high = 0.0
	ball.aside = aside
	ball.turn = 0.001 if is_front else TAU - 0.001
	ball.turning = ball.speed.dot(loop[1])
	return true


## One that flies in at the front meets the track further up.
func _lands_in_loop(ball: Roll, before: float, after: float) -> bool:
	var middle := Vector2(0.0, LOOP)
	if after <= 0.0 or Vector2(before, ball.high).distance_to(middle) >= LOOP or Vector2(after, ball.high).distance_to(middle) < LOOP:
		return false
	var aside: float = (ball.place - loop[0]).dot(loop[2].normalized())
	if absf(aside) > loop[3]:
		return false
	ball.turn = Vector2(0.0, -1.0).angle_to(Vector2(after, ball.high) - middle)
	# The track takes it along without a bump, or hard shots would be bad ones.
	ball.turning = ball.speed.dot(loop[1])
	ball.is_way_back = false
	ball.aside = clampf(aside - loop[2].length() * ball.turn / TAU, RADIUS - loop[3], loop[3] - RADIUS)
	ball.loops = true
	ball.knock = 1.5
	return true


## Where the middle of the lane is this far round the loop.
func loop_spot(turn: float) -> Vector2:
	return loop[0] + loop[1] * LOOP * sin(turn) + loop[2] * turn / TAU


func _go_round(ball: Roll, delta: float) -> Fate:
	ball.turning -= LOOP_PULL * sin(ball.turn) * delta
	ball.turning *= 1.0 - DRAG * delta
	ball.turn += ball.turning / LOOP * delta
	ball.high = LOOP * (1.0 - cos(ball.turn))
	ball.place = loop_spot(ball.turn) + loop[2].normalized() * ball.aside
	ball.speed = loop[1] * ball.turning
	var is_out := ball.turn <= 0.0 or ball.turn >= TAU
	if not is_out:
		if cos(ball.turn) > 0.0 or ball.turning * ball.turning > -LOOP_PULL * LOOP * cos(ball.turn):
			return Fate.ROLLS
		# Upside down and too slow. It drops back to where it came from.
		var is_front := not ball.is_way_back
		ball.place = loop[0] + loop[2] * (0.0 if is_front else 1.0) + loop[2].normalized() * ball.aside - loop[1] * (0.12 if is_front else -0.12)
		ball.speed = loop[1] * (-0.7 if is_front else 0.7)
		ball.rise = 0.0
		ball.loops = false
		return Fate.ROLLS
	ball.place = loop[0] + (loop[2] if ball.turn > PI else Vector2.ZERO) + loop[2].normalized() * ball.aside + loop[1] * signf(ball.turning) * 0.001
	ball.high = 0.0
	ball.loops = false
	ball.flies = false
	ball.rise = 0.0
	return Fate.ROLLS


## Out of sight, and out again at the other end.
func _go_down(ball: Roll, delta: float) -> Fate:
	var pipe: Array = pipes[ball.pipe]
	ball.inside -= delta
	ball.flies = true
	ball.speed = away * 0.5
	ball.high = move_toward(ball.high, DOWN_THERE, 4.0 * delta)
	ball.place = pipe[0].lerp(pipe[1], clampf(1.0 - ball.inside / PIPE_SECONDS, 0.0, 1.0)) if ball.high <= DOWN_THERE else ball.place
	if ball.inside > 0.0:
		return Fate.ROLLS
	ball.place = pipe[1]
	ball.speed = away * pipe_speed
	ball.high = height(ball.place)
	ball.rise = 0.0
	ball.flies = false
	ball.pipe = -1
	ball.knock = 1.2
	return Fate.ROLLS


func toy_place(toy: Array, clock: float) -> Vector2:
	return toy[0] + toy[1] * toy[2] * sin(clock * toy[3] + toy[4])


## Round bumpers and toy karts.
func _meet_things(ball: Roll, clock: float) -> void:
	for kicker in kickers:
		var gap := ball.place - kicker
		var deep := KICKER + RADIUS - gap.length()
		if deep > 0.0 and not (ball.flies and ball.high > height(kicker) + KICKER_TOP):
			var out := gap.normalized()
			var into := -ball.speed.dot(out)
			ball.place += out * deep
			if into > 0.0:
				ball.speed += out * (into * (1.0 + KICKS_BACK) + KICK_SPEED)
				ball.knock = maxf(ball.knock, into + 1.0)
	for toy: Array in toys:
		_meet_toy(ball, toy, clock)


## Whether it was in the way.
func _meet_toy(ball: Roll, toy: Array, clock: float) -> bool:
	if ball.flies and ball.high > TOY_TOP:
		return false
	var gap := ball.place - toy_place(toy, clock)
	var way: Vector2 = toy[1]
	var spot := Vector2(gap.dot(way), gap.dot(way.orthogonal()))
	var near := spot.clamp(-TOY, TOY)
	var out := spot - near
	var deep := RADIUS - out.length()
	if deep <= 0.0:
		return false
	if ball.flies and ball.high > TOY_TOP * 0.6 and ball.rise < 0.0:
		# Off the bonnet.
		ball.high = TOY_TOP
		ball.rise *= -0.5
		ball.knock = maxf(ball.knock, 1.5)
		return true
	if out == Vector2.ZERO:
		# Right inside: out by the nearest side.
		var room := TOY - spot.abs()
		out = Vector2(signf(spot.x), 0.0) if room.x < room.y else Vector2(0.0, signf(spot.y))
		deep = minf(room.x, room.y) + RADIUS
	out = out.normalized()
	var moves: Vector2 = way * toy[2] * toy[3] * cos(clock * toy[3] + toy[4])
	ball.speed -= moves
	_push_off(ball, way * out.x + way.orthogonal() * out.y, deep)
	ball.speed += moves
	return true


## Whether a kart has just run into a ball that lies still.
func nudge(ball: Roll, clock: float) -> bool:
	for toy: Array in toys:
		if toy[2] and _meet_toy(ball, toy, clock):
			ball.rise = 0.0
			return ball.speed != Vector2.ZERO
	return false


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
	if loop:
		var along: float = (loop[0] - from).dot(loop[1]) / maxf(way.dot(loop[1]), 0.001)
		if along > 0.0:
			far = minf(far, along)
	for kicker in kickers:
		var gap := kicker - from
		if gap.dot(way) > 0.0 and absf(gap.cross(way)) < KICKER + RADIUS:
			far = minf(far, gap.dot(way) - KICKER)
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

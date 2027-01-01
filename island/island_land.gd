class_name IslandLand
## The shape of a battle map: where the land is, how high, and where things go.
## This one is Crash Island: a horseshoe of sand, grass and hills around a lagoon.
## Another map is one of these with other numbers, see IslandGround.land.
## Places along it are told by how far round they are, as an angle from the
## closed end, and how far out from the middle of the land.

const LEVEL_HEIGHT := 2.1
const POST_ROOM := 27.0
const RUNWAY_HALF := Vector2(56.0, 7.5)

var center := Vector2(0.0, -60.0)
## Of the line down the middle of the land, where the road runs.
var radius := 165.0
## The land goes this far round both ways.
var span := 2.18
var reach := Rect2(-232.0, -300.0, 464.0, 404.0)
## What the picture on the map shows, seen from straight above.
var shown := Rect2(-372.0, -366.0, 744.0, 556.0)
## The ships, see IslandShip.
var ships: Array[Vector3] = [Vector3(-330.0, 0.0, -72.0), Vector3(330.0, 0.0, -72.0)]
## How far round the flags are, and how far out from the road.
var posts: Array[Vector2] = [Vector2(-1.95, 14.0), Vector2(-0.96, 8.0), Vector2(0.0, -13.0), Vector2(0.96, -14.0), Vector2(1.95, 14.0)]
var post_names: Array[String] = ["Fuel Dock", "Dent Hill", "Skid Strip", "Bumper Huts", "Crash Site"]
## The ones that stand on a hill, where the ground isn't made level for them.
var hill_post := 1
var runway := Vector2(0.0, -244.0)
## Water goes right through the land this far round on both sides, and the road
## goes over it on a bridge. See IslandBridge.
var cut := 1.46
## Where the bunker with the radio is, and how high the hill is there.
var bunker := Vector2(-0.96, 20.0)
## Each hill as where it is, how high, how wide on top and at the foot.
var hills: Array = []
## Where the ground is level for what stands there, and from where to where that
## goes over into the rest: the bunker, and the small ones at the tips.
var level_spots: Array = [[Vector3(-151.6, 7.9, -166.1), 6.8, 11.0], [Vector3(-138.7, LEVEL_HEIGHT, 29.5), 4.8, 8.0], [Vector3(138.7, LEVEL_HEIGHT, 29.5), 4.8, 8.0]]
## Dug into the ground, each as the line down its middle: above the beaches where
## boats land, and in front of the bunker. One for each flag.
var trenches: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-186.0, -37.0), Vector2(-183.6, -29.0), Vector2(-186.4, -21.0), Vector2(-184.4, -13.0)]),
	PackedVector2Array([Vector2(-164.9, -164.4), Vector2(-164.1, -171.2), Vector2(-159.9, -176.2), Vector2(-153.9, -179.3)]),
	PackedVector2Array([Vector2(-14.0, -263.5), Vector2(-5.5, -260.8), Vector2(3.0, -263.5), Vector2(12.0, -261.0)]),
	PackedVector2Array([Vector2(166.0, -167.0), Vector2(169.0, -159.0), Vector2(166.0, -151.0), Vector2(168.4, -143.0)]),
	PackedVector2Array([Vector2(186.0, -36.0), Vector2(183.6, -28.0), Vector2(186.4, -20.0), Vector2(184.4, -12.0)]),
]
## Rows of teeth that run out into the water, as how far round and on which side.
var jetties: Array[Vector2] = [Vector2(-1.27, -1.0), Vector2(0.8, -1.0), Vector2(1.27, -1.0), Vector2(-0.52, 1.0), Vector2(0.78, 1.0)]


func _init() -> void:
	_set_up()


func _set_up() -> void:
	hills = [
		[spot(bunker.x, bunker.y), 6.0, 15.0, 39.0],
		[spot(-1.62, 17.0), 3.6, 3.0, 15.0], [spot(-1.29, -17.0), 2.4, 2.0, 12.0], [spot(-0.5, -18.0), 3.2, 3.0, 16.0],
		[spot(0.5, 18.0), 3.6, 3.0, 16.0], [spot(0.47, -19.0), 2.4, 2.0, 13.0], [spot(1.29, 18.0), 3.4, 3.0, 15.0],
		[spot(1.63, -16.0), 2.4, 2.0, 12.0],
	]


func ground_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/ground.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("runway", runway)
	return paint


func sea_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/sea.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("center", center)
	paint.set_shader_parameter("radius", radius)
	paint.set_shader_parameter("span", span)
	paint.set_shader_parameter("cut", cut)
	return paint


func sea_bottom() -> Color:
	return Color(0.1, 0.42, 0.5)


#region Shape

## A place on the map by how far round and how far out from the road it is.
func spot(round_by: float, out_by: float) -> Vector2:
	return center + Vector2(sin(round_by), -cos(round_by)) * (radius + out_by)


## The other way around: x is how far round, y how far out.
func round_of(x: float, z: float) -> Vector2:
	var gap := Vector2(x, z) - center
	return Vector2(atan2(gap.x, -gap.y), gap.length() - radius)


## How far out from the road the land ends there. Wider at the flags. The sea
## knows the same, see sea.gdshader.
func half_width(round_by: float) -> float:
	return 40.0 + 7.0 * cos(round_by * 6.5) + 9.0 * exp(-round_by * round_by * 9.0) + 1.6 * sin(round_by * 23.0) + 1.1 * sin(round_by * 41.0 + 1.0)


## Across the closest channel, where 0 is the middle of it and more is further
## round, and how far out from the road.
func cut_gap(x: float, z: float) -> Vector2:
	var by := cut if x > 0.0 else -cut
	var gap := Vector2(x, z) - center
	return Vector2(gap.dot(Vector2(cos(by), sin(by))), gap.dot(Vector2(sin(by), -cos(by))) - radius)


## The other way around, on the side of `x`.
func beside_cut(x: float, there: Vector2) -> Vector2:
	var by := cut if x > 0.0 else -cut
	return center + Vector2(cos(by), sin(by)) * there.x + Vector2(sin(by), -cos(by)) * (radius + there.y)


## The same as shore, for the closest channel alone.
func channel(x: float, z: float) -> float:
	return 1.18 - 0.034 * absf(cut_gap(x, z).x)


## 1 where the land ends, less inland and more out at sea. Knows the channels.
func shore(x: float, z: float) -> float:
	var out := coast(x, z)
	var into := channel(x, z)
	# With rounded corners where one meets the other.
	var share := clampf(0.5 + (into - out) / 0.24, 0.0, 1.0)
	return lerpf(out, into, share) + 0.12 * share * (1.0 - share)


## The same without the channels.
func coast(x: float, z: float) -> float:
	var gap := Vector2(x, z) - center
	var round_by := clampf(atan2(gap.x, -gap.y), -span, span)
	return (gap - Vector2(sin(round_by), -cos(round_by)) * radius).length() / half_width(round_by)


## Straight to the closest water.
func way_to_water(x: float, z: float) -> Vector3:
	if channel(x, z) > coast(x, z):
		var into := beside_cut(x, Vector2(0.0, cut_gap(x, z).y)) - Vector2(x, z)
		return Vector3(into.x, 0.0, into.y).normalized() if into.length() > 0.5 else Vector3.ZERO
	var gap := Vector2(x, z) - center
	var round_by := clampf(atan2(gap.x, -gap.y), -span, span)
	var way := (gap - Vector2(sin(round_by), -cos(round_by)) * radius).normalized()
	return Vector3(way.x, 0.0, way.y)


## How high the ground is. The sea is at 0.
func height(x: float, z: float) -> float:
	var out := shore(x, z)
	if out > 1.3:
		return -3.6
	var found := LEVEL_HEIGHT * (1.0 - smoothstep(0.8, 0.97, out)) - 3.6 * smoothstep(0.93, 1.22, out)
	var inland := 1.0 - smoothstep(0.74, 0.92, out)
	if inland <= 0.0:
		return found
	var here := Vector2(x, z)
	# The tips are all sand.
	var sand := smoothstep(-1.0, 9.0, past_tip(x, z))
	found -= inland * sand * 0.92
	var is_wild := (1.0 - 0.7 * sand) * _away_from_posts(here)
	is_wild *= smoothstep(0.0, 9.0, runway_gap(x, z)) * smoothstep(15.0, 27.0, absf(cut_gap(x, z).x))
	found += inland * is_wild * (0.45 * sin(x * 0.11 + 0.5) * cos(z * 0.09) + 0.25 * sin(x * 0.23 + z * 0.17))
	for hill: Array in hills:
		var far := here.distance_to(hill[0])
		if far < hill[3]:
			found += is_wild * inland * hill[1] * (1.0 - smoothstep(hill[2], hill[3], far))
	return _levelled(here, found)


## Or the hill would come through the floor.
func _levelled(here: Vector2, found: float) -> float:
	for level: Array in level_spots:
		found = lerpf(level[0].y, found, smoothstep(level[1], level[2], here.distance_to(Vector2(level[0].x, level[0].z))))
	return found


func _away_from_posts(here: Vector2) -> float:
	var away := 1.0
	for i in posts.size():
		if i != hill_post:
			away *= smoothstep(POST_ROOM, POST_ROOM + 9.0, here.distance_to(spot(posts[i].x, posts[i].y)))
	return away


## How far beyond where the land starts to end at that side of the lagoon.
func past_tip(x: float, z: float) -> float:
	var side := 1.0 if x > 0.0 else -1.0
	return (Vector2(x, z) - spot(span * side, 0.0)).dot(Vector2(cos(span) * side, sin(span)))


## On the road, or right around a flag.
func is_trodden(x: float, z: float) -> bool:
	return road_gap(x, z) < 3.0 or posts.any(func(post: Vector2) -> bool: return Vector2(x, z).distance_to(spot(post.x, post.y)) < 12.0)


## The color of the ground there, for what lies over something buried.
func cover(x: float, z: float) -> Color:
	if is_trodden(x, z):
		return Color(0.77, 0.6, 0.35)
	return Color(0.94, 0.82, 0.57) if height(x, z) < 1.6 else Color(0.42, 0.65, 0.16)


## How far from the middle of the road.
func road_gap(x: float, z: float) -> float:
	var there := round_of(x, z)
	var beyond := maxf(absf(there.x) - posts[4].x, 0.0) * radius
	return Vector2(there.y, beyond).length()


## How far outside of the runway, or 0 on it.
func runway_gap(x: float, z: float) -> float:
	return Vector2(maxf(absf(x - runway.x) - RUNWAY_HALF.x, 0.0), maxf(absf(z - runway.y) - RUNWAY_HALF.y, 0.0)).length()


## Which way the small bunkers look: out over the sand at the tips.
func looks_out(at: Vector3) -> float:
	var side := signf(at.x)
	return atan2(-cos(span) * side, -sin(span))


## Whether nothing may stand or grow there, apart from the road and the runway.
func is_bare(_x: float, _z: float, _room: float) -> bool:
	return false


func is_ice(_x: float, _z: float) -> bool:
	return false


## Somewhere on the land, or a bit off it.
func any_place(luck: RandomNumberGenerator) -> Vector2:
	return spot(luck.randf_range(-span - 0.2, span + 0.2), luck.randf_range(-50.0, 50.0))

#endregion
#region Ways

## Which of two places is closer to where the others come from: the sea.
func is_in_front(there: Vector2, other: Vector2) -> bool:
	return shore(there.x, there.y) >= shore(other.x, other.y)


## The closest dry place, apart from the channels.
func ashore(x: float, z: float) -> Vector2:
	var there := round_of(x, z)
	var by := clampf(there.x, -span, span)
	var half := half_width(by) * 0.8
	return spot(by, clampf(there.y, -half, half))


## Along the road, to where it passes that flag.
func road(from: Vector3, which: int, step: float) -> PackedVector2Array:
	return _round(clampf(round_of(from.x, from.z).x, posts[0].x, posts[-1].x), posts[which].x, step)


func _round(by: float, end: float, step: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	while absf(end - by) > step:
		by = move_toward(by, end, step)
		found.append(spot(by, 0.0))
	found.append(spot(end, 0.0))
	return found


## Which side of the land a boat there goes along: 1 for the outside.
func sea_side(from: Vector3) -> float:
	return 1.0 if round_of(from.x, from.z).y > 0.0 else -1.0

#endregion

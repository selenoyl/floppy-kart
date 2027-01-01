class_name SnowLand
extends IslandLand
## Cold Snap: a round island with a road around it, a frozen lake in the middle
## that planes start from, two rivers from there to the sea, a hill with radars
## and a mountain in the south with a slope down to a ski jump on the lake.

## How high the ice is, and how wide and long the lake is from its middle.
const ICE := 0.5
const LAKE := Vector2(78.0, 46.0)
const BANK := 0.13
## How far in from the road the rivers start.
const SPRING := 26.0
## How quickly it gets deep: meters from the edge of the land to twice that.
const SHELF := 45.0
const MOUNTAIN := 17.0
## How far along and across the top is flat, and where it ends.
const RIDGE_LONG := Vector2(8.0, 88.0)
const RIDGE_WIDE := Vector2(9.0, 44.0)
const SLOPE_HALF := 9.0
## From the middle of the lake to where the slope ends and starts.
const SLOPE := Vector2(45.5, 106.0)
## The way from the road down to the lake, in the north.
const WAY_DOWN: Array[Vector2] = [Vector2(0.0, -172.0), Vector2(0.0, -108.0)]
const LAKE_POST := 2
## The middle of each wood, as how far round and how far out.
const WOODS: Array[Vector2] = [Vector2(-1.2, -20.0), Vector2(-1.15, 28.0), Vector2(-0.35, -30.0), Vector2(-0.3, 26.0), Vector2(0.33, 30.0), Vector2(0.45, -24.0), Vector2(1.2, -18.0), Vector2(1.17, 26.0),
		Vector2(-1.78, -28.0), Vector2(1.78, -28.0), Vector2(-2.6, 30.0), Vector2(2.6, 30.0), Vector2(-2.55, -34.0), Vector2(2.55, -34.0), Vector2(2.95, 30.0), Vector2(-2.95, 32.0)]


func _set_up() -> void:
	radius = 112.0
	span = PI
	reach = Rect2(-190.0, -250.0, 380.0, 380.0)
	shown = Rect2(-330.0, -306.0, 660.0, 493.0)
	ships = [Vector3(-292.0, 0.0, -72.0), Vector3(292.0, 0.0, -72.0)]
	posts = [Vector2(-2.15, 16.0), Vector2(-0.85, -12.0), Vector2(0.0, -100.0), Vector2(0.85, 6.0), Vector2(2.15, 16.0)]
	post_names = ["Codfish Pier", "Camp Splinter", "Thin Ice", "Radar Hill", "Snowed Inn"]
	hill_post = 3
	runway = Vector2(0.0, -38.0)
	cut = 1.5
	bunker = Vector2(0.85, 20.0)
	hills = [
		[spot(bunker.x, bunker.y), 8.0, 20.0, 48.0], [spot(-1.22, -16.0), 3.0, 3.0, 16.0], [spot(-0.42, 24.0), 4.0, 4.0, 19.0],
		[spot(0.38, -22.0), 3.2, 3.0, 17.0], [spot(1.24, -14.0), 2.8, 2.0, 14.0], [spot(-1.72, 20.0), 2.6, 2.0, 13.0], [spot(1.72, 20.0), 2.6, 2.0, 13.0],
		[spot(-0.3, -24.0), 2.6, 2.0, 14.0],
	]
	level_spots = []
	for level: Array in [[bunker, LEVEL_HEIGHT + 7.9, 6.8, 11.0], [Vector2(-1.2, 34.0), LEVEL_HEIGHT, 4.8, 8.0], [Vector2(1.2, 34.0), LEVEL_HEIGHT, 4.8, 8.0],
			[Vector2(-0.18, -41.0), LEVEL_HEIGHT, 9.0, 14.0], [Vector2(PI - 0.13, 0.0), LEVEL_HEIGHT + MOUNTAIN - 0.3, 5.4, 9.0], [Vector2(PI + 0.13, 0.0), LEVEL_HEIGHT + MOUNTAIN - 0.3, 5.4, 9.0]]:
		var at := spot(level[0].x, level[0].y)
		level_spots.append([Vector3(at.x, level[1], at.y), level[2], level[3]])
	trenches = [
		_zigzag(-1.87, 28.0), _zigzag(-0.66, 27.0), PackedVector2Array([Vector2(14.0, -114.6), Vector2(22.0, -117.0), Vector2(30.0, -114.6), Vector2(38.0, -116.8)]),
		_zigzag(0.34, 27.0), _zigzag(1.87, 28.0),
	]
	jetties = [Vector2(-0.33, 1.0), Vector2(0.33, 1.0), Vector2(-1.13, 1.0), Vector2(1.13, 1.0), Vector2(-2.45, 1.0), Vector2(2.45, 1.0)]


## The line of a trench along the shore.
func _zigzag(by: float, out: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	for i in 4:
		found.append(spot(by + (i - 1.5) * 8.0 / (radius + out), out + (1.3 if i % 2 else -1.3)))
	return found


func ground_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://snow/ground.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("runway", runway)
	paint.set_shader_parameter("lake", Vector4(center.x, center.y, LAKE.x, LAKE.y))
	return paint


## The sea gets a picture of how far it is from the land.
func sea_paint() -> ShaderMaterial:
	var size := 160
	var picture := Image.create(size, size, false, Image.FORMAT_RF)
	for x in size:
		for y in size:
			var at := reach.position + reach.size * (Vector2(x, y) + Vector2.ONE * 0.5) / size
			picture.set_pixel(x, y, Color(shore(at.x, at.y), 0, 0))
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://snow/sea.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("shores", ImageTexture.create_from_image(picture))
	paint.set_shader_parameter("reach", Vector4(reach.position.x, reach.position.y, reach.size.x, reach.size.y))
	return paint


func sea_bottom() -> Color:
	return Color(0.07, 0.2, 0.28)


#region Shape

func half_width(round_by: float) -> float:
	return 52.0 + 3.6 * cos(round_by * 3.0) + 2.6 * cos(round_by * 5.0 + 1.0) + 1.5 * sin(round_by * 11.0) + 1.0 * sin(round_by * 19.0 + 1.0)


func coast(x: float, z: float) -> float:
	var there := round_of(x, z)
	return 1.0 + (there.y - half_width(there.x)) / SHELF


## The rivers come from the lake.
func channel(x: float, z: float) -> float:
	var there := cut_gap(x, z)
	return 1.18 - 0.034 * Vector2(there.x, minf(there.y + SPRING, 0.0)).length()


func way_to_water(x: float, z: float) -> Vector3:
	var there := cut_gap(x, z)
	if channel(x, z) > coast(x, z):
		var into := beside_cut(x, Vector2(0.0, maxf(there.y, -SPRING))) - Vector2(x, z)
		return Vector3(into.x, 0.0, into.y).normalized() if into.length() > 0.5 else Vector3.ZERO
	var way := (Vector2(x, z) - center).normalized()
	return Vector3(way.x, 0.0, way.y)


func height(x: float, z: float) -> float:
	var out := shore(x, z)
	if out > 1.3:
		return -3.6
	var found := LEVEL_HEIGHT * (1.0 - smoothstep(0.8, 0.97, out)) - 3.6 * smoothstep(0.93, 1.22, out)
	var inland := 1.0 - smoothstep(0.74, 0.92, out)
	if inland <= 0.0:
		return found
	var here := Vector2(x, z)
	var is_wild := _away_from_posts(here) * smoothstep(15.0, 27.0, absf(cut_gap(x, z).x))
	found += inland * is_wild * (0.5 * sin(x * 0.1 + 0.5) * cos(z * 0.08) + 0.25 * sin(x * 0.23 + z * 0.17)) * (1.0 - _on_slope(x, z))
	for hill: Array in hills:
		var far := here.distance_to(hill[0])
		if far < hill[3]:
			found += is_wild * inland * hill[1] * (1.0 - smoothstep(hill[2], hill[3], far))
	found += inland * _mountain(x, z)
	found = _levelled(here, found)
	return lerpf(ICE, found, smoothstep(1.0, 1.0 + BANK, lake_share(x, z)))


## Less than 1 on the lake, 1 at its edge.
func lake_share(x: float, z: float) -> float:
	return ((Vector2(x, z) - center) / LAKE).length()


func cover(x: float, z: float) -> Color:
	if is_ice(x, z):
		return Color(0.52, 0.74, 0.84)
	return Color(0.64, 0.635, 0.655) if is_trodden(x, z) else Color(0.88, 0.92, 0.98)


func is_ice(x: float, z: float) -> bool:
	return lake_share(x, z) < 1.0


## 1 on the slope of the ski jump, 0 beside it.
func _on_slope(x: float, z: float) -> float:
	return (1.0 - smoothstep(SLOPE_HALF, SLOPE_HALF + 6.0, absf(x))) * smoothstep(0.0, 6.0, z - center.y - 30.0) if z < center.y + radius else 0.0


func _mountain(x: float, z: float) -> float:
	var there := round_of(x, z)
	var along := absf(wrapf(there.x - PI, -PI, PI)) * radius
	var tall := MOUNTAIN * (1.0 - smoothstep(RIDGE_LONG.x, RIDGE_LONG.y, along)) * (1.0 - smoothstep(RIDGE_WIDE.x, RIDGE_WIDE.y, absf(there.y)))
	# Straight down to the ice, where the ground around it is higher than that.
	var down := (MOUNTAIN + LEVEL_HEIGHT - ICE) * clampf((there.y + radius - SLOPE.x) / (SLOPE.y - SLOPE.x), 0.0, 1.0) + ICE - LEVEL_HEIGHT
	return lerpf(tall, down, _on_slope(x, z))


func past_tip(_x: float, _z: float) -> float:
	return -100.0


func road_gap(x: float, z: float) -> float:
	var at := Vector2(x, z)
	return minf(super(x, z), at.distance_to(Geometry2D.get_closest_point_to_segment(at, WAY_DOWN[0], WAY_DOWN[1])))


func looks_out(at: Vector3) -> float:
	return -round_of(at.x, at.z).x


func is_bare(x: float, z: float, room: float) -> bool:
	# One has to see something from the trenches.
	var at := Vector2(x, z)
	for line in trenches:
		if at.distance_to(line[1]) > 30.0:
			continue
		for i in line.size() - 1:
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])) < 9.0 + room:
				return true
	return lake_share(x, z) < 1.1 + room / LAKE.y or absf(x) < SLOPE_HALF + 3.0 + room and z > center.y and z < center.y + radius + 14.0


## Mostly in the woods.
func any_place(luck: RandomNumberGenerator) -> Vector2:
	var by := luck.randf_range(-PI, PI)
	var at := center + Vector2(sin(by), -cos(by)) * sqrt(luck.randf()) * (radius + half_width(by) + 4.0)
	if luck.randf() < 0.65:
		var wood: Vector2 = WOODS[luck.randi() % WOODS.size()]
		var around := luck.randf_range(-PI, PI)
		at = spot(wood.x, wood.y) + Vector2(sin(around), cos(around)) * sqrt(luck.randf()) * 24.0
	return at

#endregion
#region Ways

## From the trench by the lake one looks out over the ice.
func is_in_front(there: Vector2, other: Vector2) -> bool:
	if lake_share(there.x, there.y) < 1.5:
		return lake_share(there.x, there.y) <= lake_share(other.x, other.y)
	return super(there, other)


func ashore(x: float, z: float) -> Vector2:
	var there := round_of(x, z)
	return spot(there.x, minf(there.y, half_width(there.x) - 9.0))


func road(from: Vector3, which: int, step: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	var by := clampf(round_of(from.x, from.z).x, posts[0].x, posts[-1].x)
	if lake_share(from.x, from.z) < 1.15:
		if which == LAKE_POST:
			return [spot(posts[which].x, posts[which].y)]
		# By the only way up to the road.
		found.append_array([WAY_DOWN[1], WAY_DOWN[0].lerp(WAY_DOWN[1], 0.4)])
		by = 0.0
	found.append_array(_round(by, posts[which].x, step))
	if which == LAKE_POST:
		found.append_array([WAY_DOWN[0].lerp(WAY_DOWN[1], 0.4), WAY_DOWN[1], spot(posts[which].x, posts[which].y + 10.0)])
	return found


func sea_side(_from: Vector3) -> float:
	return 1.0

#endregion

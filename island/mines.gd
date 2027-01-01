class_name Mines
extends Node3D
## The landmines on a battle map. Everyone carries a few, and buries them where
## there is ground. They are hard to see, but the team that buried them has a
## little flag next to each. Whoever steps or drives on one of the other team's
## flies. The host decides, and tells everyone every now and then.

const MOST_EACH := 3
const MOST := 36
## From the middle of whoever buries it, and how far apart they have to be.
const AHEAD := 0.95
const APART := 1.6
## Until it works, so that nobody buries one right under somebody.
const ARMED_AFTER := 1.0
## How close to its middle a foot has to come, and how close a bullet.
const STEP := 0.62
const SIZE := 0.24
const KNEES := 0.9
## A click, just long enough to hear it.
const CLICK_SECONDS := 0.22
const POWER := 1.3
## Under what drives over it, this much of the way to its middle. From there it
## goes up rather than back.
const UNDER := 0.72
const SPIN := 2.6
## Other bangs this close set it off too.
const HEARS := 3.2
const HEARS_AFTER := 0.16
const SECONDS_BETWEEN_NEWS := 2.0
const NEWS_BYTES := 14
const SEEN_FROM := 60.0
const FLAG_SEEN_FROM := 130.0

class Mine:
	var id: int
	var team: int
	var at: Vector3
	var by: Dummy
	var age := 0.0
	## Once someone has stepped on it: until it goes off. And whoever gets the
	## credit, if it isn't the one who buried it.
	var fuse := -1.0
	var node: Node3D

var battle: Battle
var all: Array[Mine] = []

var _next_id := 0
var _until_news := 0.0
var _shown_to := FlagMatch.NOBODY
## By the color of the ground.
var _mounds := {}
var _flags: Array[Mesh] = []
var _click := AudioStreamPlayer3D.new()


func _init() -> void:
	name = "Mines"
	add_to_group("bang_sensitive")
	for color in SoccerMatch.COLORS:
		_flags.append(_build_flag(color))
	_click.unit_size = 8.0
	_click.max_distance = 50.0
	add_child(_click)


func clear() -> void:
	for mine: Mine in all.duplicate():
		_drop(mine)
	_tell()


#region Burying

## Where that one would bury a mine right now, or INF if there is no ground.
func place_for(dummy: Dummy) -> Vector3:
	if dummy.state != Dummy.State.ON_FOOT or dummy.is_afloat() or not dummy.is_on_floor():
		return Vector3.INF
	var at := dummy.global_position + Items.way_of(dummy) * AHEAD
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 1.1, Dummy.WORLD | Dummy.KARTS | Dummy.PROPS))
	# Not through a floor or a deck, nor into the sea.
	if hit.is_empty() or not battle.is_ground(hit.collider) or hit.normal.y < 0.75 or hit.position.y < battle.lowest_ground():
		return Vector3.INF
	if all.any(func(mine: Mine) -> bool: return mine.at.distance_to(hit.position) < APART):
		return Vector3.INF
	return hit.position


## Host only. Returns whether there was room for one.
func bury(dummy: Dummy) -> bool:
	var at := place_for(dummy)
	var team := battle.game.team_of(dummy)
	if not at.is_finite() or team < 0 or not battle.game.is_on():
		return false
	var own := all.filter(func(mine: Mine) -> bool: return mine.by == dummy and mine.fuse < 0.0)
	if own.size() >= MOST_EACH:
		_drop(own[0])
	elif all.size() >= MOST:
		_drop(all[0])
	_next_id = (_next_id + 1) % 256
	var mine := _add(_next_id, team, at)
	mine.by = dummy
	_tell()
	return true


## How many friends of that team have buried close to there.
func near(at: Vector3, team: int, reach: float) -> int:
	return all.filter(func(mine: Mine) -> bool: return mine.team == team and mine.at.distance_to(at) < reach).size()

#endregion
#region Going off

func _physics_process(delta: float) -> void:
	_show_flags()
	if not multiplayer.is_server():
		return
	_until_news -= delta
	if _until_news <= 0.0:
		_tell()
	for mine: Mine in all.duplicate():
		mine.age += delta
		if mine.fuse >= 0.0:
			mine.fuse -= delta
			if mine.fuse < 0.0:
				_go_off(mine, null)
	if all.is_empty() or not battle.game.is_on():
		return
	for there in battle.game.players:
		if there.back_in < 0.0 and is_instance_valid(there.dummy) and battle._safe.get(there.dummy, 0.0) <= 0.0:
			_feel(there)
	for mine in all:
		if mine.fuse < 0.0 and mine.age >= ARMED_AFTER and battle.is_crowd_on(mine.at, STEP):
			mine.fuse = CLICK_SECONDS
			_tell_click(mine)


## Whether that one is on top of one.
func _feel(there: FlagMatch.Player) -> void:
	var dummy := there.dummy
	var ride := dummy.kart
	if ride and ride.everyone()[0] != dummy:
		return
	var is_down := dummy.state == Dummy.State.LIMP
	var at := ride.global_position if ride else dummy.torso.global_position if is_down else dummy.global_position
	var reach := ride.half_size() + Vector2.ONE * 0.1 if ride else Vector2.ZERO
	for mine in all:
		if mine.team == there.team or mine.fuse >= 0.0 or mine.age < ARMED_AFTER:
			continue
		var gap := mine.at - at
		if absf(gap.x) > 6.0 or absf(gap.z) > 6.0 or absf(gap.y) > 2.5:
			continue
		if ride:
			var inside := ride.global_transform.affine_inverse() * mine.at
			if ride.is_on_ground() and absf(inside.x) < reach.x and absf(inside.z) < reach.y:
				_go_off(mine, ride)
				return
		elif Vector2(gap.x, gap.z).length() < STEP and absf(gap.y) < KNEES:
			mine.fuse = CLICK_SECONDS
			_tell_click(mine)
			return


func _go_off(mine: Mine, ride: Kart) -> void:
	if mine not in all:
		return
	var by: Dummy = mine.by if is_instance_valid(mine.by) else null
	var at := mine.at + Vector3.UP * 0.15
	_drop(mine)
	_tell()
	if ride:
		at = at.lerp(Vector3(ride.global_position.x, at.y, ride.global_position.z), UNDER)
		if by:
			get_tree().call_group("feats", "credit", by, "mined_rides")
	battle.items.explode(at, by, POWER, Items.Event.KABOOM)
	if ride and not ride.obeys_host and not ride.is_puppet:
		ride.angular_velocity += ride.global_basis * Vector3(randf_range(0.5, 1.0), 0.0, randf_range(-1.0, 1.0)) * SPIN * ride.push_share()


## Something else blew up nearby.
func feel_bang(at: Vector3, _power: float, by: Dummy) -> void:
	if not multiplayer.is_server():
		return
	for mine in all:
		if mine.fuse < 0.0 and mine.at.distance_to(at) < HEARS:
			_light(mine, by, HEARS_AFTER)


## The first one a shot meets on its way, or INF. It goes off.
func hit(from: Vector3, to: Vector3, by: Dummy) -> Vector3:
	var best: Mine = null
	var closest := INF
	for mine in all:
		var middle := mine.at + Vector3.UP * 0.06
		var near_to := Geometry3D.get_closest_point_to_segment(middle, from, to)
		if near_to.distance_to(middle) < SIZE and from.distance_to(near_to) < closest:
			closest = from.distance_to(near_to)
			best = mine
	if best == null:
		return Vector3.INF
	if multiplayer.is_server():
		_light(best, by, 0.0)
	return best.at + Vector3.UP * 0.06


## Somebody else's doing now.
func _light(mine: Mine, by: Dummy, seconds: float) -> void:
	mine.fuse = seconds
	if by:
		mine.by = by

#endregion
#region On every PC

func _add(id: int, team: int, at: Vector3) -> Mine:
	var mine := Mine.new()
	mine.id = id
	mine.team = team
	mine.at = at
	mine.node = Node3D.new()
	var look := MeshInstance3D.new()
	var cover := battle.ground_color(at.x, at.z)
	if cover not in _mounds:
		_mounds[cover] = _build_mound(cover)
	look.mesh = _mounds[cover]
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.visibility_range_end = SEEN_FROM
	mine.node.add_child(look)
	var flag := MeshInstance3D.new()
	flag.name = "Flag"
	flag.mesh = _flags[team]
	flag.visible = team == _shown_to
	flag.visibility_range_end = FLAG_SEEN_FROM
	flag.position = Vector3(0.3, 0, 0)
	mine.node.add_child(flag)
	add_child(mine.node)
	# As the ground slopes there.
	var slope := Vector3(battle.ground_height(at.x - 0.3, at.z) - battle.ground_height(at.x + 0.3, at.z), 0.6, battle.ground_height(at.x, at.z - 0.3) - battle.ground_height(at.x, at.z + 0.3)).normalized()
	mine.node.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, slope)) * Basis(Vector3.UP, id * 2.4), at)
	mine.node.reset_physics_interpolation()
	all.append(mine)
	_sound(at, preload("res://sounds/plunk.wav"), 0.7)
	return mine


func _drop(mine: Mine) -> void:
	mine.node.queue_free()
	all.erase(mine)


## Only whoever buried them knows where they are.
func _show_flags() -> void:
	var mine_is := battle.game.team_of(battle.player)
	if mine_is == _shown_to:
		return
	_shown_to = mine_is
	for mine in all:
		mine.node.get_node("Flag").visible = mine.team == _shown_to


func _sound(at: Vector3, what: AudioStream, pitch: float) -> void:
	_click.global_position = at
	_click.stream = what
	_click.pitch_scale = pitch
	_click.play()


func _tell() -> void:
	_until_news = SECONDS_BETWEEN_NEWS
	if battle == null or battle.sync == null or not multiplayer.is_server():
		return
	var news := StreamPeerBuffer.new()
	for mine in all:
		news.put_u8(mine.id)
		news.put_u8(mine.team)
		for axis in 3:
			news.put_float(mine.at[axis])
	for id: int in battle.sync.people():
		if id != 1:
			_take.rpc_id(id, all.size(), news.data_array)


@rpc("authority", "reliable")
func _take(count: int, news: PackedByteArray) -> void:
	var from := StreamPeerBuffer.new()
	from.data_array = news
	var gone := all.duplicate()
	# An empty array on its own gets lost on the way, so how many comes along.
	@warning_ignore("integer_division")
	for i in mini(count, news.size() / NEWS_BYTES):
		var id := from.get_u8()
		var team := from.get_u8()
		var at := Vector3(from.get_float(), from.get_float(), from.get_float())
		var known := all.filter(func(mine: Mine) -> bool: return mine.id == id and mine.at.distance_to(at) < 0.1)
		if known:
			gone.erase(known[0])
		elif team < _flags.size() and at.is_finite():
			_add(id, team, at)
	for mine: Mine in gone:
		_drop(mine)


func _tell_click(mine: Mine) -> void:
	_hear_click(mine.at)
	if battle.sync:
		for id: int in battle.sync.people():
			if id != 1:
				_hear_click.rpc_id(id, mine.at)


@rpc("authority", "reliable")
func _hear_click(at: Vector3) -> void:
	_sound(at, preload("res://sounds/click.wav"), 0.8)

#endregion
#region What they look like

## A bit of loose ground with a plate and three prongs sticking out.
static func _build_mound(cover: Color) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 11
	var rings: Array[Vector2] = [Vector2(0.34, -0.03), Vector2(0.23, 0.02), Vector2(0.125, 0.038)]
	for ring in 2:
		for i in sides:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var number := (i + step.y) % sides
				var turn := TAU * number / sides
				var out: Vector2 = rings[ring + step.x]
				# Nobody digs a perfect circle.
				var wide := out.x * (1.0 + (0.09 * sin(number * 2.3) if ring + step.x < 2 else 0.0))
				corners.append(Vector3(cos(turn) * wide, out.y, sin(turn) * wide))
			# Lit like the ground around it.
			_quad(tool, corners, cover if ring == 0 else cover.darkened(0.12), Vector3.UP, true)
	var green := Color(0.4, 0.44, 0.29)
	_tube(tool, Vector3(0, 0.012, 0), 0.13, 0.066, 11, green)
	_tube(tool, Vector3(0, 0.053, 0), 0.05, 0.022, 9, green.darkened(0.3))
	for i in 3:
		var turn := TAU * i / 3.0
		_tube(tool, Vector3(cos(turn) * 0.027, 0.082, sin(turn) * 0.027), 0.006, 0.04, 5, Color(0.5, 0.5, 0.48))
	return _painted(tool)


static func _build_flag(color: Color) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(tool, Vector3(0, 0.27, 0), 0.011, 0.66, 6, Color(0.82, 0.8, 0.74))
	var top := Vector3(0, 0.59, 0)
	var low := Vector3(0, 0.39, 0)
	var tip := Vector3(0.27, 0.49, 0)
	for side: float in [1.0, -1.0]:
		tool.set_normal(Vector3(0, 0, side))
		tool.set_color(color.srgb_to_linear())
		for corner: Vector3 in ([top, tip, low] if side > 0.0 else [top, low, tip]):
			tool.add_vertex(corner + Vector3(0, 0, side * 0.006))
	# Its edges.
	for edge: Array in [[top, tip, Vector3(0.35, 0.94, 0)], [tip, low, Vector3(0.35, -0.94, 0)]]:
		_quad(tool, [edge[0] + Vector3(0, 0, -0.006), edge[1] + Vector3(0, 0, -0.006), edge[1] + Vector3(0, 0, 0.006), edge[0] + Vector3(0, 0, 0.006)], color, edge[2])
	return _painted(tool)


static func _painted(tool: SurfaceTool) -> Mesh:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	# Put in as linear ones, see _quad.
	paint.roughness = 0.85
	tool.set_material(paint)
	return tool.commit()


## Seen from where it points to, whichever way round its corners are.
static func _quad(tool: SurfaceTool, corners: Array, color: Color, faces := Vector3.UP, is_flat := false) -> void:
	var normal: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	var order := [0, 2, 1, 0, 3, 2] if normal.dot(faces) > 0.0 else [0, 1, 2, 0, 2, 3]
	tool.set_normal(faces if is_flat else normal if normal.dot(faces) > 0.0 else -normal)
	tool.set_color(color.srgb_to_linear())
	for i: int in order:
		tool.add_vertex(corners[i])


static func _tube(tool: SurfaceTool, middle: Vector3, radius: float, tall: float, sides: int, color: Color) -> void:
	var up := Vector3.UP * tall / 2.0
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides)) * radius
		var b := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides)) * radius
		_quad(tool, [middle + a - up, middle + b - up, middle + b + up, middle + a + up], color, a + b)
		tool.set_normal(Vector3.UP)
		tool.set_color(color.srgb_to_linear())
		for corner: Vector3 in [middle + up, middle + a + up, middle + b + up]:
			tool.add_vertex(corner)

#endregion

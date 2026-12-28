class_name Saucers
extends SpaceHazard
## Flying saucers that go up and down a stretch of the road. Whoever drives into
## the light gets lifted out of the race, and put back further along. Or further
## back. When there is a malfunction the rest of the family comes by.

const HOVER := 11.0
const SWEEP := 26.0
const PERIOD := 8.0
const LIGHT_SECONDS := 3.6
## The light flickers for so long first.
const WARNING := 1.0
const REACH := 2.4
const LIFT := 8.6
const HELD_SECONDS := 1.15
const TOSS := 15.0
const TOSS_BACK := 9.0
const TOSS_UP := 3.0
const BACK_CHANCE := 0.3
const FLEET := 9
const FLEET_SPEED := 15.0
const FROM_ABOVE := 70.0
## Above the mine, and dark.
const OVER_MINE := 21.0

const HULL := Color(0.74, 0.77, 0.83)
const DARK := Color(0.28, 0.3, 0.36)
const GREEN := Color(0.45, 0.85, 0.35)

@export var road: TrackRoad
## The stretch each one keeps to, in meters along the road.
@export var zones: Array[Vector2] = []
@export var mine := Vector2.ZERO

## Above 0, this is the whole family.
var fleet_seconds := 0.0

var _saucers: Array[Node3D] = []
var _age := 0.0
## Host only: who is being held, since when and by which.
var _caught := {}
var _was_lit: Array[bool] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if fleet_seconds > 0.0:
		top_level = true
	for i in _count():
		var saucer := _new_saucer(i)
		add_child(saucer)
		_saucers.append(saucer)
		_was_lit.append(false)


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [self]


func new_fleet(seconds: float) -> Saucers:
	var fleet := Saucers.new()
	fleet.name = "Fleet"
	fleet.road = road
	fleet.mine = mine
	fleet.fleet_seconds = seconds
	fleet._level = _level
	fleet.set_meta("level", _level)
	return fleet


func _enter_tree() -> void:
	if has_meta("level"):
		# Not part of the scene, so it has no owner to ask.
		_level = get_meta("level")
		ready.connect(func() -> void: _level = get_meta("level"), CONNECT_ONE_SHOT)


func _count() -> int:
	return FLEET if fleet_seconds > 0.0 else zones.size()


func _new_saucer(i: int) -> Node3D:
	var saucer := Node3D.new()
	saucer.name = "Saucer%d" % i
	var parts: Array = [
		[BayShapes.tube(1.7, 3.3, 0.8, 24), BayShapes.at(0, 0.4, 0), HULL],
		[BayShapes.tube(3.3, 1.2, 0.7, 24), BayShapes.at(0, -0.35, 0), HULL.darkened(0.25)],
		[BayShapes.tube(1.2, 0.9, 0.3, 18), BayShapes.at(0, -0.8, 0), DARK],
		[BayShapes.tube(1.1, 1.75, 0.35, 18), BayShapes.at(0, 0.95, 0), DARK],
		# Somebody has to drive it.
		[BayShapes.ball(1.0, 14), BayShapes.at(0, 1.75, 0, Vector3.ZERO, Vector3(0.72, 0.85, 0.66)), GREEN],
	]
	for side: float in [-1.0, 1.0]:
		parts.append([BayShapes.ball(1.0, 10), BayShapes.at(side * 0.3, 1.8, -0.54, Vector3(0, 0, side * -24), Vector3(0.2, 0.3, 0.15)), Color(0.03, 0.03, 0.04)])
		parts.append(BayShapes.stick(Vector3(side * 0.2, 2.45, 0), Vector3(side * 0.42, 3.0, 0), 0.05, GREEN))
		parts.append([BayShapes.ball(0.13, 8), BayShapes.at(side * 0.42, 3.05, 0), Color(1.0, 0.85, 0.2)])
	var hull := MeshInstance3D.new()
	hull.name = "Hull"
	hull.mesh = BayShapes.together(parts)
	saucer.add_child(hull)
	var lamps := []
	for k in 12:
		var way := Vector2.from_angle(k * TAU / 12) * 3.2
		lamps.append([BayShapes.ball(0.2, 8), BayShapes.at(way.x, 0.04, way.y), Color.WHITE])
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.9, 1.5, 0.5)
	var ring := MeshInstance3D.new()
	ring.name = "Lamps"
	ring.mesh = BayShapes.together(lamps)
	ring.material_override = glow
	saucer.add_child(ring)
	var light := ShaderMaterial.new()
	light.shader = preload("res://moon/beam.gdshader")
	var cone := BayShapes.tube(0.85, REACH, HOVER, 24)
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	beam.mesh = cone
	beam.position.y = -0.9 - HOVER / 2.0
	beam.material_override = light
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	saucer.add_child(beam)
	var sound := AudioStreamPlayer3D.new()
	sound.name = "Sound"
	sound.stream = preload("res://sounds/shield.wav")
	sound.pitch_scale = 0.6
	sound.unit_size = 14.0
	sound.max_distance = 120.0
	saucer.add_child(sound)
	return saucer


## Where one is: along the road, to the right of it, and above it.
func _spot(i: int, time: float) -> Vector3:
	if fleet_seconds > 0.0:
		var along := fposmod(road.length * (i + 0.5) / FLEET - time * FLEET_SPEED, road.length)
		var here := smoothstep(0.0, 1.6, time) * smoothstep(0.0, 1.6, fleet_seconds - time)
		return Vector3(along, 3.8 * sin(time * 1.1 + i * 2.0), HOVER + FROM_ABOVE * (1.0 - here) + OVER_MINE * _over_mine(along))
	var share := pingpong(time / SWEEP + i * 0.5, 1.0)
	return Vector3(lerpf(zones[i].x, zones[i].y, smoothstep(0.0, 1.0, share)), 3.6 * sin(time * 0.55 + i), HOVER)


func _over_mine(along: float) -> float:
	return smoothstep(mine.x - 26.0, mine.x - 6.0, along) * smoothstep(mine.y + 26.0, mine.y + 6.0, along)


## How bright its light is, from 0 to 1. Only at 1 does it lift anything.
func _light(i: int, time: float) -> float:
	if fleet_seconds > 0.0:
		var spot := _spot(i, time)
		return 1.0 if spot.z < HOVER + 0.6 else 0.0
	var passed := fposmod(time + i * PERIOD * 0.4, PERIOD)
	if passed < WARNING:
		return 0.4 if fposmod(passed * 6.0, 1.0) > 0.5 else 0.0
	return 1.0 if passed < WARNING + LIGHT_SECONDS else 0.0


func _time_drawn() -> float:
	return _age if fleet_seconds > 0.0 else super()


func _process(delta: float) -> void:
	if fleet_seconds > 0.0:
		_age += delta
	var time := _time_drawn()
	for i in _saucers.size():
		var spot := _spot(i, time)
		var saucer := _saucers[i]
		var at := road.place_on(spot.x, spot.y).origin
		var way := -road.place_on(spot.x).basis.z.slide(Vector3.UP).normalized()
		saucer.global_transform = Transform3D(Basis.looking_at(way) * Basis(Vector3.BACK, 0.13 * sin(time * 1.7 + i)), at + Vector3.UP * (spot.z + 0.25 * sin(time * 2.3 + i)))
		saucer.get_node("Lamps").rotation.y = time * 1.5
		var light := _light(i, time)
		var beam: MeshInstance3D = saucer.get_node("Beam")
		beam.visible = light > 0.0
		beam.set_instance_shader_parameter("strength", light)
		# The light goes straight down however the saucer tilts.
		beam.global_transform = Transform3D(Basis.IDENTITY, saucer.global_position + Vector3.DOWN * (0.9 + HOVER / 2.0))
		if light == 1.0 and not _was_lit[i]:
			saucer.get_node("Sound").play()
		_was_lit[i] = light == 1.0


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server():
		return
	for who: Variant in _caught.keys():
		if not is_instance_valid(who):
			_caught.erase(who)
			continue
		_caught[who][0] += delta
		if _caught[who][0] >= HELD_SECONDS:
			_drop(who)
			_caught.erase(who)


func _hurt() -> void:
	var time := _age if fleet_seconds > 0.0 else _level.time
	for i in _count():
		if _light(i, time) < 1.0:
			continue
		var spot := _spot(i, time)
		var foot := road.place_on(spot.x, spot.y).origin
		for kart in _karts_to_hit():
			if kart not in _caught and _is_in_light(kart.global_position, foot):
				_remember(kart)
				_hit_lately[kart] = 4.0
				_caught[kart] = [0.0]
				var pull := (foot - kart.global_position).slide(Vector3.UP) * 0.9
				_level.items.happen(Items.Event.SPROING, kart.global_position)
				_level.items.shove(kart, pull + Vector3.UP * LIFT - kart.linear_velocity)
				if kart.driver:
					get_tree().call_group("feats", "credit", kart.driver, "abductions")
		for dummy in _people_to_hit():
			if dummy not in _caught and _is_in_light(dummy.torso.global_position, foot):
				_remember(dummy)
				_hit_lately[dummy] = 4.0
				_caught[dummy] = [0.0]
				dummy.knock_out(Vector3.UP * LIFT)


static func _is_in_light(at: Vector3, foot: Vector3) -> bool:
	var gap := at - foot
	return Vector2(gap.x, gap.z).length() < REACH and gap.y < HOVER - 1.0 and gap.y > -1.5


## Down the road with them, one way or the other.
func _drop(who: Node3D) -> void:
	var way := -road.place_on(road.distance_along(who.global_position)).basis.z.slide(Vector3.UP).normalized()
	var toss := way * (-TOSS_BACK if randf() < BACK_CHANCE else TOSS) + Vector3.UP * TOSS_UP
	if who is Kart:
		_level.items.shove(who, toss - who.linear_velocity)
	elif (who as Dummy).kart == null:
		(who as Dummy).knock_out(toss * 0.7)

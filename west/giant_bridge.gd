class_name GiantBridge
extends Node3D
## A trestle over the canyon, full of dynamite. The first one across in a race
## lights the fuse. After that there is only a very big jump. The host decides
## when it blows, and Race.flags tells everyone.

const LIT := 1
const BLOWN := 2

## How far onto the bridge the fuse is, and how long it burns.
const FUSE_AT := 14.0
const FUSE_SECONDS := 2.2
const PLANK := 1.1
const POSTS_EVERY := 11.0
## Going over the edge at this speed or more gets anyone across.
const LEAST_SPEED := 13.0
const LEAP_UP := 24.0
const SLOWEST_LEAP := 34.0
const FASTEST_LEAP := 39.0
const SECONDS_BETWEEN_LEAPS := 3.0
const BLAST_UP := 23.0
const THROWS_OUT := 0.35
const SCRAPS := 130
const SCRAP_SECONDS := 6.0
const FIREBALL_SECONDS := 0.7

@export var road: TrackRoad
@export var wood: Material
@export var old_wood: Material
@export var red: Material
@export var fire: Material
@export var sign_title: Label3D
@export var sign_text: Label3D

var is_blown := false

var _is_lit := false
var _fuse_left := 0.0
## Karts and people in the air, and how long since they left.
var _leaping := {}
var _scraps: Array[Array] = []
var _scrap_age := SCRAP_SECONDS
var _lip := Transform3D.IDENTITY
var _span := 0.0

var _whole := Node3D.new()
var _broken := Node3D.new()
var _deck := StaticBody3D.new()
var _kicker := StaticBody3D.new()
var _flying := MultiMeshInstance3D.new()

@onready var _level: RaceTrack = owner
@onready var _race: Race = owner.get_node("Race")
@onready var _spark: CPUParticles3D = $Spark
@onready var _smoke: CPUParticles3D = $Smoke


func _ready() -> void:
	# Its own -z runs along the bridge from the near edge.
	_lip = road.place_on(road.jump_from)
	_span = road.jump_to - road.jump_from
	global_transform = _lip
	for part: Node3D in [_whole, _broken, _deck, _kicker, _flying]:
		add_child(part)
	_build_whole()
	_build_broken()
	_build_scraps()
	_show_whole()


## Things that are only seen when it blows, for the loading screen to draw.
func hidden_looks() -> Array[Node3D]:
	var ball := _new_fireball()
	ball.show()
	var scrap := MeshInstance3D.new()
	scrap.mesh = _flying.multimesh.mesh
	var looks: Array[Node3D] = [ball, scrap, _smoke.duplicate(0), _spark.duplicate(0), _new_scraps(1)]
	return looks


## Some on the bridge while it lasts, and some where the jump goes.
func coin_spots() -> Array:
	var found := []
	for i in 6:
		found.append([road.place_on(lerpf(road.jump_from, road.jump_to, (i + 0.5) / 6.0), 0.0, RaceTrack.COIN_HEIGHT).origin, Coins.GOLD])
	var lip := road.place_on(road.jump_from)
	for i in 5:
		var seconds := 0.45 + i * 0.39
		var up := LEAP_UP * seconds - 9.0 * seconds * seconds + 2.4
		found.append([lip * Vector3(0, up, -34.0 * seconds), Coins.RED if i == 2 else Coins.GOLD])
	return found


# ---- what the host decides

func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		_watch_the_fuse(delta)
	for who: Variant in _leaping.keys():
		if not is_instance_valid(who):
			_leaping.erase(who)
			continue
		_leaping[who] += delta
		var is_over: bool = who is Kart and who.wheels_on_ground > 2 and _ahead_of_lip(who) > _span
		if is_over and multiplayer.is_server() and who.driver:
			get_tree().call_group("feats", "credit", who.driver, "giant_leaps")
		if is_over or _leaping[who] > SECONDS_BETWEEN_LEAPS:
			_leaping.erase(who)
	if is_blown:
		for kart: Kart in get_tree().get_nodes_in_group("karts"):
			if not kart.is_puppet and kart not in _leaping:
				_leap(kart, kart.linear_velocity)
		for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
			if not dummy.is_puppet and not dummy.obeys_host and dummy.state == Dummy.State.ON_FOOT and dummy not in _leaping:
				_leap(dummy, dummy.velocity * 4.0)


func _watch_the_fuse(delta: float) -> void:
	if _race.phase != Race.Phase.RACING or _race.flags & BLOWN:
		return
	if _race.flags & LIT:
		_fuse_left -= delta
		if _fuse_left <= 0.0:
			_race.raise_flag(BLOWN)
			_throw_everyone()
		return
	for racer in _race.racers:
		var who: Node3D = racer.dummy.kart if racer.dummy.kart else racer.dummy
		if is_on(who) and _ahead_of_lip(who) > FUSE_AT:
			_race.raise_flag(LIT)
			_fuse_left = FUSE_SECONDS
			get_tree().call_group("feats", "credit", racer.dummy, "bridges")
			return


func is_on(who: Node3D) -> bool:
	var local := global_transform.affine_inverse() * who.global_position
	return -local.z > -1.5 and -local.z < _span + 1.0 and absf(local.x) < road.edge + 0.6 and local.y > -1.5 and local.y < 6.0


func _ahead_of_lip(who: Node3D) -> float:
	return -(global_transform.affine_inverse() * who.global_position).z


func _throw_everyone() -> void:
	var forward := -global_basis.z
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if not is_on(kart):
			continue
		var push := Vector3.UP * BLAST_UP * randf_range(0.8, 1.15) + forward * randf_range(-6.0, 10.0) + global_basis.x * randf_range(-4.0, 4.0)
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "bridge_blasts")
			if randf() < THROWS_OUT:
				kart.driver.knock_out(push + kart.linear_velocity * 0.4)
		kart.dent(0.7)
		_level.items.shove(kart, push - kart.linear_velocity * 0.25)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and is_on(dummy):
			get_tree().call_group("feats", "credit", dummy, "bridge_blasts")
			dummy.knock_out(Vector3.UP * BLAST_UP + forward * randf_range(-8.0, 14.0))


## The blown up end sticks up like a ramp, and whoever hits it fast flies.
## Every PC does this for its own kart, the same way.
func _leap(who: Node3D, velocity: Vector3) -> void:
	var local := global_transform.affine_inverse() * who.global_position
	var speed := -(global_basis.inverse() * velocity).z
	if -local.z < -1.2 or -local.z > 3.5 or absf(local.x) > road.edge or local.y < -1.0 or local.y > 5.0 or speed < LEAST_SPEED:
		return
	_leaping[who] = 0.0
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var seconds := 2.0 * LEAP_UP / gravity
	# Lands well inside the road.
	var aside := (clampf(local.x, -4.5, 4.5) * 0.7 - local.x) / seconds
	var wanted := global_basis * Vector3(aside, LEAP_UP, -clampf(speed, SLOWEST_LEAP, FASTEST_LEAP))
	if who is Kart:
		who.shift(Vector3.ZERO, Quaternion.IDENTITY, wanted - who.linear_velocity)
		who.wish_for_trick()
	else:
		(who as Dummy).go_limp(wanted)
	if multiplayer.is_server():
		_level.items.happen(Items.Event.SPROING, who.global_position)


# ---- what everyone sees

func _process(delta: float) -> void:
	if _race.flags & LIT and not _is_lit:
		_is_lit = true
		_spark.emitting = true
		$Hiss.play()
		_set_sign("LIT", "HURRY")
	if _is_lit and not is_blown:
		_spark.position = Vector3(road.edge - 0.3, 1.3, -minf(FUSE_AT + (_span - FUSE_AT) * (1.0 - $Hiss.get_playback_position() / FUSE_SECONDS), _span))
	if _race.flags & BLOWN and not is_blown:
		_blow()
	elif _race.flags == 0 and (is_blown or _is_lit):
		_show_whole()
	if _scrap_age < SCRAP_SECONDS:
		_scrap_age += delta
		_move_scraps()
		_flying.visible = _scrap_age < SCRAP_SECONDS


func _set_sign(title: String, text: String) -> void:
	sign_title.text = title
	sign_text.text = text


func _show_whole() -> void:
	is_blown = false
	road.is_bridged = true
	_is_lit = false
	_leaping.clear()
	_spark.emitting = false
	_scrap_age = SCRAP_SECONDS
	_flying.hide()
	_whole.show()
	_broken.hide()
	_set_solid(_deck, true)
	_set_solid(_kicker, false)
	_set_sign("GIANT BRIDGE", "PROBABLY FINE")


func _blow() -> void:
	is_blown = true
	road.is_bridged = false
	_spark.emitting = false
	$Hiss.stop()
	_whole.hide()
	_broken.show()
	_set_solid(_deck, false)
	_set_solid(_kicker, true)
	_set_sign("BRIDGE OUT", "FLOOR IT")
	$Kaboom.play()
	_smoke.restart()
	_scrap_age = 0.0
	_flying.show()
	for scrap in _scraps:
		scrap[0] = Vector3(randf_range(-9.0, 9.0), 0.3, -randf() * _span)
		scrap[1] = Vector3(randf_range(-9.0, 9.0), randf_range(14.0, 36.0), randf_range(-9.0, 9.0))
		scrap[2] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		scrap[3] = randf_range(3.0, 11.0)
	_move_scraps()
	for i in 7:
		_burst(Vector3(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0), -_span * (i + 0.5) / 7.0), i * 0.07)
	$Word.show()
	$Word.position = Vector3(0, 13, -_span / 2.0)
	var tween := create_tween()
	tween.tween_property($Word, "scale", Vector3.ONE, 0.25).from(Vector3.ONE * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property($Word, "position:y", 19.0, 1.8)
	tween.tween_callback($Word.hide)


func _burst(at: Vector3, wait: float) -> void:
	var ball := _new_fireball()
	add_child(ball)
	ball.position = at
	var tween := create_tween()
	tween.tween_interval(wait)
	tween.tween_callback(ball.show)
	tween.tween_property(ball, "scale", Vector3.ONE * randf_range(7.0, 11.0), FIREBALL_SECONDS * 0.35).from(Vector3.ONE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ball, "scale", Vector3.ONE * 0.05, FIREBALL_SECONDS * 0.65).set_ease(Tween.EASE_IN)
	tween.tween_callback(ball.queue_free)


func _new_fireball() -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	mesh.material = fire
	ball.mesh = mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.hide()
	return ball


func _move_scraps() -> void:
	var gravity := Vector3.DOWN * 18.0
	for i in _scraps.size():
		var scrap: Array = _scraps[i]
		var at: Vector3 = scrap[0] + scrap[1] * _scrap_age + gravity * _scrap_age * _scrap_age / 2.0
		_flying.multimesh.set_instance_transform(i, Transform3D(Basis(scrap[2], scrap[3] * _scrap_age), at))


# ---- building it

func _set_solid(body: StaticBody3D, is_solid: bool) -> void:
	for shape: CollisionShape3D in body.get_children().filter(func(node: Node) -> bool: return node is CollisionShape3D):
		shape.set_deferred("disabled", not is_solid)


func _build_whole() -> void:
	var width := road.edge * 2.0 + 1.0
	var planks: Array[Transform3D] = []
	var luck := RandomNumberGenerator.new()
	luck.seed = 4
	for i in ceili(_span / PLANK):
		planks.append(Transform3D(Basis(Vector3.UP, luck.randf_range(-0.012, 0.012)), Vector3(luck.randf_range(-0.25, 0.25), -0.15, -(i + 0.5) * _span / ceili(_span / PLANK))))
	_whole.add_child(_many(planks, Vector3(width, 0.3, PLANK * 0.93), wood))
	var beams: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for height: float in [0.55, 1.05]:
			beams.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, _span)), Vector3(side * (road.edge + 0.25), height, -_span / 2.0)))
		for x: float in [3.5, 8.5]:
			beams.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2, 3.2, _span)), Vector3(side * x, -0.75, -_span / 2.0)))
	_whole.add_child(_many(beams, Vector3(0.3, 0.28, 1.0), old_wood))
	var posts: Array[Transform3D] = []
	for i in int(_span / 3.0) + 1:
		for side: float in [-1.0, 1.0]:
			posts.append(Transform3D(Basis.IDENTITY, Vector3(side * (road.edge + 0.25), 0.5, -i * 3.0)))
	_whole.add_child(_many(posts, Vector3(0.3, 1.3, 0.3), old_wood))
	_whole.add_child(_trestles(_lip.origin.y + 1.0, []))
	var boxes: Array[Transform3D] = []
	for i in roundi(_span / POSTS_EVERY) - 1:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * 7.4, -2.2, -(i + 1) * POSTS_EVERY)
			boxes.append(Transform3D(Basis.IDENTITY, at))
			var label := Label3D.new()
			label.text = "TNT"
			label.font = $Word.font
			label.font_size = 160
			label.pixel_size = 0.01
			label.outline_size = 0
			label.double_sided = false
			label.position = at + Vector3(0, 0, 1.12)
			_whole.add_child(label)
	_whole.add_child(_many(boxes, Vector3(3.4, 2.0, 2.2), red))
	add_deck_shapes(width)


func add_deck_shapes(width: float) -> void:
	_deck.physics_material_override = PhysicsMaterial.new()
	_deck.physics_material_override.friction = 0.1
	_add_box(_deck, Vector3(width, 0.6, _span + 0.2), Transform3D(Basis.IDENTITY, Vector3(0, -0.3, -_span / 2.0)))
	for side: float in [-1.0, 1.0]:
		_add_box(_deck, Vector3(0.5, 1.3, _span), Transform3D(Basis.IDENTITY, Vector3(side * (road.edge + 0.25), 0.55, -_span / 2.0)))


func _build_broken() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var stumps: Array[float] = []
	for i in 40:
		stumps.append(luck.randf_range(0.12, 0.72))
	_broken.add_child(_trestles(_lip.origin.y + 1.0, stumps))
	# The near end bent up into a ramp, and the far end hanging down.
	var up: Array[Transform3D] = []
	for i in 17:
		var x := -road.edge + 0.6 + i * (road.edge * 2.0 - 1.2) / 16.0
		var tilt := Basis(Vector3.RIGHT, 0.2 + luck.randf_range(-0.02, 0.035)) * Basis(Vector3.UP, luck.randf_range(-0.03, 0.03))
		up.append(Transform3D(tilt, Vector3(x, 0.92, 4.7 + luck.randf_range(-0.5, 0.2))))
	_broken.add_child(_many(up, Vector3(1.12, 0.22, 10.2), wood))
	var down: Array[Transform3D] = []
	for i in 12:
		down.append(Transform3D(Basis(Vector3.RIGHT, luck.randf_range(0.7, 1.4)) * Basis(Vector3.UP, luck.randf_range(-0.2, 0.2)), Vector3(-9.0 + i * 1.6, -2.6, -_span + 1.0)))
	_broken.add_child(_many(down, Vector3(1.0, 0.25, 6.0), wood))
	var ramp := ConvexPolygonShape3D.new()
	var edge := road.edge
	ramp.points = PackedVector3Array([
		Vector3(-edge, 0.0, 9.9), Vector3(edge, 0.0, 9.9), Vector3(-edge, 2.0, -0.2), Vector3(edge, 2.0, -0.2), Vector3(-edge, -0.4, -0.2), Vector3(edge, -0.4, -0.2),
	])
	var shape := CollisionShape3D.new()
	shape.shape = ramp
	_kicker.add_child(shape)


## Rows of legs down to the river with crossed braces, or what is left of them.
func _trestles(depth: float, stumps: Array[float]) -> Node3D:
	var legs: Array[Transform3D] = []
	for i in roundi(_span / POSTS_EVERY) - 1:
		var z := -(i + 1) * POSTS_EVERY
		for j in 4:
			var tall := depth * (stumps[i * 4 + j] if stumps else 1.0)
			var spread := (j - 1.5) * 5.6
			legs.append(_beam(Vector3(spread * 1.45, -depth, z), Vector3(spread * 1.45, -depth, z).lerp(Vector3(spread, -0.6, z), tall / depth)))
		if stumps:
			continue
		for level in 3:
			var low := -depth + level * (depth - 1.5) / 3.0
			var high := low + (depth - 1.5) / 3.0
			var wide := lerpf(12.2, 8.6, level / 3.0)
			legs.append(_beam(Vector3(-wide, low, z), Vector3(wide * 0.93, high, z)))
			legs.append(_beam(Vector3(wide, low, z), Vector3(-wide * 0.93, high, z)))
			legs.append(_beam(Vector3(-wide * 0.95, high, z), Vector3(wide * 0.95, high, z)))
	return _many(legs, Vector3(0.7, 1.0, 0.7), old_wood)


## A box one metre tall, stretched from one point to another.
func _beam(from: Vector3, to: Vector3) -> Transform3D:
	var way := to - from
	var side := Vector3.BACK if absf(way.normalized().z) < 0.9 else Vector3.RIGHT
	var x := way.cross(side).normalized()
	return Transform3D(Basis(x, way, x.cross(way).normalized()), (from + to) / 2.0)


func _many(places: Array[Transform3D], size: Vector3, material: Material) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = places.size()
	for i in places.size():
		made.multimesh.set_instance_transform(i, places[i])
	return made


func _add_box(body: StaticBody3D, size: Vector3, at: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.transform = at
	body.add_child(shape)


func _build_scraps() -> void:
	var made := _new_scraps(SCRAPS)
	_flying.multimesh = made.multimesh
	made.free()
	_flying.custom_aabb = AABB(Vector3(-60, -40, -120), Vector3(120, 110, 180))
	_flying.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in SCRAPS:
		_scraps.append([Vector3.ZERO, Vector3.ZERO, Vector3.UP, 0.0])


func _new_scraps(count: int) -> MultiMeshInstance3D:
	var places: Array[Transform3D] = []
	places.resize(count)
	places.fill(Transform3D.IDENTITY)
	return _many(places, Vector3(0.9, 0.22, 4.2), wood)

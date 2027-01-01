class_name IslandBridge
extends Node3D
## A wooden road bridge over one of the two channels. A shell, a bomb or two
## rockets take out its middle, and a while later it is back, plank by plank.
## The host decides, and tells everyone every now and then. Boats fit under it.
## Its own -z runs along the road, further round the island.

enum State { WHOLE, DOWN, MENDING }

## Half as long as it is, half of what can be blown out, and how far up it bends.
const HALF := 12.9
const GAP := 4.3
const RISE := 1.45
const HALF_WIDTH := 3.15
const RAIL_AT := 2.95
const PLANK := 0.43
const PLANK_THICK := 0.12
const BEAM_THICK := 0.3
## The rails and what holds them go from one of these to the next, on both sides.
const JOINTS: Array[float] = [0.0, 2.15, 4.3, 6.45, 8.6, 10.75, 12.6]
## Where the poles are that it stands on.
const PILES: Array[float] = [4.75, 9.0]
const BOTTOM := -3.8
const ASIDE := 4.0

## How much it takes, how close that has to be, and how soon it is forgotten.
const TOUGHNESS := 1.15
const REACH := 6.0
const FORGETS_AFTER := 25.0
const DOWN_SECONDS := 300.0
const MENDING_SECONDS := 4.0
const SECONDS_BETWEEN_NEWS := 2.0
const SCRAPS := 26
const SCRAP_SECONDS := 2.6

var battle: IslandBattle
## Which channel: -1 or 1.
var side := 1.0
var state := State.WHOLE
## Until it gets mended, or since that began.
var clock := 0.0

var _worn := 0.0
var _since_hit := INF
var _until_news := 0.0
## The beams and rails of the middle, what is left of them, and the planks and
## what to stand on in between: outer ones first.
var _frame := Node3D.new()
var _stumps := Node3D.new()
var _planks: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _shapes: Array[Array] = [[], []]
var _solid := StaticBody3D.new()
var _middle := StaticBody3D.new()
var _shown := -1
var _scraps := MultiMeshInstance3D.new()
var _flights: Array[Array] = []
var _scrap_age := SCRAP_SECONDS
var _smoke := CPUParticles3D.new()
var _crack := AudioStreamPlayer3D.new()
var _hammer := AudioStreamPlayer3D.new()

var _woods: Array[Material] = []
var _dark: Material
var _known := {}
var _burnt: Material


## How high its planks are, that far from the middle along the road.
static func top(along: float) -> float:
	var share := along / HALF
	return IslandGround.LEVEL_HEIGHT + 0.02 + RISE * maxf(1.0 - share * share, 0.0)


## The top of the bridge there, or -INF where there is none.
static func deck_at(x: float, z: float) -> float:
	var there := IslandGround.cut_gap(x, z)
	return top(there.x) if absf(there.x) < HALF and absf(there.y) < HALF_WIDTH else -INF


func _init(shell: IslandShell, which_side: float) -> void:
	side = which_side
	name = "BridgeEast" if side > 0.0 else "BridgeWest"
	var at := IslandGround.spot(IslandGround.land.cut * side, 0.0)
	transform = Transform3D(Basis(Vector3.UP, IslandGround.along(IslandGround.land.cut * side)), Vector3(at.x, 0, at.y))
	_woods = [shell._wood(IslandShell.WOOD.lightened(0.06)), shell._wood(IslandShell.WOOD.darkened(0.1)), shell._wood(IslandShell.BAMBOO.darkened(0.3))]
	_dark = shell._wood(IslandShell.DARK_WOOD)
	_burnt = shell._wood(IslandShell.DARK_WOOD.darkened(0.6))
	for part: Node3D in [_frame, _stumps, _planks[0], _planks[1], _solid, _middle, _scraps, _smoke, _crack, _hammer]:
		add_child(part)
	_frame.name = "Frame"
	_stumps.name = "Stumps"
	_build()
	_build_stumps()
	_build_scraps()
	_smoke.emitting = false
	_smoke.amount = 34
	_smoke.lifetime = 2.2
	_smoke.mesh = ShotLooks.cloud()
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke.gravity = Vector3.UP * 1.6
	_smoke.spread = 180.0
	_smoke.initial_velocity_max = 0.7
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(HALF_WIDTH - 0.4, 0.2, GAP)
	_smoke.position.y = top(0.0)
	for sound: AudioStreamPlayer3D in [_crack, _hammer]:
		sound.unit_size = 14.0
		sound.max_distance = 150.0
		sound.position.y = top(0.0)
	_crack.stream = preload("res://sounds/crash.wav")
	_hammer.stream = preload("res://sounds/bonk.wav")
	_show_state()
	# For robots: around the rails, and not through them.
	for rail: float in [-1.0, 1.0]:
		shell._block(transform * Vector3(rail * HALF_WIDTH, 0, 0), Vector2(0.35, HALF + 0.4), rotation.y)


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_frame, _stumps, _planks[0], _planks[1]]


func _ready() -> void:
	add_to_group("bang_sensitive")


#region What the host decides

func is_whole() -> bool:
	return state == State.WHOLE


## Host only: something blew up somewhere. See Items.explode.
func feel_bang(at: Vector3, power: float, by: Dummy) -> void:
	if state != State.WHOLE:
		return
	var there := to_local(at)
	var gap := Vector3(maxf(absf(there.x) - HALF_WIDTH, 0.0), there.y - top(clampf(there.z, -GAP, GAP)), maxf(absf(there.z) - GAP, 0.0)).length()
	var worth := power * (1.0 - gap / REACH)
	if worth <= 0.15:
		return
	_worn += worth
	_since_hit = 0.0
	if _worn < TOUGHNESS:
		return
	if is_instance_valid(by) and by:
		get_tree().call_group("feats", "credit", by, "bridges_downed")
	_go_to(State.DOWN, DOWN_SECONDS)
	_tell()


## Before each battle.
func mend() -> void:
	_worn = 0.0
	_go_to(State.WHOLE, 0.0)
	_tell()


func _physics_process(delta: float) -> void:
	_fly_scraps(delta)
	_since_hit += delta
	_smoke.emitting = state == State.WHOLE and _worn > 0.4 or state == State.DOWN and clock > DOWN_SECONDS - 9.0
	if state == State.MENDING:
		clock = minf(clock + delta, MENDING_SECONDS)
		_show_state()
	elif state == State.DOWN:
		clock = maxf(clock - delta, 0.0)
	if not multiplayer.is_server():
		return
	if _since_hit > FORGETS_AFTER:
		_worn = 0.0
	if state == State.DOWN and clock == 0.0 and not _is_in_the_way():
		_go_to(State.MENDING, 0.0)
		_tell()
	elif state == State.MENDING and clock == MENDING_SECONDS:
		mend()
	_until_news -= delta
	if _until_news <= 0.0:
		_tell()


## Nobody wants to end up inside a plank.
func _is_in_the_way() -> bool:
	for group: String in ["dummies", "karts"]:
		for who: Node3D in get_tree().get_nodes_in_group(group):
			var there := to_local(who.global_position)
			if absf(there.x) < HALF_WIDTH + 1.5 and absf(there.z) < GAP + 1.5 and there.y > 1.3 and there.y < top(0.0) + 2.0:
				return true
	return false


func _tell() -> void:
	_until_news = SECONDS_BETWEEN_NEWS
	if battle == null or battle.sync == null or not multiplayer.is_server():
		return
	for id: int in battle.sync.people():
		if id != 1:
			_take_state.rpc_id(id, state, clock, _worn)


@rpc("authority", "reliable")
func _take_state(new_state: State, new_clock: float, worn: float) -> void:
	_worn = worn
	if new_state != state:
		_go_to(new_state, new_clock)
	elif absf(clock - new_clock) > 0.7:
		clock = new_clock


func _go_to(new_state: State, new_clock: float) -> void:
	var was := state
	state = new_state
	clock = new_clock
	if state == State.DOWN and was == State.WHOLE:
		_worn = 0.0
		_scrap_age = 0.0
		_scraps.show()
		_crack.play()
		# What stood on it falls.
		for kart: Kart in get_tree().get_nodes_in_group("karts"):
			if kart.global_position.distance_to(global_position) < 12.0:
				kart.sleeping = false
	_show_state()
	if battle and battle.map:
		battle.map.set_bridge(self)

#endregion
#region What there is to see

## How much of the middle is there: nothing, the beams, and the planks from both
## ends inward.
func _show_state() -> void:
	var stage := 0 if state == State.DOWN else 3 if state == State.WHOLE else mini(1 + int(clock / MENDING_SECONDS * 3.0), 3)
	if stage == _shown:
		return
	if state == State.MENDING and is_inside_tree():
		_hammer.pitch_scale = 0.8 + 0.12 * stage
		_hammer.play()
	_shown = stage
	_stumps.visible = stage == 0
	_frame.visible = stage > 0
	for i in 2:
		_planks[i].visible = stage > i + 1
		for shape: CollisionShape3D in _shapes[i]:
			shape.set_deferred("disabled", stage <= i + 1)


func _fly_scraps(delta: float) -> void:
	if _scrap_age >= SCRAP_SECONDS:
		return
	_scrap_age += delta
	for i in _flights.size():
		var flight := _flights[i]
		var at: Vector3 = flight[0] + flight[1] * _scrap_age + Vector3.DOWN * 9.0 * _scrap_age * _scrap_age
		_scraps.multimesh.set_instance_transform(i, Transform3D(Basis(flight[2], flight[3] * _scrap_age), at))
	if _scrap_age >= SCRAP_SECONDS:
		_scraps.hide()

#endregion
#region Building it

func _box(parent: Node3D, size: Vector3, place: Transform3D, paint: Material, body: StaticBody3D = null) -> CollisionShape3D:
	var shown := MeshInstance3D.new()
	shown.mesh = BoxMesh.new()
	shown.mesh.size = size
	shown.transform = place
	shown.material_override = paint
	parent.add_child(shown)
	# So that it gets welded together with the rest. See Welder.
	shown.owner = self
	if body == null:
		return null
	var holder := CollisionShape3D.new()
	holder.shape = BoxShape3D.new()
	holder.shape.size = size
	holder.transform = place
	body.add_child(holder)
	return holder


## From one place to another along the road, this far below the planks.
func _beam(parent: Node3D, x: float, from: float, to: float, below: float, size: Vector2, paint: Material, body: StaticBody3D = null) -> CollisionShape3D:
	var a := Vector3(x, top(from) - below, from)
	var b := Vector3(x, top(to) - below, to)
	return _box(parent, Vector3(size.x, size.y, a.distance_to(b)), Transform3D(Basis.looking_at(b - a), (a + b) / 2.0), paint, body)


func _build() -> void:
	for end: float in [-1.0, 1.0]:
		for i in JOINTS.size() - 1:
			var is_middle := JOINTS[i + 1] <= GAP
			var parent: Node3D = _frame if is_middle else self
			var from := JOINTS[i] * end
			var to := JOINTS[i + 1] * end
			for x: float in [-2.55, 0.0, 2.55]:
				_beam(parent, x, from, to if i < JOINTS.size() - 2 else HALF * end, PLANK_THICK + BEAM_THICK / 2.0, Vector2(0.26, BEAM_THICK), _dark)
			for x: float in [-RAIL_AT, RAIL_AT]:
				# The curb, and two boards.
				for rail: Array in [[-0.11, Vector2(0.2, 0.22), _dark], [-0.55, Vector2(0.06, 0.16), _woods[0]], [-0.98, Vector2(0.09, 0.14), _woods[1]]]:
					var shape := _beam(parent, x, from, to, rail[0], rail[1], rail[2], _middle if is_middle else _solid)
					if is_middle:
						_shapes[1 - i].append(shape)
			_floor(from, to, _middle if is_middle else _solid, 1 - i if is_middle else -1)
		for joint in JOINTS:
			if joint == 0.0 and end < 0.0:
				continue
			var is_middle := joint < GAP
			for x: float in [-RAIL_AT, RAIL_AT]:
				var shape := _box(_frame if is_middle else self as Node3D, Vector3(0.16, 1.16, 0.16), Transform3D(Basis.IDENTITY, Vector3(x, top(joint) + 0.54, joint * end)), _dark, _middle if is_middle else _solid)
				if is_middle:
					_shapes[1 if joint == 0.0 else 0].append(shape)
		# Down into the ground, so that there is no edge to drive into.
		_floor(HALF * end, (HALF + 1.2) * end, _solid, -1)
		for along in PILES:
			var high := top(along) - PLANK_THICK - BEAM_THICK
			_box(self, Vector3(6.1, 0.28, 0.46), Transform3D(Basis.IDENTITY, Vector3(0, high - 0.14, along * end)), _dark, _solid)
			for x: float in [-2.55, 2.55]:
				_pile(Vector3(x, 0, along * end), high - 0.2)
			if along == PILES[0]:
				# Crossed boards between them, above the water.
				for way: float in [-1.0, 1.0]:
					_box(self, Vector3(5.5, 0.2, 0.07), Transform3D(Basis(Vector3.BACK, way * 0.36), Vector3(0, 1.55, (along + way * 0.2) * end)), _woods[1])
		# What it rests on where the ground begins.
		_box(self, Vector3(6.5, 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, top(10.9) - PLANK_THICK - 0.42, 10.9 * end)), _dark)
	var count := roundi(HALF * 2.0 / PLANK)
	for i in count:
		var along := (i + 0.5) * HALF * 2.0 / count - HALF
		var parent: Node3D = self if absf(along) > GAP else _planks[0 if absf(along) > GAP / 2.0 else 1]
		var slope := (top(along - 0.1) - top(along + 0.1)) / 0.2
		# Not all the same length.
		var wide := HALF_WIDTH * 2.0 - 0.06 * ((i * 7) % 4)
		var plank := MeshInstance3D.new()
		plank.mesh = _plank_mesh(Vector3(wide, PLANK_THICK, HALF * 2.0 / count - 0.025))
		plank.transform = Transform3D(Basis(Vector3.RIGHT, atan(slope)), Vector3(0, top(along) - PLANK_THICK / 2.0, along)).translated_local(Vector3.LEFT * ASIDE)
		plank.material_override = _woods[(i * 5 + i / 3) % 3]
		parent.add_child(plank)
		plank.owner = self


## The wood has a joint at 0, and nobody wants one all along the road.
func _plank_mesh(size: Vector3) -> ArrayMesh:
	if size not in _known:
		var box := BoxMesh.new()
		box.size = size
		var tool := SurfaceTool.new()
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3.RIGHT * ASIDE))
		_known[size] = tool.commit()
	return _known[size]


## What wheels and feet are on, from here to there. The part of the middle it is,
## or -1 for the ends.
func _floor(from: float, to: float, body: StaticBody3D, part: int) -> void:
	var holder := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for along: float in [from, to]:
		var high := top(along) if absf(along) <= HALF else IslandGround.LEVEL_HEIGHT - 0.25
		for x: float in [-HALF_WIDTH, HALF_WIDTH]:
			points.append(Vector3(x, high, along))
			points.append(Vector3(x, high - PLANK_THICK - BEAM_THICK, along))
	shape.points = points
	holder.shape = shape
	body.add_child(holder)
	if part >= 0:
		_shapes[part].append(holder)


func _pile(at: Vector3, high: float) -> void:
	var post := CylinderMesh.new()
	post.top_radius = 0.17
	post.bottom_radius = 0.19
	post.height = high - BOTTOM
	post.radial_segments = 8
	post.rings = 1
	var shown := MeshInstance3D.new()
	shown.mesh = post
	shown.position = Vector3(at.x, (high + BOTTOM) / 2.0, at.z)
	shown.material_override = _dark
	add_child(shown)
	shown.owner = self
	var holder := CollisionShape3D.new()
	holder.shape = CylinderShape3D.new()
	holder.shape.radius = 0.19
	holder.shape.height = post.height
	holder.position = shown.position
	_solid.add_child(holder)


## Broken beams, splintered planks and hanging rails at both edges of the hole.
func _build_stumps() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 48
	for end: float in [-1.0, 1.0]:
		for x: float in [-2.55, 0.0, 2.55]:
			var long := luck.randf_range(0.5, 1.3)
			var tilt := Basis(Vector3.RIGHT, end * luck.randf_range(-0.16, -0.02))
			var from := Vector3(x, top(GAP) - PLANK_THICK - BEAM_THICK / 2.0 - 0.01, (GAP + 0.1) * end)
			_box(_stumps, Vector3(0.24, BEAM_THICK - 0.04, long), Transform3D(tilt, from + tilt * Vector3(0, 0, -end * long / 2.0)), _burnt)
		# Planks that point into the hole, resting on what is left of the others.
		for i in 9:
			var long := luck.randf_range(0.45, 1.25)
			var x := -2.6 + i * 0.65
			var turn := Basis(Vector3.UP, luck.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, end * luck.randf_range(-0.5, -0.1))
			var from := Vector3(x, top(GAP) - 0.05, (GAP + 0.06) * end)
			_box(_stumps, Vector3(luck.randf_range(0.2, 0.4), 0.09, long), Transform3D(turn, from + turn * Vector3(0, 0, -end * long / 2.0)), _burnt if i % 2 else _woods[i % 3])
		for x: float in [-RAIL_AT, RAIL_AT]:
			for rail: Vector2 in [Vector2(0.55, 0.06), Vector2(0.98, 0.09)]:
				var long := luck.randf_range(0.5, 1.4)
				var turn := Basis(Vector3.RIGHT, end * luck.randf_range(-1.1, -0.5))
				var from := Vector3(x, top(GAP) + rail.x, GAP * end)
				_box(_stumps, Vector3(rail.y, 0.13, long), Transform3D(turn, from + turn * Vector3(0, 0, -end * long / 2.0)), _burnt)


func _build_scraps() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 8
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = BoxMesh.new()
	many.mesh.size = Vector3(1.6, 0.1, 0.36)
	many.instance_count = SCRAPS
	_scraps.multimesh = many
	_scraps.material_override = _woods[1]
	_scraps.custom_aabb = AABB(Vector3(-25, -6, -25), Vector3(50, 40, 50))
	_scraps.hide()
	for i in SCRAPS:
		var from := Vector3(luck.randf_range(-2.8, 2.8), top(0.0), luck.randf_range(-GAP, GAP))
		var speed := Vector3(luck.randf_range(-5.0, 5.0), luck.randf_range(5.0, 13.0), luck.randf_range(-5.0, 5.0))
		_flights.append([from, speed, Vector3(luck.randf_range(-1, 1), luck.randf_range(-1, 1), luck.randf_range(-1, 1)).normalized(), luck.randf_range(3.0, 10.0)])
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, from))


## For the loading screen to draw.
func hidden_looks() -> Array[Node3D]:
	var scrap := MultiMeshInstance3D.new()
	scrap.multimesh = _scraps.multimesh
	scrap.material_override = _scraps.material_override
	return [scrap]

#endregion

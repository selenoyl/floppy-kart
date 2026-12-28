class_name AirRaid
extends Node3D
## Someone called for help on the radio in the bunker. Five planes come over and
## drop everything they have on a flag the enemy holds. Every PC works out the
## same bombs, but only the host's hurt. A plane that is shot down keeps its.

const RELOAD := 80.0
const PLANES := 5
const BOMBS := 25
const APART := 11.0
const HEIGHT := 34.0
const SPEED := 46.0
const FROM := 250.0
## How far before and after the flag the bombs fall.
const ZONE := 32.0
const FALL_SECONDS := 1.6
const POWER := 1.0
## How close to the middle of a plane a shot has to come, and flak.
const PLANE_SIZE := 2.6
const FLAK_SIZE := 4.4
const FALLS := 11.0
const BLAST := 1.2
const SIREN_SECONDS := 6.0
const PLANE_COLOR := Color(0.36, 0.42, 0.25)

var battle: IslandBattle
## Until the radio works again.
var reload := 20.0
## The team they come for.
var against := -1

var _left := 0.0
## Over the flag, with -z the way they fly.
var _course := Transform3D.IDENTITY
var _by: Dummy
var _planes: Array[Node3D] = []
var _shells: Array[MeshInstance3D] = []
var _bombs: Array[Vector4] = []
var _age := 0.0
## Host only: how much each plane can still take, of 1.
var _strength: Array[float] = []
## When each was shot down, or INF.
var _down: Array[float] = []
var _smoke: Array[CPUParticles3D] = []
var _siren := AudioStreamPlayer3D.new()
var _engine := AudioStreamPlayer3D.new()
var _whistle := AudioStreamPlayer3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in PLANES:
		var plane := _plane()
		plane.hide()
		add_child(plane)
		_planes.append(plane)
		_down.append(INF)
		_strength.append(1.0)
		var smoke := CPUParticles3D.new()
		smoke.amount = 34
		smoke.lifetime = 1.3
		smoke.emitting = false
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.mesh = ShotLooks.cloud()
		smoke.gravity = Vector3.UP * 2.0
		smoke.spread = 180.0
		smoke.initial_velocity_max = 1.2
		smoke.scale_amount_min = 0.6
		smoke.scale_amount_max = 1.5
		plane.add_child(smoke)
		_smoke.append(smoke)
	for i in BOMBS:
		var shell := MeshInstance3D.new()
		shell.mesh = Barrage.shell_mesh()
		shell.hide()
		add_child(shell)
		_shells.append(shell)
	_engine.stream = preload("res://sounds/chug.wav")
	_engine.unit_size = 30.0
	_engine.max_distance = 260.0
	_planes[PLANES / 2].add_child(_engine)
	_siren.stream = preload("res://sounds/siren.wav")
	_siren.unit_size = 16.0
	_siren.max_distance = 130.0
	add_child(_siren)
	_whistle.stream = preload("res://sounds/incoming.wav")
	_whistle.unit_size = 22.0
	_whistle.max_distance = 160.0
	add_child(_whistle)


func is_ready() -> bool:
	return reload <= 0.0 and _left <= 0.0


## Host only.
func call_in(by: Dummy) -> void:
	var there := battle.game.player_of(by)
	if there == null or not is_ready() or not battle.game.is_on():
		return
	_by = by
	against = 1 - there.team
	_strength.fill(1.0)
	get_tree().call_group("feats", "credit", by, "air_raids")
	battle.game.tell(FlagMatch.News.RAID, there, null)
	var luck := randi()
	var where := _worst_of(1 - there.team)
	_begin(where, luck)
	if battle.sync:
		for id: int in battle.sync.people():
			if id != 1:
				_begin.rpc_id(id, where, luck)


## The flag with the most of them around it, one of their own if there is any.
func _worst_of(team: int) -> int:
	var best := 0
	var most := -INF
	for post in battle.game.posts:
		var count := randf() + (100.0 if post.holder == team else 0.0)
		for there in battle.game.players:
			if there.team == team and there.back_in < 0.0 and is_instance_valid(there.dummy) and there.dummy.global_position.distance_to(post.at) < ZONE:
				count += 2.0
		if count > most:
			most = count
			best = post.which
	return best


@rpc("authority", "reliable")
func _begin(where: int, luck: int) -> void:
	var post := battle.game.posts[where]
	_course = Transform3D(Basis(Vector3.UP, IslandGround.along(IslandGround.POSTS[where].x)), Vector3(post.at.x, 0, post.at.z))
	reload = RELOAD
	_age = 0.0
	_left = FROM * 2.0 / SPEED
	_bombs.clear()
	_down.fill(INF)
	_siren.global_position = post.at + Vector3.UP * 4.0
	_siren.play()
	var dice := RandomNumberGenerator.new()
	dice.seed = luck
	for i in BOMBS:
		var share := (i + dice.randf()) / BOMBS
		var ahead := lerpf(-ZONE, ZONE, share)
		var aside := (i % PLANES - (PLANES - 1) / 2.0) * APART + dice.randf_range(-7.0, 7.0)
		var spot := _course * Vector3(aside, 0, -ahead)
		var at := IslandGround.on(spot.x, spot.z, 0.3)
		at.y = maxf(at.y, 0.2)
		# When the planes get there.
		_bombs.append(Vector4(at.x, at.y, at.z, (ahead + FROM) / SPEED + FALL_SECONDS))


func stop() -> void:
	_left = 0.0
	_bombs.clear()
	reload = 20.0
	against = -1
	_siren.stop()


## Where a plane is at a time, flying on or on its way down.
func _place_of(plane: int, age: float) -> Transform3D:
	var up := minf(age, _down[plane])
	var aside := plane - (PLANES - 1) / 2.0
	var ahead := up * SPEED - FROM - absf(aside) * 8.0
	var place := _course * Transform3D(Basis(Vector3.BACK, sin(up * 1.3 + plane * 2.0) * 0.06), Vector3(aside * APART, HEIGHT + sin(up * 1.7 + plane) * 0.6, -ahead))
	var falling := age - _down[plane]
	if falling > 0.0:
		var side := 1.0 if plane % 2 else -1.0
		place = Transform3D(place.basis * Basis.from_euler(Vector3(-minf(falling * 0.5, 0.9), 0, side * falling * 2.6)), place.origin + _course.basis * Vector3(side * falling * 5.0, 0, -falling * SPEED * 0.8) + Vector3.DOWN * 0.5 * FALLS * falling * falling)
	return place


func _is_gone(plane: int) -> bool:
	return _left <= 0.0 or _down[plane] < _age and _place_of(plane, _age).origin.y < 0.5


## The ones still up, as pairs of where they are and how fast they go.
func flying() -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	for i in PLANES:
		if _left > 0.0 and _down[i] == INF:
			found.append(PackedVector3Array([_place_of(i, _age).origin, _course.basis * Vector3(0, 0, -SPEED)]))
	return found


## A shot on its way from here to there. Returns where it met a plane, if any.
## Only the host's hurt.
func hit(from: Vector3, to: Vector3, kind: Weapon.Shot, by: Dummy) -> Vector3:
	if _left <= 0.0:
		return Vector3.INF
	var is_flak := kind == Weapon.Shot.FLAK
	for i in PLANES:
		if _down[i] < INF:
			continue
		var middle := _place_of(i, _age).origin
		var near := Geometry3D.get_closest_point_to_segment(middle, from, to)
		if near.distance_to(middle) > (FLAK_SIZE if is_flak else PLANE_SIZE):
			continue
		var there := battle.game.player_of(by) if by else null
		if multiplayer.is_server() and there and there.team == against:
			_strength[i] -= Weapon.HURTS_PLANES[kind]
			battle.items.tell_hit(by)
			if _strength[i] <= 0.0:
				get_tree().call_group("feats", "credit", by, "planes_downed")
				battle.game.tell(FlagMatch.News.PLANE_DOWN, there, null)
				_shoot_down(i, _age)
				if battle.sync:
					for id: int in battle.sync.people():
						if id != 1:
							_shoot_down.rpc_id(id, i, _age)
		return near
	return Vector3.INF


@rpc("authority", "reliable")
func _shoot_down(plane: int, age: float) -> void:
	_down[plane] = age
	_left = maxf(_left, 5.0)
	battle.add_child(ShotLooks.sky_puff(_place_of(plane, age).origin))


func _process(_delta: float) -> void:
	for i in PLANES:
		_planes[i].visible = not _is_gone(i)
		_smoke[i].emitting = _planes[i].visible and _down[i] < INF
		if _planes[i].visible:
			_planes[i].global_transform = _place_of(i, _age)
			(_planes[i].get_node("Blades") as Node3D).rotation.z = _age * 30.0
	for i in _shells.size():
		var left := _bombs[i].w - _age if i < _bombs.size() and _is_dropped(i) else INF
		_shells[i].visible = left > 0.0 and left < FALL_SECONDS
		if _shells[i].visible:
			var share := left / FALL_SECONDS
			_shells[i].global_position = Vector3(_bombs[i].x, lerpf(_bombs[i].y, HEIGHT - 1.0, 1.0 - pow(1.0 - share, 2.0)), _bombs[i].z)


func _physics_process(delta: float) -> void:
	reload = maxf(reload - delta, 0.0)
	if _left > 0.0 != _engine.playing:
		_engine.playing = _left > 0.0
	if _left <= 0.0:
		return
	_left -= delta
	var before := _age
	_age += delta
	if _siren.playing and _age > SIREN_SECONDS:
		_siren.stop()
	for i in PLANES:
		if _down[i] < INF and multiplayer.is_server():
			var was := _place_of(i, before).origin
			var now := _place_of(i, _age).origin
			var ground := maxf(IslandGround.height(now.x, now.z), 0.0) + 1.0
			if was.y > ground and now.y <= ground:
				battle.items.explode(now, _by if is_instance_valid(_by) else null, BLAST, Items.Event.KABOOM)
	for i in _bombs.size():
		var bomb := _bombs[i]
		if not _is_dropped(i):
			continue
		if before < bomb.w - FALL_SECONDS and _age >= bomb.w - FALL_SECONDS and not _whistle.playing:
			_whistle.global_position = Vector3(bomb.x, bomb.y, bomb.z)
			_whistle.play()
		if before < bomb.w and _age >= bomb.w and multiplayer.is_server():
			battle.items.explode(Vector3(bomb.x, bomb.y, bomb.z), _by if is_instance_valid(_by) else null, POWER, Items.Event.KABOOM)


## Planes that were hit before they got to drop it, never will.
func _is_dropped(bomb: int) -> bool:
	return _bombs[bomb].w - FALL_SECONDS < _down[bomb % PLANES]


func _plane() -> Node3D:
	var made := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = PLANE_COLOR
	paint.roughness = 0.6
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.13, 0.14, 0.13)
	var body := CapsuleMesh.new()
	body.radius = 0.9
	body.height = 8.4
	body.radial_segments = 14
	body.rings = 4
	_part(made, body, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), paint)
	var wing := BoxMesh.new()
	wing.size = Vector3(11.0, 0.2, 1.9)
	_part(made, wing, Transform3D(Basis.IDENTITY, Vector3(0, -0.25, -0.6)), paint)
	var tail := BoxMesh.new()
	tail.size = Vector3(3.6, 0.14, 1.0)
	_part(made, tail, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 3.7)), paint)
	var fin := BoxMesh.new()
	fin.size = Vector3(0.14, 1.5, 1.1)
	_part(made, fin, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 3.7)), paint)
	var glass := SphereMesh.new()
	glass.radius = 0.6
	glass.height = 1.2
	_part(made, glass, Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 0.9, 1.6)), Vector3(0, 0.75, -1.2)), dark)
	var blades := Node3D.new()
	blades.name = "Blades"
	blades.position.z = -4.25
	made.add_child(blades)
	var blade := BoxMesh.new()
	blade.size = Vector3(0.2, 2.6, 0.07)
	_part(blades, blade, Transform3D.IDENTITY, dark)
	_part(blades, blade, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), dark)
	return made


func _part(parent: Node3D, mesh: Mesh, place: Transform3D, paint: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = place
	part.material_override = paint
	parent.add_child(part)

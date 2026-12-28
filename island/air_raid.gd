class_name AirRaid
extends Node3D
## Someone called for help on the radio in the bunker. Three planes come over
## and drop everything they have on a flag the enemy holds. Every PC works out
## the same bombs, but only the host's hurt.

const RELOAD := 80.0
const PLANES := 3
const BOMBS := 15
const APART := 13.0
const HEIGHT := 34.0
const SPEED := 46.0
const FROM := 210.0
## How far before and after the flag the bombs fall.
const ZONE := 27.0
const FALL_SECONDS := 1.6
const POWER := 1.0
const PLANE_COLOR := Color(0.36, 0.42, 0.25)

var battle: IslandBattle
## Until the radio works again.
var reload := 20.0

var _left := 0.0
## Over the flag, with -z the way they fly.
var _course := Transform3D.IDENTITY
var _by: Dummy
var _planes: Array[Node3D] = []
var _shells: Array[MeshInstance3D] = []
var _bombs: Array[Vector4] = []
var _age := 0.0
var _engine := AudioStreamPlayer3D.new()
var _whistle := AudioStreamPlayer3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in PLANES:
		var plane := _plane()
		plane.hide()
		add_child(plane)
		_planes.append(plane)
	for i in BOMBS:
		var shell := MeshInstance3D.new()
		shell.mesh = Barrage.shell_mesh()
		shell.hide()
		add_child(shell)
		_shells.append(shell)
	_engine.stream = preload("res://sounds/chug.wav")
	_engine.unit_size = 30.0
	_engine.max_distance = 260.0
	_planes[1].add_child(_engine)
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


func _process(_delta: float) -> void:
	for i in PLANES:
		_planes[i].visible = _left > 0.0
		if _left > 0.0:
			var behind := absf(i - (PLANES - 1) / 2.0) * 9.0
			var ahead := _age * SPEED - FROM - behind
			_planes[i].global_transform = _course * Transform3D(Basis(Vector3.BACK, sin(_age * 1.3 + i * 2.0) * 0.06), Vector3((i - (PLANES - 1) / 2.0) * APART, HEIGHT + sin(_age * 1.7 + i) * 0.6, -ahead))
			(_planes[i].get_node("Blades") as Node3D).rotation.z = _age * 30.0
	for i in _shells.size():
		var left := _bombs[i].w - _age if i < _bombs.size() else INF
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
	for bomb in _bombs:
		if before < bomb.w - FALL_SECONDS and _age >= bomb.w - FALL_SECONDS and not _whistle.playing:
			_whistle.global_position = Vector3(bomb.x, bomb.y, bomb.z)
			_whistle.play()
		if before < bomb.w and _age >= bomb.w and multiplayer.is_server():
			battle.items.explode(Vector3(bomb.x, bomb.y, bomb.z), _by if is_instance_valid(_by) else null, POWER, Items.Event.KABOOM)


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

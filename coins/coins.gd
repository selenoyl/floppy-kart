class_name Coins
extends Node3D
## Coins lying about a level, and the ones that fall out of dummies who get
## wrecked. The host decides who picks up what; every PC draws them and keeps
## its own player's money.

## My player got this many, or lost some if below 0.
signal changed(amount: int)

const EDGES := 48
const NOTCH := 0.86
const SILVER := 1
const GOLD := 10
const RED := 50
const COLORS := {SILVER: Color(0.8, 0.84, 0.92), GOLD: Color(1.0, 0.74, 0.12), RED: Color(1.0, 0.25, 0.12)}
const SIZES := {SILVER: 0.85, GOLD: 1.05, RED: 1.3}
## How close to the middle of a dummy a coin must be.
const REACH := 1.8
const SECONDS_AWAY := 20.0
const LOOSE_SECONDS := 11.0
const BLINKS_FROM := 8.0
const MOST_LOOSE := 120
const MOST_IN_A_SPILL := 14
## Nobody can take them until they are out of the air, more or less.
const SECONDS_BEFORE_TAKING := 0.45
const FALL := 16.0
const FLY_SECONDS := 0.16
const HOVER := 0.38
## Knocked over, a dummy drops this share of what it carries, and in pieces more.
const SPILLS := 0.25
const SPILLS_IN_PIECES := 0.6
const MOST_SPILLED := 90
const SECONDS_BETWEEN_SPILLS := 3.0
## What everyone but the players has on them: at first, at most, and how much
## they find each second.
const POCKETS := [8.0, 45.0, 0.35]
const CHAIN_SECONDS := 1.2

class Loose:
	var id: int
	var value: int
	var place: Vector3
	var before: Vector3
	var speed: Vector3
	var age := 0.0
	var is_down := false

class Flying:
	var value: int
	var from: Vector3
	var to: Dummy
	var time := 0.0

var _level: Level
var _places := PackedVector3Array()
var _values := PackedInt32Array()
## Seconds until each coin is back. 0 is here now.
var _away := PackedFloat32Array()
## Coin numbers by the square of ground they can be reached from.
var _squares := {}
var _loose: Array[Loose] = []
var _flying: Array[Flying] = []
var _next_spill := 0
## Host only: what each dummy could lose, and how it was a step ago.
var _pockets := {}
var _was_limp := {}
var _was_in_pieces := {}
var _had_lost := {}
var _spilled_ago := {}
var _chain := 0
var _chain_left := 0.0

var _still: MultiMesh
var _moving: MultiMesh
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	_level = get_parent()
	add_to_group("coins")
	# Everything here is placed between steps by hand.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for spot: Array in _level.coin_spots():
		_places.append(spot[0])
		_values.append(spot[1])
	_away.resize(_places.size())
	for i in _places.size():
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				var square := _square(_places[i] + Vector3(x, 0, z) * REACH)
				if square not in _squares:
					_squares[square] = PackedInt32Array()
				if i not in _squares[square]:
					_squares[square].append(i)
	_still = _new_batch(_places.size())
	_moving = _new_batch(MOST_LOOSE + 40)
	_moving.visible_instance_count = 0
	for i in _places.size():
		_still.set_instance_color(i, COLORS[_values[i]])
		_show_spot(i)
	_sound.stream = preload("res://sounds/coin.wav")
	_sound.max_polyphony = 4
	_sound.volume_db = -9.0
	add_child(_sound)


func _exit_tree() -> void:
	Wallet.save()


func _new_batch(count: int) -> MultiMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.26
	shape.bottom_radius = 0.26
	shape.height = 0.07
	shape.radial_segments = EDGES
	shape.rings = 0
	# Standing on its edge, so that the shader can turn it.
	var mesh := ArrayMesh.new()
	var arrays := shape.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		# Notched like a gear.
		var tooth := roundi(atan2(points[i].z, points[i].x) / TAU * EDGES)
		if posmod(tooth, 4) >= 2:
			points[i] *= Vector3(NOTCH, 1.0, NOTCH)
		points[i] = Vector3(points[i].x, -points[i].z, points[i].y)
		normals[i] = Vector3(normals[i].x, -normals[i].z, normals[i].y)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://coins/coin.gdshader")
	paint.set_shader_parameter("art", preload("res://coins/stamp.png"))
	mesh.surface_set_material(0, paint)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = count
	var view := MultiMeshInstance3D.new()
	view.multimesh = batch
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They are all over the place, so don't bother working out where.
	view.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(view)
	return batch


## How many different coins there are to find.
func spot_count() -> int:
	return _places.size()


func _square(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / (REACH * 2.0)), floori(point.z / (REACH * 2.0)))


func _show_spot(i: int) -> void:
	var size: float = SIZES[_values[i]] if _away[i] <= 0.0 else 0.0
	_still.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), _places[i]))


func _physics_process(delta: float) -> void:
	for coin: Loose in _loose.duplicate():
		_run_loose(coin, delta)
	if not multiplayer.is_server():
		return
	var back := PackedInt32Array()
	for i in _away.size():
		if _away[i] > 0.0:
			_away[i] -= delta
			if _away[i] <= 0.0:
				back.append(i)
	if back:
		_tell(_put_back, [back])
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		_watch(dummy, delta)
	for id: int in _players():
		_collect_for(id, _players()[id])


## Host only: the dummies who can pick up coins, by id.
func _players() -> Dictionary:
	if _level.is_show:
		return {}
	if _level.sync == null:
		return {1: _level.player}
	var found := {}
	for id: int in _level.sync.people():
		found[id] = _level.sync.players[id].dummy
	return found


func _collect_for(id: int, dummy: Dummy) -> void:
	if dummy.state in [Dummy.State.LIMP, Dummy.State.GETTING_UP] or _level.is_past_coins(dummy):
		return
	var here := dummy.torso.global_position
	for i: int in _squares.get(_square(here), PackedInt32Array()):
		if _away[i] <= 0.0 and _places[i].distance_squared_to(here) < REACH * REACH:
			_pockets[dummy] = _pockets.get(dummy, 0.0) + _values[i]
			_tell(_take_spot, [i, id])
	for coin: Loose in _loose.duplicate():
		if coin.age > SECONDS_BEFORE_TAKING and coin.place.distance_squared_to(here) < REACH * REACH:
			_pockets[dummy] = _pockets.get(dummy, 0.0) + coin.value
			_tell(_take_loose, [coin.id, id])


## Host only: notices when someone gets wrecked.
func _watch(dummy: Dummy, delta: float) -> void:
	var is_player: bool = dummy in _players().values()
	if not is_player:
		_pockets[dummy] = minf(_pockets.get(dummy, POCKETS[0]) + POCKETS[2] * delta, POCKETS[1])
	_spilled_ago[dummy] = _spilled_ago.get(dummy, 0.0) + delta
	var is_limp := dummy.state == Dummy.State.LIMP and not dummy.flopped
	if is_limp and not _was_limp.get(dummy, false) and _spilled_ago[dummy] > SECONDS_BETWEEN_SPILLS:
		_spill(dummy, SPILLS)
	if dummy.is_in_pieces and not _was_in_pieces.get(dummy, false):
		_spill(dummy, SPILLS_IN_PIECES)
	if dummy.lost & ~_had_lost.get(dummy, 0):
		_spill(dummy, SPILLS)
	_had_lost[dummy] = dummy.lost
	_was_limp[dummy] = is_limp
	_was_in_pieces[dummy] = dummy.is_in_pieces


func _spill(dummy: Dummy, share: float) -> void:
	var amount := mini(roundi(_pockets.get(dummy, 0.0) * share), MOST_SPILLED)
	if amount <= 0:
		return
	var id := -1
	for player: int in _players():
		if _players()[player] == dummy:
			id = player
	if id != -1 and _level.is_past_coins(dummy):
		return
	_spilled_ago[dummy] = 0.0
	_pockets[dummy] -= amount
	_next_spill = (_next_spill + 1) % 10000
	_tell(_scatter, [_next_spill, amount, dummy.torso.global_position + Vector3.UP * 0.3, dummy.torso.linear_velocity, id])


## Does something here and on everyone else's PC.
func _tell(what: Callable, about: Array) -> void:
	what.callv(about)
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				rpc_id.callv([id, what.get_method()] + about)


## Host only: someone has just arrived, and some coins are gone.
func show_to(id: int) -> void:
	var gone := PackedInt32Array()
	for i in _away.size():
		if _away[i] > 0.0:
			gone.append(i)
	_take_away.rpc_id(id, gone)


## Host only: gives a player coins for something they did, or takes some.
func reward(dummy: Dummy, amount: int) -> void:
	for id: int in _players():
		if _players()[id] == dummy:
			_tell(_reward, [id, amount])


@rpc("authority", "reliable")
func _reward(id: int, amount: int) -> void:
	if id == multiplayer.get_unique_id():
		_sound.pitch_scale = 1.0 if amount > 0 else 0.5
		_sound.play()
		win(amount)


@rpc("authority", "reliable")
func _put_back(which: PackedInt32Array) -> void:
	for i in which:
		_away[i] = 0.0
		_show_spot(i)


@rpc("authority", "reliable")
func _take_away(which: PackedInt32Array) -> void:
	for i in which:
		_away[i] = SECONDS_AWAY
		_show_spot(i)


@rpc("authority", "reliable")
func _take_spot(i: int, id: int) -> void:
	_away[i] = SECONDS_AWAY
	_show_spot(i)
	_fly_to(id, _places[i], _values[i])


@rpc("authority", "reliable")
func _take_loose(coin_id: int, id: int) -> void:
	for coin in _loose:
		if coin.id == coin_id:
			_loose.erase(coin)
			_fly_to(id, coin.place, coin.value)
			return


## The same numbers make the same coins fly the same way for everybody.
@rpc("authority", "reliable")
func _scatter(spill: int, amount: int, from: Vector3, speed: Vector3, whose: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = spill
	var pieces: Array[int] = []
	for value: int in [RED, GOLD]:
		# Lots of little ones look richer than a few big ones.
		while amount > value + 5:
			pieces.append(value)
			amount -= value
	while amount > 0 and pieces.size() < MOST_IN_A_SPILL:
		pieces.append(SILVER)
		amount -= 1
	for i in pieces.size():
		if _loose.size() >= MOST_LOOSE:
			_loose.pop_front()
		var coin := Loose.new()
		coin.id = spill * 32 + i
		coin.value = pieces[i]
		coin.place = from
		coin.before = from
		var angle := random.randf() * TAU
		coin.speed = speed.limit_length(12.0) * 0.35 + Vector3(cos(angle), 0, sin(angle)) * random.randf_range(1.5, 5.0) + Vector3.UP * random.randf_range(4.0, 8.0)
		_loose.append(coin)
	if whose == multiplayer.get_unique_id():
		var lost := 0
		for value in pieces:
			lost += value
		Wallet.add(-lost)
		changed.emit(-lost)


func _run_loose(coin: Loose, delta: float) -> void:
	coin.age += delta
	coin.before = coin.place
	if coin.age > LOOSE_SECONDS or coin.place.y < -15.0:
		_loose.erase(coin)
		return
	if coin.is_down:
		return
	coin.speed.y -= FALL * delta
	var step := coin.speed * delta
	var ray := PhysicsRayQueryParameters3D.create(coin.place, coin.place + step + step.normalized() * HOVER, Dummy.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit:
		coin.place += step
		return
	coin.place = hit.position + hit.normal * HOVER
	coin.speed = coin.speed.bounce(hit.normal) * 0.45
	if hit.normal.y > 0.6 and coin.speed.length() < 2.0:
		coin.is_down = true


func _fly_to(id: int, from: Vector3, value: int) -> void:
	var who: Dummy = _level.player if id == multiplayer.get_unique_id() else null
	if who == null and _level.sync and id in _level.sync.players:
		who = _level.sync.players[id].dummy
	if who == null:
		return
	var coin := Flying.new()
	coin.value = value
	coin.from = from
	coin.to = who
	_flying.append(coin)


func _process(delta: float) -> void:
	_chain_left -= delta
	var shown := 0
	var part := Engine.get_physics_interpolation_fraction()
	for coin in _loose:
		if coin.age > BLINKS_FROM and fmod(coin.age, 0.25) > 0.15:
			continue
		_draw(shown, coin.before.lerp(coin.place, part), SIZES[coin.value], coin.value)
		shown += 1
	for coin: Flying in _flying.duplicate():
		coin.time += delta
		if coin.time > FLY_SECONDS or not is_instance_valid(coin.to):
			_flying.erase(coin)
			if coin.to == _level.player:
				_receive(coin.value)
			continue
		var share := coin.time / FLY_SECONDS
		var to := coin.to.torso.get_global_transform_interpolated().origin + Vector3.UP * 0.3
		if shown < _moving.instance_count:
			_draw(shown, coin.from.lerp(to, share * share), SIZES[coin.value] * (1.0 - 0.7 * share), coin.value)
			shown += 1
	_moving.visible_instance_count = shown


func _draw(which: int, place: Vector3, size: float, value: int) -> void:
	_moving.set_instance_transform(which, Transform3D(Basis.from_scale(Vector3.ONE * size), place))
	_moving.set_instance_color(which, COLORS[value])


func _receive(value: int) -> void:
	# A row of coins climbs the scale.
	_chain = _chain + 1 if _chain_left > 0.0 else 0
	_chain_left = CHAIN_SECONDS
	_sound.pitch_scale = pow(2.0, minf(_chain, 14.0) / 12.0) * (0.8 if value >= GOLD else 1.0)
	_sound.play()
	win(value)


## Coins for my player that didn't come off the ground.
func win(amount: int) -> void:
	Wallet.add(amount)
	changed.emit(amount)

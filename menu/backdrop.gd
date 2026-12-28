class_name Backdrop
extends Node3D
## The scene behind the start menu. A different one each time: a dummy who
## means business, a race between robots, a night at the bar, or a game of pool.

enum Scene { KART, RACE, BAR, POOL }

const FIGHT_EVERY := Vector2(9.0, 16.0)
const SHOT_EVERY := 4.5
const POOL_CUE_STAND := 0.75

var _scene := Scene.KART
var _level: Level
var _path := ""
var _camera := Camera3D.new()
var _age := 0.0
var _until_next := 5.0
var _winding := 0.0
var _view := Transform3D.IDENTITY


## The next one in turn. Always the same one in tests.
static func next() -> Backdrop:
	var scene := Scene.KART
	if DisplayServer.get_name() != "headless":
		Settings.last_scene = (Settings.last_scene + 1) % Scene.size()
		Settings.save()
		scene = Settings.last_scene as Scene
	return of(scene)


static func of(scene: Scene) -> Backdrop:
	var made: Backdrop
	if scene == Scene.KART:
		made = load("res://menu/backdrop.tscn").instantiate()
	else:
		made = Backdrop.new()
	made._scene = scene
	match scene:
		Scene.RACE:
			made._path = Tracks.SCENES[range(Tracks.SOCCER).filter(Tracks.is_open).pick_random()]
		Scene.BAR, Scene.POOL:
			made._path = Tracks.SCENES[Tracks.BREAK_ROOM]
	return made


## Which level it takes place in, if any.
func path() -> String:
	return _path


func level() -> Level:
	return _level


func _ready() -> void:
	match _scene:
		Scene.KART:
			$Driver.look = Wallet.look
			$Driver.get_in($Kart)
		Scene.RACE:
			_add_level()
		Scene.BAR:
			_add_level()
			_level.player.place_at(Vector3(6.1, 0.05, -5.3), -0.5)
			_look_from(Vector3(-3.6, 2.35, -1.2), Vector3(-1.75, 0.55, -8.0), 46.0)
		Scene.POOL:
			_add_level()
			_level.player.item = Item.Kind.CUE
			_go_round_table()
			_look_from(Vector3(4.6, 2.5, 10.0), Vector3(3.4, 0.7, 5.2), 60.0)


func _add_level() -> void:
	_level = load(_path).instantiate()
	_level.is_show = true
	add_child(_level)


func _look_from(at: Vector3, to: Vector3, fov: float) -> void:
	add_child(_camera)
	_camera.fov = fov
	_camera.look_at_from_position(at, to)
	_camera.make_current()
	_view = _camera.transform


func _process(delta: float) -> void:
	_age += delta
	if _camera.is_inside_tree():
		# Never quite still.
		_camera.transform = _view * Transform3D(Basis.from_euler(Vector3(sin(_age * 0.31) * 0.012, sin(_age * 0.23) * 0.03, 0)), Vector3(sin(_age * 0.19) * 0.12, sin(_age * 0.27) * 0.05, 0))


func _physics_process(delta: float) -> void:
	_until_next -= delta
	if _scene == Scene.BAR and _until_next <= 0.0:
		_until_next = randf_range(FIGHT_EVERY.x, FIGHT_EVERY.y)
		var patrons := _level.get_node("Patrons").get_children().filter(func(node: Node) -> bool: return node is Dummy)
		patrons.shuffle()
		patrons[0].get_node("Brain").hear_fight(patrons[1], patrons[1])
	elif _scene == Scene.POOL:
		_play_pool(delta)


## Takes its time over every shot, and is not very good.
func _play_pool(delta: float) -> void:
	var me := _level.player
	var pool: PoolTable = _level.get_node("Pool")
	if me.state != Dummy.State.ON_FOOT or not pool.is_still():
		return
	if _winding > 0.0:
		_winding -= delta
		if _winding <= 0.0:
			me.swing_held = false
			_until_next = SHOT_EVERY
	elif _until_next <= 0.0:
		_go_round_table()
		me.swing_held = true
		me.fists.wind_up()
		_winding = randf_range(0.7, 1.4)


## Behind the white ball, aiming at one of the others.
func _go_round_table() -> void:
	var me := _level.player
	var pool: PoolTable = _level.get_node("Pool")
	var white := pool.white_place()
	var others := pool.balls_left()
	var way: Vector3 = (others.pick_random() - white).slide(Vector3.UP).normalized() if others else Vector3.RIGHT
	var at := pool.to_local(white)
	var back: Vector3 = pool.global_basis.inverse() * -way
	# Backwards from the ball until clear of the table.
	var far := minf((PoolTable.LENGTH / 2.0 + POOL_CUE_STAND - at.x * signf(back.x)) / maxf(absf(back.x), 0.001), (PoolTable.WIDTH / 2.0 + POOL_CUE_STAND - at.z * signf(back.z)) / maxf(absf(back.z), 0.001))
	var stand := pool.to_global(Vector3(at.x, 0.05, at.z) + Vector3(back.x, 0.0, back.z) * far)
	me.place_at(stand, atan2(-way.x, -way.z))
	me.aim = (way + Vector3.DOWN * 0.35).normalized()

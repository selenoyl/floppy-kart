class_name MineBlackout
extends Node3D
## The lamps go out, and with them the brakes of every ore cart in the mine.
## They come rolling down the road, all round the lap. Every PC works out the
## same ones by itself, and only the host's hurt.

const SECONDS := 13.0
const CARTS := 34
const SPEED := 14.0
const WIDEST := 5.4
const GROW_SECONDS := 0.5
const DARK := 0.0

var level: MineTrack

var _time := 0.0
var _hit_lately := {}
var _carts := MultiMeshInstance3D.new()
var _roll := AudioStreamPlayer.new()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_carts.multimesh = MineCarts.new_carts(CARTS)
	add_child(_carts)
	var down := AudioStreamPlayer.new()
	down.stream = preload("res://mine/power_down.wav")
	add_child(down)
	down.play()
	_roll.stream = preload("res://mine/cart_roll.wav")
	_roll.volume_db = -9.0
	add_child(_roll)
	_roll.play()
	_run()


## Also when the level closes in the middle of it.
func _exit_tree() -> void:
	level.power = 1.0


func _physics_process(delta: float) -> void:
	_time += delta
	_run()


func _process(_delta: float) -> void:
	# A few last flickers, and the same again when it comes back.
	var edge := minf(_time, SECONDS - _time)
	if edge > 0.9:
		level.power = DARK
	else:
		level.power = 1.0 if sin(edge * 41.0) + 0.6 > edge * 2.2 else 0.12


func _run() -> void:
	MineCarts.forget(_hit_lately, get_physics_process_delta_time())
	var road := level.items.road
	var size := clampf(minf(_time - 0.4, SECONDS - _time) / GROW_SECONDS, 0.01, 1.0)
	for i in CARTS:
		var along := fposmod((i + 0.3 * sin(i * 5.1)) * road.length / CARTS - _time * SPEED, road.length)
		var side := WIDEST * sin(i * 2.4 + _time * 0.35)
		# There is nothing to roll on in the shaft.
		var is_there := along < road.jump_from - 3.0 or along > road.jump_to + 2.0
		var place := road.place_on(along, side)
		var turned := place.basis.orthonormalized() * Basis(Vector3.UP, PI + 0.5 * cos(i * 2.4 + _time * 0.35) * WIDEST * 0.35 / SPEED * 4.0)
		_carts.multimesh.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * (size if is_there else 0.001)), place.origin))
		if multiplayer.is_server() and is_there and size > 0.8:
			MineCarts.ram(level, place.origin + Vector3.UP * 0.7, place.basis.z * SPEED, _hit_lately)

class_name FuelBarrel
extends LooseThing
## Goes up in flames when shot, hit hard or next to another one that did. It
## hides under the ground until there is a new one. The host tells other PCs
## where every loose thing is, so they need nothing else.

const SECONDS_AWAY := 25.0
const HIDDEN := -60.0
const TOO_HARD := 9.0
const FUSE_SECONDS := 0.16

var _home := Transform3D.IDENTITY
var _away := 0.0
var _speed := Vector3.ZERO

@onready var _level := _find_level()


func _find_level() -> Level:
	var above := get_parent()
	while not above is Level:
		above = above.get_parent()
	return above


func _ready() -> void:
	_home = global_transform


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server():
		return
	if _away > 0.0:
		_away -= delta
		# A new race puts everything back too.
		if _away <= 0.0 or global_position.y > HIDDEN + 5.0:
			_away = 0.0
			freeze = false
			global_transform = _home
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			reset_physics_interpolation()
			_speed = Vector3.ZERO
	elif _speed.distance_to(linear_velocity) > TOO_HARD:
		go_off(null)
	_speed = linear_velocity


## Host only. Lights it for whoever shot it.
func go_off(by: Dummy, wait := 0.0) -> void:
	if _away > 0.0:
		return
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
		if _away > 0.0:
			return
	var at := global_position + Vector3.UP * 0.4
	_away = SECONDS_AWAY
	freeze = true
	global_position.y = HIDDEN
	reset_physics_interpolation()
	_level.items.explode(at, by, 1.0, Items.Event.KABOOM)

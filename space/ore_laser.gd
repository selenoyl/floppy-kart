class_name OreLaser
extends SpaceHazard
## Cuts ore on the far side of the road, straight across it, on and off. It
## flickers before it fires. Its own x points across the road, with 0 at the
## middle. Only the host decides who gets burned.

const EVERY := 4.4
const WARNING_SECONDS := 1.0
const FIRING_SECONDS := 1.3
const HALF_THICKNESS := 0.9
const HEIGHT := 1.5
const WIDEST := 10.5
const LIFT := 4.5
const SLOWS := 0.35
const DENT := 0.35
const THIN := 0.12

## Seconds later than the first one.
@export var delay := 0.0

var _was_firing := false

@onready var _beam: Node3D = $Beam
@onready var _hot: Node3D = $Hot
@onready var _sound: AudioStreamPlayer3D = $Sound


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_beam, _hot]


func _ready() -> void:
	_beam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Seconds into its round. It fires once the warning is over.
func _at(time: float) -> float:
	return fposmod(time - delay, EVERY)


func is_firing(time: float) -> bool:
	var at := _at(time)
	return at > WARNING_SECONDS and at < WARNING_SECONDS + FIRING_SECONDS


func _process(_delta: float) -> void:
	var time := _time_drawn()
	var firing := is_firing(time)
	var is_warning := _at(time) < WARNING_SECONDS
	_beam.visible = firing or is_warning and fposmod(time, 0.12) < 0.07
	var thick := 1.0 + 0.25 * sin(time * 70.0) if firing else THIN
	_beam.scale = Vector3(1.0, thick, thick)
	_hot.visible = firing
	if firing and not _was_firing:
		_sound.play()
	_was_firing = firing


func _hurt() -> void:
	if not is_firing(_level.time):
		return
	for kart in _karts_to_hit():
		if _is_in_beam(kart.global_position):
			_remember(kart)
			_level.items.happen(Items.Event.SLIP, kart.global_position, get_tree().get_nodes_in_group("karts").find(kart))
			kart.slip(_level.items._slip_side(kart.global_position))
			kart.dent(DENT)
			_level.items.shove(kart, Vector3.UP * LIFT - kart.linear_velocity * SLOWS)
			if kart.driver:
				get_tree().call_group("feats", "credit", kart.driver, "lasered")
	for dummy in _people_to_hit():
		if _is_in_beam(dummy.global_position):
			_remember(dummy)
			_level.items.happen(Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
			dummy.knock_out(Vector3(randf_range(-3.0, 3.0), LIFT * 1.5, randf_range(-3.0, 3.0)))


func _is_in_beam(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.z) < HALF_THICKNESS and absf(local.x) < WIDEST and local.y > -1.0 and local.y < HEIGHT

extends Node
## Squeaks when knocked over, thuds when landing, and grabs and throws.

const THUD_SPEED := 3.5
const SECONDS_BETWEEN_THUDS := 0.2
## Falling from this high up comes with a whistle.
const WHISTLE_HEIGHT := 5.0

const WHISTLE := preload("res://sounds/whistle.wav")

@export var squeaks: Array[AudioStream] = [
	preload("res://sounds/squeak1.wav"), preload("res://sounds/squeak2.wav"), preload("res://sounds/squeak3.wav"),
]
## For people who put their arms up out of fear, and for losing their temper.
@export var yelps: Array[AudioStream] = []
@export var grumble: AudioStream

var _was_angry := false
var _last_state := Dummy.State.ON_FOOT
var _last_velocity := Vector3.ZERO
var _was_holding := false
var _was_swinging := false
var _was_in_pieces := false
var _until_thud := 0.0

@onready var _dummy: Dummy = get_parent()
@onready var _voice: AudioStreamPlayer3D = $"../Parts/Torso/Voice"
@onready var _thud: AudioStreamPlayer3D = $"../Parts/Torso/Thud"
@onready var _puff: CPUParticles3D = $"../Puff"
@onready var _hands: AudioStreamPlayer3D = $"../Parts/Torso/Hands"


func _is_high_up() -> bool:
	var from := _dummy.torso.global_position
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * WHISTLE_HEIGHT, Dummy.WORLD)
	return _dummy.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _physics_process(delta: float) -> void:
	if _dummy.state != _last_state:
		if _dummy.state == Dummy.State.LIMP:
			_voice.stream = squeaks.pick_random()
			_voice.pitch_scale = randf_range(0.9, 1.1)
			_voice.play()
		_last_state = _dummy.state
	_until_thud -= delta
	var velocity := _dummy.torso.linear_velocity
	if _dummy.state == Dummy.State.LIMP:
		var lost := _last_velocity.distance_to(velocity)
		if lost > THUD_SPEED and _until_thud < 0.0:
			_until_thud = SECONDS_BETWEEN_THUDS
			_thud.volume_db = clampf(remap(lost, THUD_SPEED, 14.0, -14.0, 0.0), -14.0, 0.0)
			_thud.pitch_scale = randf_range(0.85, 1.2)
			_thud.play()
			_puff.global_position = _dummy.torso.global_position
			_puff.restart()
			if _hands.stream == WHISTLE:
				_hands.stop()
		if velocity.y < -0.5 and _last_velocity.y >= -0.5 and _is_high_up():
			_hands.stream = WHISTLE
			_hands.pitch_scale = randf_range(0.9, 1.2)
			_hands.play()
	_last_velocity = velocity
	var is_holding := _dummy.held != null or _dummy.is_holding
	if is_holding != _was_holding:
		_was_holding = is_holding
		if yelps.is_empty():
			_hands.stream = preload("res://sounds/grab.wav") if is_holding else preload("res://sounds/throw.wav")
			_hands.play()
		elif is_holding and not _dummy.is_angry:
			_voice.stream = yelps.pick_random()
			_voice.pitch_scale = randf_range(0.8, 1.35)
			_voice.play()
	if _was_in_pieces and not _dummy.is_in_pieces:
		_hands.stream = preload("res://sounds/pop.wav")
		_hands.pitch_scale = 0.8
		_hands.play()
	_was_in_pieces = _dummy.is_in_pieces
	var is_swinging := _dummy.fists.mode == Fists.Mode.SWINGING
	if is_swinging and not _was_swinging:
		_hands.stream = preload("res://sounds/whoosh.wav")
		_hands.pitch_scale = 0.8 if _dummy.fists.charge > 0.0 else randf_range(1.2, 1.4)
		_hands.play()
	_was_swinging = is_swinging
	var is_fuming := _dummy.is_angry and _dummy.state == Dummy.State.ON_FOOT
	if is_fuming and not _was_angry and grumble:
		_hands.stream = grumble
		_hands.pitch_scale = randf_range(0.8, 1.3)
		_hands.play()
	_was_angry = is_fuming

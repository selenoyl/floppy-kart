extends Node
## Squeaks when knocked over, thuds when landing, and grabs and throws.

const SQUEAKS: Array[AudioStream] = [
	preload("res://sounds/squeak1.wav"), preload("res://sounds/squeak2.wav"), preload("res://sounds/squeak3.wav"),
]
const THUD_SPEED := 3.5
const SECONDS_BETWEEN_THUDS := 0.2

var _last_state := Dummy.State.ON_FOOT
var _last_velocity := Vector3.ZERO
var _was_holding := false
var _until_thud := 0.0

@onready var _dummy: Dummy = get_parent()
@onready var _voice: AudioStreamPlayer3D = $"../Parts/Torso/Voice"
@onready var _thud: AudioStreamPlayer3D = $"../Parts/Torso/Thud"
@onready var _hands: AudioStreamPlayer3D = $"../Parts/Torso/Hands"


func _physics_process(delta: float) -> void:
	if _dummy.state != _last_state:
		if _dummy.state == Dummy.State.LIMP:
			_voice.stream = SQUEAKS.pick_random()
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
	_last_velocity = velocity
	var is_holding := _dummy.held != null or _dummy.is_holding
	if is_holding != _was_holding:
		_was_holding = is_holding
		_hands.stream = preload("res://sounds/grab.wav") if is_holding else preload("res://sounds/throw.wav")
		_hands.play()

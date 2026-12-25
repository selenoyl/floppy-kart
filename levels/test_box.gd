extends Node3D
## The grey box where we find out whether the kart is fun.

@export var garage: Array[KartStats]

var _current := 0

@onready var _kart: Kart = $Kart
@onready var _camera: Camera3D = $ChaseCamera
@onready var _tuning: TuningPanel = $HUD/Tuning
@onready var _start: Transform3D = _kart.global_transform
@onready var _name_label: Label = $HUD/KartName
@onready var _speed_label: Label = $HUD/Speed


func _ready() -> void:
	_name_label.text = _kart.stats.display_name


func _process(_delta: float) -> void:
	_speed_label.text = "%d km/h" % roundi(absf(_kart.forward_speed()) * 3.6)


func _physics_process(_delta: float) -> void:
	if _kart.global_position.y < -10.0:
		_kart.place_at(_start.origin, _start.basis.get_euler().y)
		_camera.snap()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_kart"):
		_kart.flip_upright()
	elif event.is_action_pressed("next_kart"):
		_current = (_current + 1) % garage.size()
		_kart.stats = garage[_current]
		_name_label.text = _kart.stats.display_name
		_tuning.show_stats()

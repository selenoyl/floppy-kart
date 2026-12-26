extends Node3D
## Dust, flames, confetti and lost bolts. Works from what the kart is seen to
## do, so it looks the same for everyone.

const DUSTY_AIR_SECONDS := 0.4
const THROWN_OUT_SPEED := 7.0
const SEEN_FROM := 90.0

var _air_time := 0.0
var _was_tricking := false
var _had_driver := false

@onready var _kart: Kart = get_parent()
@onready var _dust: CPUParticles3D = $Dust
@onready var _confetti: CPUParticles3D = $Confetti
@onready var _stars: CPUParticles3D = $Stars
@onready var _nuts: CPUParticles3D = $Nuts
@onready var _smoke: Array[CPUParticles3D] = [$SmokeLeft, $SmokeRight]
@onready var _flames: Array[CPUParticles3D] = [$FlameLeft, $FlameRight]


func _ready() -> void:
	_stars.mesh = StarMesh.small()


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var is_seen := camera != null and camera.global_position.distance_to(_kart.global_position) < SEEN_FROM
	for smoke in _smoke:
		smoke.emitting = is_seen and _kart.is_sliding
	for flame in _flames:
		flame.emitting = is_seen and _kart.is_boosting
		flame.color = Kart.STACK_COLORS[_kart.boosts_shown] if _kart.is_boosting else flame.color
		flame.scale_amount_max = 1.0 + 0.35 * _kart.boosts_shown
	_follow_jumps(delta, is_seen)
	_follow_driver(is_seen)


func _follow_jumps(delta: float, is_seen: bool) -> void:
	var is_tricking := _kart.trick > 0
	if is_tricking and not _was_tricking and is_seen:
		_stars.restart()
	if _kart.is_on_ground():
		if _air_time > DUSTY_AIR_SECONDS and is_seen:
			_dust.restart()
		_air_time = 0.0
	else:
		_air_time += delta
	if _was_tricking and not is_tricking and _kart.is_boosting and is_seen:
		_confetti.restart()
	_was_tricking = is_tricking


func _follow_driver(is_seen: bool) -> void:
	var has_driver := _kart.driver != null
	if _had_driver and not has_driver and _kart.linear_velocity.length() > THROWN_OUT_SPEED and is_seen:
		_nuts.restart()
		_dust.restart()
	_had_driver = has_driver

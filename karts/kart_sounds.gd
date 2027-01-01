extends Node3D
## Everything you hear from a kart. It only listens to how the kart moves, so
## it works the same for other players' karts.

const CRASHES := 4.5
const FASTEST_JUMP := 4.0
const SECONDS_BETWEEN_CRASHES := 0.25
const GASOLINE := preload("res://sounds/engine.wav")
const ELECTRIC := preload("res://sounds/electric.wav")
## Slower than this, an electric motor can't be heard.
const SILENT_BELOW := 0.4

var _last_velocity := Vector3.ZERO
var _last_place := Vector3.ZERO
var _until_crash := 0.0
var _boosts := 0
var _was_folding := false
## The pump that moves the legs of a plane, and the clunk when they lock.
var _pump: AudioStreamPlayer3D

@onready var _kart: Kart = get_parent()
@onready var _engine: AudioStreamPlayer3D = $Engine
@onready var _skid: AudioStreamPlayer3D = $Skid
@onready var _scrape: AudioStreamPlayer3D = $Scrape
@onready var _boost: AudioStreamPlayer3D = $Boost
@onready var _crash: AudioStreamPlayer3D = $Crash
@onready var _treads: AudioStreamPlayer3D = $Treads


func _physics_process(delta: float) -> void:
	var speed := _kart.linear_velocity.length()
	var share := clampf(speed / _kart.stats.top_speed, 0.0, 1.5)
	var effort := absf(_kart.throttle)
	_run_engine(speed, share, effort, delta)
	_skid.pitch_scale = 0.8 + 0.35 * share
	_play(_skid, _kart.is_sliding, -13.0, delta)
	_scrape.pitch_scale = 0.75 + 0.4 * share
	_play(_scrape, _kart.is_scraping(), -16.0 + 12.0 * minf(share, 1.0), delta)
	_treads.pitch_scale = 0.6 + 0.7 * share
	_play(_treads, _kart.stats.has_treads and speed > 0.6, -10.0 + 6.0 * share, delta)
	# Higher for every boost on the pile.
	if _kart.boosts_shown > _boosts:
		_boost.pitch_scale = 0.75 + 0.25 * _kart.boosts_shown
		_boost.play()
	_boosts = _kart.boosts_shown
	if _kart.stats.flies:
		_listen_for_gear()
	_listen_for_crash(delta)


func _run_engine(speed: float, share: float, effort: float, delta: float) -> void:
	var is_electric := _kart.stats.is_electric
	var sound: AudioStream = ELECTRIC if is_electric else GASOLINE
	if _engine.stream != sound:
		_engine.stream = sound
	var is_on := _kart.driver != null and not _kart.stats.is_fixed
	if is_electric:
		_engine.pitch_scale = _kart.stats.engine_pitch * (0.35 + 1.05 * share)
		_play(_engine, is_on and speed > SILENT_BELOW, -27.0 + 10.0 * minf(share, 1.0) + 3.0 * effort, delta)
		return
	_engine.pitch_scale = _kart.stats.engine_pitch * (0.55 + 0.95 * share + 0.12 * effort)
	_play(_engine, is_on, -14.0 + 7.0 * maxf(share, effort * 0.6), delta)


func _listen_for_gear() -> void:
	var is_folding := _kart.is_folding()
	if is_folding and not _was_folding:
		if _pump == null:
			_pump = AudioStreamPlayer3D.new()
			_pump.stream = preload("res://sounds/gear.wav")
			_pump.unit_size = _boost.unit_size
			_pump.max_distance = _boost.max_distance
			_pump.bus = _boost.bus
			_pump.volume_db = -9.0
			add_child(_pump)
		_pump.pitch_scale = 1.0 if _kart.wheels_up else 0.88
		_pump.play()
	_was_folding = is_folding


## Fades a looping sound in or out.
func _play(player: AudioStreamPlayer3D, on: bool, volume: float, delta: float) -> void:
	if on and not player.playing:
		player.volume_db = -40.0
		player.play(randf())
	var wanted := volume if on else -45.0
	player.volume_db = move_toward(player.volume_db, wanted, (300.0 if on else 150.0) * delta)
	if not on and player.volume_db <= -40.0:
		player.stop()


func _listen_for_crash(delta: float) -> void:
	_until_crash -= delta
	var lost := (_last_velocity - _kart.linear_velocity).slide(Vector3.UP).length()
	var was_moved := _last_place.distance_to(_kart.global_position) > FASTEST_JUMP
	if lost > CRASHES and _until_crash < 0.0 and not was_moved:
		_until_crash = SECONDS_BETWEEN_CRASHES
		_crash.volume_db = clampf(remap(lost, CRASHES, 18.0, -14.0, 2.0), -14.0, 2.0)
		_crash.pitch_scale = randf_range(0.85, 1.15)
		_crash.play()
	_last_velocity = _kart.linear_velocity
	_last_place = _kart.global_position

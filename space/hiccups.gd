class_name Hiccups
extends Node
## A malfunction: the thing that makes the gravity here gives up, comes back far
## too strong, and does it again. Everyone floats up and gets slammed down.

const HICCUPS := 3
const EVERY := 3.2
const SECONDS := HICCUPS * EVERY + 0.2
const UP_SECONDS := 1.15
const UP := -5.0
const SLAM_SECONDS := 0.85
const SLAM := 26.0

var level: SpaceTrack

var _time := 0.0
var _was_up := false
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	_sound.volume_db = -6.0
	add_child(_sound)


func _exit_tree() -> void:
	level.gravity = SpaceTrack.GRAVITY


func _physics_process(delta: float) -> void:
	var at := fmod(_time, EVERY)
	var is_up := at < UP_SECONDS and _time < HICCUPS * EVERY
	if is_up != _was_up:
		_was_up = is_up
		_sound.stream = preload("res://sounds/whoosh.wav") if is_up else preload("res://sounds/thud.wav")
		_sound.play()
		if not is_up:
			get_tree().call_group("cameras", "shake", level.player.global_position, 0.7)
		_wake_props()
	level.gravity = UP if is_up else SLAM if at < UP_SECONDS + SLAM_SECONDS else SpaceTrack.GRAVITY
	_time += delta


## Things that lie still don't notice what gravity does.
func _wake_props() -> void:
	if multiplayer.is_server():
		for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
			if prop.global_position.y > 0.0:
				prop.sleeping = false

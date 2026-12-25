extends Node3D
## The grey box where we find out whether the game is fun.

@export var garage: Array[KartStats]

@onready var _player: Dummy = $Player
@onready var _camera: FollowCamera = $FollowCamera
@onready var _tuning: TuningPanel = $HUD/Tuning
@onready var _start: Transform3D = $Kart.global_transform
@onready var _name_label: Label = $HUD/KartName
@onready var _prompt: Label = $HUD/Prompt
@onready var _speed_label: Label = $HUD/Speed


func _ready() -> void:
	_player.kart_changed.connect(_on_kart_changed)
	_player.get_in($Kart)


func _process(_delta: float) -> void:
	if _player.kart:
		_speed_label.text = "%d km/h" % roundi(absf(_player.kart.forward_speed()) * 3.6)
	else:
		_speed_label.text = ""
	_prompt.text = _prompt_text()


func _physics_process(_delta: float) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.y < -10.0:
			kart.place_at(_start.origin, _start.basis.get_euler().y)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.global_position.y < -10.0:
			dummy.place_at(_start.origin + Vector3(0, 0, 4), 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_kart"):
		var kart := _player.kart if _player.kart else _player.nearest_kart(INF)
		if kart:
			kart.flip_upright()
	elif event.is_action_pressed("next_kart") and _player.kart:
		_player.kart.stats = garage[(garage.find(_player.kart.stats) + 1) % garage.size()]
		_on_kart_changed(_player.kart)


## What the player can do right now.
func _prompt_text() -> String:
	if _player.hanging_on:
		if _player.hanging_on.driver:
			return "Hold on! Dragging them out: %d%%" % roundi(_player.pull_progress * 100.0)
		return "E: climb in"
	if _player.held:
		return "Left click: throw"
	if _player.state != Dummy.State.ON_FOOT:
		return ""
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.driver and kart.global_position.distance_to(_player.global_position) < 4.0:
			return "Hold right click: grab the kart"
	var near := _player.nearest_kart()
	if near:
		return "E: heave it upright" if near.is_tipped() else "E: get in"
	return ""


func _on_kart_changed(kart: Kart) -> void:
	_name_label.text = kart.stats.display_name if kart else "On foot"
	if kart:
		_tuning.kart = kart
		_tuning.show_stats()

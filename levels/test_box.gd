extends Node3D
## The grey box where we find out whether the game is fun.

const START := Vector3(0, 1, 40)

@export var garage: Array[KartStats]

## Set before adding the level to play with others. Karts, cones and
## bystanders are left out, because they don't work online yet.
var online: Online

var _sync: PlayerSync

@onready var _player: Dummy = $Player
@onready var _camera: FollowCamera = $FollowCamera
@onready var _tuning: TuningPanel = $HUD/Tuning
@onready var _online_label: Label = $HUD/Online
@onready var _help: Label = $HUD/Help
@onready var _name_label: Label = $HUD/KartName
@onready var _prompt: Label = $HUD/Prompt
@onready var _speed_label: Label = $HUD/Speed


func _enter_tree() -> void:
	if online:
		for extra: String in ["Kart", "ParkedKarts", "Cones", "People"]:
			get_node(extra).free()
		$Player.position = spot(0)


func _ready() -> void:
	if online:
		_start_online()
		return
	_player.kart_changed.connect(_on_kart_changed)
	_player.get_in($Kart)


## Where each online player starts: side by side, facing the box.
func spot(slot: int) -> Vector3:
	var side := 1 if slot % 2 else -1
	return START + Vector3(side * ((slot + 1) / 2) * 1.5, -0.9, 4)


## Stops the player's buttons from working while a menu is open.
func set_listening(on: bool) -> void:
	$Player/PlayerInput.is_listening = on


func _start_online() -> void:
	_name_label.text = ""
	_tuning.set_process_unhandled_input(false)
	_help.text = "WASD or controller: run     Space / A: jump     Ctrl / B: go limp     Esc / Start: menu"
	$Player/PlayerInput.can_grab = false
	_sync = PlayerSync.new()
	_sync.name = "PlayerSync"
	_sync.me = _player
	_sync.my_input = $Player/PlayerInput
	_sync.players_changed.connect(_show_players)
	_sync.refused.connect(func(reason: String) -> void: online.lost.emit(reason))
	add_child(_sync)


func _show_players() -> void:
	var count := _sync.players.size()
	_online_label.text = "%d player%s" % [count, "" if count == 1 else "s"]
	if online.code:
		_online_label.text = "Join code: %s\n%s" % [online.code, _online_label.text]


func _process(_delta: float) -> void:
	if _player.kart:
		_speed_label.text = "%d km/h" % roundi(absf(_player.kart.forward_speed()) * 3.6)
	else:
		_speed_label.text = ""
	_prompt.text = _prompt_text()


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.y < -10.0:
			kart.place_at(START, 0.0)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.global_position.y < -10.0:
			dummy.place_at(START + Vector3(0, 0, 4), 0.0)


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

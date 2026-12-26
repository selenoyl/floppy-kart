class_name Jukebox
extends Node3D
## Plays the same tune for everyone in the Break Room. Stand in front of it to
## pick one, or punch it to skip.

const PUNCH_REACH := 1.5
const LOUDNESS := -4.0
const LAMPS_PER_BEAT := 2.2

var tune := -1
var page := JukeboxPage.new()
var _was_swinging := {}
var _age := 0.0

@onready var _level: BreakRoom = owner
@onready var _music: AudioStreamPlayer3D = $Music
@onready var _title: Label3D = $Title


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for i in 5:
		parts.append(get_node("Tube%d" % i))
	return parts


func _ready() -> void:
	_music.bus = Settings.MUSIC_BUS
	_music.volume_db = LOUDNESS
	_music.finished.connect(func() -> void: _music.play())
	page.place = $Mat
	page.picked.connect(pick)
	page.picked.connect(func(_tune: int) -> void: Feats.add("tunes"))
	if multiplayer.is_server() and not _level.is_show:
		_play(randi() % 5, 0.0)


## Anyone may pick.
func pick(new_tune: int) -> void:
	if multiplayer.is_server():
		_change(new_tune)
	else:
		_ask.rpc_id(1, new_tune)


@rpc("any_peer", "reliable")
func _ask(new_tune: int) -> void:
	if multiplayer.is_server() and _level.sync and multiplayer.get_remote_sender_id() in _level.sync.players:
		_change(new_tune)


func _change(new_tune: int) -> void:
	_play(posmod(new_tune, Music.TUNES.size()), 0.0)
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				show_to(id)


## Host only: tells someone what is on, and how far into it.
func show_to(id: int) -> void:
	_play.rpc_id(id, tune, _music.get_playback_position())


@rpc("authority", "reliable")
func _play(new_tune: int, from: float) -> void:
	tune = new_tune
	_music.stream = Music.stream_of(tune)
	_music.play(from)
	_title.text = Music.TITLES[tune]
	page.show_playing(tune)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var is_swinging := dummy.fists.mode == Fists.Mode.SWINGING
		if is_swinging and not _was_swinging.get(dummy, false):
			var gap := (global_position - dummy.global_position).slide(Vector3.UP)
			if gap.length() < PUNCH_REACH and gap.normalized().dot(-dummy.global_basis.z) > 0.5:
				_change(tune + 1)
				_level.items.happen(Items.Event.CLANG, global_position + Vector3.UP * 1.8)
		_was_swinging[dummy] = is_swinging


## The tubes chase each other round.
func _process(delta: float) -> void:
	_age += delta
	for i in 5:
		var tube: MeshInstance3D = get_node("Tube%d" % i)
		tube.transparency = 0.55 - 0.55 * absf(sin(_age * LAMPS_PER_BEAT + i * 0.6))

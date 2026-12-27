class_name StartMenu
extends CanvasLayer
## The first thing you see: play alone, host, join, settings or quit. Also the
## lobby, where everyone waits for the host to start.

## Levels are numbered as in Tracks.
signal play_alone(level: int)
signal host
signal join(code: String)
signal cancel_joining
signal username_changed
## The host's buttons in the lobby.
signal start
signal lobby_edited(level_step: int, robots_step: int, laps_step: int)
signal map_picked(level: int)
signal leave_lobby
## Settings.house_rules has just changed.
signal rules_switched
## A Grand Prix instead of a single race.
signal cup_picked
## Puts the lobby page away and goes back to brawling.
signal back_to_room

const OPEN_TEXT := "Friends can join from anywhere."
const CLOSED_TEXT := "Friends elsewhere may not get in, because your router didn't open up by itself. Turn on UPnP in its settings, or forward UDP port %d to %s. Or have a friend host."

var _join_code := ""
## Whether the carousel picks for the lobby rather than for a player alone.
var _is_for_lobby := false
var _last_picked := Tracks.LAB
var _lobby_level := Tracks.LAB
var _lobby_rules := CheckButton.new()
var _lobby_cup := Button.new()
var _cup := Button.new()
var _dares := DaresCard.new()

@onready var _main: Control = %Main
@onready var _where: LevelSelect = %Where
@onready var _join: Control = %Join
@onready var _waiting: Control = %Waiting
@onready var _lobby: Control = %Lobby
@onready var _settings: SettingsPage = %Settings
@onready var _controls: ControlsPage = %Controls
@onready var _credits: CreditsPage = %Credits
@onready var _feats: FeatsPage = %Achievements
@onready var _message: Label = %Message
@onready var _code: LineEdit = %Code


func _ready() -> void:
	%Credit.text += "   v" + ProjectSettings.get_setting("application/config/version")
	%PlayAlone.pressed.connect(_choose_where)
	%Training.pressed.connect(play_alone.emit.bind(Tracks.TRAINING))
	%Host.pressed.connect(host.emit)
	_where.picked.connect(_pick)
	_where.closed.connect(_leave_carousel)
	%BackToRoom.pressed.connect(back_to_room.emit)
	%Fewer.pressed.connect(_change_robots.bind(-1))
	%More.pressed.connect(_change_robots.bind(1))
	%FewerLaps.pressed.connect(_change_laps.bind(-1))
	%MoreLaps.pressed.connect(_change_laps.bind(1))
	%JoinPage.pressed.connect(open_join)
	%OpenSettings.pressed.connect(_open_settings)
	%OpenControls.pressed.connect(_open_controls)
	%OpenCredits.pressed.connect(_open_credits)
	%OpenFeats.pressed.connect(_open_feats)
	%Quit.pressed.connect(get_tree().quit)
	%JoinNow.pressed.connect(_send_code)
	_code.text_submitted.connect(func(_text: String) -> void: _send_code())
	%JoinBack.pressed.connect(open)
	%Cancel.pressed.connect(cancel_joining.emit)
	%LobbyCode.pressed.connect(_copy_code)
	%LastLevel.pressed.connect(lobby_edited.emit.bind(-1, 0, 0))
	%NextLevel.pressed.connect(lobby_edited.emit.bind(1, 0, 0))
	%LobbyFewer.pressed.connect(lobby_edited.emit.bind(0, -1, 0))
	%LobbyMore.pressed.connect(lobby_edited.emit.bind(0, 1, 0))
	%LobbyFewerLaps.pressed.connect(lobby_edited.emit.bind(0, 0, -1))
	%LobbyMoreLaps.pressed.connect(lobby_edited.emit.bind(0, 0, 1))
	%PickMap.pressed.connect(_choose_lobby_map)
	%StartRace.pressed.connect(start.emit)
	%LobbyPicture.material = ShaderMaterial.new()
	%LobbyPicture.material.shader = preload("res://menu/map_picture.gdshader")
	%LobbyPicture.material.set_shader_parameter("size", Vector2(520.0, 302.0))
	%LeaveLobby.pressed.connect(leave_lobby.emit)
	_lobby_rules.text = "House rules"
	_lobby_rules.toggled.connect(func(on: bool) -> void:
		Settings.house_rules = on
		Settings.save()
		rules_switched.emit())
	%LobbyLapsRow.add_child(_lobby_rules)
	var maps_row := HBoxContainer.new()
	maps_row.add_theme_constant_override("separation", 12)
	%PickMap.add_sibling(maps_row)
	%PickMap.reparent(maps_row)
	maps_row.add_child(_lobby_cup)
	%PlayHere.add_sibling(_cup)
	for button: Button in [%PickMap, _lobby_cup]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for button: Button in [_lobby_cup, _cup]:
		button.text = "Grand Prix"
		button.pressed.connect(cup_picked.emit)
	_cup.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_cup.alignment = HORIZONTAL_ALIGNMENT_LEFT
	$Screen.add_child(_dares)
	_dares.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_dares.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_dares.offset_right = -24.0
	_dares.offset_top = 24.0
	_settings.closed.connect(open)
	_settings.username_changed.connect(username_changed.emit)
	_controls.closed.connect(open)
	_credits.closed.connect(open)
	_feats.closed.connect(open)


func open(message := "") -> void:
	_show_page(_main, message)
	# New players had better start there.
	var is_new: bool = Feats.counts.get("trained", 0.0) == 0.0 and Feats.counts.get("races", 0.0) == 0.0
	_main.move_child(%Training, 0 if is_new else %JoinPage.get_index() + int(%Training.get_index() > %JoinPage.get_index()))
	%StartHere.visible = is_new
	_dares.visible = not is_new
	Dares.refresh()
	_dares.refresh()
	(%Training if is_new else %PlayAlone).grab_focus()


func open_join(message := "") -> void:
	_show_page(_join, message)
	_code.grab_focus()
	_code.select_all()


func show_waiting() -> void:
	_show_page(_waiting, "")
	%Cancel.grab_focus()


func close() -> void:
	_where.drop()
	hide()
	_lobby.hide()


func is_in_lobby() -> bool:
	return _lobby.visible


func open_lobby(online: Online) -> void:
	_show_page(_lobby, "")
	show_lobby(online)
	hide()


## The page over the Break Room, with the code and the race settings.
func show_lobby_page(online: Online) -> void:
	show()
	(%StartRace if online.is_host() else %BackToRoom).grab_focus()


func show_lobby(online: Online) -> void:
	var is_host := online.is_host()
	_join_code = online.code
	%LobbyCode.visible = is_host
	%LobbyCode.text = "Join code   %s" % (online.code if online.code else "...")
	%LobbyCode.disabled = online.code == ""
	%Reach.visible = is_host and online.code != ""
	%Reach.text = OPEN_TEXT if online.is_open_to_internet else CLOSED_TEXT % [Online.PORT, online.home_address()]
	_lobby_level = online.level
	%LobbyLevel.text = Tracks.NAMES[online.level]
	%LobbyPicture.texture = LevelSelect.PICTURES[online.level]
	%LobbyRobots.text = str(online.robots)
	%LobbyLaps.text = str(online.laps)
	%LobbyLapsRow.visible = Tracks.has_race(online.level)
	for button: Button in [%LastLevel, %NextLevel, %LobbyFewer, %LobbyMore, %LobbyFewerLaps, %LobbyMoreLaps, %PickMap, %StartRace, _lobby_cup]:
		button.visible = is_host
	%WaitingForHost.visible = not is_host
	_lobby_rules.visible = is_host
	_lobby_rules.set_pressed_no_signal(Settings.house_rules)
	var ids := online.members.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return online.members[a] < online.members[b])
	while %Members.get_child_count() < Online.MOST_PLAYERS:
		%Members.add_child(%Members.get_child(0).duplicate())
	%Members.columns = 2 if ids.size() <= 8 else 4
	for i in %Members.get_child_count():
		var row: Control = %Members.get_child(i)
		row.visible = i < ids.size()
		if row.visible:
			row.get_node("Paint").color = WorldSync.PAINTS[online.members[ids[i]]]
			row.get_node("Name").text = _name_of(ids[i], online)


func _name_of(id: int, online: Online) -> String:
	var text := Online.name_of(online.members[id], id == multiplayer.get_unique_id())
	if id == 1:
		text += " (host)"
	if online.points.get(id, 0):
		text += "   %d pts" % online.points[id]
	return text


func _copy_code() -> void:
	DisplayServer.clipboard_set(_join_code)
	%LobbyCode.text = "Copied!"


func _choose_where() -> void:
	_is_for_lobby = false
	_open_carousel(Tracks.all(), _last_picked, "Play")


## Host only: the same carousel, but only the maps everyone can go to.
func _choose_lobby_map() -> void:
	_is_for_lobby = true
	_open_carousel(Tracks.all().slice(0, Tracks.TO_PICK), _lobby_level, "Pick")


func _open_carousel(maps: Array[int], which: int, button: String) -> void:
	_show_page(_where, "")
	_change_robots(0)
	_change_laps(0)
	_cup.visible = not _is_for_lobby
	_where.open(maps, which, button)


func _pick(which: int) -> void:
	if _is_for_lobby:
		_leave_carousel()
		map_picked.emit(which)
	else:
		_last_picked = which
		play_alone.emit(which)


func _leave_carousel() -> void:
	if _is_for_lobby:
		_show_page(_lobby, "")
		%PickMap.grab_focus()
	else:
		open()


## Keeps the carousel on the map picked elsewhere.
func remember(which: int) -> void:
	_last_picked = which


func _change_robots(by: int) -> void:
	Settings.robots = clampi(Settings.robots + by, 0, Settings.MOST_ROBOTS)
	%Count.text = str(Settings.robots)
	if by != 0:
		Settings.save()
		if _is_for_lobby:
			lobby_edited.emit(0, 0, 0)


func _change_laps(by: int) -> void:
	Settings.laps = clampi(Settings.laps + by, 1, Settings.MOST_LAPS)
	%LapCount.text = str(Settings.laps)
	if by != 0:
		Settings.save()
		if _is_for_lobby:
			lobby_edited.emit(0, 0, 0)


func _open_settings() -> void:
	_show_page(_settings, "")
	_settings.open()


func _open_controls() -> void:
	_show_page(_controls, "")
	_controls.open()


func _open_feats() -> void:
	_show_page(_feats, "")
	_feats.open()


func _open_credits() -> void:
	_show_page(_credits, "")
	_credits.open()


func _show_page(page: Control, message: String) -> void:
	show()
	# Over everything in the Break Room too.
	layer = 8 if page == _where else 1
	if page != _where:
		_where.leave()
	for other: Control in [_main, _where, _join, _waiting, _lobby, _settings, _controls, _credits, _feats]:
		other.visible = other == page
	# These need the room.
	$Screen/Column/Title.visible = page not in [_where, _lobby, _settings, _controls, _credits, _feats]
	# The coins are in that corner of the lobby.
	%Credit.visible = page not in [_lobby, _where]
	%LobbyPicture.visible = page == _lobby
	_dares.visible = false
	# That one has its own way of coming in.
	$Screen/Shade.visible = page != _where
	_message.text = message
	_message.visible = message != ""
	if page != _where:
		Motion.unfold(page)


func _send_code() -> void:
	join.emit(_code.text)

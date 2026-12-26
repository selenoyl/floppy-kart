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
signal leave_lobby
## Puts the lobby page away and goes back to brawling.
signal back_to_room

const OPEN_TEXT := "Friends can join from anywhere."
const CLOSED_TEXT := "Friends elsewhere may not get in, because your router didn't open up by itself. Turn on UPnP in its settings, or forward UDP port %d to %s. Or have a friend host."

var _join_code := ""

@onready var _main: Control = %Main
@onready var _where: Control = %Where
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
	%Host.pressed.connect(host.emit)
	%LabTrack.pressed.connect(play_alone.emit.bind(Tracks.LAB))
	%GolfTrack.pressed.connect(play_alone.emit.bind(Tracks.GOLF))
	%WestTrack.pressed.connect(play_alone.emit.bind(Tracks.WEST))
	%TestBox.pressed.connect(play_alone.emit.bind(Tracks.TEST_AREA))
	%BreakRoom.pressed.connect(play_alone.emit.bind(Tracks.BREAK_ROOM))
	%BackToRoom.pressed.connect(back_to_room.emit)
	%WhereBack.pressed.connect(open)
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
	%StartRace.pressed.connect(start.emit)
	%LeaveLobby.pressed.connect(leave_lobby.emit)
	_settings.closed.connect(open)
	_settings.username_changed.connect(username_changed.emit)
	_controls.closed.connect(open)
	_credits.closed.connect(open)
	_feats.closed.connect(open)


func open(message := "") -> void:
	_show_page(_main, message)
	%PlayAlone.grab_focus()


func open_join(message := "") -> void:
	_show_page(_join, message)
	_code.grab_focus()
	_code.select_all()


func show_waiting() -> void:
	_show_page(_waiting, "")
	%Cancel.grab_focus()


func close() -> void:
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
	%LobbyLevel.text = Tracks.NAMES[online.level]
	%LobbyRobots.text = str(online.robots)
	%LobbyLaps.text = str(online.laps)
	%LobbyLapsRow.visible = Tracks.has_race(online.level)
	for button: Button in [%LastLevel, %NextLevel, %LobbyFewer, %LobbyMore, %LobbyFewerLaps, %LobbyMoreLaps, %StartRace]:
		button.visible = is_host
	%WaitingForHost.visible = not is_host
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
	_show_page(_where, "")
	_change_robots(0)
	_change_laps(0)
	%GolfTrack.disabled = not Tracks.is_open(Tracks.GOLF)
	%WestTrack.disabled = not Tracks.is_open(Tracks.WEST)
	# Says how to open the next one.
	var next := Tracks.GOLF if %GolfTrack.disabled else Tracks.WEST
	%HowToOpen.visible = not Tracks.is_open(next)
	%HowToOpen.text = "%s to open %s" % [Tracks.TO_OPEN[next], Tracks.NAMES[next]]
	%LabTrack.grab_focus()


func _change_robots(by: int) -> void:
	Settings.robots = clampi(Settings.robots + by, 0, Settings.MOST_ROBOTS)
	%Count.text = str(Settings.robots)
	if by != 0:
		Settings.save()


func _change_laps(by: int) -> void:
	Settings.laps = clampi(Settings.laps + by, 1, Settings.MOST_LAPS)
	%LapCount.text = str(Settings.laps)
	if by != 0:
		Settings.save()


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
	for other: Control in [_main, _where, _join, _waiting, _lobby, _settings, _controls, _credits, _feats]:
		other.visible = other == page
	# These need the room.
	$Screen/Column/Title.visible = page not in [_lobby, _controls, _credits, _feats]
	# The coins are in that corner of the lobby.
	%Credit.visible = page != _lobby
	_message.text = message
	_message.visible = message != ""
	Motion.unfold(page)


func _send_code() -> void:
	join.emit(_code.text)

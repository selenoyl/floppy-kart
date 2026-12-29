class_name Game
extends Node
## Switches between the start menu and playing.

const ICON_AFTER := 1.0

var _level: Node
## The Break Room, while everyone online is in the lobby.
var _room: BreakRoom
var _backdrop: Node
var _music := Music.new()
var _loading := LoadingScreen.new()
var _next := NextMap.new()
var _away := Away.new()
var _standings := StandingsPage.new()
var _podium: Podium
## The Grand Prix of a player alone.
var _cup: Cup
var _graphics := Graphics.new()
## Goes up whenever something else is opened, so that a load in progress knows
## nobody is waiting for it any more.
var _opened := 0
var _last_level := 0
var _last_rule: HouseRule.Kind = HouseRule.Kind.NONE
## Levels stay in memory once loaded.
var _scenes := {}

@onready var online: Online = $Online
@onready var _menu: StartMenu = $StartMenu
@onready var _pause: PauseMenu = $PauseMenu


func _ready() -> void:
	Settings.load_saved()
	if Settings.keep_direct3d_shaders():
		OS.set_restart_on_exit(true)
		get_tree().quit()
		return
	Wallet.load_saved()
	Feats.load_saved()
	Trophies.load_saved()
	Dares.load_saved()
	Settings.apply_screen()
	Settings.apply_sound()
	add_child(_music)
	add_child(_next)
	add_child(_standings)
	add_child(_loading)
	add_child(FeatToast.new())
	add_child(Watchdog.new())
	add_child(_graphics)
	_show_icon()
	add_child(_away)
	_away.left.connect(_on_left)
	_add_clicks()
	_menu.play_alone.connect(_play_alone)
	_menu.host.connect(_host)
	_menu.join.connect(_join)
	_menu.cancel_joining.connect(_cancel_joining)
	_pause.closed.connect(_resume)
	_pause.username_changed.connect(online.rename)
	_menu.username_changed.connect(online.rename)
	_pause.leave.connect(back_to_menu)
	_menu.start.connect(online.start_first_race)
	_menu.leave_lobby.connect(back_to_menu)
	_menu.lobby_edited.connect(_edit_lobby)
	_menu.map_picked.connect(_pick_map)
	_menu.back_to_room.connect(_close_lobby_page)
	_pause.to_lobby.connect(online.return_to_lobby)
	_next.online = online
	_next.picked.connect(_go_to_next)
	_next.left.connect(back_to_menu)
	_next.edited.connect(_edit_lobby)
	_next.rules_switched.connect(_switch_rules)
	_menu.first_rule_picked.connect(_set_first_rule)
	online.vote_changed.connect(_show_vote)
	_menu.cup_picked.connect(_start_cup)
	_standings.left.connect(back_to_menu)
	_standings.go_on.connect(_go_on_with_cup)
	online.standings_changed.connect(_show_standings)
	online.started.connect(_start_level.bind(true))
	online.joined_lobby.connect(_open_lobby)
	online.lobby_changed.connect(_show_lobby)
	# The level is still busy when it says it is over.
	online.back_in_lobby.connect(_open_lobby, CONNECT_DEFERRED)
	online.lost.connect(back_to_menu, CONNECT_DEFERRED)
	Settings.forget_old_shaders()
	back_to_menu()
	if CrashPage.is_needed():
		add_child(CrashPage.new())


## Some PCs show an empty square on the taskbar without this. Windows only asks
## once and takes nothing for an answer if the game is busy loading right then,
## so it has to be said again later on.
func _show_icon() -> void:
	if OS.has_feature("windows"):
		DisplayServer.set_icon(preload("res://icon.png").get_image())


## Every button in the menus ticks when highlighted and clicks when pressed.
func _add_clicks() -> void:
	for button: BaseButton in find_children("*", "BaseButton", true, false):
		button.focus_entered.connect($Tick.play)
		Motion.add_to(button)
		button.mouse_entered.connect(_highlight.bind(button))
		button.pressed.connect($Click.play)


## The mouse moves the same highlight as the keys and controller, so only one
## button is ever lit up. It doesn't interrupt typing a join code.
func _highlight(button: BaseButton) -> void:
	if button.focus_mode != Control.FOCUS_NONE and get_viewport().gui_get_focus_owner() is not LineEdit:
		button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _next.visible or _standings.visible or _podium:
		return
	if event.is_action_pressed("pause") and _room:
		if _menu.visible:
			_close_lobby_page()
		else:
			_open_lobby_page()
	elif event.is_action_pressed("pause") and _level:
		if _pause.visible:
			_pause.close()
		else:
			_open_pause()


## Another window is in front. A race alone waits for the player.
func _on_left() -> void:
	if _level and not online.is_online() and not _pause.visible and not _next.visible and not _standings.visible and not _loading.visible:
		_open_pause()
		_away.keep_mouse_free()


## Leaves any game and shows the start menu, with an explanation if needed.
func back_to_menu(message := "") -> void:
	online.leave()
	_cup = null
	_close_level()
	if _backdrop:
		_backdrop.free()
		_backdrop = null
	_music.level = null
	_music.start(Music.FOR_MENU)
	var mine := _opened
	var is_drawn := DisplayServer.get_name() != "headless"
	var backdrop := Backdrop.next()
	if is_drawn:
		_menu.hide()
		_loading.open("Floppy Kart")
		Watchdog.place = "opening the start menu"
		await _read(backdrop.path())
		if mine != _opened:
			backdrop.free()
			return
	_backdrop = backdrop
	add_child(_backdrop)
	Graphics.apply(get_tree())
	_graphics.start_over("start menu")
	if is_drawn:
		await _prepare(_backdrop.level())
		if mine != _opened:
			return
	Watchdog.place = "start menu"
	_loading.close()
	_menu.open(message)
	if is_drawn:
		get_tree().create_timer(ICON_AFTER).timeout.connect(_show_icon)


## Alone or as the host.
func _start_cup() -> void:
	if online.is_online():
		online.start_cup()
		return
	_cup = Cup.draw(Tracks.after_a_race().filter(Tracks.is_open))
	Settings.robots = maxi(Settings.robots, Cup.LEAST_RACERS - 1)
	_go_on_with_cup()


func _go_on_with_cup() -> void:
	if online.is_online():
		online.start_round()
	else:
		_start_level(_cup.maps[_cup.done], false, _cup.rules[_cup.done])


## After a race of a Grand Prix that isn't the last.
func _show_standings() -> void:
	if _level == null or _loading.visible:
		return
	if not _standings.visible:
		_put_away_controls()
	if online.is_online():
		_standings.open(online.cup, multiplayer.get_unique_id(), online.is_host(), true)
	else:
		_standings.open(_cup, 1, true, false)


func _open_podium(cup: Cup) -> void:
	Watchdog.place = "podium"
	_close_level()
	_menu.hide()
	_podium = Podium.new()
	_podium.cup = cup
	_podium.me = multiplayer.get_unique_id()
	_podium.closes_by_itself = online.is_online()
	_podium.closed.connect(_leave_podium, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	if cup.place_of(_podium.me) == 1:
		Trophies.win()
	add_child(_podium)
	Graphics.apply(get_tree())


func _leave_podium() -> void:
	if online.is_online():
		_open_lobby()
	else:
		_close_level()
		_start_level(Tracks.BREAK_ROOM, false)


## Alone, after a race.
func _choose_next() -> void:
	if _cup and _cup.is_over():
		var cup := _cup
		_cup = null
		# The level is still busy when it says it is over.
		_open_podium.call_deferred(cup)
		return
	if _cup:
		_show_standings()
		return
	Watchdog.place = "picking the next map"
	_put_away_controls()
	_next.choices = Tracks.some_after(_last_level, Tracks.is_open)
	_next.offers = HouseRule.draw(_next.choices.filter(Tracks.is_open), _last_rule)
	# From training it's on to the first race.
	_next.open(Tracks.BREAK_ROOM if _last_level == Tracks.TRAINING else _last_level, _level)


## They are drawn anew, or taken away.
func _switch_rules() -> void:
	if online.is_online():
		online.switch_rules()
	else:
		_next.offers = HouseRule.draw(_next.choices.filter(Tracks.is_open), _last_rule)
	_next.refresh()


func _go_to_next(which: int) -> void:
	if online.is_online():
		online.vote(which)
	else:
		_menu.remember(which)
		_close_level()
		_start_level(which, false, _next.offers.get(which, HouseRule.usual(which, Settings.first_rule)))


## Online, after a race.
func _show_vote() -> void:
	if _level == null or _loading.visible:
		return
	if not _next.visible:
		_put_away_controls()
		_next.open(online.level, _level)
	_next.refresh()


func _put_away_controls() -> void:
	var replay: Replay = _level.get_node_or_null("Replay")
	if replay:
		replay.stop()
	_pause.hide()
	_level.set_listening(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_level() -> void:
	_opened += 1
	online.loading_changed.emit()
	_next.close()
	_standings.close()
	if _podium:
		_podium.free()
		_podium = null
	get_tree().paused = false
	_pause.hide()
	if _level:
		_level.free()
		_level = null
	_close_room()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _host() -> void:
	var problem := online.host()
	if problem:
		_menu.open(problem)
	else:
		online.robots = Settings.robots
		online.laps = Settings.laps
		online.first_rule = Settings.first_rule
		_open_lobby()


func _open_lobby() -> void:
	if not online.is_online():
		return
	if online.finished_cup:
		var cup := online.finished_cup
		online.finished_cup = null
		_open_podium(cup)
		return
	_close_level()
	_menu.open_lobby(online)
	_show_lobby()
	if _backdrop:
		_backdrop.free()
		_backdrop = null
	var scene := await _load(Tracks.BREAK_ROOM)
	if scene == null:
		return
	_room = scene.instantiate()
	# Not the same name as a race, so messages never end up in the wrong one.
	_room.name = "BreakRoom"
	_room.online = online
	_room.door_taken.connect(_start_through_door, CONNECT_DEFERRED)
	add_child(_room)
	_music.start_for(_room)
	Graphics.apply(get_tree())
	_graphics.start_over(_room.scene_file_path)
	_room.show_players()
	await _warm_up(_room)


func _close_room() -> void:
	if _room:
		_room.free()
		_room = null


func _open_lobby_page() -> void:
	_room.set_listening(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu.show_lobby_page(online)


func _close_lobby_page() -> void:
	_menu.hide()
	_room.set_listening(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Host only, or a player alone.
func _start_through_door(which: int) -> void:
	if _room:
		online.level = which
		online.start_first_race()
	elif _level:
		_close_level()
		_play_alone(which)


func _play_alone(which: int) -> void:
	_start_level(which, false, HouseRule.settle(which, Settings.first_rule, _last_rule))


## Host only, or a player alone.
func _set_first_rule() -> void:
	if online.is_online():
		online.first_rule = Settings.first_rule
		online.update_lobby()


func _show_lobby() -> void:
	if _level == null and _menu.is_in_lobby():
		_menu.show_lobby(online)
		if _room:
			_room.show_players()


## Host only: the arrows in the lobby.
func _edit_lobby(level_step: int, robots_step: int, laps_step: int) -> void:
	online.level = Tracks.step(online.level, level_step)
	Settings.robots = clampi(Settings.robots + robots_step, 0, Settings.MOST_ROBOTS)
	Settings.laps = clampi(Settings.laps + laps_step, 1, Settings.MOST_LAPS)
	Settings.save()
	online.robots = Settings.robots
	online.laps = Settings.laps
	online.update_lobby()
	_next.refresh()


## Host only: straight from the carousel.
func _pick_map(which: int) -> void:
	online.level = which
	online.update_lobby()


func _join(code: String) -> void:
	var problem := online.join(code)
	if problem:
		_menu.open_join(problem)
	else:
		_menu.show_waiting()


func _cancel_joining() -> void:
	online.leave()
	_menu.open_join()


func _start_level(which: int, with_others: bool, rule := HouseRule.Kind.NONE) -> void:
	_menu.close()
	if _level:
		_close_level()
	_close_room()
	_last_level = which
	_last_rule = online.rule if with_others else rule
	# Its karts and people would get mixed up with the level's.
	if _backdrop:
		_backdrop.free()
		_backdrop = null
	_opened += 1
	var scene := await _load(which, _last_rule)
	if scene == null:
		return
	_level = scene.instantiate()
	# Its own name every time, so messages from the last race don't end up in it.
	_level.name = "Level%d" % (online.game_number if with_others else 0)
	# This node keeps running while paused, but the level must not.
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	if with_others:
		_level.online = online
	if _level is RaceTrack:
		_level.rule = _last_rule
		_level.cup = null if with_others else _cup
	if _level is StuntBowl:
		_level.has_opening = true
	if _level is SoccerArena or _level is IslandBattle:
		_level.rule = _last_rule
	if _level.has_signal("race_over") and not with_others:
		_level.race_over.connect(_choose_next)
	if _level is BreakRoom:
		_level.door_taken.connect(_start_through_door, CONNECT_DEFERRED)
	add_child(_level)
	_music.start_for(_level)
	Graphics.apply(get_tree())
	_graphics.start_over(_level.scene_file_path)
	await _warm_up(_level)


## Loads a level behind the loading screen. Returns null if something else was
## opened in the meantime. Tests, which draw nothing, get it at once.
func _load(which: int, rule := HouseRule.Kind.NONE) -> PackedScene:
	var path := Tracks.scene_of(which)
	if DisplayServer.get_name() == "headless":
		return load(path)
	var mine := _opened
	_loading.open(Tracks.name_of(which), rule)
	Watchdog.place = "loading " + Tracks.name_of(which)
	await _read(path)
	_loading.progress = 0.3
	for i in 2:
		await get_tree().process_frame
	return _scenes[path] if mine == _opened else null


## In another thread, so that the wheel on the loading screen keeps spinning.
func _read(path: String) -> void:
	for i in 2:
		await get_tree().process_frame
	if path == "" or path in _scenes:
		return
	ResourceLoader.load_threaded_request(path)
	var share := []
	while ResourceLoader.load_threaded_get_status(path, share) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_loading.progress = 0.3 * share[0]
		await get_tree().process_frame
	_scenes[path] = ResourceLoader.load_threaded_get(path)


## Draws everything in a level once, or only a few frames if there is none.
func _prepare(level: Level) -> void:
	if level == null:
		for i in 6:
			_loading.progress = 0.3 + i * 0.13
			await get_tree().process_frame
		return
	var warm_up := WarmUp.new()
	warm_up.level = level
	warm_up.moved.connect(func(moved: float) -> void: _loading.progress = 0.35 + 0.65 * moved)
	level.add_child(warm_up)
	await warm_up.done


## Draws everything once. Nothing to prepare when nothing is drawn.
func _warm_up(level: Level) -> void:
	if DisplayServer.get_name() == "headless":
		if online.is_playing:
			online.say_loaded()
		return
	var mine := _opened
	await _prepare(level)
	if mine != _opened:
		return
	if online.is_playing:
		await _wait_for_everyone()
	if mine == _opened:
		_loading.close()
		Watchdog.place = level.scene_file_path
		if online.is_voting:
			_show_vote()
		elif online.cup and online.cup.is_between():
			_show_standings()


## Nobody gets to drive about while others still look at the loading screen.
func _wait_for_everyone() -> void:
	var mine := _opened
	_level.set_listening(false)
	online.say_loaded()
	while mine == _opened and not online.is_everyone_in:
		_loading.wait_for(online.still_loading())
		await online.loading_changed
	if mine == _opened:
		_level.set_listening(true)


func _open_pause() -> void:
	# Other players' games can't be paused.
	if online.is_online():
		_level.set_listening(false)
	else:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause.open(online.code)


func _resume() -> void:
	get_tree().paused = false
	_level.set_listening(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

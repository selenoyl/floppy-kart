class_name HordeText
extends BattleText
## Everything written on the screen at the fort: which wave it is and how many
## of them are left, the oil, the gates, spare bodies and scrap.

const SHOWS_WAVE := 2.4
const OIL_BAR := Vector2(330.0, 16.0)
const GATE_NAMES: Array[String] = ["S", "W", "E"]

var _spares := Label.new()
var _scrap := Label.new()
var _under := Label.new()
var _bars := Bars.new()
var _shown_for := 0.0
var _purse := 0


class Bars extends Control:
	var fight: HordeMatch
	var _was: Array[float] = [0.0, 0.0, 0.0]
	var _hit: Array[float] = [0.0, 0.0, 0.0]
	var _oil := 100.0
	var _spill := 0.0

	func _process(delta: float) -> void:
		visible = fight.is_on()
		for i in 3:
			if fight.boards[i] < _was[i] - 0.01:
				_hit[i] = 1.0
			_was[i] = fight.boards[i]
			_hit[i] = maxf(_hit[i] - delta * 0.7, 0.0)
		if fight.oil < _oil - 0.05:
			_spill = 1.0
		_oil = fight.oil
		_spill = maxf(_spill - delta * 1.2, 0.0)
		queue_redraw()

	func _draw() -> void:
		var spot := Vector2((size.x - OIL_BAR.x) / 2.0, 4.0)
		var back := Color(0.07, 0.08, 0.11, 0.85)
		draw_rect(Rect2(spot - Vector2.ONE * 3.0, OIL_BAR + Vector2.ONE * 6.0), back.lerp(Color(0.9, 0.1, 0.05), _spill * 0.8))
		var color := Color(1.0, 0.62, 0.1) if fight.oil > 25.0 else Color(1.0, 0.25, 0.12)
		draw_rect(Rect2(spot, Vector2(OIL_BAR.x * clampf(fight.oil / 100.0, 0.0, 1.0), OIL_BAR.y)), color)
		_say("OIL", spot + Vector2(0, 13.5), OIL_BAR.x, 15)
		# West on the left and east on the right, as on a map.
		for k in 3:
			var which: int = [1, 0, 2][k]
			var at := Vector2(size.x / 2.0 + (k - 1) * 112.0 - 48.0, 32.0)
			var share: float = fight.boards[which] / FortShell.BOARDS[which]
			draw_rect(Rect2(at - Vector2.ONE * 2.0, Vector2(100.0, 14.0)), back.lerp(Color(0.9, 0.1, 0.05), _hit[which] * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02))))
			draw_rect(Rect2(at, Vector2(96.0 * share, 10.0)), Color(0.78, 0.56, 0.32))
			_say(GATE_NAMES[which], at + Vector2(0, 10.5), 96.0, 13)

	func _say(what: String, at: Vector2, wide: float, letters: int) -> void:
		draw_string_outline(SoccerText.LILITA, at, what, HORIZONTAL_ALIGNMENT_CENTER, wide, letters, 5, SoccerText.DARK)
		draw_string(SoccerText.LILITA, at, what, HORIZONTAL_ALIGNMENT_CENTER, wide, letters)


func _fight() -> HordeMatch:
	return battle.game as HordeMatch


func _add_marks() -> void:
	_health.battle = battle
	_health.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_health)
	_bars.fight = _fight()
	_bars.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bars.offset_top = 104.0
	_bars.offset_bottom = 160.0
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bars)
	_fight().wave_changed.connect(_on_wave)


func _add_top() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 14.0
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	for i in 3:
		var box := PanelContainer.new()
		var look := StyleBoxFlat.new()
		look.set_corner_radius_all(12)
		look.content_margin_left = 16.0
		look.content_margin_right = 16.0
		look.content_margin_top = 2.0
		look.content_margin_bottom = 4.0
		look.bg_color = SoccerText.DARK if i == 1 else Color(0.17, 0.19, 0.24, 0.94)
		box.add_theme_stylebox_override("panel", look)
		box.custom_minimum_size.x = 250.0 if i == 1 else 176.0
		top.add_child(box)
		var list := VBoxContainer.new()
		list.alignment = BoxContainer.ALIGNMENT_CENTER
		list.add_theme_constant_override("separation", -6)
		box.add_child(list)
		if i == 1:
			_write(_clock, 38, 0)
			_write(_under, 21, 0)
			_under.add_theme_color_override("font_color", Color(1.0, 0.82, 0.2))
			list.add_child(_clock)
			list.add_child(_under)
			continue
		var name := Label.new()
		name.text = "Spare bodies" if i == 0 else "Scrap"
		_write(name, 19, 0)
		name.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
		var number := _spares if i == 0 else _scrap
		_write(number, 38, 0)
		list.add_child(name)
		list.add_child(number)


func _on_changed() -> void:
	var fight := _fight()
	_spares.text = str(fight.tickets[0])
	_spares.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2) if fight.tickets[0] == 0 and fight.is_on() else Color.WHITE)
	var purse := fight.purse_of(battle.player)
	_scrap.text = str(purse)
	if purse > _purse:
		_pop(_scrap, 1.12)
	_purse = purse
	if _results.visible:
		_list_players()


func _on_wave() -> void:
	if not _fight().is_on():
		return
	_shown_for = SHOWS_WAVE
	if _fight().stage == HordeMatch.Stage.FIGHT:
		battle.get_node("Whistle").play()
	elif _fight().wave > 0:
		battle.get_node("Cheer").play()


func _show_clock() -> void:
	var fight := _fight()
	_shown_for -= get_process_delta_time()
	_clock.text = "Wave %d / %d" % [clampi(fight.wave + int(fight.stage == HordeMatch.Stage.BREAK and fight.is_on()), 1, fight.waves), fight.waves]
	_under.text = "%d left" % fight.left if fight.stage == HordeMatch.Stage.FIGHT and fight.is_on() else "in %d" % ceili(fight.rest) if fight.is_on() else ""
	_under.visible = _under.text != ""


func _big_text(game: FlagMatch) -> String:
	var fight := _fight()
	match game.phase:
		FlagMatch.Phase.READY:
			return super(game)
		FlagMatch.Phase.PLAYING:
			if _shown_for > 0.0 and fight.wave > 0:
				return "WAVE %d" % fight.wave if fight.stage == HordeMatch.Stage.FIGHT else "HELD!"
		FlagMatch.Phase.RESULTS:
			return "THE FORT HELD!" if fight.has_won else "THE OIL IS GONE!" if fight.oil <= 0.0 else "THE FORT FELL!"
	return ""


func _small_text(game: FlagMatch) -> String:
	var fight := _fight()
	if not game.is_on():
		return "Made it to wave %d" % fight.wave if game.phase == FlagMatch.Phase.RESULTS and not fight.has_won else ""
	if _told_for > 0.0:
		return _told
	var watched := battle.watched()
	var mine := game.player_of(battle.player)
	if mine and mine.is_gone():
		return "Back after this wave" + (", watching %s" % _name_of(watched) if watched else "")
	return "Watching %s" % _name_of(watched) if watched else ""


func _on_news(news: FlagMatch.News, _by: FlagMatch.Player, victim: FlagMatch.Player) -> void:
	match news:
		FlagMatch.News.WRECKED, FlagMatch.News.FELL_APART:
			_add_news([[_name_of(victim), -1], ["fell apart", -1]], victim.dummy == battle.player)
		FlagMatch.News.LAST_STAND:
			_tell("No spare bodies left!", FlagMatch.DENTS)


func _list_players() -> void:
	for old in _results.get_children():
		old.queue_free()
	var box := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.07, 0.08, 0.11, 0.86)
	look.border_color = Color(1.0, 0.62, 0.1)
	look.border_width_top = 8
	look.set_corner_radius_all(14)
	look.set_content_margin_all(16.0)
	box.add_theme_stylebox_override("panel", look)
	_results.add_child(box)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 2)
	box.add_child(grid)
	var there := battle.game.players.duplicate()
	there.sort_custom(func(a: FlagMatch.Player, b: FlagMatch.Player) -> bool: return [a.hits, -a.losses] > [b.hits, -b.losses])
	var size := 23 if there.size() <= 8 else 18
	for heading: String in ["The defense", "Kills", "Deaths", "Scrap"]:
		_cell(grid, heading, size, Color(1.0, 0.72, 0.3))
	for who: FlagMatch.Player in there:
		var color := Color(1.0, 0.82, 0.2) if who.dummy == battle.player else Color.WHITE
		for text: String in [_name_of(who), str(who.hits), str(who.losses), str(who.captures)]:
			_cell(grid, text, size, color)

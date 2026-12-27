class_name NextMap
extends CanvasLayer
## Where to go after a race. Alone you just pick. Online everyone votes, and
## their heads bounce about on top of the map they want.

## Voted for, or picked.
signal picked(which: int)
## Back to the start menu.
signal left
## The host changed the robots or laps. Steps like those in the lobby.
signal edited(level_step: int, robots_step: int, laps_step: int)
## Settings.house_rules has just changed.
signal rules_switched

const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const PICTURE := Vector2(560.0, 325.0)
const WIDEST_CARD := 360.0
const GAP := Vector2(34.0, 96.0)
const TOP := 206.0
## Alone there are no heads to leave room for.
const GAP_ALONE := 52.0
const TOP_ALONE := 124.0
const BOTTOM := 96.0
const HEAD := 78.0
const HOPS := 1.35
const HOP_HEIGHT := 22.0
const FLY_SECONDS := 0.5
const FLY_HEIGHT := 90.0
## With several winners, the frame runs around between them first.
const DRAW_SECONDS := 1.7
const DIM := 0.62

class Head:
	var face := TextureRect.new()
	var label := Label.new()
	var which := -1
	var from := Vector2.ZERO
	var flying := 1.0
	var beat := 0.0

var online: Online
## The house rules of some of the maps, by map. Online, the host draws them.
var offers := {}
## The maps to pick from alone. Online, the host draws those too.
var choices: Array[int] = []

var _level: Level
var _maps: Array[int] = []
var _cards: Array[Button] = []
var _heads := {}
var _age := 0.0
var _since_winner := 0.0
var _lucky := -1
var _tied: Array[int] = []

var _pictures := Heads.new()
var _shade := ColorRect.new()
var _title := Label.new()
var _note := Label.new()
var _bar := HBoxContainer.new()
var _robots := Label.new()
var _laps := Label.new()
var _leave := Button.new()
var _rules := CheckButton.new()
var _steppers: Array[Button] = []
var _tick := AudioStreamPlayer.new()
var _pop := AudioStreamPlayer.new()
var _win := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 9
	hide()
	add_child(_pictures)
	var screen := Control.new()
	screen.name = "Screen"
	screen.theme = preload("res://menu/theme.tres")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	_shade.color = Color(0.04, 0.05, 0.08, 0.78)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(_shade)
	_write(_title, 58, 16, LevelSelect.CREAM)
	_write(_note, 25, 8, LevelSelect.YELLOW)
	screen.add_child(_title)
	screen.add_child(_note)
	for which in Tracks.SCENES.size():
		_cards.append(_new_card(which))
		screen.add_child(_cards[which])
	_build_bar(screen)
	for sound: Array in [[_tick, "tick", -8.0], [_pop, "pop", -8.0], [_win, "finish", -4.0]]:
		sound[0].stream = load("res://sounds/%s.wav" % sound[1])
		sound[0].volume_db = sound[2]
		add_child(sound[0])


func _write(label: Label, font_size: int, outline: int, color: Color) -> void:
	label.add_theme_font_override("font", LILITA)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", LevelSelect.DARK)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _new_card(which: int) -> Button:
	var card := Button.new()
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	card.mouse_entered.connect(card.grab_focus)
	card.focus_entered.connect(_tick.play)
	card.pressed.connect(_press.bind(which))
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = LevelSelect.PICTURES[which]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.material = ShaderMaterial.new()
	picture.material.shader = preload("res://menu/map_picture.gdshader")
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(picture)
	var title := Label.new()
	title.name = "Title"
	title.text = Tracks.NAMES[which]
	_write(title, 29, 10, LevelSelect.CREAM)
	card.add_child(title)
	var why := Label.new()
	why.name = "Why"
	_write(why, 18, 7, LevelSelect.YELLOW)
	card.add_child(why)
	var fresh := Label.new()
	fresh.name = "New"
	fresh.text = "NEW!"
	_write(fresh, 30, 12, Color(1.0, 0.36, 0.3))
	fresh.rotation = -0.2
	card.add_child(fresh)
	card.add_child(_new_badge())
	return card


func _new_badge() -> Label:
	var badge := Label.new()
	badge.name = "Rule"
	_write(badge, 21, 0, LevelSelect.CREAM)
	badge.add_theme_constant_override("line_spacing", -4)
	var paint := StyleBoxFlat.new()
	paint.bg_color = HouseRule.COLOR.darkened(0.12)
	paint.border_color = LevelSelect.DARK
	paint.set_border_width_all(3)
	paint.set_corner_radius_all(16)
	paint.content_margin_left = 12.0
	paint.content_margin_right = 12.0
	badge.add_theme_stylebox_override("normal", paint)
	return badge


func _build_bar(screen: Control) -> void:
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.add_theme_constant_override("separation", 14)
	screen.add_child(_bar)
	_add_stepper("AI racers", _robots, Vector2i(1, 0))
	_add_stepper("Laps", _laps, Vector2i(0, 1))
	_leave.pressed.connect(left.emit)
	_rules.text = "House rules"
	_rules.toggled.connect(func(on: bool) -> void:
		Settings.house_rules = on
		Settings.save()
		rules_switched.emit())
	_bar.add_child(_rules)
	_bar.add_child(_leave)
	for button: Button in _steppers + [_leave, _rules]:
		button.focus_entered.connect(_tick.play)
		button.mouse_entered.connect(button.grab_focus)


func _add_stepper(text: String, count: Label, what: Vector2i) -> void:
	var name_label := Label.new()
	name_label.text = text
	_write(name_label, 24, 8, LevelSelect.CREAM)
	_bar.add_child(name_label)
	for by: int in [-1, 1]:
		var button := Button.new()
		button.text = "-" if by < 0 else "+"
		button.pressed.connect(func() -> void: edited.emit(0, what.x * by, what.y * by))
		_steppers.append(button)
		_bar.add_child(button)
		if by < 0:
			_write(count, 26, 8, LevelSelect.YELLOW)
			count.custom_minimum_size.x = 38.0
			_bar.add_child(count)


## After a race on this map. The level is still there, behind the page.
func open(last: int, level: Level) -> void:
	_level = level
	var is_vote := online.is_online()
	_maps = online.choices if is_vote else choices
	_age = 0.0
	_since_winner = 0.0
	_lucky = -1
	_title.text = "Vote for the next map!" if is_vote else "Where to next?"
	_leave.text = "Leave game" if is_vote else "Main menu"
	_show_cards()
	for head: Head in _heads.values():
		_drop(head)
	_heads.clear()
	show()
	refresh()
	_lay_out()
	_first_card(last).grab_focus()


func _show_cards() -> void:
	for which in _cards.size():
		var card := _cards[which]
		var is_open := _is_open(which)
		card.visible = which in _maps
		card.scale = Vector2.ONE
		card.modulate = Color.WHITE
		card.z_index = 0
		card.get_node("Picture").material.set_shader_parameter("closed", 0.0 if is_open else 1.0)
		card.get_node("Why").text = "" if is_open else Tracks.TO_OPEN.get(which, "")
		card.get_node("New").visible = is_open and Tracks.is_new(which)


func close() -> void:
	if not visible:
		return
	hide()
	_level = null
	for head: Head in _heads.values():
		_drop(head)
	_heads.clear()
	_pictures.forget()


func _is_open(which: int) -> bool:
	return online.can_go_to(which) if online.is_online() else Tracks.is_open(which)


## Something new if there is anything, or else the one after the last.
func _first_card(last: int) -> Button:
	for which in _maps:
		if _is_open(which) and Tracks.is_new(which):
			return _cards[which]
	for step in range(1, _maps.size() + 1):
		var which := posmod(_maps.find(last) + step, _maps.size())
		if _is_open(_maps[which]):
			return _cards[_maps[which]]
	return _cards[Tracks.BREAK_ROOM]


func _press(which: int) -> void:
	if not _is_open(which):
		var card := _cards[which]
		var shaking := card.create_tween()
		for turn: float in [0.05, -0.05, 0.03, 0.0]:
			shaking.tween_property(card, "rotation", turn, 0.06)
		return
	picked.emit(which)


## Shows who wants what, the settings, and how it ended.
func refresh() -> void:
	if not visible:
		return
	var is_vote := online.is_online()
	if is_vote and _maps != online.choices:
		_maps = online.choices
		_show_cards()
	_robots.text = str(online.robots if is_vote else Settings.robots)
	_laps.text = str(online.laps if is_vote else Settings.laps)
	for button in _steppers:
		button.visible = not is_vote or online.is_host()
	_rules.visible = not is_vote or online.is_host()
	_rules.set_pressed_no_signal(Settings.house_rules)
	var twists := online.offers if is_vote else offers
	for which in _cards.size():
		var badge: Label = _cards[which].get_node("Rule")
		badge.visible = which in twists
		badge.text = "HOUSE RULE\n" + HouseRule.name_of(twists.get(which, HouseRule.Kind.NONE))
	if not is_vote:
		return
	for id: int in _heads.keys():
		if id not in online.votes:
			_drop(_heads[id])
			_heads.erase(id)
	for id: int in online.votes:
		if id not in _heads:
			_heads[id] = _new_head(id)
		var head: Head = _heads[id]
		if head.which != online.votes[id]:
			head.from = _seat_of(head) if head.which >= 0 else Vector2(_shade.size.x / 2.0, _shade.size.y + HEAD)
			head.which = online.votes[id]
			head.flying = 0.0
			_pop.pitch_scale = randf_range(0.85, 1.3)
			_pop.play()
	if online.vote_winner >= 0 and _tied.is_empty():
		_find_ties()
	elif online.vote_winner < 0:
		_tied.clear()


func _find_ties() -> void:
	var counts := {}
	for which: int in online.votes.values():
		counts[which] = counts.get(which, 0) + 1
	_tied = [online.vote_winner]
	for which: int in counts:
		if which != online.vote_winner and counts[which] == counts.get(online.vote_winner, 0):
			_tied.append(which)
	_tied.sort()
	_since_winner = 0.0


func _new_head(id: int) -> Head:
	var head := Head.new()
	head.beat = randf()
	head.face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.face.size = Vector2(HEAD, HEAD)
	head.face.pivot_offset = Vector2(HEAD / 2.0, HEAD)
	head.face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.face.z_index = 12
	var sync: WorldSync = _level.sync
	if sync and id in sync.players:
		head.face.texture = _pictures.picture_of(sync.players[id].dummy)
	_write(head.label, 16, 7, LevelSelect.CREAM)
	head.label.text = Online.name_of(online.members.get(id, 0), id == online.multiplayer.get_unique_id())
	head.label.z_index = 13
	$Screen.add_child(head.face)
	$Screen.add_child(head.label)
	return head


func _drop(head: Head) -> void:
	head.face.queue_free()
	head.label.queue_free()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if online.is_online():
		_note.text = _vote_text()
		if online.vote_winner >= 0:
			_run_winner(delta)
	else:
		_note.text = ""
	_lay_out()
	for id: int in _heads:
		_move_head(_heads[id], delta)


func _vote_text() -> String:
	if online.vote_winner >= 0:
		return "And it's..." if _lucky != online.vote_winner or _since_winner < _draw_seconds() else "%s it is!" % Tracks.NAMES[online.vote_winner]
	return "%d of %d voted      %d" % [online.votes.size(), online.members.size(), ceili(online.vote_left)]


func _draw_seconds() -> float:
	return DRAW_SECONDS if _tied.size() > 1 else 0.0


## The luck of the draw, slowing down to end on the winner.
func _run_winner(delta: float) -> void:
	var before := _since_winner
	_since_winner += delta
	var seconds := _draw_seconds()
	var at := online.vote_winner
	if _since_winner < seconds:
		var steps := _tied.size() * 3
		var place := ceili(steps * (1.0 - ease(_since_winner / seconds, 0.45)))
		at = _tied[posmod(_tied.find(online.vote_winner) - place, _tied.size())]
	elif before < seconds or before == 0.0:
		_win.play()
	if at != _lucky:
		_lucky = at
		_tick.play()


func _lay_out() -> void:
	var size := _shade.size
	var columns := ceili(_maps.size() / 2.0)
	var rows := ceili(_maps.size() / float(columns))
	var top := TOP if online.is_online() else TOP_ALONE
	var gap := Vector2(GAP.x, GAP.y if online.is_online() else GAP_ALONE)
	var room := Vector2(size.x - 90.0, size.y - top - BOTTOM)
	var wide := minf(WIDEST_CARD, (room.x - gap.x * (columns - 1)) / columns)
	wide = minf(wide, (room.y - gap.y * (rows - 1)) / rows * PICTURE.x / PICTURE.y)
	var card_size := Vector2(wide, wide * PICTURE.y / PICTURE.x)
	_title.size = Vector2(size.x, 70.0)
	_title.position = Vector2(0.0, 14.0)
	_title.pivot_offset = _title.size / 2.0
	_title.rotation = sin(_age * 1.4) * 0.012
	_note.size = Vector2(size.x, 36.0)
	_note.position = Vector2(0.0, 76.0)
	var is_decided := online.is_online() and online.vote_winner >= 0
	for i in _maps.size():
		var which := _maps[i]
		var card := _cards[which]
		var row := i / columns
		var in_row := mini(columns, _maps.size() - row * columns)
		var x := size.x / 2.0 + ((i % columns) - (in_row - 1) / 2.0) * (wide + gap.x) - wide / 2.0
		card.size = card_size
		card.position = Vector2(x, top + row * (card_size.y + gap.y) + sin(_age * 1.6 + i * 1.3) * 2.5)
		card.pivot_offset = card_size / 2.0
		var is_lit := which == _lucky if is_decided else card.has_focus()
		var goal := 1.0
		if is_decided and is_lit and _since_winner >= _draw_seconds():
			goal = 1.12 + sin(_since_winner * 9.0) * 0.03
		elif is_lit:
			goal = 1.06
		card.scale = card.scale.lerp(Vector2.ONE * goal, 0.2)
		card.modulate.a = lerpf(card.modulate.a, 1.0 if not is_decided or is_lit else 1.0 - DIM, 0.15)
		var paint: ShaderMaterial = card.get_node("Picture").material
		paint.set_shader_parameter("size", card_size * 1.6)
		paint.set_shader_parameter("frame", LevelSelect.YELLOW if is_lit else LevelSelect.CREAM)
		var title: Label = card.get_node("Title")
		title.size = Vector2(wide, 36.0)
		title.position = Vector2(0.0, card_size.y - 24.0)
		var why: Label = card.get_node("Why")
		why.autowrap_mode = TextServer.AUTOWRAP_WORD
		why.size = Vector2(wide - 16.0, 50.0)
		why.position = Vector2(8.0, card_size.y / 2.0 - 30.0)
		var badge: Label = card.get_node("Rule")
		badge.reset_size()
		badge.position = Vector2((wide - badge.size.x) / 2.0, card_size.y - 84.0)
		badge.pivot_offset = badge.size / 2.0
		badge.rotation = sin(_age * 2.1 + i) * 0.03
		var fresh: Label = card.get_node("New")
		fresh.position = Vector2(-22.0, -10.0)
		fresh.scale = Vector2.ONE * (1.0 + sin(_age * 5.0) * 0.07)
	_bar.position = Vector2(0.0, size.y - 74.0)
	_bar.size = Vector2(size.x, 52.0)


## Where a head sits: side by side on the top edge of its map.
func _seat_of(head: Head) -> Vector2:
	var card := _cards[head.which]
	var here := _heads.values().filter(func(other: Head) -> bool: return other.which == head.which)
	var place := here.find(head)
	var step := minf(HEAD * 0.95, (card.size.x - HEAD) / maxf(here.size() - 1, 1.0))
	return card.position + Vector2(card.size.x / 2.0 + (place - (here.size() - 1) / 2.0) * step, 8.0)


func _move_head(head: Head, delta: float) -> void:
	head.flying = minf(head.flying + delta / FLY_SECONDS, 1.0)
	head.beat += delta * HOPS * (1.6 if online.vote_winner == head.which else 1.0)
	var way := smoothstep(0.0, 1.0, head.flying)
	var at := head.from.lerp(_seat_of(head), way) + Vector2.UP * sin(head.flying * PI) * FLY_HEIGHT
	var hop := absf(sin(head.beat * PI))
	# Flat when landing, tall on the way up.
	var tall := lerpf(0.8, 1.08, smoothstep(0.0, 0.35, hop))
	if head.flying >= 1.0:
		at.y -= hop * HOP_HEIGHT
	head.face.scale = Vector2(1.0 / tall, tall)
	head.face.rotation = sin(head.beat * PI + 0.6) * 0.16
	head.face.position = at - Vector2(HEAD / 2.0, HEAD)
	var here := _heads.values().filter(func(other: Head) -> bool: return other.which == head.which).size()
	head.label.visible = here <= 3 and head.flying >= 1.0
	head.label.size = Vector2(120.0, 22.0)
	head.label.position = head.face.position + Vector2(HEAD / 2.0 - 60.0, -14.0 if tall else 0.0)

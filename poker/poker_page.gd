class_name PokerPage
extends StandPage
## What a poker player sees: their cards and what they can do. Opens when
## standing by an empty stool, and again after getting back up from a beating.

const STOOL_REACH := 0.75
const CARD_SIZE := Vector2(112, 157)
const URGENT_SECONDS := 6.0

var _table: PokerTable
var _seat := -1
var _raise_to := 0
var _last_turn := -1

var _sit := VBoxContainer.new()
var _play := PanelContainer.new()
var _buy: Array[Button] = []
var _cards: Array[TextureRect] = []
var _hand := Label.new()
var _clock := ProgressBar.new()
var _fold := Button.new()
var _call := Button.new()
var _less := Button.new()
var _raise := Button.new()
var _more := Button.new()
var _all_in := Button.new()
var _get_up := Button.new()
var _tick := AudioStreamPlayer.new()


func _init(table: PokerTable) -> void:
	super()
	_table = table


func _ready() -> void:
	_tick.stream = preload("res://sounds/tick.wav")
	_tick.volume_db = -8.0
	add_child(_tick)
	var screen := Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.theme = preload("res://menu/theme.tres")
	add_child(screen)
	_build_sitting_down(screen)
	_build_playing(screen)


func _new_box(screen: Control, box: PanelContainer) -> MarginContainer:
	var paint := StyleBoxFlat.new()
	paint.bg_color = PANEL
	paint.set_corner_radius_all(14)
	box.add_theme_stylebox_override("panel", paint)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -18.0
	# Clear of the coins in the corner.
	box.offset_left = -72.0
	box.offset_right = -72.0
	screen.add_child(box)
	var edge := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 14)
	box.add_child(edge)
	return edge


func _new_button(text: String, does: Callable, wide := 0.0) -> Button:
	var button := Button.new()
	return _set_up(button, text, does, wide)


func _set_up(button: Button, text: String, does: Callable, wide := 0.0) -> Button:
	button.text = text
	button.custom_minimum_size.x = wide
	button.pressed.connect(does)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	return button


func _build_sitting_down(screen: Control) -> void:
	var box := PanelContainer.new()
	box.name = "SitDown"
	_new_box(screen, box).add_child(_sit)
	_sit.add_theme_constant_override("separation", 10)
	var heading := Label.new()
	heading.text = "Poker"
	heading.theme_type_variation = "Heading"
	_sit.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_sit.add_child(row)
	for coins: int in PokerTable.BUY_INS:
		var button := _new_button("Play with %d coins" % coins, func() -> void: _table.sit(_seat, coins))
		row.add_child(button)
		_buy.append(button)
	row.add_child(_new_button("Back", close))


func _build_playing(screen: Control) -> void:
	_play.name = "Play"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_new_box(screen, _play).add_child(row)
	for i in 2:
		var card := TextureRect.new()
		var cut := AtlasTexture.new()
		cut.atlas = preload("res://poker/cards.png")
		card.texture = cut
		card.custom_minimum_size = CARD_SIZE
		row.add_child(card)
		_cards.append(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	_hand.custom_minimum_size.x = 560.0
	column.add_child(_hand)
	_clock.show_percentage = false
	_clock.max_value = 1.0
	_clock.custom_minimum_size.y = 8.0
	column.add_child(_clock)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	buttons.add_child(_set_up(_fold, "Fold", func() -> void: _table.move(PokerGame.Move.FOLD), 80))
	buttons.add_child(_set_up(_call, "Check", func() -> void: _table.move(PokerGame.Move.CALL), 120))
	buttons.add_child(_set_up(_less, "-", _change_raise.bind(-1), 44))
	buttons.add_child(_set_up(_raise, "Raise", func() -> void: _table.move(PokerGame.Move.RAISE, _raise_to), 150))
	buttons.add_child(_set_up(_more, "+", _change_raise.bind(1), 44))
	buttons.add_child(_set_up(_all_in, "All in", func() -> void: _table.move(PokerGame.Move.RAISE, _most()), 90))
	buttons.add_child(_set_up(_get_up, "Leave", close, 90))


## Leaves the table too. Being knocked off a stool is different, see watch().
func close() -> void:
	if visible and _table.my_seat() >= 0:
		_table.leave()
	super()


func open() -> void:
	super()
	refresh()


func watch(player: Dummy, is_listening: bool, delta: float) -> bool:
	var mine := _table.my_seat()
	if visible:
		if player.state != Dummy.State.ON_FOOT:
			hide()
			closed.emit()
			_stood_for = 0.0
		elif mine < 0 and player.global_position.distance_to(place.global_position) > STOOL_REACH * 2.0:
			close()
		return false
	var is_near := false
	if player.state == Dummy.State.ON_FOOT and _table.global_position.distance_to(player.global_position) < 4.0:
		if mine >= 0:
			is_near = _table.stool_at(mine).distance_to(player.global_position) < STOOL_REACH * 1.6
			_seat = mine
		else:
			var found := _table.free_seat_near(player.global_position, STOOL_REACH)
			is_near = found >= 0
			_seat = found
	if not is_near:
		_stood_for = 0.0
	elif _stood_for >= 0.0 and is_listening:
		_stood_for += delta
		if _stood_for > SECONDS:
			# Not again until they have stepped away.
			_stood_for = -1.0
			_table.look_from(_seat)
			if mine >= 0:
				_table.sit_back_down()
			open()
			return true
	return false


func _change_raise(way: int) -> void:
	var step := maxi(PokerGame.BIG, _table.pot / 8 / PokerGame.BIG * PokerGame.BIG)
	_raise_to = clampi(_raise_to + way * step, mini(_table.least_raise, _most()), _most())
	_tick.play()
	refresh()


func _most() -> int:
	var place := _table.places[_table.my_seat()]
	return place.chips + place.bet


## Shows how things stand at the table.
func refresh() -> void:
	if not visible or not is_node_ready():
		return
	var seat := _table.my_seat()
	_play.visible = seat >= 0
	_sit.get_parent().get_parent().visible = seat < 0
	if seat < 0:
		for i in _buy.size():
			_buy[i].disabled = Wallet.coins < PokerTable.BUY_INS[i]
		if not _sit.get_viewport().gui_get_focus_owner() and not _buy[0].disabled:
			_buy[0].grab_focus()
		_last_turn = -1
		return
	var place := _table.places[seat]
	for i in 2:
		var card: int = place.cards[i] if place.cards else PokerTable.BACK
		var cell := Vector2(0, 4) if card == PokerTable.BACK else PokerTable.cell_of(card)
		_cards[i].texture.region = Rect2(cell * CARD_SIZE, CARD_SIZE)
		_cards[i].modulate.a = 1.0 if place.cards else 0.25
	_hand.text = _sum_up(seat)
	var is_mine := _table.turn == seat
	var owed := mini(_table.to_call - place.bet, place.chips)
	var may_raise := is_mine and _most() > _table.to_call
	if is_mine and _last_turn != seat:
		_raise_to = mini(_table.least_raise, _most())
		_tick.play()
		_call.grab_focus.call_deferred()
	elif not is_mine:
		for button: Button in [_fold, _call, _less, _raise, _more, _all_in]:
			button.release_focus()
	_last_turn = _table.turn
	_fold.disabled = not is_mine or owed <= 0
	_call.disabled = not is_mine
	_call.text = "Check" if not is_mine or owed <= 0 else "Call %d" % owed
	_raise.disabled = not may_raise
	_raise.text = "Raise to %d" % _raise_to if may_raise else "Raise"
	_less.disabled = not may_raise or _raise_to <= _table.least_raise
	_more.disabled = not may_raise or _raise_to >= _most()
	_all_in.disabled = not may_raise


func _sum_up(seat: int) -> String:
	var place := _table.places[seat]
	var start := "%d coins" % place.chips
	if _table.stage == PokerGame.Stage.SHOWDOWN:
		for i in _table.places.size():
			if _table.places[i].won > 0:
				return "%s     %s %s" % [start, "You win" if i == seat else _table.name_of(i) + " wins", _table.places[i].won]
	if not place.cards:
		return start + ("     You're in from the next hand" if place.put_in == 0 else "     Folded")
	var cards: Array[int] = []
	cards.assign(place.cards + _table.board)
	return "%s     %s     Pot %d" % [start, PokerHand.name_of(PokerHand.worth(cards)), _table.pot]


func _process(_delta: float) -> void:
	if not visible:
		return
	var is_mine := _table.turn >= 0 and _table.turn == _table.my_seat()
	_clock.modulate.a = 1.0 if is_mine else 0.0
	_clock.value = _table.turn_left / PokerTable.TURN_SECONDS
	_clock.self_modulate = Color(1.0, 0.45, 0.35) if _table.turn_left < URGENT_SECONDS else Color.WHITE

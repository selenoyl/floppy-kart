class_name BlackjackPage
extends StandPage
## What a blackjack player can do: bet, and then hit, stand or double. Opens
## when standing by an empty stool, and again after getting back up.

const STOOL_REACH := 0.7
const URGENT_SECONDS := 5.0
const CARD_SIZE := Vector2(84, 118)
## A long hand overlaps to stay this wide.
const HAND_WIDTH := 300.0

## The seat this PC's player had the last time anything happened, or -1.
var seat_before := -1

var _table: BlackjackTable
var _seat := -1
var _was_my_turn := false
var _was_betting := false

var _hands := HBoxContainer.new()
## The player's own cards and the dealer's, with what they are worth above.
var _own := HBoxContainer.new()
var _own_worth := Label.new()
var _dealers := HBoxContainer.new()
var _dealers_worth := Label.new()
var _info := Label.new()
var _clock := ProgressBar.new()
var _bet_row := HBoxContainer.new()
var _play_row := HBoxContainer.new()
var _bets: Array[Button] = []
var _hit := Button.new()
var _stand := Button.new()
var _double := Button.new()
var _tick := AudioStreamPlayer.new()


func _init(table: BlackjackTable) -> void:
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
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_new_box(screen, PanelContainer.new()).add_child(column)
	_hands.add_theme_constant_override("separation", 28)
	column.add_child(_hands)
	for side: Array in [[_own_worth, _own], [_dealers_worth, _dealers]]:
		var half := VBoxContainer.new()
		half.custom_minimum_size.x = HAND_WIDTH
		half.add_theme_constant_override("separation", 6)
		half.add_child(side[0])
		side[1].custom_minimum_size.y = CARD_SIZE.y
		half.add_child(side[1])
		_hands.add_child(half)
	_info.custom_minimum_size.x = 520.0
	column.add_child(_info)
	_clock.show_percentage = false
	_clock.max_value = 1.0
	_clock.custom_minimum_size.y = 8.0
	column.add_child(_clock)
	for row: HBoxContainer in [_bet_row, _play_row]:
		row.add_theme_constant_override("separation", 8)
		column.add_child(row)
	for coins in BlackjackTable.BETS:
		var button := _new_button("Bet %d" % coins, func() -> void: _table.bet(_seat, coins), 100)
		_bet_row.add_child(button)
		_bets.append(button)
	_bet_row.add_child(_new_button("Leave", close, 90))
	_play_row.add_child(_set_up(_hit, "Hit", func() -> void: _table.move(BlackjackTable.Move.HIT), 110))
	_play_row.add_child(_set_up(_stand, "Stand", func() -> void: _table.move(BlackjackTable.Move.STAND), 110))
	_play_row.add_child(_set_up(_double, "Double", func() -> void: _table.move(BlackjackTable.Move.DOUBLE), 150))
	_play_row.add_child(_new_button("Leave", close, 90))


## Leaves the table too. Being knocked off a stool is different, see watch().
func close() -> void:
	if visible and _table.my_seat() >= 0:
		_table.leave()
	super()


func open() -> void:
	super()
	_was_betting = false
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
			_seat = mine
			is_near = _table.stool_at(mine).distance_to(player.global_position) < STOOL_REACH * 1.6
		else:
			_seat = _table.free_seat_near(player.global_position, STOOL_REACH)
			is_near = _seat >= 0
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


## Shows how things stand at the table.
func refresh() -> void:
	if not visible or not is_node_ready():
		return
	var mine := _table.my_seat()
	var place: BlackjackTable.Seat = _table.seats[mine] if mine >= 0 else null
	var is_betting := _table.stage == BlackjackTable.Stage.BETTING and (place == null or place.bet == 0)
	var is_mine := mine >= 0 and _table.turn == mine
	_bet_row.visible = place == null or place.bet == 0
	_play_row.visible = not _bet_row.visible
	for i in _bets.size():
		_bets[i].disabled = not is_betting or Wallet.coins < BlackjackTable.BETS[i]
	_hit.disabled = not is_mine
	_stand.disabled = not is_mine
	_double.disabled = not _table.may_double()
	_double.text = "Double to %d" % (place.bet * 2) if is_mine and place.cards.size() == 2 else "Double"
	_info.text = _sum_up(place)
	_hands.visible = place != null and place.bet > 0 and not place.cards.is_empty()
	if _hands.visible:
		_show_hand(_own, _own_worth, "You", place.cards)
		_show_hand(_dealers, _dealers_worth, "Dealer", _table.dealer_cards)
	if is_mine and not _was_my_turn:
		_tick.play()
		_hit.grab_focus.call_deferred()
	elif is_betting and not _was_betting and not _bets[0].disabled:
		_bets[0].grab_focus.call_deferred()
	if not is_mine:
		for button: Button in [_hit, _stand, _double]:
			button.release_focus()
	_was_my_turn = is_mine
	_was_betting = is_betting


func _show_hand(row: HBoxContainer, title: Label, who: String, cards: Array[int]) -> void:
	var seen: Array[int] = cards.filter(func(card: int) -> bool: return card != BlackjackTable.BACK)
	title.text = "%s     %d" % [who, BlackjackHand.worth(seen)] if seen else who
	while row.get_child_count() < cards.size():
		var view := TextureRect.new()
		var cut := AtlasTexture.new()
		cut.atlas = preload("res://poker/cards.png")
		view.texture = cut
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.custom_minimum_size = CARD_SIZE
		row.add_child(view)
	var gap := 8.0 if cards.size() < 2 else minf(8.0, (HAND_WIDTH - CARD_SIZE.x) / (cards.size() - 1) - CARD_SIZE.x)
	row.add_theme_constant_override("separation", floori(gap))
	for i in row.get_child_count():
		var view: TextureRect = row.get_child(i)
		view.visible = i < cards.size()
		if view.visible:
			var cell := Vector2(0, 4) if cards[i] == BlackjackTable.BACK else CardLooks.cell_of(cards[i])
			view.texture.region = Rect2(cell * PokerPage.CARD_SIZE, PokerPage.CARD_SIZE)


func _sum_up(place: BlackjackTable.Seat) -> String:
	if place == null or place.bet == 0:
		if _table.stage != BlackjackTable.Stage.BETTING:
			return "Blackjack     In the middle of a hand"
		return "Blackjack     Place your bet" if Wallet.coins >= BlackjackTable.BETS[0] else "Blackjack     Not enough coins"
	var start := "Bet %d" % place.bet
	if _table.stage != BlackjackTable.Stage.PAYING:
		return start + ("     Bust" if place.said == "bust" else "")
	if place.won > place.bet:
		return "%s     %s +%d" % [start, "Blackjack!" if BlackjackHand.is_blackjack(place.cards) else "You win", place.won - place.bet]
	return start + ("     Push, bet returned" if place.won == place.bet else "     Dealer wins")


func _process(_delta: float) -> void:
	if not visible:
		return
	var is_mine := _table.turn >= 0 and _table.turn == _table.my_seat()
	var is_betting := _table.stage == BlackjackTable.Stage.BETTING and _table.time_left > 0.0
	var whole := BlackjackTable.TURN_SECONDS if is_mine else BlackjackTable.SECONDS_TO_BET
	_clock.modulate.a = 1.0 if is_mine or is_betting else 0.0
	_clock.value = _table.time_left / whole
	_clock.self_modulate = Color(1.0, 0.45, 0.35) if is_mine and _table.time_left < URGENT_SECONDS else Color.WHITE

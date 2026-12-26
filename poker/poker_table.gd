class_name PokerTable
extends Node3D
## A game of poker in the Break Room, for coins. Three regulars always play, and
## there is room for five more. The host deals, and tells everyone what they may
## know: nobody's PC hears about another player's cards before they are shown.

## Whose seat it is: a player's id online, 1 when playing alone, or one of these.
const NOBODY := 0
const REGULARS: Array[int] = [-1, -2, -3]
const NAMES: Array[String] = ["Gasket", "Lugnut", "Rattle"]
const REGULAR_SEATS: Array[int] = [1, 4, 6]
const BUY_INS: Array[int] = [20, 50, 100]

const STOOL_AT := 1.95
const TOP := 1.0
## Seconds between the parts of a hand.
const DEAL_SECONDS := 1.1
const SHOW_SECONDS := 5.0
const THINKING_SECONDS := Vector2(0.6, 1.7)
const TURN_SECONDS := 25.0
## For those who are busy rolling about on the floor when it's their turn.
const AWAY_TURN_SECONDS := 2.5
## After this long they are dealt out for good.
const MOST_SECONDS_AWAY := 25.0
const CARD := Vector2(0.17, 0.238)
## The ones in the middle are for everybody to read.
const BOARD_SCALE := 1.6
const BOARD_GAP := 0.3
const CARD_CELL := Vector2(1.0 / 13.0, 1.0 / 5.0)
const BACK := 52
## From the stool, with the table ahead.
const EYES_AT := Vector3(0, 2.9, -0.3)
const LOOKS_AT := Vector3(0, 0.88, 1.75)
const NAMES_SEEN_FROM := 4.5
## Where people end up when they leave, from the stool, and how close to it
## counts as still sitting there.
const STEP_BACK := 0.85
const STILL_ON_STOOL := 0.5

## What everyone knows about a seat.
class Place:
	var owner := NOBODY
	var chips := 0
	var bet := 0
	var put_in := 0
	var is_in := false
	var won := 0
	## Empty without any, and BACK for those not shown.
	var cards: Array = []
	var said := ""

var places: Array[Place] = []
var stage := PokerGame.Stage.WAITING
var turn := -1
var dealer := 0
var to_call := 0
var least_raise := 0
var pot := 0
var board: Array = []
## Counts down on every PC.
var turn_left := 0.0

## Host only.
var _game := PokerGame.new()
var _owners: Array[int] = []
var _said: Array[String] = []
var _away: Array[float] = []
var _bots: Array[PokerBot] = []
var _wait := 2.0

## Coins this PC's player has on the table, which must not get lost.
var _at_stake := 0
var _bought_in := 0
var _cards: Array[MeshInstance3D] = []
var _board_cards: Array[MeshInstance3D] = []
var _stacks: Array[MeshInstance3D] = []
var _bets: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _pot := MeshInstance3D.new()
var _pot_label := Label3D.new()
var _button := MeshInstance3D.new()
var _click := AudioStreamPlayer3D.new()
## Where the player stands or sits, with a camera, for the page.
var _stand := Node3D.new()
var _camera := Camera3D.new()

var page := PokerPage.new(self)

@onready var _level: BreakRoom = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _ready() -> void:
	for i in PokerGame.SEATS:
		places.append(Place.new())
		_owners.append(NOBODY)
		_said.append("")
		_away.append(0.0)
	for i in REGULARS.size():
		_owners[REGULAR_SEATS[i]] = REGULARS[i]
		_bots.append(PokerBot.new(i))
	add_child(_stand)
	_camera.name = "Camera"
	_camera.fov = 66.0
	_stand.add_child(_camera)
	_camera.transform = Transform3D(Basis.looking_at(LOOKS_AT - EYES_AT), EYES_AT)
	page.place = _stand
	_click.stream = preload("res://sounds/pool.wav")
	_click.unit_size = 5.0
	add_child(_click)
	_build()


#region Where things are

static func turn_of(seat: int) -> float:
	return seat * TAU / PokerGame.SEATS


func stool_at(seat: int) -> Vector3:
	return to_global(Basis(Vector3.UP, turn_of(seat)) * Vector3(0, 0.02, STOOL_AT))


## Facing the middle of the table.
func yaw_at(seat: int) -> float:
	return global_rotation.y + turn_of(seat)


## The seat of whoever plays on this PC, or -1.
func my_seat() -> int:
	return _seat_of(multiplayer.get_unique_id())


func _seat_of(id: int) -> int:
	for i in places.size():
		if places[i].owner == id:
			return i
	return -1


## The closest empty stool within reach, or -1.
func free_seat_near(point: Vector3, reach: float) -> int:
	var best := -1
	for i in places.size():
		var gap := stool_at(i).distance_to(point)
		if places[i].owner == NOBODY and gap < reach:
			best = i
			reach = gap
	return best


## Puts the camera behind a seat.
func look_from(seat: int) -> void:
	_stand.position = Basis(Vector3.UP, turn_of(seat)) * Vector3(0, 0, STOOL_AT)
	_stand.rotation.y = turn_of(seat) + PI


func name_of(seat: int) -> String:
	var who := places[seat].owner
	if who in REGULARS:
		return NAMES[REGULARS.find(who)]
	if _level.sync and who in _level.sync.players:
		return Online.name_of(_level.sync.players[who].slot, who == multiplayer.get_unique_id())
	return Online.name_of(0, true)


func _dummy_of(who: int) -> Dummy:
	if who in REGULARS:
		return _level.poker_regulars()[REGULARS.find(who)]
	if _level.sync:
		return _level.sync.players[who].dummy if who in _level.sync.players else null
	return _level.player if who == 1 else null

#endregion
#region Asking the host

## Asks for a seat with this many coins.
func sit(seat: int, coins: int) -> void:
	if coins <= Wallet.coins:
		_ask(_take_seat, [seat, coins])


func sit_back_down() -> void:
	_ask(_take_seat_again, [])


func leave() -> void:
	_ask(_leave_seat, [])


func move(kind: PokerGame.Move, amount := 0) -> void:
	_ask(_take_move, [kind, amount])


func _ask(what: Callable, about: Array) -> void:
	if multiplayer.is_server():
		what.callv(about)
	else:
		rpc_id.callv([1, what.get_method()] + about)


func _asker() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id else 1


@rpc("any_peer", "reliable")
func _take_seat(seat: int, coins: int) -> void:
	var who := _asker()
	if not multiplayer.is_server() or seat < 0 or seat >= _owners.size() or coins not in BUY_INS or who in _owners or _dummy_of(who) == null:
		return
	# Whoever sat here last may still have coins in the pot.
	if _owners[seat] != NOBODY or _game.is_playing() and _game.seats[seat].put_in > 0:
		return
	_owners[seat] = who
	_game.seats[seat].chips = coins
	_game.seats[seat].cards.clear()
	_said[seat] = "sits down"
	_away[seat] = 0.0
	_put_on_stool(seat)
	_pay_out(who, -coins)
	_share()


@rpc("any_peer", "reliable")
func _take_seat_again() -> void:
	var seat := _owners.find(_asker())
	if multiplayer.is_server() and seat >= 0:
		_put_on_stool(seat)


@rpc("any_peer", "reliable")
func _leave_seat() -> void:
	var seat := _owners.find(_asker())
	if multiplayer.is_server() and seat >= 0:
		_empty(seat)


@rpc("any_peer", "reliable")
func _take_move(kind: int, amount: int) -> void:
	var seat := _owners.find(_asker())
	if multiplayer.is_server() and seat >= 0 and _game.turn == seat and kind in PokerGame.Move.values():
		_make_move(seat, kind as PokerGame.Move, amount)


func _put_on_stool(seat: int) -> void:
	var dummy := _dummy_of(_owners[seat])
	_level.items.drop(dummy)
	dummy.place_at(stool_at(seat), yaw_at(seat))

#endregion
#region The host runs the game

func _physics_process(delta: float) -> void:
	if turn_left > 0.0:
		turn_left -= delta
	if not multiplayer.is_server():
		return
	_watch_seats(delta)
	_wait -= delta
	if _game.turn >= 0:
		_wait_for(_game.turn)
	elif _wait > 0.0:
		return
	elif _game.is_playing():
		_game.go_on()
		_knock()
		_after_move()
	else:
		_start_hand()


func _watch_seats(delta: float) -> void:
	for seat in _owners.size():
		var who := _owners[seat]
		if who == NOBODY:
			continue
		var dummy := _dummy_of(who)
		if dummy == null:
			_empty(seat)
			continue
		_away[seat] = 0.0 if dummy.is_sitting() else _away[seat] + delta
		if who not in REGULARS and _away[seat] > MOST_SECONDS_AWAY:
			_empty(seat)


func _start_hand() -> void:
	var players: Array[int] = []
	for seat in _owners.size():
		if _owners[seat] in REGULARS and _game.seats[seat].chips < PokerGame.BIG:
			_game.seats[seat].chips = BUY_INS[-1]
		elif _owners[seat] != NOBODY and _game.seats[seat].chips == 0:
			_empty(seat)
		_said[seat] = ""
		if _owners[seat] != NOBODY and _away[seat] < 0.5:
			players.append(seat)
	if players.size() < 2:
		_wait = DEAL_SECONDS
		return
	_game.deal(players)
	_knock()
	_after_move()


## Lets the regulars think, and hurries everyone else along.
func _wait_for(seat: int) -> void:
	var who := _owners[seat]
	var is_away := _away[seat] > 0.5
	if who in REGULARS and not is_away:
		var bot := _bots[REGULARS.find(who)]
		if not bot.is_ready:
			bot.think(_game.seats[seat].cards, _game.board, 2)
		elif _wait <= 0.0:
			var choice := bot.decide(_game, seat)
			_make_move(seat, choice[0], choice[1])
	elif _wait <= 0.0 or is_away and _wait < TURN_SECONDS - AWAY_TURN_SECONDS:
		var is_free := _game.seats[seat].bet >= _game.to_call
		_make_move(seat, PokerGame.Move.CALL if is_free else PokerGame.Move.FOLD, 0)


func _make_move(seat: int, kind: PokerGame.Move, amount: int) -> void:
	var before := _game.to_call
	var owed := mini(before - _game.seats[seat].bet, _game.seats[seat].chips)
	_game.move(kind, amount)
	if kind == PokerGame.Move.FOLD:
		_said[seat] = "folds"
	elif _game.seats[seat].chips == 0 and (owed > 0 or _game.to_call > before):
		_said[seat] = "all in!"
	elif _game.to_call > before:
		_said[seat] = "raises to %d" % _game.to_call
	else:
		_said[seat] = "calls %d" % owed if owed > 0 else "checks"
	if kind != PokerGame.Move.FOLD:
		_knock()
	_after_move()


func _after_move() -> void:
	if _game.stage == PokerGame.Stage.SHOWDOWN:
		_wait = SHOW_SECONDS
		_name_winners()
	elif _game.turn < 0:
		_wait = DEAL_SECONDS
	elif _owners[_game.turn] in REGULARS:
		_wait = randf_range(THINKING_SECONDS.x, THINKING_SECONDS.y)
		var foes := _game.seats.filter(func(seat: PokerGame.Seat) -> bool: return seat.is_in).size() - 1
		_bots[REGULARS.find(_owners[_game.turn])].start_thinking(foes)
	else:
		_wait = TURN_SECONDS
	_share()


func _name_winners() -> void:
	for i in _game.seats.size():
		var seat := _game.seats[i]
		if seat.won == 0:
			if seat.is_in:
				_said[i] = PokerHand.name_of(seat.worth)
			continue
		_said[i] = "wins %d" % seat.won
		if seat.worth >= 0:
			_said[i] += "\n%s" % PokerHand.name_of(seat.worth)
		# Getting back what nobody called is not winning.
		if _owners[i] in REGULARS or _owners[i] == NOBODY or seat.won <= seat.put_in:
			continue
		_credit(_owners[i], "poker_wins")
		if seat.worth >= 0 and PokerHand.kind_of(seat.worth) >= PokerHand.Kind.STRAIGHT:
			_credit(_owners[i], "poker_straights")
		if seat.chips >= BUY_INS[-1] * 3:
			_credit(_owners[i], "poker_stacks")


func _credit(who: int, what: String) -> void:
	if _level.feats:
		_level.feats.credit(_dummy_of(who), what)


## Whatever they have left goes back in their pocket.
func _empty(seat: int) -> void:
	var who := _owners[seat]
	var was_playing := _game.is_playing()
	var was_turn := _game.turn
	var chips := _game.leave(seat)
	_help_up(_dummy_of(who) if who > 0 else null, seat)
	_owners[seat] = NOBODY
	_said[seat] = ""
	_pay_out(who, chips)
	if was_playing and (_game.turn != was_turn or not _game.is_playing()):
		_after_move()
	else:
		_share()


## Puts whoever still sits there on their feet behind the stool, not inside it.
func _help_up(dummy: Dummy, seat: int) -> void:
	if dummy and dummy.state == Dummy.State.ON_FOOT and (dummy.global_position - stool_at(seat)).slide(Vector3.UP).length() < STILL_ON_STOOL:
		dummy.stool = Vector3.INF
		dummy.place_at(to_global(Basis(Vector3.UP, turn_of(seat)) * Vector3(0, 0, STOOL_AT + STEP_BACK) + Vector3.UP * 0.05), yaw_at(seat))


func _pay_out(who: int, coins: int) -> void:
	if _level.sync and who != 1:
		if who in _level.sync.people():
			_take_coins.rpc_id(who, coins)
	else:
		_take_coins(coins)

#endregion
#region Shown to everyone

## Host only: someone has just come in.
func show_to(id: int) -> void:
	_show.rpc_id(id, _news_for(id))


func _share() -> void:
	_show(_news_for(1))
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				_show.rpc_id(id, _news_for(id))


func _news_for(id: int) -> Array:
	# Won without a showdown means nobody gets to see them.
	var is_shown := _game.stage == PokerGame.Stage.SHOWDOWN
	var about := []
	for i in _owners.size():
		var seat := _game.seats[i]
		var cards := []
		if seat.is_in and _owners[i] != NOBODY:
			cards = seat.cards.duplicate() if _owners[i] == id or is_shown and seat.worth >= 0 else [BACK, BACK]
		about.append([_owners[i], seat.chips, seat.bet, seat.put_in, seat.is_in, seat.won, cards, _said[i]])
	return [_game.stage, _game.turn, _game.dealer, _game.to_call, _game.least_raise(), _game.pot(), _game.board.duplicate(), maxf(_wait, 0.0), about]


@rpc("authority", "reliable")
func _show(news: Array) -> void:
	var had := my_seat()
	var before := places.map(func(place: Place) -> int: return place.owner)
	stage = news[0]
	turn = news[1]
	dealer = news[2]
	to_call = news[3]
	least_raise = news[4]
	pot = news[5]
	board = news[6]
	turn_left = news[7]
	for i in places.size():
		var place := places[i]
		var about: Array = news[8][i]
		place.owner = about[0]
		place.chips = about[1]
		place.bet = about[2]
		place.put_in = about[3]
		place.is_in = about[4]
		place.won = about[5]
		place.cards = about[6]
		place.said = about[7]
		if place.owner == before[i]:
			continue
		if before[i] > 0 and _dummy_of(before[i]):
			_dummy_of(before[i]).stool = Vector3.INF
		if place.owner > 0 and _dummy_of(place.owner):
			_dummy_of(place.owner).stool = stool_at(i)
	var mine := my_seat()
	if mine >= 0:
		_at_stake = places[mine].chips + (places[mine].put_in if stage != PokerGame.Stage.SHOWDOWN else 0)
		if had != mine:
			_level.player.place_at(stool_at(mine), yaw_at(mine))
	elif had >= 0:
		_help_up(_level.player, had)
	_draw_table()
	page.refresh()


@rpc("authority", "reliable")
func _take_coins(coins: int) -> void:
	_at_stake = maxi(-coins, 0)
	if coins < 0:
		_bought_in = -coins
	# Getting your own coins back is not collecting any.
	var own := clampi(coins, 0, _bought_in)
	Wallet.add(own)
	if coins != own:
		_level.coins.win(coins - own)


func _knock() -> void:
	_play_knock()
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				_play_knock.rpc_id(id)


@rpc("authority", "unreliable")
func _play_knock() -> void:
	if _level.is_show:
		return
	_click.pitch_scale = randf_range(1.2, 1.5)
	_click.play()


## A race starts, or the host is gone. The hand is off, so everyone gets back
## what they put in.
func _exit_tree() -> void:
	if _at_stake > 0:
		Wallet.add(_at_stake)
		_at_stake = 0

#endregion
#region Looks

func _build() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.76, 0.2)
	gold.metallic = 0.5
	gold.roughness = 0.35
	var coin := CylinderMesh.new()
	coin.top_radius = 0.06
	coin.bottom_radius = 0.06
	coin.height = 1.0
	coin.radial_segments = 14
	coin.rings = 1
	coin.material = gold
	for i in PokerGame.SEATS:
		var side := Basis(Vector3.UP, turn_of(i))
		for j in 2:
			_cards.append(_new_card(Transform3D(side * Basis(Vector3.UP, 0.12 - 0.24 * j), side * Vector3(j * 0.15 - 0.075, TOP + 0.012 + j * 0.002, 1.02))))
		_stacks.append(_new_stack(coin, side * Vector3(0.3, TOP, 1.05)))
		_bets.append(_new_stack(coin, side * Vector3(0.0, TOP, 0.72)))
		_labels.append(_new_label(side * Vector3(0, 1.25, 1.5), 32))
	for i in 5:
		_board_cards.append(_new_card(Transform3D.IDENTITY))
	_pot = _new_stack(coin, Vector3(0, TOP, -0.3))
	_pot.scale *= Vector3(1.5, 1.0, 1.5)
	_pot_label = _new_label(Vector3(0, TOP, -0.42), 32)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.07
	disc.bottom_radius = 0.07
	disc.height = 0.025
	disc.radial_segments = 16
	disc.rings = 1
	disc.material = StandardMaterial3D.new()
	disc.material.albedo_color = Color(0.6, 0.6, 0.58)
	_button.mesh = disc
	add_child(_button)


func _new_card(at: Transform3D) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = CARD
	var face := StandardMaterial3D.new()
	face.albedo_texture = preload("res://poker/cards.png")
	face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face.uv1_scale = Vector3(CARD_CELL.x, CARD_CELL.y, 1.0)
	# Any whiter and they glow.
	face.albedo_color = Color(0.56, 0.56, 0.55)
	face.roughness = 0.8
	sheet.material = face
	card.mesh = sheet
	card.transform = at
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.hide()
	add_child(card)
	return card


func _new_stack(coin: Mesh, at: Vector3) -> MeshInstance3D:
	var stack := MeshInstance3D.new()
	stack.mesh = coin
	stack.position = at
	stack.hide()
	add_child(stack)
	return stack


func _new_label(at: Vector3, size: int) -> Label3D:
	var label := Label3D.new()
	label.font = preload("res://menu/fonts/lilita_one.woff2")
	label.font_size = size
	label.outline_size = 10
	label.outline_modulate = Color(0.04, 0.045, 0.06, 0.9)
	label.pixel_size = 0.00125
	label.fixed_size = true
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	add_child(label)
	return label


static func cell_of(card: int) -> Vector2:
	return Vector2(card >> 2, card & 3)


func _turn_up(card: MeshInstance3D, what: Variant) -> void:
	card.visible = what != null
	if card.visible:
		var cell := cell_of(what)
		if what == BACK:
			cell = Vector2(0, 4)
		card.mesh.material.uv1_offset = Vector3(cell.x * CARD_CELL.x, cell.y * CARD_CELL.y, 0.0)


func _pile(stack: MeshInstance3D, coins: int) -> void:
	stack.visible = coins > 0
	if coins > 0:
		var high := 0.02 + 0.022 * sqrt(coins)
		stack.scale.y = high
		stack.position.y = TOP + high / 2.0


func _draw_table() -> void:
	# Read from wherever this player sits.
	var side := Basis(Vector3.UP, turn_of(maxi(my_seat(), 0)))
	for i in 5:
		_board_cards[i].transform = Transform3D(side.scaled(Vector3.ONE * BOARD_SCALE), side * Vector3((i - 2) * BOARD_GAP, TOP + 0.012, 0.0))
		_turn_up(_board_cards[i], board[i] if i < board.size() else null)
	for i in places.size():
		var place := places[i]
		for j in 2:
			_turn_up(_cards[i * 2 + j], place.cards[j] if place.cards else null)
		_pile(_stacks[i], place.chips if place.owner != NOBODY else 0)
		_pile(_bets[i], place.bet if stage != PokerGame.Stage.SHOWDOWN else 0)
		var text := "" if place.owner == NOBODY else "%s   %d" % [name_of(i), place.chips]
		if place.said and text:
			text += "\n%s" % place.said
		_labels[i].text = text
		_labels[i].modulate = Color(1.0, 0.82, 0.25) if i == turn or place.won > 0 and stage == PokerGame.Stage.SHOWDOWN else Color.WHITE
	var in_middle := pot
	for place in places:
		in_middle -= place.bet
	if stage == PokerGame.Stage.SHOWDOWN:
		in_middle = 0
	_pot.position = side * Vector3(0, 0, -0.42)
	_pile(_pot, in_middle)
	_pot_label.position = side * Vector3(0.42, TOP + 0.03, -0.42)
	_pot_label.text = "Pot %d" % pot if pot > 0 and stage != PokerGame.Stage.SHOWDOWN else ""
	_button.visible = stage != PokerGame.Stage.WAITING
	_button.position = Basis(Vector3.UP, turn_of(dealer)) * Vector3(-0.32, TOP + 0.013, 0.98)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var is_near := camera != null and not _level.is_show and camera.global_position.distance_to(global_position) < NAMES_SEEN_FROM
	for i in _labels.size():
		_labels[i].visible = is_near and i != my_seat()
	_pot_label.visible = is_near

#endregion

class_name BlackjackTable
extends Node3D
## Blackjack in the Break Room, against a dealer who stands behind the table and
## who can be punched like anybody else. The host deals. Bets come straight out
## of everyone's own pocket, one hand at a time.

enum Stage { BETTING, DEALING, PLAYING, DEALER, PAYING }
enum Move { HIT, STAND, DOUBLE }

const NOBODY := 0
const DEALER := -1
const SEATS := 5
const BETS: Array[int] = [10, 25, 50, 100]
const DEALER_STANDS_ON := 17
## Between one stool and the next, going round.
const SEAT_ANGLE := deg_to_rad(33.0)
const STOOL_AT := 1.95
const TOP := 1.0
const RADIUS := 1.35
## The straight side, behind which the dealer stands.
const BACK_EDGE := -0.35
const HAND_AT := 0.98
const BET_AT := 0.6
const MOST_CARDS := 7
const BACK := CardLooks.BACK

const SECONDS_TO_BET := 9.0
const SECONDS_WHEN_ALL_IN := 1.5
const DEAL_SECONDS := 0.35
const DEALER_SECONDS := 0.9
const TURN_SECONDS := 20.0
const AWAY_TURN_SECONDS := 2.5
const PAY_SECONDS := 4.5
## Without betting, or off their stool.
const MOST_SECONDS_IDLE := 40.0
const MOST_SECONDS_AWAY := 25.0
const EYES_AT := Vector3(0, 2.75, -0.25)
const LOOKS_AT := Vector3(0, 0.9, 1.75)
const NAMES_SEEN_FROM := 4.5
const STEP_BACK := 0.85
const STILL_ON_STOOL := 0.5

class Seat:
	var owner := NOBODY
	var bet := 0
	var cards: Array[int] = []
	var said := ""
	## What came back at the end of the hand.
	var won := 0

## As everyone sees them.
var seats: Array[Seat] = []
var dealer_cards: Array[int] = []
var stage := Stage.BETTING
var turn := -1
## Counts down on every PC.
var time_left := 0.0
var page := BlackjackPage.new(self)

## Host only.
var _deck: Array[int] = []
var _hole := 0
var _to_deal: Array[int] = []
var _wait := 0.0
var _away: Array[float] = []
var _idle: Array[float] = []

## Coins this PC's player has on the table, which must not get lost.
var _at_stake := 0
## Who has been told that they have a stool here.
var _seated: Array[Dummy] = [null, null, null, null, null]

var _cards: Array[MeshInstance3D] = []
var _dealer_views: Array[MeshInstance3D] = []
var _stacks: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _dealer_label: Label3D
var _click := AudioStreamPlayer3D.new()
## Where the player stands or sits, with a camera, for the page.
var _stand := Node3D.new()

@onready var _level: BreakRoom = owner
@onready var _dealer: Dummy = _level.get_node("Dealer")


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _ready() -> void:
	for i in SEATS:
		seats.append(Seat.new())
		_away.append(0.0)
		_idle.append(0.0)
	add_child(_stand)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 62.0
	_stand.add_child(camera)
	camera.transform = Transform3D(Basis.looking_at(LOOKS_AT - EYES_AT), EYES_AT)
	page.place = _stand
	_click.stream = preload("res://sounds/pool.wav")
	_click.unit_size = 5.0
	add_child(_click)
	_dealer.punched.connect(func(by: Dummy) -> void:
		if _level.feats:
			_level.feats.credit(by, "dealers"))
	_build()

#region Where things are

static func turn_of(seat: int) -> float:
	return (seat - 2) * SEAT_ANGLE


func stool_at(seat: int) -> Vector3:
	return to_global(Basis(Vector3.UP, turn_of(seat)) * Vector3(0, 0.02, STOOL_AT))


## Facing the middle of the table.
func yaw_at(seat: int) -> float:
	return global_rotation.y + turn_of(seat)


## The seat of whoever plays on this PC, or -1.
func my_seat() -> int:
	return _seat_of(multiplayer.get_unique_id())


func _seat_of(id: int) -> int:
	for i in SEATS:
		if seats[i].owner == id:
			return i
	return -1


## The closest empty stool within reach, or -1.
func free_seat_near(point: Vector3, reach: float) -> int:
	var best := -1
	for i in SEATS:
		var gap := stool_at(i).distance_to(point)
		if seats[i].owner == NOBODY and gap < reach:
			best = i
			reach = gap
	return best


## Puts the camera behind a seat.
func look_from(seat: int) -> void:
	_stand.position = Basis(Vector3.UP, turn_of(seat)) * Vector3(0, 0, STOOL_AT)
	_stand.rotation.y = turn_of(seat) + PI


func name_of(seat: int) -> String:
	var who := seats[seat].owner
	if _level.sync and who in _level.sync.players:
		return Online.name_of(_level.sync.players[who].slot, who == multiplayer.get_unique_id())
	return Online.name_of(0, true)


func _dummy_of(who: int) -> Dummy:
	if _level.sync:
		return _level.sync.players[who].dummy if who in _level.sync.players else null
	return _level.player if who == 1 else null

#endregion
#region Asking the host

## Takes this seat too, if it isn't theirs yet.
func bet(seat: int, coins: int) -> void:
	if coins <= Wallet.coins and _at_stake == 0:
		_ask(_take_bet, [seat, coins])


func sit_back_down() -> void:
	_ask(_take_seat_again, [])


func leave() -> void:
	_ask(_leave_seat, [])


func move(kind: Move) -> void:
	if kind != Move.DOUBLE or may_double():
		_ask(_take_move, [kind])


## Only as the first move, for as much again.
func may_double() -> bool:
	var mine := my_seat()
	return mine >= 0 and turn == mine and seats[mine].cards.size() == 2 and Wallet.coins >= seats[mine].bet


func _ask(what: Callable, about: Array) -> void:
	if multiplayer.is_server():
		what.callv(about)
	else:
		rpc_id.callv([1, what.get_method()] + about)


func _asker() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id else 1


@rpc("any_peer", "reliable")
func _take_bet(seat: int, coins: int) -> void:
	var who := _asker()
	if not multiplayer.is_server() or seat < 0 or seat >= SEATS or coins not in BETS or stage != Stage.BETTING or _dummy_of(who) == null:
		return
	var mine := _seat_of(who)
	if mine < 0 and seats[seat].owner == NOBODY:
		seats[seat].owner = who
		_put_on_stool(seat)
		mine = seat
	if mine < 0 or seats[mine].bet > 0:
		return
	seats[mine].bet = coins
	seats[mine].said = ""
	_away[mine] = 0.0
	_idle[mine] = 0.0
	_pay(who, -coins, 0)
	if _wait <= 0.0:
		_wait = SECONDS_TO_BET
	if seats.all(func(other: Seat) -> bool: return other.owner == NOBODY or other.bet > 0):
		_wait = minf(_wait, SECONDS_WHEN_ALL_IN)
	_knock()
	_share()


@rpc("any_peer", "reliable")
func _take_seat_again() -> void:
	var seat := _seat_of(_asker())
	if multiplayer.is_server() and seat >= 0:
		_put_on_stool(seat)


@rpc("any_peer", "reliable")
func _leave_seat() -> void:
	var seat := _seat_of(_asker())
	if multiplayer.is_server() and seat >= 0:
		_empty(seat)


@rpc("any_peer", "reliable")
func _take_move(kind: int) -> void:
	var seat := _seat_of(_asker())
	if multiplayer.is_server() and seat >= 0 and turn == seat and kind in Move.values():
		_make_move(seat, kind as Move)


func _put_on_stool(seat: int) -> void:
	var dummy := _dummy_of(seats[seat].owner)
	_level.items.drop(dummy)
	dummy.place_at(stool_at(seat), yaw_at(seat))

#endregion
#region The host runs the game

func _physics_process(delta: float) -> void:
	if time_left > 0.0:
		time_left -= delta
	if not multiplayer.is_server():
		return
	_watch_seats(delta)
	# Nobody deals while the dealer is down, or chasing somebody.
	if not (_dealer.get_node("Brain") as DealerBrain).is_at_work():
		return
	if _wait > 0.0:
		_wait -= delta
	var is_due := _wait <= 0.0
	match stage:
		Stage.BETTING:
			if is_due and seats.any(func(seat: Seat) -> bool: return seat.bet > 0):
				_start_hand()
		Stage.DEALING:
			if is_due:
				_deal_next()
		Stage.PLAYING:
			if is_due or _away[turn] > 0.5 and _wait < TURN_SECONDS - AWAY_TURN_SECONDS:
				_make_move(turn, Move.STAND)
		Stage.DEALER:
			if is_due:
				_play_dealer()
		Stage.PAYING:
			if is_due:
				_clear()


func _watch_seats(delta: float) -> void:
	for i in SEATS:
		var seat := seats[i]
		if seat.owner == NOBODY:
			continue
		var dummy := _dummy_of(seat.owner)
		if dummy == null:
			_empty(i)
			continue
		_away[i] = 0.0 if dummy.is_sitting() else _away[i] + delta
		_idle[i] = 0.0 if seat.bet > 0 else _idle[i] + delta
		if _away[i] > MOST_SECONDS_AWAY or _idle[i] > MOST_SECONDS_IDLE:
			_empty(i)


func _start_hand() -> void:
	_deck.assign(range(PokerHand.RANKS * PokerHand.SUITS))
	_deck.shuffle()
	dealer_cards.clear()
	_to_deal.clear()
	for lap in 2:
		for i in SEATS:
			if seats[i].bet > 0:
				_to_deal.append(i)
		_to_deal.append(DEALER)
	stage = Stage.DEALING
	_wait = DEAL_SECONDS
	_share()


func _deal_next() -> void:
	_wait = DEAL_SECONDS
	if _to_deal.is_empty():
		turn = -1
		# The dealer peeks, so nobody plays on against a blackjack.
		if BlackjackHand.is_blackjack([dealer_cards[0], _hole]):
			stage = Stage.DEALER
		else:
			stage = Stage.PLAYING
			_next_turn()
		_share()
		return
	var to: int = _to_deal.pop_front()
	var card: int = _deck.pop_back()
	if to != DEALER:
		if seats[to].bet > 0:
			seats[to].cards.append(card)
	elif dealer_cards.is_empty():
		dealer_cards.append(card)
	else:
		_hole = card
		dealer_cards.append(BACK)
	_knock()
	_share()


## To the next one with something to decide, and then the dealer.
func _next_turn() -> void:
	turn += 1
	while turn < SEATS and (seats[turn].bet == 0 or BlackjackHand.worth(seats[turn].cards) >= BlackjackHand.BEST):
		turn += 1
	_wait = TURN_SECONDS
	if turn >= SEATS:
		turn = -1
		stage = Stage.DEALER
		_wait = DEALER_SECONDS


func _make_move(seat: int, kind: Move) -> void:
	var place := seats[seat]
	var is_first := place.cards.size() == 2
	if kind == Move.STAND:
		place.said = "stands"
		_next_turn()
	elif kind == Move.HIT or is_first:
		if kind == Move.DOUBLE:
			_pay(place.owner, -place.bet, 0)
			place.bet *= 2
		place.said = "doubles" if kind == Move.DOUBLE else ""
		place.cards.append(_deck.pop_back())
		_knock()
		var worth := BlackjackHand.worth(place.cards)
		if worth > BlackjackHand.BEST:
			place.said = "bust"
		if worth >= BlackjackHand.BEST or kind == Move.DOUBLE:
			_next_turn()
		else:
			_wait = TURN_SECONDS
	_share()


func _play_dealer() -> void:
	_wait = DEALER_SECONDS
	if dealer_cards[1] == BACK:
		dealer_cards[1] = _hole
	elif BlackjackHand.worth(dealer_cards) < DEALER_STANDS_ON and seats.any(_is_still_in):
		dealer_cards.append(_deck.pop_back())
	else:
		_settle()
		return
	_knock()
	_share()


## Whether it still matters what the dealer gets.
func _is_still_in(seat: Seat) -> bool:
	return seat.bet > 0 and BlackjackHand.worth(seat.cards) <= BlackjackHand.BEST and not BlackjackHand.is_blackjack(seat.cards)


func _settle() -> void:
	stage = Stage.PAYING
	_wait = PAY_SECONDS
	for seat in seats:
		if seat.bet == 0:
			continue
		seat.won = BlackjackHand.pays(seat.bet, seat.cards, dealer_cards)
		if seat.won > seat.bet:
			seat.said = "Blackjack!" if BlackjackHand.is_blackjack(seat.cards) else "wins"
			if _level.feats:
				_level.feats.credit(_dummy_of(seat.owner), "blackjack_wins")
				if BlackjackHand.is_blackjack(seat.cards):
					_level.feats.credit(_dummy_of(seat.owner), "blackjacks")
		elif seat.won == seat.bet:
			seat.said = "push"
		elif seat.said != "bust":
			seat.said = "loses"
		_pay(seat.owner, seat.won, seat.bet)
	_share()


func _clear() -> void:
	stage = Stage.BETTING
	_wait = 0.0
	dealer_cards.clear()
	for seat in seats:
		seat.bet = 0
		seat.won = 0
		seat.said = ""
		seat.cards.clear()
	_share()


## Whoever leaves in the middle of a hand leaves their bet too.
func _empty(which: int) -> void:
	var seat := seats[which]
	var who := seat.owner
	_help_up(_dummy_of(who), which)
	if seat.bet > 0 and stage != Stage.PAYING:
		var back := seat.bet if stage == Stage.BETTING else 0
		_pay(who, back, back)
	seats[which] = Seat.new()
	_away[which] = 0.0
	_idle[which] = 0.0
	if turn == which:
		_next_turn()
	_share()


## Puts whoever still sits there on their feet behind the stool, not inside it.
func _help_up(dummy: Dummy, seat: int) -> void:
	if dummy and dummy.state == Dummy.State.ON_FOOT and (dummy.global_position - stool_at(seat)).slide(Vector3.UP).length() < STILL_ON_STOOL:
		dummy.stool = Vector3.INF
		dummy.place_at(to_global(Basis(Vector3.UP, turn_of(seat)) * Vector3(0, 0, STOOL_AT + STEP_BACK) + Vector3.UP * 0.05), yaw_at(seat))


## Less than 0 takes coins. "own" is how much of it was theirs to begin with.
func _pay(who: int, coins: int, own: int) -> void:
	if _level.sync and who != 1:
		if who in _level.sync.people():
			_take_coins.rpc_id(who, coins, own)
	else:
		_take_coins(coins, own)

#endregion
#region Shown to everyone

## Host only: someone has just come in.
func show_to(id: int) -> void:
	_show.rpc_id(id, _news())


func _share() -> void:
	var news := _news()
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				_show.rpc_id(id, news)
	_show(news)


func _news() -> Array:
	return [stage, turn, maxf(_wait, 0.0), dealer_cards.duplicate(), seats.map(func(seat: Seat) -> Array:
		return [seat.owner, seat.bet, seat.cards.duplicate(), seat.said, seat.won])]


@rpc("authority", "reliable")
func _show(news: Array) -> void:
	var had := page.seat_before
	stage = news[0]
	turn = news[1]
	time_left = news[2]
	dealer_cards.assign(news[3])
	for i in SEATS:
		var about: Array = news[4][i]
		seats[i].owner = about[0]
		seats[i].bet = about[1]
		seats[i].cards.assign(about[2])
		seats[i].said = about[3]
		seats[i].won = about[4]
	_set_stools()
	var mine := my_seat()
	if mine != had:
		page.seat_before = mine
		if mine >= 0:
			_level.player.place_at(stool_at(mine), yaw_at(mine))
		else:
			_help_up(_level.player, had)
	_draw_table()
	page.refresh()


## Tells dummies that they have a stool, and those who left that they don't.
func _set_stools() -> void:
	for i in SEATS:
		var dummy := _dummy_of(seats[i].owner) if seats[i].owner != NOBODY else null
		if _seated[i] and _seated[i] != dummy and is_instance_valid(_seated[i]):
			_seated[i].stool = Vector3.INF
		if dummy:
			dummy.stool = stool_at(i)
			dummy.stool_yaw = yaw_at(i)
		_seated[i] = dummy


@rpc("authority", "reliable")
func _take_coins(coins: int, own: int) -> void:
	if coins < 0:
		_at_stake -= coins
		Wallet.add(coins)
		_level.coins.changed.emit(coins)
		return
	_at_stake = 0
	# Getting your own coins back is not collecting any.
	var back := mini(own, coins)
	Wallet.add(back)
	if coins > back:
		_level.coins.win(coins - back)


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


## A race starts, or the host is gone. The hand is off.
func _exit_tree() -> void:
	Wallet.add(_at_stake)
	_at_stake = 0

#endregion
#region Looks

func _build() -> void:
	var felt := StandardMaterial3D.new()
	felt.albedo_color = Color(0.12, 0.36, 0.6)
	felt.roughness = 0.95
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.28, 0.15, 0.09)
	wood.roughness = 0.6
	var top := MeshInstance3D.new()
	top.mesh = _new_half_disc(RADIUS + 0.06, 0.88, TOP - 0.012, wood)
	add_child(top)
	var cloth := MeshInstance3D.new()
	cloth.mesh = _new_half_disc(RADIUS - 0.05, TOP - 0.02, TOP, felt)
	add_child(cloth)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = top.mesh.get_faces()
	shape.shape = hull
	solid.add_child(shape)
	add_child(solid)
	for line: Array in [["BLACKJACK PAYS 3 TO 2", 0.34, 40], ["Dealer stands on 17", 0.43, 26]]:
		var words := Label3D.new()
		words.text = line[0]
		words.font = preload("res://menu/fonts/lilita_one.woff2")
		words.font_size = line[2]
		words.outline_size = 0
		words.pixel_size = 0.0022
		words.modulate = Color(0.85, 0.72, 0.35)
		words.double_sided = false
		words.rotation.x = -PI / 2.0
		words.position = Vector3(0, TOP + 0.004, line[1])
		add_child(words)
	var coin := CardLooks.new_coin()
	for i in SEATS:
		var side := Basis(Vector3.UP, turn_of(i))
		for j in MOST_CARDS:
			_cards.append(CardLooks.new_card(self, Transform3D(side, side * Vector3((j - 0.5) * 0.085 - 0.06, TOP + 0.01 + j * 0.002, HAND_AT))))
		_stacks.append(CardLooks.new_stack(self, coin, side * Vector3(0.0, TOP, BET_AT + 0.12)))
		_labels.append(CardLooks.new_label(self, side * Vector3(0, 1.25, 1.5), 32))
	for j in MOST_CARDS:
		_dealer_views.append(CardLooks.new_card(self, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3((j - 0.5) * 0.24, TOP + 0.01 + j * 0.002, -0.05))))
	_dealer_label = CardLooks.new_label(self, Vector3(-0.42, TOP + 0.05, -0.05), 32)


## Round towards the players and straight towards the dealer.
static func _new_half_disc(radius: float, low: float, high: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var edge: Array[Vector2] = []
	var reach := asin(clampf(-BACK_EDGE / radius, 0.0, 1.0))
	for i in 29:
		var angle := lerpf(-reach, PI + reach, i / 28.0)
		edge.append(Vector2(cos(angle), sin(angle)) * radius)
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i + 1) % edge.size()]
		for corner: Vector3 in [Vector3(0, high, 0), Vector3(a.x, high, a.y), Vector3(b.x, high, b.y),
				Vector3(a.x, high, a.y), Vector3(a.x, low, a.y), Vector3(b.x, high, b.y),
				Vector3(b.x, high, b.y), Vector3(a.x, low, a.y), Vector3(b.x, low, b.y),
				Vector3(0, low, 0), Vector3(b.x, low, b.y), Vector3(a.x, low, a.y)]:
			tool.add_vertex(corner)
	tool.generate_normals(true)
	tool.set_material(material)
	return tool.commit()


func _draw_table() -> void:
	for i in SEATS:
		var seat := seats[i]
		for j in MOST_CARDS:
			CardLooks.turn_up(_cards[i * MOST_CARDS + j], seat.cards[j] if j < seat.cards.size() else null)
		CardLooks.pile(_stacks[i], TOP, seat.won if stage == Stage.PAYING else seat.bet)
		var text := ""
		if seat.owner != NOBODY:
			text = name_of(i)
			if seat.cards:
				text += "   %d" % BlackjackHand.worth(seat.cards)
			if seat.said:
				text += "\n%s" % seat.said
		_labels[i].text = text
		_labels[i].modulate = Color(1.0, 0.82, 0.25) if i == turn or seat.won > seat.bet else Color.WHITE
	for j in MOST_CARDS:
		CardLooks.turn_up(_dealer_views[j], dealer_cards[j] if j < dealer_cards.size() else null)
	_dealer_label.text = "" if dealer_cards.is_empty() else str(BlackjackHand.worth(dealer_cards.filter(func(card: int) -> bool: return card != BACK)))


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var is_near := camera != null and not _level.is_show and camera.global_position.distance_to(global_position) < NAMES_SEEN_FROM
	for i in SEATS:
		_labels[i].visible = is_near and i != my_seat()
	_dealer_label.visible = is_near

#endregion

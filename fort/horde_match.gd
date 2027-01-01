class_name HordeMatch
extends FlagMatch
## The referee at the fort: one wave after the other, with a break in between to
## nail the gates shut and go shopping with the scrap. Everyone is on the same
## side. It is lost when the oil is gone, or when nobody is left.

signal wave_changed

enum Stage { BREAK, FIGHT }

const BREAK_SECONDS := 25.0
const FIRST_BREAK := 10.0
## Whoever calls them in early still gets this long.
const CALLED_IN := 3.0
const SPARES_EACH := 3
const LEAST_SPARES := 4
## One board costs so much of a second to nail on.
const NAIL_SECONDS := 0.35
const SENTRY_PRICE := 60
## For each percent that is missing, times the number of the wave.
const OIL_PRICE := 0.5
## Each one costs that much more than the one before.
const SPARE_PRICE := 20
const SPARE_RAISE := 10
## At the armory in the bunker, in the order of Arsenal.Perk: each level.
const PERK_PRICES := [[30, 50, 80], [40, 70, 110], [40, 70, 110], [50, 60, 80], [40, 40, 60], [60, 100, 150]]
const CRUSHER_SECONDS := 40.0
## Everyone gets some of whatever is scrapped by anyone, or the robots with the
## best aim would have it all.
const SHARED := 0.25

var stage := Stage.BREAK
var wave := 0
var waves := 6
## Until the next wave.
var rest := FIRST_BREAK
var left := 0
## In percent.
var oil := 100.0
var boards: Array[float] = [0.0, 0.0, 0.0]
var sentries: Array[bool] = [false, false, false, false]
## What each has to spend, by id. What they made all together is in captures.
var purses := {}
## What each has from the armory, by id: a level for each Arsenal.Perk. That of
## the sentries is the same for everyone.
var perks := {}
var sentry_level := 0
var spares_bought := 0
var has_won := false
var crusher_in := 0.0

var _nailed := {}
var _shares := {}
var _was_wave := -1
var _was_stage := Stage.BREAK
## Whose sentry that is.
var _owners: Array[Dummy] = [null, null, null, null]


func _init() -> void:
	super([] as Array[Vector3])


func horde() -> Horde:
	return (battle as HordeBattle).horde


func can_start(_team: int, where: int) -> bool:
	return where == SHIP


func starts_of(_team: int) -> Array:
	return [SHIP]


func winner() -> int:
	return DENTS if has_won else DINGS


## Against how many of them they stand: people count for more than robots.
func defenders() -> float:
	var count := 0.0
	for player in players:
		count += 1.0 if player.id > 0 else 0.8
	return maxf(count, 1.0)


func purse_of(dummy: Dummy) -> int:
	var player := player_of(dummy)
	return purses.get(player.id, 0) if player else 0


#region Host

func begin(with: Array[Player], how_many: int) -> void:
	waves = how_many
	wave = 0
	stage = Stage.BREAK
	rest = FIRST_BREAK
	oil = 100.0
	sentries = [false, false, false, false]
	purses.clear()
	_shares.clear()
	perks.clear()
	sentry_level = 0
	spares_bought = 0
	has_won = false
	crusher_in = 0.0
	boards.assign(FortShell.BOARDS)
	horde().clear()
	start(with, SPARES_EACH)
	full_tickets = maxi(SPARES_EACH * with.size(), LEAST_SPARES)
	tickets = [full_tickets, 0]
	_tell_everyone()


func _is_wiped_out(team: int) -> bool:
	return team == DENTS and super(team)


func _run_play(delta: float) -> bool:
	crusher_in = maxf(crusher_in - delta, 0.0)
	match stage:
		Stage.BREAK:
			rest = maxf(rest - delta, 0.0)
			if rest == 0.0:
				_send(wave + 1)
		Stage.FIGHT:
			left = horde().left()
			if left == 0:
				if wave >= waves:
					has_won = true
					return true
				_take_a_break()
	return oil <= 0.0 or _is_wiped_out(DENTS)


func _send(which: int) -> void:
	wave = which
	stage = Stage.FIGHT
	var force := horde()
	force.lanes.assign([0, 1, 2])
	if which < 3 or defenders() < 1.5:
		# One more at a time, and never all of them against somebody on their own.
		force.lanes.erase(randi_range(1, 2))
	if which == 1:
		force.lanes.assign([0])
	force.strength = 0.45 + 0.25 * defenders()
	# They get tougher along with what can be bought against them.
	force.toughness = 1.0 + 0.06 * (which - 1) + 0.1 * maxi(which - 3, 0)
	# No more than so many fit in the yard, so against a full crew each of them
	# counts for more.
	var crew := maxf(defenders() - 2.0, 0.0)
	force.toughness *= 1.0 + 0.08 * crew
	force.fury = (1.0 + 0.2 * crew) * (1.0 + 0.08 * maxi(which - 3, 0))
	force.hurry = 0.45 + 0.45 * defenders() + 0.08 * which
	force.queue.assign(_plan(which))
	left = force.left()
	_tell_everyone()


## Who comes in that wave: always the new ones first seen in it, and for the
## rest whatever there is room for.
func _plan(which: int) -> Array:
	var kinds := Horde.Kind
	# After ten of them they don't grow as fast.
	var step := minf(which, 10.0 + (which - 10) * 0.4)
	var budget := (6.0 + 3.6 * step + 0.25 * step * step) * 0.9 * pow(defenders(), 1.2)
	var is_last := which == waves
	var found := []
	var add := func(kind: Horde.Kind, count: int) -> void:
		for i in count:
			found.append(kind)
	match which:
		2:
			add.call(kinds.TINY, 7)
			add.call(kinds.LID, 2)
		3:
			add.call(kinds.JET, 2)
			add.call(kinds.BOMBER, 2)
		4:
			add.call(kinds.GIANT, 1)
		5:
			add.call(kinds.MECH, 1)
	var crowd := roundi(defenders() / 2.2)
	if which > 5 and which % 2 == 0 or is_last:
		add.call(kinds.GIANT, which / 6 + crowd)
	if which > 5 and which % 2 == 1 or is_last:
		add.call(kinds.MECH, maxi(which / 6 + crowd, 1))
	# How many out of ten there are of each, as far as they are known by then.
	var bag := [kinds.GRUNT, kinds.GRUNT, kinds.GRUNT, kinds.GRUNT]
	if which > 2:
		bag.append_array([kinds.TINY, kinds.TINY, kinds.LID])
	if which > 3:
		bag.append_array([kinds.JET, kinds.BOMBER])
	if which > 7:
		bag.append_array([kinds.LID, kinds.JET, kinds.BOMBER])
	# No fewer than a handful of ordinary ones, whatever else there is.
	for kind: Horde.Kind in found:
		budget -= Horde.WORTH[kind]
	budget = maxf(budget, 5.0)
	while budget > 0.0:
		var kind: Horde.Kind = bag.pick_random()
		var count := 3 if kind == kinds.TINY else 1
		add.call(kind, count)
		budget -= Horde.WORTH[kind] * count
	found.shuffle()
	# Something to warm up on, and the big ones in the middle of it all.
	var big := found.filter(func(kind: Horde.Kind) -> bool: return kind in Horde.BIG)
	var small := found.filter(func(kind: Horde.Kind) -> bool: return kind not in Horde.BIG)
	for i in big.size():
		small.insert(mini(4 + i * 7, small.size()), big[i])
	return small


func _take_a_break() -> void:
	stage = Stage.BREAK
	rest = BREAK_SECONDS
	left = 0
	# Another body for everyone who lived, or didn't.
	tickets[DENTS] += players.size()
	for player in players:
		if player.is_gone():
			player.back_in = 0.0
	(battle as HordeBattle).wave_done(wave)
	_tell_everyone()


func hit_gate(which: int, amount: float) -> void:
	var before := ceili(boards[which])
	boards[which] = maxf(boards[which] - amount, 0.0)
	if ceili(boards[which]) != before:
		battle.items.happen(Items.Event.DONK if boards[which] > 0.0 else Items.Event.STOMP, (battle as HordeBattle).shell.gates[which].at + Vector3.UP * 0.9)
		_tell_everyone()


func drain(percent: float) -> void:
	oil = maxf(oil - percent, 0.0)
	battle.items.happen(Items.Event.PLUNK, FortShell.TANK + Vector3.UP * 1.2)
	tell_soon()


func credit(by: Dummy, kind: Horde.Kind) -> void:
	var player := player_of(by) if by else null
	var worth := float(Horde.SCRAP[kind])
	for other in players:
		_earn(other, worth * (1.0 if other == player else SHARED))
	if player == null:
		return
	player.hits += 1
	get_tree().call_group("feats", "credit", by, "replaced")
	if kind in Horde.BIG:
		get_tree().call_group("feats", "credit", by, "giants_felled" if kind == Horde.Kind.GIANT else "mechs_scrapped")


func _earn(who: Player, worth: float) -> void:
	# Parts of one add up.
	_shares[who.id] = _shares.get(who.id, 0.0) + worth
	var whole := floori(_shares[who.id])
	_shares[who.id] -= whole
	purses[who.id] = purses.get(who.id, 0) + whole
	who.captures += whole


## Returns whether they had that much, and takes it.
func _pay(dummy: Dummy, price: int) -> bool:
	var player := player_of(dummy)
	if player == null or purses.get(player.id, 0) < price:
		battle.items.happen(Items.Event.BROKE, dummy.global_position + Vector3.UP)
		return false
	purses[player.id] -= price
	battle.items.happen(Items.Event.FIXED, dummy.global_position + Vector3.UP * 1.6)
	return true


## One more board on that gate.
func nail(dummy: Dummy, which: int) -> void:
	if boards[which] >= FortShell.BOARDS[which] or _played - _nailed.get(dummy, -INF) < NAIL_SECONDS:
		return
	_nailed[dummy] = _played
	boards[which] = minf(floorf(boards[which]) + 1.0, FortShell.BOARDS[which])
	battle.items.happen(Items.Event.DONK, (battle as HordeBattle).shell.gates[which].at + Vector3.UP * 0.9)
	get_tree().call_group("feats", "credit", dummy, "boards_nailed")
	_tell_everyone()


func buy_sentry(dummy: Dummy, which: int) -> void:
	if sentries[which] or not _pay(dummy, SENTRY_PRICE):
		return
	sentries[which] = true
	_owners[which] = dummy
	get_tree().call_group("feats", "credit", dummy, "sentries")
	_tell_everyone()


func owner_of(which: int) -> Dummy:
	return _owners[which] if is_instance_valid(_owners[which]) else null


## To fill up the tank. The more it has lost, the more that is, and it goes up
## with every wave.
func oil_price() -> int:
	return ceili((100.0 - oil) * _a_percent() - 0.01)


func _a_percent() -> float:
	return OIL_PRICE * maxi(wave, 1)


## Only between waves. Whoever doesn't have enough gets as much as they can pay.
func buy_oil(dummy: Dummy) -> void:
	if stage != Stage.BREAK:
		battle.items.happen(Items.Event.BROKE, dummy.global_position + Vector3.UP)
		return
	var price := oil_price()
	if price == 0:
		return
	var paid := clampi(purse_of(dummy), 1, price)
	if _pay(dummy, paid):
		oil = 100.0 if paid == price else minf(oil + paid / _a_percent(), 100.0)
		_tell_everyone()


func spare_price() -> int:
	return SPARE_PRICE + SPARE_RAISE * spares_bought


func buy_spare(dummy: Dummy) -> void:
	if _pay(dummy, spare_price()):
		spares_bought += 1
		tickets[DENTS] += 1
		for player in players:
			if player.is_gone():
				# Somebody who had none left gets it.
				tickets[DENTS] -= 1
				player.back_in = 0.0
				break
		_tell_everyone()


func perk_of(dummy: Dummy, which: Arsenal.Perk) -> int:
	if which == Arsenal.Perk.SENTRIES:
		return sentry_level
	var player := player_of(dummy)
	return perks[player.id][which] if player and player.id in perks else 0


## What the next level of it costs, or 0 if there is none.
func perk_price(dummy: Dummy, which: Arsenal.Perk) -> int:
	var has := perk_of(dummy, which)
	return PERK_PRICES[which][has] if has < Arsenal.MOST else 0


func buy_perk(dummy: Dummy, which: Arsenal.Perk) -> void:
	var price := perk_price(dummy, which)
	if price == 0 or not _pay(dummy, price):
		return
	if which == Arsenal.Perk.SENTRIES:
		sentry_level += 1
	else:
		var player := player_of(dummy)
		if player.id not in perks:
			perks[player.id] = PackedByteArray([0, 0, 0, 0, 0])
		var levels: PackedByteArray = perks[player.id]
		levels[which] += 1
		perks[player.id] = levels
		player.kit = kit_of(player, player.kit)
		dummy.kit = player.kit
		battle.items.stock_up(dummy, Arsenal.things(player.role, player.kit))
	get_tree().call_group("feats", "credit", dummy, "bunker_buys")
	_tell_everyone()


## No mines but the ones from the bunker.
func kit_of(player: Player, kit: int) -> int:
	var levels: PackedByteArray = perks.get(player.id, PackedByteArray()) if player else PackedByteArray()
	for which in Arsenal.Perk.SENTRIES:
		kit = Arsenal.with_perk(kit, which, levels[which] if levels else 0)
	return kit


func call_in() -> void:
	if stage == Stage.BREAK and is_on() and rest > CALLED_IN:
		rest = CALLED_IN
		_tell_everyone()


func _tell_everyone() -> void:
	super()
	_check_news()
	if battle.sync == null:
		return
	var state := PackedFloat32Array([stage, wave, waves, rest, left, oil, crusher_in, float(has_won), sentry_level, spares_bought])
	state.append_array(boards)
	for is_there in sentries:
		state.append(float(is_there))
	var ids := PackedInt32Array()
	for id: int in purses:
		var packed := 0
		if id in perks:
			for which in Arsenal.Perk.SENTRIES:
				packed |= perks[id][which] << which * 2
		ids.append_array([id, purses[id], packed])
	for id: int in battle.sync.people():
		if id != 1:
			_take_wave.rpc_id(id, state, ids)

#endregion


func _check_news() -> void:
	if wave != _was_wave or stage != _was_stage:
		_was_wave = wave
		_was_stage = stage
		wave_changed.emit()


@rpc("authority", "reliable")
func _take_wave(state: PackedFloat32Array, ids: PackedInt32Array) -> void:
	if state.size() != 17:
		return
	stage = int(state[0]) as Stage
	wave = int(state[1])
	waves = int(state[2])
	rest = state[3]
	left = int(state[4])
	oil = state[5]
	crusher_in = state[6]
	has_won = state[7] > 0.5
	sentry_level = int(state[8])
	spares_bought = int(state[9])
	for i in 3:
		boards[i] = state[10 + i]
	for i in 4:
		sentries[i] = state[13 + i] > 0.5
	purses.clear()
	perks.clear()
	for i in range(0, ids.size() - 2, 3):
		purses[ids[i]] = ids[i + 1]
		var levels := PackedByteArray()
		for which in Arsenal.Perk.SENTRIES:
			levels.append(ids[i + 2] >> which * 2 & 3)
		perks[ids[i]] = levels
	for player in players:
		player.kit = kit_of(player, player.kit)
		if is_instance_valid(player.dummy) and player.dummy:
			player.dummy.kit = player.kit
	_check_news()
	changed.emit()

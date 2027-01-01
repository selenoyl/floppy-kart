class_name FlagMatch
extends Node
## The referee on the island: teams, the five flags, tickets, the clock and who
## won. The host's is the real one, and tells everyone else.
##
## Whoever stands at a flag brings down the enemy's, and once it is white their
## own goes up. Holding fewer flags than the others costs tickets, and so does
## every loss.

signal changed
## Something worth telling: a News, who did it, and to whom. Either can be null.
signal heard(news: News, by: Player, victim: Player)

enum Phase { WAITING, READY, PLAYING, RESULTS }
enum News { WRECKED, FELL_APART, TAKEN, LOST, RAID, LAST_STAND }

const DENTS := 0
const DINGS := 1
const NOBODY := -1
## Instead of the number of a flag: their own ship.
const SHIP := 5
const ROLE_BITS := 4
## See Arsenal.
const ROLE_NAMES := Arsenal.ROLE_NAMES
const ROLES := Arsenal.ROLES

const READY_SECONDS := 20.0
## Once everyone has chosen where to start.
const COUNTDOWN := 3.4
const RESULTS_SECONDS := 16.0
const PLAY_SECONDS := 15.0 * 60.0
## Never coming back, as there was no ticket left.
const GONE := 9999.0
const SECONDS_BETWEEN_UPDATES := 0.25
const DRAW := -1
## Blame for falling apart goes to whoever hit them this recently.
const A_FLOOR := 2.5
const BLAME_SECONDS := 6.0
## This close to a flag counts.
const POST_REACH := 15.0
const POST_HEIGHT := 9.0
## How much of the way from one team's flag to the other's a second takes, for one
## person and for each one more. All the way is 2.
const TAKES := 0.17
const TAKES_MORE := 0.06
const MOST_TAKERS := 4
const RISES_AGAIN := 0.08
## One flag more than the others takes all their tickets in this long.
const DRAIN_SECONDS := 20.0 * 60.0
## Until it starts, so that there is time to land.
const GRACE_SECONDS := 75.0

class Player:
	## A connection id, or below 0 for a robot.
	var id: int
	var slot: int
	var team: int
	var dummy: Dummy
	var hits := 0
	var losses := 0
	## Flags they helped take.
	var captures := 0
	## See ROLES, and Arsenal for the kit. People hear of no more than the gun in
	## other people's kits.
	var role := 0
	var kit := 0
	## Host only. From 1 for good as new.
	var health := 1.0
	var since_hurt := 0.0
	var hit_by: Player
	var hit_at := -INF
	## Where to come back, and whether they have said so.
	var wants := SHIP
	var is_ready := false
	## Until they can be back, or below 0 when they are.
	var back_in := -1.0

	func is_gone() -> bool:
		return back_in >= GONE

class Post:
	var which: int
	var at: Vector3
	## Whose it is, or NOBODY while it changes hands.
	var holder := NOBODY
	## How far up a flag is and whose: from -1 for the Dents' at the top, by way
	## of 0 for a white one at the bottom, to 1 for the Dings'.
	var raised := 0.0
	## How many of each team are there.
	var there: Array[int] = [0, 0]

	func is_contested() -> bool:
		return there[0] > 0 and there[1] > 0

	## Whether anyone is there to take it from those who have it.
	func is_under_attack() -> bool:
		return holder != NOBODY and there[1 - holder] > 0

var battle: Battle
var phase := Phase.WAITING
## Counts down to GO, or to whatever comes after the results.
var clock := 0.0
var time_left := PLAY_SECONDS
var tickets: Array[int] = [0, 0]
var full_tickets := 1
var players: Array[Player] = []
var posts: Array[Post] = []

var _until_update := 0.0
var _played := 0.0
var _drained: Array[float] = [0.0, 0.0]


func _init(places: Array[Vector3]) -> void:
	for i in places.size():
		var post := Post.new()
		post.which = i
		post.at = places[i]
		posts.append(post)
	_give_back()


static func sign_of(team: int) -> float:
	return -1.0 if team == DENTS else 1.0


func player_of(dummy: Dummy) -> Player:
	for player in players:
		if player.dummy == dummy:
			return player
	return null


func player_with(id: int) -> Player:
	for player in players:
		if player.id == id:
			return player
	return null


func team_of(dummy: Dummy) -> int:
	var player := player_of(dummy)
	return player.team if player else DRAW


func is_on() -> bool:
	return phase == Phase.PLAYING


func held_by(team: int) -> int:
	return posts.filter(func(post: Post) -> bool: return post.holder == team).size()


## Whether someone of this team can come back there. Not in the middle of a fight
## for it.
func can_start(team: int, where: int) -> bool:
	return where == SHIP or where >= 0 and posts[where].holder == team and not posts[where].is_under_attack()


## Where a team can come back, the ship included.
func starts_of(team: int) -> Array:
	return range(SHIP + 1).filter(func(where: int) -> bool: return can_start(team, where))


## The flag someone stands at, or null.
func post_near(at: Vector3) -> Post:
	for post in posts:
		if Vector2(at.x - post.at.x, at.z - post.at.z).length() < POST_REACH and absf(at.y - post.at.y) < POST_HEIGHT:
			return post
	return null


## Those who are standing, or have paid a ticket to be soon.
func left_of(team: int) -> int:
	var count := 0
	for player in players:
		count += int(player.team == team and not player.is_gone())
	return count


## Being out of tickets is not the end, as long as anyone is left.
func _is_wiped_out(team: int) -> bool:
	return tickets[team] <= 0 and left_of(team) == 0


func winner() -> int:
	if _is_wiped_out(0) != _is_wiped_out(1):
		return 1 if _is_wiped_out(0) else 0
	return DRAW if tickets[0] == tickets[1] else 0 if tickets[0] > tickets[1] else 1


#region Host

## Nobody has any of them at the start.
func _give_back() -> void:
	for post in posts:
		post.holder = NOBODY
		post.raised = 0.0
		post.there = [0, 0]


func start(with: Array[Player], tickets_each: int) -> void:
	players = with
	time_left = PLAY_SECONDS
	_played = 0.0
	_drained = [0.0, 0.0]
	var sizes := [0, 0]
	for player in players:
		sizes[player.team] += 1
	# A smaller team doesn't get fewer.
	full_tickets = tickets_each * maxi(sizes.max(), 1)
	tickets = [full_tickets, full_tickets]
	_give_back()
	clock = READY_SECONDS
	_go_to(Phase.READY)


func note_hit(by: Dummy, victim: Dummy) -> void:
	var hurt := player_of(victim)
	var who := player_of(by)
	if hurt and who and who != hurt:
		hurt.hit_by = who
		hurt.hit_at = _played


## Costs the team a ticket. Returns whether there was one, to come back with.
func note_loss(dummy: Dummy) -> bool:
	var player := player_of(dummy)
	if player == null or phase != Phase.PLAYING:
		return true
	player.losses += 1
	var comes_back := tickets[player.team] > 0
	if comes_back:
		_take_ticket(player.team)
	var by: Player = player.hit_by if _played - player.hit_at < BLAME_SECONDS else null
	player.hit_by = null
	if by and by not in players:
		by = null
	if by and by.team != player.team:
		by.hits += 1
		get_tree().call_group("feats", "credit", by.dummy, "island_hits")
		if by.dummy.kart == null and by.dummy.global_position.y > dummy.global_position.y + A_FLOOR:
			get_tree().call_group("feats", "credit", by.dummy, "floor_hits")
		var post := post_near(dummy.global_position)
		if post and post.holder == by.team:
			get_tree().call_group("feats", "credit", by.dummy, "flag_defenses")
	tell(News.WRECKED if by else News.FELL_APART, by, player)
	_tell_everyone()
	return comes_back


## Without waiting for the next time.
func tell_soon() -> void:
	_until_update = minf(_until_update, 0.04)


func _take_ticket(team: int) -> void:
	tickets[team] -= 1
	if tickets[team] == 0:
		tell(News.LAST_STAND, null, null, team)


## Someone took over a robot's place, or left.
func swap(old: Dummy, id: int, dummy: Dummy) -> void:
	var player := player_of(old)
	if player:
		player.id = id
		player.dummy = dummy
		_tell_everyone()


func _physics_process(delta: float) -> void:
	match phase:
		Phase.READY, Phase.RESULTS:
			# Alone, there is no hurry to choose.
			if phase == Phase.RESULTS or battle.sync or clock <= COUNTDOWN or battle.is_show:
				clock = maxf(clock - delta, 0.0)
		Phase.PLAYING:
			_played += delta
			time_left = maxf(time_left - delta, 0.0)
	if not multiplayer.is_server():
		return
	for player in players.duplicate():
		if not is_instance_valid(player.dummy) or player.dummy.is_queued_for_deletion():
			players.erase(player)
	match phase:
		Phase.READY:
			if clock > COUNTDOWN and players.all(func(player: Player) -> bool: return player.back_in < 0.0):
				clock = COUNTDOWN
				_tell_everyone()
			if clock == 0.0:
				_go_to(Phase.PLAYING)
		Phase.PLAYING:
			if _run_play(delta):
				clock = RESULTS_SECONDS
				_go_to(Phase.RESULTS)
		Phase.RESULTS:
			if clock == 0.0:
				battle.go_on()
	_until_update -= delta
	if _until_update <= 0.0:
		_tell_everyone()


## Returns whether it is over.
func _run_play(delta: float) -> bool:
	for post in posts:
		_run_post(post, delta)
	_drain(delta)
	return time_left == 0.0 or _is_wiped_out(0) or _is_wiped_out(1)


func _counts(player: Player) -> bool:
	return player.back_in < 0.0 and player.dummy.state != Dummy.State.LIMP


func _people_at(post: Post, team: int) -> Array:
	return players.filter(func(player: Player) -> bool:
		return player.team == team and _counts(player) and post_near(player.dummy.kart.global_position if player.dummy.kart else player.dummy.global_position) == post)


func _run_post(post: Post, delta: float) -> void:
	for team in 2:
		post.there[team] = _people_at(post, team).size()
	if post.is_contested():
		return
	var team := DENTS if post.there[DENTS] else DINGS if post.there[DINGS] else NOBODY
	if team == NOBODY:
		# Goes back up by itself, but a white one stays white.
		if post.holder != NOBODY:
			post.raised = move_toward(post.raised, sign_of(post.holder), RISES_AGAIN * delta)
		return
	var before := post.raised
	post.raised = move_toward(before, sign_of(team), (TAKES + TAKES_MORE * (mini(post.there[team], MOST_TAKERS) - 1)) * delta)
	if post.holder != NOBODY and post.holder != team and post.raised * sign_of(team) >= 0.0:
		var lost_by := post.holder
		post.holder = NOBODY
		tell(News.LOST, null, null, lost_by, post.which)
		_tell_everyone()
	if post.holder != team and post.raised == sign_of(team):
		post.holder = team
		var takers := _people_at(post, team)
		for player: Player in takers:
			player.captures += 1
			get_tree().call_group("feats", "credit", player.dummy, "flag_captures")
		tell(News.TAKEN, takers[0], null, team, post.which)
		_tell_everyone()


## Those with fewer flags slowly run out of tickets.
func _drain(delta: float) -> void:
	if _played < GRACE_SECONDS:
		return
	var more := held_by(0) - held_by(1)
	if more == 0:
		return
	var team := 1 if more > 0 else 0
	if tickets[team] <= 0:
		return
	_drained[team] += absi(more) * full_tickets / DRAIN_SECONDS * delta
	if _drained[team] >= 1.0:
		_drained[team] -= 1.0
		_take_ticket(team)


func _go_to(next: Phase) -> void:
	phase = next
	if not battle.is_show:
		Watchdog.place = "%s, %s" % [battle.scene_file_path, Phase.keys()[phase]]
	_tell_everyone()


## Everyone hears of it at once.
func tell(news: News, by: Player, victim: Player, team := DRAW, where := -1) -> void:
	_hear(news, by.id if by else 0, victim.id if victim else 0, team, where)
	if battle.sync:
		for id: int in battle.sync.people():
			if id != 1:
				_hear.rpc_id(id, news, by.id if by else 0, victim.id if victim else 0, team, where)


func _tell_everyone() -> void:
	_until_update = SECONDS_BETWEEN_UPDATES
	changed.emit()
	if battle.sync == null:
		return
	var rows := PackedInt32Array()
	for player in players:
		rows.append_array([player.id, player.slot, player.team, player.hits, player.losses, player.captures, ceili(player.back_in), player.role | Arsenal.gun_levels(player.role, player.kit) << ROLE_BITS, ceili(player.health * 100.0)])
	var flags := PackedFloat32Array()
	for post in posts:
		flags.append_array([post.holder, post.raised, post.there[0], post.there[1]])
	for id: int in battle.sync.people():
		if id != 1:
			_take_news.rpc_id(id, phase, clock, time_left, tickets, full_tickets, flags, rows)

#endregion

## Of which team and which flag it is about, when that isn't clear from who did it.
var news_team := DRAW
var news_post := -1


@rpc("authority", "reliable")
func _hear(news: News, by: int, victim: int, team: int, where: int) -> void:
	news_team = team
	news_post = where
	heard.emit(news, player_with(by) if by else null, player_with(victim) if victim else null)


@rpc("authority", "reliable")
func _take_news(new_phase: Phase, new_clock: float, new_time: float, new_tickets: Array[int], new_full: int, flags: PackedFloat32Array, rows: PackedInt32Array) -> void:
	phase = new_phase
	clock = new_clock
	time_left = new_time
	tickets = new_tickets
	full_tickets = new_full
	var there := {}
	for i in range(0, rows.size(), 9):
		var player := player_with(rows[i])
		if player == null:
			player = Player.new()
			player.id = rows[i]
			players.append(player)
		player.slot = rows[i + 1]
		player.team = rows[i + 2]
		player.hits = rows[i + 3]
		player.losses = rows[i + 4]
		player.captures = rows[i + 5]
		player.back_in = rows[i + 6]
		player.role = rows[i + 7] & (1 << ROLE_BITS) - 1
		player.kit = kit_of(player, Wallet.kit if player.id == multiplayer.get_unique_id() else Arsenal.from_gun_levels(player.role, rows[i + 7] >> ROLE_BITS))
		player.health = rows[i + 8] / 100.0
		player.dummy = battle.sync.players[player.id].dummy if player.id in battle.sync.players else null
		if player.dummy:
			player.dummy.kit = player.kit
		there[player] = true
	players = players.filter(func(player: Player) -> bool: return player in there)
	for i in posts.size():
		posts[i].holder = int(flags[i * 4])
		posts[i].raised = flags[i * 4 + 1]
		posts[i].there = [int(flags[i * 4 + 2]), int(flags[i * 4 + 3])]
	changed.emit()


## What they have on this map, of everything in that kit.
func kit_of(_player: Player, kit: int) -> int:
	return kit


#region Coming back

## From the screen where people choose: which role, and where to start. What they
## bought goes with it.
func ask(role: int, where: int, is_ready: bool) -> void:
	if multiplayer.is_server():
		_note_wish(player_of(battle.player), role, where, is_ready, Wallet.kit)
	else:
		_take_wish.rpc_id(1, role, where, is_ready, Wallet.kit)


@rpc("any_peer", "reliable")
func _take_wish(role: int, where: int, is_ready: bool, kit: int) -> void:
	if multiplayer.is_server():
		_note_wish(player_with(multiplayer.get_remote_sender_id()), role, where, is_ready, kit)


func _note_wish(player: Player, role: int, where: int, is_ready: bool, kit: int) -> void:
	if player == null or not Arsenal.has_class(kit, role) or where < 0 or where > SHIP:
		return
	player.role = role
	player.kit = kit_of(player, kit & Arsenal.ALL)
	player.wants = where
	player.is_ready = is_ready

#endregion

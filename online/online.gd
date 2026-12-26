class_name Online
extends Node
## Opens and closes the connection between players, and keeps track of who is in
## the lobby. One player hosts and the others connect to them.

## Joined a game that is still in the lobby.
signal joined_lobby
## Somebody came or went, or the host changed something.
signal lobby_changed
## The host started playing this level.
signal started(level: int)
## The host brought everyone back to the lobby.
signal back_in_lobby
## Could not join, or got cut off. Says why.
signal lost(reason: String)

const PORT := 24555
const MOST_PLAYERS := 20
## Places on the starting grid. Small races get spare karts to steal.
const SMALLEST_GRID := 8
const BIGGEST_GRID := 20
const GOODBYES := 3
const JOIN_SECONDS := 7.0
## A friend in the same home asks around for the host first, because many
## routers can't send a message out and back in again. The host listens for
## that on this many ports up from the game's own.
const LISTEN_PORT_STEP := 2
const LOOK_AROUND_SECONDS := 0.8
const CALL_EVERY := 0.25
const CALL := "Floppy Kart, where is "
const REPLY := "Floppy Kart, here is "
## A player who has gone silent this long is dropped, in milliseconds.
const SILENCE_LIMIT := 8000

## What friends type in to join. Only the host has one, once it is known.
var code := ""
## Host only: whether friends outside this home can join, once that is known.
var is_open_to_internet := false
var doorway := Doorway.new()
## Which level the host has chosen.
var level := 0
## Which tracks the host has opened, as Tracks.open_ones() gives them.
var open_tracks := 0
## How many AI racers the host has chosen.
var robots := 0
var laps := Settings.USUAL_LAPS
## Places on the starting grid of the race that is on.
var grid := SMALLEST_GRID
## Whether the level is on, rather than everyone being in the lobby.
var is_playing := false
## The slot of everyone here, by connection id. Slots decide the colour.
var members := {}
## The names players chose, by slot.
static var names := {}
## Points from the races so far, by id. Robots go by -1 minus their slot.
var points := {}
## Only tests change this.
var port := PORT

var _joining_for := -1.0
var _is_host := false
## Host: hears friends in this home calling. Guest: hears the host's reply.
var _listener: PacketPeerUDP
## Guest only: the code being looked for in this home, or "".
var _looking_for := ""
var _next_call := 0.0


func _ready() -> void:
	add_child(doorway)
	doorway.ready_for_friends.connect(_on_doorway_ready)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_lose.bind("Couldn't reach that game."))
	multiplayer.server_disconnected.connect(_lose.bind("The host ended the game."))


func _process(delta: float) -> void:
	if _is_host:
		_answer_calls()
	if _joining_for < 0.0:
		return
	_joining_for += delta
	if _looking_for:
		_look_around()
	if _joining_for > JOIN_SECONDS:
		_lose("Nobody answered. Check the code. If it's right, the host's router or firewall may be in the way.")


func _exit_tree() -> void:
	leave()


## Opens a lobby for others to join. Returns what went wrong, or "".
func host() -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MOST_PLAYERS - 1) != OK:
		return "Couldn't host. Is another game already hosting on this PC?"
	multiplayer.multiplayer_peer = peer
	_is_host = true
	members = {1: 0}
	names = {0: Settings.clean_name(Settings.username)}
	_listener = PacketPeerUDP.new()
	_listener.bind(port + LISTEN_PORT_STEP)
	doorway.open(port)
	return ""


## Host only: tells everyone about a change to the lobby.
func update_lobby() -> void:
	lobby_changed.emit()
	for id: int in members:
		if id != 1:
			_tell_lobby.rpc_id(id, level, robots, laps, grid, is_playing, members, points, Tracks.open_ones())


## Host only.
func start_game() -> void:
	grid = clampi(maxi(members.size() + robots, members.values().max() + 1), SMALLEST_GRID, BIGGEST_GRID)
	is_playing = true
	update_lobby()
	started.emit(level)


## Host only: ends the level but stays connected.
func return_to_lobby() -> void:
	is_playing = false
	update_lobby()
	back_in_lobby.emit()


## Starts joining. Returns what went wrong, or "" while it is still trying.
func join(typed_code: String) -> String:
	var address := JoinCode.to_address(typed_code)
	if address == "":
		return "That code doesn't look right. Check it and try again."
	leave()
	_joining_for = 0.0
	_looking_for = JoinCode.from_address(address)
	_next_call = 0.0
	_listener = PacketPeerUDP.new()
	_listener.bind(0)
	_listener.set_broadcast_enabled(true)
	return ""


func is_host() -> bool:
	return _is_host


## This PC's address on the home network.
func home_address() -> String:
	return _my_address()


func leave() -> void:
	_joining_for = -1.0
	_looking_for = ""
	_listener = null
	_is_host = false
	is_open_to_internet = false
	doorway.close()
	code = ""
	is_playing = false
	members = {}
	names = {}
	points = {}
	if is_online():
		_say_goodbye()
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func is_online() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


## Closing only tells the others once. If that gets lost, they are left in a
## frozen game for a long time, so say it a few times more.
func _say_goodbye() -> void:
	if multiplayer.get_peers().is_empty():
		return
	for i in GOODBYES:
		_goodbye.rpc()
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).host.flush()


@rpc("any_peer", "unreliable")
func _goodbye() -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server():
		multiplayer.multiplayer_peer.disconnect_peer(id)
	elif id == 1:
		_end_joined_game.call_deferred()


func _end_joined_game() -> void:
	if is_online() and not _is_host:
		_lose("The host ended the game.")


@rpc("any_peer", "reliable")
func _ask_to_join(version: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or id in members:
		return
	var slot := _free_slot()
	if version != WorldSync.VERSION:
		_refuse.rpc_id(id, "You and the host have different versions of the game.")
	elif slot < 0:
		_refuse.rpc_id(id, "That race is full. Try again when it's over." if is_playing else "That game is full.")
	else:
		members[id] = slot
		names.erase(slot)
		update_lobby()


@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	_lose(reason)


@rpc("authority", "reliable")
func _tell_lobby(new_level: int, new_robots: int, new_laps: int, new_grid: int, playing: bool, new_members: Dictionary, new_points: Dictionary, new_open: int) -> void:
	var has_just_joined := _joining_for >= 0.0
	var was_playing := is_playing
	_joining_for = -1.0
	level = new_level
	robots = new_robots
	laps = new_laps
	grid = new_grid
	is_playing = playing
	members = new_members
	points = new_points
	open_tracks = new_open
	if playing and not was_playing:
		started.emit(level)
	elif was_playing and not playing:
		back_in_lobby.emit()
	elif has_just_joined:
		joined_lobby.emit()
	lobby_changed.emit()


## What to call whoever has this slot.
static func name_of(slot: int, is_me := false) -> String:
	if is_me:
		return Settings.username if Settings.username else "You"
	return names[slot] if names.get(slot) else "Player %d" % (slot + 1)


## Lets everyone know after changing name.
func rename() -> void:
	if _is_host:
		names[0] = Settings.username
		_share_names()
	elif not members.is_empty():
		_tell_name.rpc_id(1, Settings.username)


func _on_connected() -> void:
	_ask_to_join.rpc_id(1, WorldSync.VERSION)
	_tell_name.rpc_id(1, Settings.username)


@rpc("any_peer", "reliable")
func _tell_name(chosen: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and id in members:
		names[members[id]] = Settings.clean_name(chosen)
		_share_names()


func _share_names() -> void:
	lobby_changed.emit()
	for id: int in members:
		if id != 1:
			_tell_names.rpc_id(id, names)


@rpc("authority", "reliable")
func _tell_names(new_names: Dictionary) -> void:
	names = new_names
	lobby_changed.emit()


func _free_slot() -> int:
	for slot in (grid if is_playing else MOST_PLAYERS):
		if slot not in members.values():
			return slot
	return -1


func _on_peer_connected(id: int) -> void:
	var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	if peer:
		peer.set_timeout(0, SILENCE_LIMIT / 2, SILENCE_LIMIT)
		# By default it goes on dropping most updates for seconds after a level
		# has loaded. One quick answer is enough to stop that.
		peer.throttle_configure(1000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 2)


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and id in members:
		members.erase(id)
		points.erase(id)
		update_lobby()


func _lose(reason: String) -> void:
	leave()
	lost.emit(reason)


func _on_doorway_ready(address: String, is_open: bool) -> void:
	is_open_to_internet = is_open
	code = JoinCode.from_address(address if address else _my_address())
	lobby_changed.emit()


func _answer_calls() -> void:
	while _listener.get_available_packet_count() > 0:
		var call := _listener.get_packet().get_string_from_ascii()
		if code and call == CALL + code:
			_listener.set_dest_address(_listener.get_packet_ip(), _listener.get_packet_port())
			_listener.put_packet((REPLY + code).to_ascii_buffer())


func _look_around() -> void:
	while _listener.get_available_packet_count() > 0:
		if _listener.get_packet().get_string_from_ascii() == REPLY + _looking_for:
			_connect_to(_listener.get_packet_ip())
			return
	if _joining_for > LOOK_AROUND_SECONDS:
		_connect_to(JoinCode.to_address(_looking_for))
	elif _joining_for >= _next_call:
		_next_call += CALL_EVERY
		for address in _addresses_nearby():
			_listener.set_dest_address(address, port + LISTEN_PORT_STEP)
			_listener.put_packet((CALL + _looking_for).to_ascii_buffer())


## This PC, and everyone on each network it is on.
func _addresses_nearby() -> Array[String]:
	var found: Array[String] = ["127.0.0.1", "255.255.255.255"]
	for address in IP.get_local_addresses():
		if _score(address) > 0:
			found.append(address.get_slice(".", 0) + "." + address.get_slice(".", 1) + "." + address.get_slice(".", 2) + ".255")
	return found


func _connect_to(address: String) -> void:
	_looking_for = ""
	_listener = null
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		_lose("Couldn't start joining. Try again.")
	else:
		multiplayer.multiplayer_peer = peer


func _my_address() -> String:
	var best := "127.0.0.1"
	var best_score := 0
	for address in IP.get_local_addresses():
		var score := _score(address)
		if score > best_score:
			best = address
			best_score = score
	return best


## Home routers mostly hand out 192.168 addresses. Virtual machines use some of
## the same ranges, so those come last.
func _score(address: String) -> int:
	if ":" in address or address.begins_with("127.") or address.begins_with("169.254."):
		return 0
	if address.begins_with("192.168."):
		return 2 if address.begins_with("192.168.56.") else 5
	if address.begins_with("10."):
		return 4
	return 3 if address.begins_with("172.") else 1

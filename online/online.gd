class_name Online
extends Node
## Opens and closes the connection between players. One player hosts and the
## others connect to them.

## The connection to the host is up, and this is the level they are playing.
signal joined(level: int)
## Could not join, or got cut off. Says why.
signal lost(reason: String)

const PORT := 24555
const MOST_PLAYERS := 8
const JOIN_SECONDS := 6.0
## A player who has gone silent this long is dropped, in milliseconds.
const SILENCE_LIMIT := 8000

## What friends type in to join. Only the host has one.
var code := ""
## Which level the host is playing.
var level := 0
## Only tests change this.
var port := PORT

var _joining_for := -1.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.connection_failed.connect(_lose.bind("Couldn't reach that game."))
	multiplayer.server_disconnected.connect(_lose.bind("The host ended the game."))


func _process(delta: float) -> void:
	if _joining_for < 0.0:
		return
	_joining_for += delta
	if _joining_for > JOIN_SECONDS:
		_lose("Nobody answered. Check the code, and that the game isn't full.")


func _exit_tree() -> void:
	leave()


## Starts a game for others to join. Returns what went wrong, or "".
func host(chosen_level: int) -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MOST_PLAYERS - 1) != OK:
		return "Couldn't host. Is another game already hosting on this PC?"
	multiplayer.multiplayer_peer = peer
	code = JoinCode.from_address(_my_address())
	level = chosen_level
	return ""


## Starts joining. Returns what went wrong, or "" while it is still trying.
func join(typed_code: String) -> String:
	var address := JoinCode.to_address(typed_code)
	if address == "":
		return "That code doesn't look right. Check it and try again."
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return "Couldn't start joining. Try again."
	multiplayer.multiplayer_peer = peer
	_joining_for = 0.0
	return ""


func leave() -> void:
	_joining_for = -1.0
	code = ""
	if is_online():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func is_online() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


@rpc("authority", "reliable")
func _tell_level(host_level: int) -> void:
	if _joining_for >= 0.0:
		_joining_for = -1.0
		joined.emit(host_level)


func _on_peer_connected(id: int) -> void:
	var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	if peer:
		peer.set_timeout(0, SILENCE_LIMIT / 2, SILENCE_LIMIT)
	if multiplayer.is_server():
		_tell_level.rpc_id(id, level)


func _lose(reason: String) -> void:
	leave()
	lost.emit(reason)


## This PC's address on the home network.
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

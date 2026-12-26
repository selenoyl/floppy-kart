class_name Doorway
extends Node
## Lets friends in from the internet. Asks the home router to send this game's
## port to this PC (UPnP), and finds out the home's internet address. Routers
## answer slowly, so all of it happens on a thread.

## The address friends need, or "" if it couldn't be found, and whether the
## router let us open the port.
signal ready_for_friends(address: String, is_open: bool)

## For each of the four kinds of router there are.
const SEARCH_MS := 1100
## The router forgets about us after this long, in case the game crashes, so we
## keep reminding it.
const LEASE_SECONDS := 7200
const REMIND_EVERY_MS := 3600 * 1000
## These say what our address looks like from outside. Only asked if the router
## doesn't know.
const ADDRESS_SERVERS: Array[String] = ["stun.l.google.com:19302", "stun.cloudflare.com:3478"]
const ANSWER_MS := 1200
const STUN_COOKIE := 0x2112A442

## Only tests change these.
var is_used := true
var address_servers := ADDRESS_SERVERS

var _visit: Visit
var _threads: Array[Thread] = []


## One time of hosting, from opening the port to closing it again.
class Visit:
	var port := 0
	var is_over := false
	var is_done := false
	var before: Visit


func _process(_delta: float) -> void:
	for thread: Thread in _threads.duplicate():
		if not thread.is_alive():
			thread.wait_to_finish()
			_threads.erase(thread)


func _exit_tree() -> void:
	close()
	for thread in _threads:
		thread.wait_to_finish()
	_threads.clear()


func open(port: int) -> void:
	close()
	if not is_used:
		ready_for_friends.emit.call_deferred("", false)
		return
	var visit := Visit.new()
	visit.port = port
	visit.before = _visit
	_visit = visit
	var thread := Thread.new()
	_threads.append(thread)
	thread.start(_hold_open.bind(visit, UPNP.new()))


func close() -> void:
	if _visit:
		_visit.is_over = true


## On the thread, until the visit is over.
func _hold_open(visit: Visit, upnp: UPNP) -> void:
	# The last visit has to finish closing the port first.
	while visit.before and not visit.before.is_done:
		OS.delay_msec(20)
	visit.before = null
	var is_open := false
	var address := ""
	if not visit.is_over and upnp.discover(SEARCH_MS) == UPNP.UPNP_RESULT_SUCCESS and upnp.get_device_count() > 0:
		var router := upnp.get_gateway()
		if router and router.is_valid_gateway():
			is_open = _ask_router(upnp, visit.port)
			address = upnp.query_external_address()
	var has_way_in := is_open and is_public(address)
	if not is_public(address):
		address = "" if visit.is_over else _ask_outside()
	_report.call_deferred(visit, address, has_way_in)
	var reminded_at := Time.get_ticks_msec()
	while not visit.is_over:
		OS.delay_msec(50)
		if is_open and Time.get_ticks_msec() - reminded_at > REMIND_EVERY_MS:
			reminded_at = Time.get_ticks_msec()
			_ask_router(upnp, visit.port)
	if is_open:
		upnp.delete_port_mapping(visit.port, "UDP")
	visit.is_done = true


func _ask_router(upnp: UPNP, port: int) -> bool:
	# Some routers only open ports for good.
	return upnp.add_port_mapping(port, port, "Floppy Kart", "UDP", LEASE_SECONDS) == UPNP.UPNP_RESULT_SUCCESS \
			or upnp.add_port_mapping(port, port, "Floppy Kart", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS


func _report(visit: Visit, address: String, is_open: bool) -> void:
	if visit == _visit and not visit.is_over:
		ready_for_friends.emit(address, is_open)


## Asks the address servers where our message came from (STUN, RFC 8489).
func _ask_outside() -> String:
	for server in address_servers:
		var host := IP.resolve_hostname(server.get_slice(":", 0), IP.TYPE_IPV4)
		if host == "":
			continue
		var question := StreamPeerBuffer.new()
		question.big_endian = true
		question.put_u16(1)
		question.put_u16(0)
		question.put_u32(STUN_COOKIE)
		question.put_data(Crypto.new().generate_random_bytes(12))
		var socket := PacketPeerUDP.new()
		socket.set_dest_address(host, int(server.get_slice(":", 1)))
		socket.put_packet(question.data_array)
		var asked_at := Time.get_ticks_msec()
		while Time.get_ticks_msec() - asked_at < ANSWER_MS:
			if socket.get_available_packet_count() > 0:
				var address := _read_answer(socket.get_packet(), question.data_array.slice(8, 20))
				if is_public(address):
					return address
			OS.delay_msec(20)
	return ""


func _read_answer(answer: PackedByteArray, id: PackedByteArray) -> String:
	if answer.size() < 20 or answer.slice(8, 20) != id:
		return ""
	var reader := StreamPeerBuffer.new()
	reader.big_endian = true
	reader.data_array = answer
	reader.seek(20)
	while reader.get_available_bytes() >= 4:
		var kind := reader.get_u16()
		var size := reader.get_u16()
		var start := reader.get_position()
		if reader.get_available_bytes() < size:
			return ""
		# The address, mixed with the cookie, for IPv4.
		if kind == 0x20 and size == 8:
			reader.get_u32()
			var number := reader.get_u32() ^ STUN_COOKIE
			return "%d.%d.%d.%d" % [number >> 24, (number >> 16) & 255, (number >> 8) & 255, number & 255]
		reader.seek(mini(start + (size + 3) / 4 * 4, answer.size()))
	return ""


## Whether the rest of the internet can reach an address. Some providers share
## one address between many homes, and those never can.
static func is_public(address: String) -> bool:
	if address.count(".") != 3 or not address.is_valid_ip_address():
		return false
	var parts := address.split(".")
	var first := int(parts[0])
	var second := int(parts[1])
	if first in [0, 10, 127] or first >= 224:
		return false
	return not (first == 192 and second == 168 or first == 172 and second >= 16 and second < 32 \
			or first == 169 and second == 254 or first == 100 and second >= 64 and second < 128)

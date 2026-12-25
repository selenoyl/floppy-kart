extends Node
## Passes messages between a host and one other PC, late and with some lost, to
## act like a poor internet connection.

var delay_ms := 0
var uneven_ms := 0
var loss := 0.0

var _outside := PacketPeerUDP.new()
var _inside := PacketPeerUDP.new()
var _queue: Array[Array] = []


func start(listen_port: int, host_port: int) -> void:
	_outside.bind(listen_port, "127.0.0.1")
	_inside.connect_to_host("127.0.0.1", host_port)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	while _outside.get_available_packet_count() > 0:
		var data := _outside.get_packet()
		_outside.set_dest_address(_outside.get_packet_ip(), _outside.get_packet_port())
		_hold(_inside, data)
	while _inside.get_available_packet_count() > 0:
		_hold(_outside, _inside.get_packet())
	var now := Time.get_ticks_msec()
	for i in range(_queue.size()):
		if _queue[i][0] <= now:
			_queue[i][1].put_packet(_queue[i][2])
	_queue = _queue.filter(func(held: Array) -> bool: return held[0] > now)


func _hold(to: PacketPeerUDP, data: PackedByteArray) -> void:
	if randf() >= loss:
		_queue.append([Time.get_ticks_msec() + delay_ms + randi() % (uneven_ms + 1), to, data])

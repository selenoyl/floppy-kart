extends Node3D
## The scene behind the start menu. In the lobby, everyone who is there drops in.

const DROP_HEIGHT := 4.0
## Where each slot's dummy lands. The first one has the kart.
const SPOTS: Array[Vector3] = [
	Vector3(1.5, 0.1, 3.0), Vector3(3.4, 0.1, -0.9), Vector3(0.1, 0.1, -1.6), Vector3(2.0, 0.1, -2.8),
	Vector3(4.7, 0.1, -2.4), Vector3(0.9, 0.1, -4.0), Vector3(3.4, 0.1, -4.4), Vector3(5.8, 0.1, -4.2),
]

## The dummy in each slot, once in the lobby.
var _members := {}


func _ready() -> void:
	$Driver.look = Wallet.look
	$Driver.get_in($Kart)


func show_members(slots: Array) -> void:
	if _members.is_empty():
		_members[0] = $Driver
		$Friend.queue_free()
		$Friend2.queue_free()
	for slot: int in _members.keys():
		if slot not in slots:
			_members[slot].leave_world()
			_members[slot].queue_free()
			_members.erase(slot)
	for slot: int in slots:
		if slot not in _members:
			_members[slot] = _drop_in(slot)


func _drop_in(slot: int) -> Dummy:
	var dummy: Dummy = WorldSync.DUMMY.instantiate()
	dummy.paint = WorldSync.PAINTS[slot]
	dummy.position = SPOTS[slot] + Vector3.UP * DROP_HEIGHT
	dummy.rotation.y = PI
	add_child(dummy)
	dummy.go_limp(Vector3.ZERO)
	return dummy

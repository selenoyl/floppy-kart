class_name Cups
extends Node3D
## Two holes to drive into. A pipe spits you out further along, or back where
## you came from. The flags tell which is which, and every so often they swap.

const RADIUS := 1.75
const DEPTH := 1.2
const SECONDS_BETWEEN_SWAPS := 11.0
const SWAP_SECONDS := 1.2
const RIDE_SECONDS := 0.7
const KART_GAP := 3.0
const OUT_SPEED := 27.0
const LIFT := 2.0
const BOOST_SECONDS := 0.9
const GOOD := Color(0.1, 0.75, 0.2)
const BAD := Color(0.9, 0.12, 0.08)

@export var road: TrackRoad
@export var cups: Array[Node3D]
## Where each pipe ends. Things come out along its -z. The good one is first.
@export var exits: Array[Node3D]

## Whoever is inside, as [exit, seconds left].
var _riding := {}
var _flags: Array[MeshInstance3D] = []
var _signs: Array[Label3D] = []

@onready var _level: GolfTrack = owner


func _ready() -> void:
	for cup in cups:
		var flag: MeshInstance3D = cup.get_node("Pole/Flag")
		flag.material_override = flag.mesh.surface_get_material(0).duplicate()
		_flags.append(flag)
		_signs.append(cup.get_node("Pole/Flag/Text"))
		_signs.append(cup.get_node("Pole/Flag/TextBehind"))


## Which cup leads ahead just now.
func good_cup() -> int:
	return int(_level.time / SECONDS_BETWEEN_SWAPS) % 2


func _process(_delta: float) -> void:
	var until_swap := SECONDS_BETWEEN_SWAPS - fposmod(_level.time, SECONDS_BETWEEN_SWAPS)
	for i in cups.size():
		var is_good := i == good_cup()
		_flags[i].material_override.albedo_color = GOOD if is_good else BAD
		for text in _signs.slice(i * 2, i * 2 + 2):
			text.text = "AHEAD" if is_good else "BACK"
		# Shivers before it changes its mind.
		cups[i].get_node("Pole").rotation.z = sin(until_swap * 40.0) * 0.06 if until_swap < SWAP_SECONDS else 0.0


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for rider: Variant in _riding.keys():
		if not is_instance_valid(rider):
			_riding.erase(rider)
			continue
		var kart: Kart = rider
		_riding[kart][1] -= delta
		if _riding[kart][1] > 0.0:
			kart.linear_velocity = Vector3.ZERO
			kart.angular_velocity = Vector3.ZERO
		else:
			_spit_out(kart, exits[_riding[kart][0]])
			_riding.erase(kart)
	for i in cups.size():
		var which := 0 if i == good_cup() else 1
		for kart: Kart in get_tree().get_nodes_in_group("karts"):
			if kart not in _riding and _is_in(cups[i], kart.global_position):
				_swallow(kart, which)
		for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
			if dummy.kart == null and not dummy.is_carried and _is_in(cups[i], dummy.torso.global_position):
				_level.items.happen(Items.Event.HOLED, dummy.torso.global_position)
				var mouth := exits[which].global_transform
				dummy.place_at(mouth.origin, mouth.basis.get_euler().y)
				dummy.go_limp(-mouth.basis.z * OUT_SPEED * 0.8 + Vector3.UP * LIFT)
				_level.items.happen(Items.Event.SPAT, mouth.origin)


func _is_in(cup: Node3D, point: Vector3) -> bool:
	var local := cup.to_local(point)
	return Vector2(local.x, local.z).length() < RADIUS and local.y > -1.0 and local.y < DEPTH


func _swallow(kart: Kart, which: int) -> void:
	_level.items.happen(Items.Event.HOLED, kart.global_position + Vector3.UP)
	if kart.driver:
		get_tree().call_group("feats", "credit", kart.driver, "holes")
	# Whoever is already in there is further along.
	var ahead := _riding.values().filter(func(ride: Array) -> bool: return ride[0] == which).size()
	_riding[kart] = [which, RIDE_SECONDS + ahead * 0.35]
	var mouth := exits[which].global_transform
	kart.place_at(mouth.origin + mouth.basis.z * (KART_GAP * ahead) + Vector3.DOWN * 0.8, mouth.basis.get_euler().y)


func _spit_out(kart: Kart, exit: Node3D) -> void:
	var mouth := exit.global_transform
	kart.place_at(mouth.origin + Vector3.DOWN * 0.8, mouth.basis.get_euler().y)
	_level.items.shove(kart, -mouth.basis.z * OUT_SPEED + Vector3.UP * LIFT)
	_level.items.boost(kart, BOOST_SECONDS)
	_level.items.happen(Items.Event.SPAT, mouth.origin)

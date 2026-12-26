extends Node3D
## Stands over the road and swats whoever mistimes it. Only the host decides
## who gets hit. Its front faces the karts coming, along its own z.

const TURN_SPEED := 0.75
const BLADES := 4
## With room for the kart it hits.
const LENGTH := 18.0
const HALF_WIDTH := 2.3
const HALF_THICKNESS := 1.5
const HUB_REACH := 3.0
const LIFT := 8.5
const SHOVE := 1.1
## People on foot get helped along, or they would be there all day.
const THROUGH := 13.0
const SECONDS_BETWEEN_HITS := 1.2
const DENT := 0.5
const THROWS_OUT := 0.2

var _hit_lately := {}

@onready var _level: GolfTrack = owner
@onready var _blades: Node3D = $Blades


func _process(_delta: float) -> void:
	# Drawn between two steps.
	var time := _level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	_blades.rotation.z = time * TURN_SPEED


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_blades]


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var push := _push_at(kart.global_position)
		if push != Vector3.ZERO and kart not in _hit_lately:
			_hit_lately[kart] = SECONDS_BETWEEN_HITS
			_level.items.happen(Items.Event.SWATTED, kart.global_position + Vector3.UP)
			kart.dent(DENT)
			if kart.driver:
				get_tree().call_group("feats", "credit", kart.driver, "swats")
				if randf() < THROWS_OUT:
					kart.driver.knock_out(push + kart.linear_velocity * 0.5)
			_level.items.shove(kart, push)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in _hit_lately:
			continue
		var push := _push_at(dummy.torso.global_position)
		if push != Vector3.ZERO:
			_hit_lately[dummy] = SECONDS_BETWEEN_HITS
			_level.items.happen(Items.Event.SWATTED, dummy.torso.global_position + Vector3.UP)
			dummy.knock_out(push * 0.7 - global_basis.z * THROUGH + Vector3.UP * 3.0)


## How a blade would throw something here, or zero if there is none.
func _push_at(point: Vector3) -> Vector3:
	var spot := to_local(point) - _blades.position
	if absf(spot.z) > HALF_THICKNESS:
		return Vector3.ZERO
	var local := Basis(Vector3.BACK, -_level.time * TURN_SPEED) * spot
	for i in BLADES:
		var on_blade := local.rotated(Vector3.BACK, -TAU * i / BLADES)
		if on_blade.x > HUB_REACH and on_blade.x < LENGTH and absf(on_blade.y) < HALF_WIDTH:
			var speed := Vector3.BACK.cross(spot) * TURN_SPEED
			return global_basis * speed * SHOVE + Vector3.UP * LIFT
	return Vector3.ZERO

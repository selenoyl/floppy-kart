class_name TreeOwl
extends Node3D
## A giant owl who was here first. It sits by the trunk, and every so often comes
## down along the road against the traffic. Everyone sees the same owl, by the
## level's clock, and only the host's hurts.

const EVERY := 27.0
const SITS := 13.0
const HOOTS_AT := 11.0
const SWOOP := 6.5
const GOES_BACK := 6.0
const HEIGHT := 2.3
const HIGH := 26.0
const REACH := 3.6
const PERSON_REACH := 3.0
const LIFT := 6.5
const SHOVE := 0.42
const THROWS_OUT := 0.35
const FLAPS := 7.5
const DENT := 0.4

@export var road: TrackRoad
## Comes in at the first and leaves at the second, in metres along the road.
@export var swoop := Vector2.ZERO

var _hit := {}
var _round := -1
var _has_hooted := -1
var _home := Transform3D.IDENTITY

@onready var _level: TreehouseTrack = owner
@onready var _wings: Array[Node3D] = [$WingL, $WingR]
@onready var _head: Node3D = $Head
@onready var _hoot: AudioStreamPlayer3D = $Hoot


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [$WingL, $WingR, $Head]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_home = global_transform


## Where it is, by the clock of the level.
func place_at(time: float) -> Vector3:
	var since := fposmod(time, EVERY)
	if since < SITS:
		return _home.origin
	since -= SITS
	if since < SWOOP:
		var share := since / SWOOP
		var spot := road.place_on(lerpf(swoop.x, swoop.y, share)).origin
		var up := HEIGHT + HIGH * pow(absf(share * 2.0 - 1.0), 3.0)
		var from_home := smoothstep(0.28, 0.0, share)
		return (spot + Vector3.UP * up).lerp(_home.origin + Vector3.UP * 3.0 * sin(share * 20.0) * share, from_home)
	var back := (since - SWOOP) / GOES_BACK
	if back > 1.0:
		return _home.origin
	var from := road.place_on(swoop.y).origin + Vector3.UP * (HEIGHT + HIGH)
	return from.lerp(_home.origin, smoothstep(0.0, 1.0, back)) + (from - _home.origin).cross(Vector3.UP).normalized() * sin(back * PI) * -14.0 + Vector3.UP * sin(back * PI) * 8.0


func is_flying(time: float) -> bool:
	var since := fposmod(time, EVERY)
	return since >= SITS and since < SITS + SWOOP + GOES_BACK


func _process(_delta: float) -> void:
	var time := _level.drawn_time()
	var at := place_at(time)
	var beat := sin(time * FLAPS)
	if is_flying(time):
		var way := place_at(time + 0.06) - at
		if way.length() > 0.02:
			global_transform = Transform3D(Basis.looking_at(way.normalized()), at)
		_wings[0].rotation.z = 0.15 + beat * 0.6
		_wings[1].rotation.z = -0.15 - beat * 0.6
		_wings[0].rotation.y = 0.0
		_wings[1].rotation.y = 0.0
		_head.rotation = Vector3.ZERO
	else:
		# Wings folded, turning its head to whoever comes past.
		global_transform = _home
		_wings[0].rotation = Vector3(0.0, 1.25, 1.05)
		_wings[1].rotation = Vector3(0.0, -1.25, -1.05)
		_head.rotation.y = lerp_angle(_head.rotation.y, clampf(_look_at_player(), -1.9, 1.9), 0.06)


func _look_at_player() -> float:
	var way := _home.basis.inverse() * (_level.player.global_position - _home.origin)
	return atan2(-way.x, -way.z)


func _physics_process(_delta: float) -> void:
	var time := _level.time
	var number := floori(time / EVERY)
	var since := time - number * EVERY
	if since > HOOTS_AT and _has_hooted != number:
		_has_hooted = number
		_hoot.play()
	if not multiplayer.is_server() or since < SITS or since > SITS + SWOOP:
		return
	if _round != number:
		_round = number
		_hit.clear()
	var at := place_at(time)
	var speed := (at - place_at(time - 0.05)) / 0.05
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart in _hit or kart.global_position.distance_to(at + Vector3.DOWN) > REACH:
			continue
		_hit[kart] = true
		_level.items.happen(Items.Event.BONK, kart.global_position + Vector3.UP)
		kart.dent(DENT)
		var push := speed * SHOVE + Vector3.UP * LIFT - kart.linear_velocity * 0.5
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "owls")
			if randf() < THROWS_OUT:
				kart.driver.knock_out(speed * 0.5 + Vector3.UP * LIFT)
		_level.items.shove(kart, push)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in _hit or dummy.torso.global_position.distance_to(at + Vector3.DOWN) > PERSON_REACH:
			continue
		_hit[dummy] = true
		_level.items.happen(Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
		dummy.knock_out(speed * 0.6 + Vector3.UP * LIFT)

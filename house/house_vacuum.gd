class_name HouseVacuum
extends HouseHazard
## A robot vacuum on its round through the laundry. It pulls in whatever is in front of it, chokes on it, and
## spits it out again.

const SPEED := 12.0
const RADIUS := 6.5
const TURN_AHEAD := 0.35
const PULL_REACH := 17.0
const PULL := 15.0
const SPIT := Vector3(0, 12.0, 15.0)
const BRUSH_SPEED := 9.0
const CHOKE_SECONDS := 0.8

## Its round, as x and z.
@export var corners := PackedVector2Array()

var _lengths := PackedFloat32Array()
var _whole := 0.0
var _choking := 0.0


func _ready() -> void:
	super()
	for i in corners.size():
		_lengths.append(corners[i].distance_to(corners[(i + 1) % corners.size()]))
		_whole += _lengths[i]


func _spot_at(time: float) -> Vector3:
	var along := fposmod(time * SPEED, _whole)
	for i in corners.size():
		if along <= _lengths[i]:
			var spot := corners[i].lerp(corners[(i + 1) % corners.size()], along / _lengths[i])
			return Vector3(spot.x, 0.0, spot.y)
		along -= _lengths[i]
	return Vector3.ZERO


func _place_at(time: float) -> Transform3D:
	var way := _spot_at(time + TURN_AHEAD) - _spot_at(time - TURN_AHEAD)
	# Goes round corners in a small bow.
	var spot := (_spot_at(time - TURN_AHEAD) + _spot_at(time) + _spot_at(time + TURN_AHEAD)) / 3.0
	return Transform3D(Basis.looking_at(way.normalized()), spot)


func _pose(time: float) -> void:
	global_transform = _place_at(time)
	for brush: Node3D in $Brushes.get_children():
		brush.rotation.y = time * BRUSH_SPEED * signf(brush.position.x)
	_choking = maxf(_choking - get_process_delta_time(), 0.0)
	$Body.scale = Vector3.ONE * (1.0 + 0.08 * sin(_choking * 40.0) * _choking / CHOKE_SECONDS)


func _physics_process(delta: float) -> void:
	super(delta)
	# Every PC pulls the karts it runs itself.
	var place := _place_at(_level.time)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := place.origin - kart.global_position
		if not kart.is_puppet and gap.length() < PULL_REACH and (-gap).dot(-place.basis.z) > 0.0:
			kart.apply_central_force(gap.slide(Vector3.UP).normalized() * PULL * kart.mass * (1.0 - gap.length() / PULL_REACH))


func _threaten(time: float) -> void:
	var place := _place_at(time)
	if _strike(place.origin + Vector3.UP, RADIUS, -place.basis.z * SPIT.z + Vector3.UP * SPIT.y, 4.0, Items.Event.SPAT, "vacuumed", 0.3):
		_choking = CHOKE_SECONDS

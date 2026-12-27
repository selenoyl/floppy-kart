class_name HousePlaytime
extends Node3D
## The cat comes to play, with everyone at once. A shadow follows each racer for a moment, stops, and then the
## paw comes down on it. Every PC shows this by itself, and only the host's paws hurt.

const PAW := preload("res://house/house_big_paw.tscn")
const SECONDS := 14.0
const SECONDS_EACH := 4.2
const FIRST_AT := 1.6
const FOLLOWS_FOR := 1.1
## Long enough to brake or swerve once the shadow has stopped.
const HOLDS_FOR := 0.8
const DOWN_FOR := 0.45
const UP_FOR := 0.5
## The shadow goes to where they will be by then.
const LOOKS_AHEAD := 0.8
const FROM_HEIGHT := 48.0
const REACH := 3.0
const HEADROOM := 40.0
## Under a bed or a table the paw comes from the side.
const FROM_THE_SIDE := 1.35
const PUSH := 13.0
const LIFT := 8.0
## Further away nobody sees them.
const SEEN_FROM := 170.0

class Pounce:
	var kart: Kart
	var paw: Node3D
	var time := 0.0
	var spot := Vector3.ZERO
	var tilt := 0.0
	var way := 0.0
	var has_hit := false

var level: Level

var _pounces: Array[Pounce] = []


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.driver == null:
			continue
		var pounce := Pounce.new()
		pounce.kart = kart
		# Not all at the same time.
		pounce.time = -FIRST_AT + fposmod(_pounces.size() * 0.37, 1.2)
		pounce.paw = PAW.instantiate()
		pounce.paw.visible = false
		add_child(pounce.paw)
		_pounces.append(pounce)


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for pounce in _pounces:
		if not is_instance_valid(pounce.kart):
			pounce.paw.visible = false
			continue
		var was := pounce.time
		pounce.time += delta
		if pounce.time > SECONDS_EACH:
			pounce.time -= SECONDS_EACH
			pounce.has_hit = false
		if pounce.time < 0.0:
			continue
		if pounce.time < FOLLOWS_FOR:
			_follow(pounce, was)
		elif pounce.time > FOLLOWS_FOR + HOLDS_FOR and not pounce.has_hit:
			pounce.has_hit = true
			_slam(pounce)
		pounce.paw.visible = pounce.time < FOLLOWS_FOR + HOLDS_FOR + DOWN_FOR + UP_FOR and (camera == null or camera.global_position.distance_to(pounce.spot) < SEEN_FROM)
		if pounce.paw.visible:
			_show_paw(pounce)


func _follow(pounce: Pounce, was: float) -> void:
	var kart := pounce.kart
	var ahead := kart.global_position + kart.linear_velocity.slide(Vector3.UP) * LOOKS_AHEAD
	var space := get_world_3d().direct_space_state
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 5.0, ahead + Vector3.DOWN * 60.0, Dummy.WORLD))
	pounce.spot = down.position if down else ahead
	if was <= 0.0 or Engine.get_physics_frames() % 6 == 0:
		var up := PhysicsRayQueryParameters3D.create(pounce.spot + Vector3.UP * 2.0, pounce.spot + Vector3.UP * HEADROOM, Dummy.WORLD)
		pounce.tilt = 0.25 if space.intersect_ray(up).is_empty() else FROM_THE_SIDE
		pounce.way = kart.global_basis.get_euler().y


func _slam(pounce: Pounce) -> void:
	pounce.paw.get_node("Slam").play()
	if not multiplayer.is_server():
		return
	level.items.happen(Items.Event.STOMP, pounce.spot + Vector3.UP)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position - pounce.spot
		if gap.length() > REACH + HouseHazard.KART_SIZE:
			continue
		kart.dent(0.35)
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "pawed")
		var aside := gap.slide(Vector3.UP)
		if aside.length() < 0.7:
			# Right on top of it. Squeezed out to one side, then.
			aside = kart.global_basis.x.slide(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		level.items.shove(kart, aside.normalized() * PUSH + Vector3.UP * LIFT - kart.linear_velocity * 0.6)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var gap := dummy.torso.global_position - pounce.spot
		if dummy.kart == null and gap.length() < REACH:
			dummy.knock_out(gap.slide(Vector3.UP).normalized() * PUSH + Vector3.UP * LIFT)


func _show_paw(pounce: Pounce) -> void:
	var shadow: Node3D = pounce.paw.get_node("Shadow")
	var arm: Node3D = pounce.paw.get_node("Arm")
	pounce.paw.global_position = pounce.spot
	var ready_share := clampf(pounce.time / FOLLOWS_FOR, 0.0, 1.0)
	var since := pounce.time - FOLLOWS_FOR - HOLDS_FOR
	# Throbs once it has stopped, which is the time to get away.
	var throb := 0.14 * absf(sin((since + HOLDS_FOR) * 12.0)) if ready_share == 1.0 and since < 0.0 else 0.0
	shadow.scale = Vector3.ONE * (lerpf(0.3, 1.0, ready_share) + throb)
	# Hangs in the air first, then comes down all at once.
	var height := lerpf(FROM_HEIGHT, FROM_HEIGHT * 0.45, ready_share)
	if since > -0.12:
		height *= clampf(-since / 0.12, 0.0, 1.0)
	if since > DOWN_FOR:
		height = FROM_HEIGHT * smoothstep(0.0, UP_FOR, since - DOWN_FOR)
	arm.basis = Basis(Vector3.UP, pounce.way) * Basis(Vector3.RIGHT, -pounce.tilt)
	arm.position = arm.basis.y * height
	arm.scale.y = 0.8 if since > 0.0 and since < 0.12 else 1.0
	shadow.visible = since < DOWN_FOR

class_name Chickens
extends Node3D
## Chickens that can't make up their minds in the middle of the road. They are
## only for show, so every PC has its own and nothing is sent.

const CHICKEN := preload("res://levels/road_chicken.tscn")
## Where along the road each lot lives, as a share of the lap.
const FLOCKS: Array[float] = [0.075, 0.262, 0.47, 0.715, 0.9]
const IN_A_FLOCK := 3
const ROAMS := 7.0
const STROLL := 1.1
const RUN := 5.0
const SEEN_FROM := 90.0
const HEARS_FROM := 16.0
const SCARY_SPEED := 7.0
const HIT_REACH := 1.35
const HIT_SPEED := 3.0
const FALL := 16.0
const DAZED_SECONDS := 1.6

enum Mood { STROLLING, PECKING, FROZEN, RUNNING, FLYING, DAZED }

class Bird:
	var node: Node3D
	var home: float
	var mood := Mood.PECKING
	var left := 0.0
	## Along the road and to its right.
	var place := Vector2.ZERO
	var goal := Vector2.ZERO
	var speed := Vector3.ZERO
	var spin := Vector3.ZERO
	var time := 0.0

@export var road: TrackRoad

var _birds: Array[Bird] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for flock in FLOCKS:
		for i in IN_A_FLOCK:
			var bird := Bird.new()
			bird.home = flock * road.length
			bird.place = Vector2(bird.home + randf_range(-ROAMS, ROAMS), randf_range(-6.0, 6.0))
			bird.goal = bird.place
			bird.left = randf_range(0.0, 3.0)
			bird.time = randf() * 10.0
			bird.node = new_chicken()
			add_child(bird.node)
			bird.node.global_transform = road.place_on(bird.place.x, bird.place.y)
			bird.node.rotate_y(randf() * TAU)
			_birds.append(bird)


static func new_chicken() -> Node3D:
	var chicken: Node3D = CHICKEN.instantiate()
	Welder.weld_alike(chicken, ["Body", "Body/Head", "Body/WingL", "Body/WingR", "LegL", "LegR"])
	return chicken


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var karts := get_tree().get_nodes_in_group("karts")
	for bird in _birds:
		var at := bird.node.global_position
		if bird.mood != Mood.FLYING and at.distance_to(camera.global_position) > SEEN_FROM:
			continue
		bird.time += delta
		bird.left -= delta
		if bird.mood == Mood.FLYING:
			_fly(bird, delta)
			continue
		_watch_out(bird, karts)
		_live(bird, delta)


func _watch_out(bird: Bird, karts: Array) -> void:
	var at := bird.node.global_position
	for kart: Kart in karts:
		var gap := at - kart.global_position
		var speed := kart.linear_velocity
		if gap.length() < HIT_REACH and speed.length() > HIT_SPEED:
			_launch(bird, speed)
			var level := get_parent() as Level
			if kart.driver == level.player and level.feats:
				Feats.add("chickens")
			return
		var is_coming := gap.length() < HEARS_FROM and speed.length() > SCARY_SPEED and speed.normalized().dot(gap.normalized()) > 0.8
		if is_coming and bird.mood in [Mood.STROLLING, Mood.PECKING]:
			if randf() < 0.4:
				# Perhaps it won't see me.
				bird.mood = Mood.FROZEN
				bird.left = 1.6
				bird.node.look_at(at - gap.slide(Vector3.UP).normalized())
			else:
				bird.mood = Mood.RUNNING
				bird.left = 1.5
				bird.goal = bird.place + Vector2(randf_range(-4.0, 4.0), 7.0 if randf() < 0.5 else -7.0)
				bird.goal.y = clampf(bird.goal.y, -8.5, 8.5)


func _live(bird: Bird, delta: float) -> void:
	match bird.mood:
		Mood.STROLLING, Mood.RUNNING:
			var is_running := bird.mood == Mood.RUNNING
			var gap := bird.goal - bird.place
			bird.place += gap.limit_length((RUN if is_running else STROLL) * delta)
			var ground := road.place_on(bird.place.x, bird.place.y)
			if absf(bird.place.y) > road.half_width:
				ground.origin.y += road.kerb_height
			var step := ground.origin - bird.node.global_position
			bird.node.global_position = ground.origin
			if step.slide(Vector3.UP).length() > 0.001:
				bird.node.global_rotation = Vector3(0.0, lerp_angle(bird.node.global_rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-9.0 * delta)), 0.0)
			if gap.length() < 0.1 or is_running and bird.left <= 0.0:
				bird.mood = Mood.PECKING
				bird.left = randf_range(1.0, 4.5)
		Mood.PECKING, Mood.FROZEN:
			if bird.left <= 0.0:
				bird.mood = Mood.STROLLING
				bird.goal = Vector2(bird.home + randf_range(-ROAMS, ROAMS), randf_range(-7.0, 7.0))
		Mood.DAZED:
			if bird.left <= 0.0:
				bird.node.global_rotation = Vector3(0.0, bird.node.global_rotation.y, 0.0)
				bird.mood = Mood.STROLLING
				bird.goal = Vector2(bird.home, 0.0)
				bird.place = Vector2(road.distance_along(bird.node.global_position), 0.0)
				bird.place.y = clampf((road.place_on(bird.place.x).affine_inverse() * bird.node.global_position).x, -9.0, 9.0)
	_move_limbs(bird)


func _move_limbs(bird: Bird) -> void:
	var stride := 0.0
	var flap := 0.0
	var nod := 0.0
	match bird.mood:
		Mood.STROLLING:
			stride = sin(bird.time * 11.0) * 0.6
			nod = sin(bird.time * 22.0) * 0.12
		Mood.RUNNING:
			stride = sin(bird.time * 30.0) * 1.0
			flap = 1.0 + sin(bird.time * 45.0) * 0.6
		Mood.PECKING:
			nod = -1.5 * smoothstep(0.75, 0.95, sin(bird.time * 3.1)) * (0.8 + 0.2 * sin(bird.time * 26.0))
		Mood.FROZEN:
			flap = 0.25 + 0.05 * sin(bird.time * 60.0)
		Mood.FLYING:
			flap = 1.3 + sin(bird.time * 60.0) * 0.8
			stride = sin(bird.time * 40.0)
	bird.node.get_node("LegL").rotation.x = stride
	bird.node.get_node("LegR").rotation.x = -stride
	bird.node.get_node("Body/WingL").rotation.z = -flap
	bird.node.get_node("Body/WingR").rotation.z = flap
	bird.node.get_node("Body/Head").rotation.x = nod


func _launch(bird: Bird, by: Vector3) -> void:
	bird.mood = Mood.FLYING
	bird.left = 5.0
	bird.speed = by * randf_range(0.6, 1.0) + Vector3(randf_range(-3.0, 3.0), randf_range(6.0, 10.0), randf_range(-3.0, 3.0))
	bird.spin = Vector3(randf_range(-9.0, 9.0), randf_range(-6.0, 6.0), randf_range(-9.0, 9.0))
	var effect: Node3D = preload("res://items/effect.tscn").instantiate()
	add_child(effect)
	effect.global_position = bird.node.global_position + Vector3.UP * 0.5
	effect.show_chicken()


func _fly(bird: Bird, delta: float) -> void:
	bird.speed.y -= FALL * delta
	var from := bird.node.global_position
	var step := bird.speed * delta
	var ray := PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * 0.2, Dummy.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	_move_limbs(bird)
	if hit and hit.normal.y > 0.6:
		bird.node.global_position = hit.position
		bird.speed = bird.speed.bounce(hit.normal) * 0.35
		if bird.speed.length() > 2.5:
			bird.node.global_position += hit.normal * 0.2
			return
		# On its back, feet up.
		bird.mood = Mood.DAZED
		bird.left = DAZED_SECONDS
		bird.node.global_basis = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.BACK, PI * 0.5)
		return
	if hit:
		bird.speed = bird.speed.bounce(hit.normal) * 0.4
		step = Vector3.ZERO
	bird.node.global_position = from + step
	bird.node.global_basis = (Basis.from_euler(bird.spin * delta) * bird.node.global_basis).orthonormalized()
	if bird.left <= 0.0 or from.y < -8.0:
		bird.mood = Mood.STROLLING
		bird.place = Vector2(bird.home, 0.0)
		bird.goal = bird.place
		bird.node.global_transform = road.place_on(bird.home)

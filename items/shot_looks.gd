class_name ShotLooks
## How everything that comes out of a gun looks and sounds. All in the order of
## Weapon.Shot.

const SOUNDS: Array[AudioStream] = [
	preload("res://sounds/blast.wav"), preload("res://sounds/thwop.wav"), preload("res://sounds/rifle.wav"),
	preload("res://sounds/rocket.wav"), preload("res://sounds/crack.wav"), preload("res://sounds/cannon.wav"),
	preload("res://sounds/throw.wav"), preload("res://sounds/throw.wav"), preload("res://sounds/pop.wav"),
	preload("res://sounds/incoming.wav"), preload("res://sounds/rocket.wav")]
const LOUDNESS: Array[float] = [0.0, 0.0, -7.0, 0.0, 2.0, 5.0, -4.0, -4.0, 1.0, -2.0, -4.0]
const FLASH_SIZE: Array[float] = [0.3, 0.1, 0.34, 0.6, 0.75, 1.7, 0.0, 0.0, 0.8, 0.0, 0.9]
## Its middle is this far past the muzzle, for each meter it is big.
const FLASH_AHEAD := 0.02
const FLASH_SECONDS := 0.05
const PUFF_SECONDS := 0.45
## How long bullets look, and after how many meters they are where they seem to be.
const STREAKS := {Weapon.Shot.BULLET: 1.1, Weapon.Shot.SLUG: 5.0, Weapon.Shot.FLAK: 2.4}
const JOINS_AFTER := 14.0
## Somebody else's flash or bullet right before your eyes would fill the whole
## picture, so they fade out between these distances from the camera.
const GONE_AT := 0.5
const CLEAR_AT := 1.1

static var _meshes := {}


## The part that flies.
static func new_shot(kind: Weapon.Shot) -> Node3D:
	if kind in Weapon.TOSSED:
		return Item.MODELS[Item.Kind.GRENADE if kind == Weapon.Shot.GRENADE else Item.Kind.DYNAMITE].instantiate()
	# What is seen of it is a part of its own, see lead.
	var node := Node3D.new()
	var look := MeshInstance3D.new()
	look.name = "Look"
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.mesh = _mesh(kind)
	if kind in [Weapon.Shot.ROCKET, Weapon.Shot.WRIST]:
		look.add_child(_trail())
	node.add_child(look)
	return node


## Shows a shot coming from the tip of the gun, although it starts closer to the
## body. A streak grows out of the tip and never reaches back behind it.
static func lead(node: Node3D, kind: Weapon.Shot, aside: Vector3, flown: float) -> void:
	var look: Node3D = node.get_node("Look")
	look.position = node.global_basis.inverse() * (aside * (1.0 - smoothstep(0.0, JOINS_AFTER, flown)))
	if kind in STREAKS:
		look.scale.z = clampf(flown / STREAKS[kind], 0.02, 1.0)


## Tracers glow brighter and can be seen from further away.
static func light_up(node: Node3D, kind: Weapon.Shot) -> void:
	if kind in STREAKS or kind == Weapon.Shot.BALL:
		node.get_node("Look").mesh = _mesh("tracer%d" % kind)


## Long things fly with the pointy end first.
static func point(node: Node3D, kind: Weapon.Shot, speed: Vector3) -> void:
	if kind > Weapon.Shot.BALL and kind not in Weapon.TOSSED and speed.length() > 0.1:
		node.global_basis = Basis.looking_at(speed, Vector3.RIGHT if absf(speed.normalized().y) > 0.98 else Vector3.UP)


## A star of light at the muzzle, gone at once.
static func flash(at: Vector3, kind: Weapon.Shot) -> Node3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh = _mesh("flash")
	node.position = at
	node.scale = Vector3.ONE * FLASH_SIZE[kind]
	node.rotation.z = randf() * TAU
	_goes_after(node, FLASH_SECONDS)
	return node


## Dust where a bullet lands.
static func puff(at: Vector3, normal: Vector3) -> Node3D:
	var node := CPUParticles3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.amount = 5
	node.lifetime = PUFF_SECONDS * 0.8
	node.one_shot = true
	node.explosiveness = 1.0
	node.mesh = _mesh("dust")
	node.direction = normal
	node.spread = 35.0
	node.gravity = Vector3.DOWN * 4.0
	node.initial_velocity_min = 1.0
	node.initial_velocity_max = 3.5
	node.position = at
	node.emitting = true
	_goes_after(node, PUFF_SECONDS)
	return node


static func cloud() -> Mesh:
	return _mesh("cloud")


## A dark little cloud, where flak goes off.
static func sky_puff(at: Vector3) -> Node3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh = _mesh("cloud")
	node.position = at
	node.scale = Vector3.ONE * randf_range(0.5, 0.8)
	node.rotation = Vector3(randf(), randf(), randf()) * TAU
	node.ready.connect(func() -> void:
		var grows := node.create_tween()
		grows.tween_property(node, "scale", Vector3.ONE * randf_range(1.5, 2.1), 0.12)
		grows.tween_property(node, "scale", Vector3.ONE * 0.05, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		grows.tween_callback(node.queue_free))
	return node


static func _trail() -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.amount = 26
	node.lifetime = 0.6
	node.mesh = _mesh("dust")
	node.gravity = Vector3.UP
	node.spread = 180.0
	node.initial_velocity_max = 0.7
	node.scale_amount_min = 2.0
	node.scale_amount_max = 4.0
	node.position = Vector3(0, 0, 0.35)
	return node


static func _goes_after(node: Node, seconds: float) -> void:
	node.ready.connect(func() -> void: node.get_tree().create_timer(seconds, false).timeout.connect(node.queue_free))


static func _mesh(what: Variant) -> Mesh:
	if what not in _meshes:
		_meshes[what] = _make(what)
	return _meshes[what]


static func _make(what: Variant) -> Mesh:
	if what is String and what == "flash":
		return _burst()
	if what is String and what == "cloud":
		var lump := SphereMesh.new()
		lump.radial_segments = 8
		lump.rings = 4
		lump.material = StandardMaterial3D.new()
		lump.material.albedo_color = Color(0.16, 0.16, 0.18)
		return lump
	if what is String and what.begins_with("tracer"):
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color(0.5, 2.7, 0.55)
		_fade_up_close(hot)
		var of := int(what.trim_prefix("tracer")) as Weapon.Shot
		return _ball(0.1, 0.2, hot) if of == Weapon.Shot.BALL else _lying(_rod(0.05, 0.05, STREAKS[of], 6, hot), STREAKS[of] / -2.0)
	if what is String:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var blob := SphereMesh.new()
		blob.radial_segments = 6
		blob.rings = 3
		blob.radius = 0.05
		blob.height = blob.radius * 2.0
		glow.albedo_color = Color(0.72, 0.68, 0.58)
		blob.material = glow
		return blob
	var paint := StandardMaterial3D.new()
	match what:
		Weapon.Shot.BALL:
			paint.albedo_color = Color(0.8, 0.95, 0.15)
			return _ball(0.09, 0.18, paint)
		Weapon.Shot.NUTS:
			paint.albedo_color = Color(0.6, 0.62, 0.68)
			return _rod(0.07, 0.07, 0.05, 6, paint)
		Weapon.Shot.ROCKET:
			paint.albedo_color = Color(0.85, 0.2, 0.12)
			return _lying(_rod(0.02, 0.09, 0.62, 10, paint))
		Weapon.Shot.WRIST:
			paint.albedo_color = Color(1.0, 0.62, 0.05)
			paint.emission_enabled = true
			paint.emission = Color(1.0, 0.35, 0.05)
			return _lying(_rod(0.03, 0.12, 0.5, 8, paint))
		Weapon.Shot.SHELL:
			paint.albedo_color = Color(0.95, 0.75, 0.25)
			return _lying(_rod(0.03, 0.13, 0.5, 10, paint))
		Weapon.Shot.BOMB:
			paint.albedo_color = Color(0.2, 0.21, 0.22)
			return _lying(_rod(0.05, 0.2, 0.95, 10, paint))
	# Bullets are too quick to see, so they are streaks.
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.0, 0.55, 0.15) if what == Weapon.Shot.BULLET else Color(1.0, 0.3, 0.15) if what == Weapon.Shot.FLAK else Color(1.0, 0.95, 0.7)
	_fade_up_close(paint)
	var thick := 0.07 if what == Weapon.Shot.FLAK else 0.028
	return _lying(_rod(thick, thick, STREAKS[what], 5, paint), STREAKS[what] / -2.0)


## Spikes of fire around the muzzle and one long one ahead, orange with a hot
## middle. It points along -z.
static func _burst() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Array in [[1.0, Color(2.0, 0.75, 0.12)], [0.55, Color(2.4, 2.1, 1.2)]]:
		_spike(tool, Vector3.FORWARD * 1.35 * layer[0], 0.2 * layer[0], layer[1])
		for i in 7:
			var around := Vector3.UP.rotated(Vector3.FORWARD, TAU * i / 7.0)
			var length := 0.62 if i % 2 else 0.85
			_spike(tool, (around + Vector3.FORWARD * 0.55).normalized() * length * layer[0], 0.13 * layer[0], layer[1])
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.albedo_color = Color(2.4, 2.4, 2.4)
	_fade_up_close(glow)
	tool.set_material(glow)
	return tool.commit()


static func _fade_up_close(paint: StandardMaterial3D) -> void:
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	paint.distance_fade_min_distance = GONE_AT
	paint.distance_fade_max_distance = CLEAR_AT


static func _spike(tool: SurfaceTool, tip: Vector3, wide: float, color: Color) -> void:
	var across := tip.cross(Vector3.RIGHT if absf(tip.normalized().x) < 0.9 else Vector3.UP).normalized() * wide
	var middle := tip * 0.22
	for i in 4:
		var a := across.rotated(tip.normalized(), TAU * i / 4.0)
		var b := across.rotated(tip.normalized(), TAU * (i + 1) / 4.0)
		for corners: Array in [[middle + a, middle + b, tip], [middle + a, middle + b, Vector3.ZERO]]:
			for corner: Vector3 in corners:
				tool.set_color(Color(color.r, color.g, color.b) / 2.4)
				tool.add_vertex(corner)


static func _ball(radius: float, height: float, paint: Material) -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = height
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = paint
	return ball


static func _rod(top: float, bottom: float, height: float, sides: int, paint: Material) -> Mesh:
	var rod := CylinderMesh.new()
	rod.top_radius = top
	rod.bottom_radius = bottom
	rod.height = height
	rod.radial_segments = sides
	rod.rings = 0
	rod.material = paint
	return rod


## Cylinders stand up. These point forward.
static func _lying(rod: Mesh, ahead := 0.0) -> Mesh:
	var tool := SurfaceTool.new()
	tool.append_from(rod, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.FORWARD * ahead))
	var mesh := tool.commit()
	mesh.surface_set_material(0, rod.surface_get_material(0))
	return mesh

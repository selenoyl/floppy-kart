class_name Podium
extends Node3D
## The end of a Grand Prix: the best three up on their blocks, a trophy for the
## winner, and more confetti than anyone has to clean up.

signal closed

const SECONDS := 16.0
const HEIGHTS: Array[float] = [1.3, 0.85, 0.5]
const SIDES: Array[float] = [0.0, 1.55, -1.55]
const BLOCK := 1.45
const COLORS: Array[Color] = [Color(1.0, 0.74, 0.2), Color(0.72, 0.76, 0.82), Color(0.78, 0.45, 0.24)]
const CONFETTI: Array[Color] = [Color(0.98, 0.78, 0.1), Color(0.9, 0.3, 0.25), Color(0.3, 0.6, 0.95), Color(0.35, 0.8, 0.4), Color(0.95, 0.5, 0.75)]

var cup: Cup
var me := 1
## Online it doesn't wait for ever.
var closes_by_itself := false

var _dummies: Array[Dummy] = []
var _camera := Camera3D.new()
var _age := 0.0
var _until_hop := 0.6


func _ready() -> void:
	_build_stage()
	for i in mini(3, cup.standings.size()):
		_add_winner(i)
	var trophy := Trophy.new()
	trophy.position = Vector3(0, 0.0, -1.35)
	add_child(trophy)
	for side: float in [-3.4, 3.4]:
		add_child(_new_confetti(side))
	add_child(_camera)
	_camera.fov = 46.0
	_camera.make_current()
	_aim(0.0)
	var cheer := AudioStreamPlayer.new()
	cheer.stream = preload("res://sounds/finish.wav")
	add_child(cheer)
	cheer.play()
	_build_words()


func _build_stage() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.09, 0.1, 0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.75, 1.0)
	world.environment.ambient_light_energy = 0.5
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 25.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-3, 6, -6), Vector3.ZERO)
	_add_block(Vector3(40, 1, 40), Vector3(0, -0.5, 0), Color(0.2, 0.22, 0.36))
	# Stripes behind them, like a curtain.
	for i in 17:
		_add_block(Vector3(1.2, 9, 0.3), Vector3((i - 8) * 1.2, 4.5, 4.0), Color(0.62, 0.13, 0.15) if i % 2 else Color(0.78, 0.2, 0.18))
	for i in 3:
		_add_block(Vector3(BLOCK, HEIGHTS[i], 1.5), Vector3(SIDES[i], HEIGHTS[i] / 2.0, 0), COLORS[i].darkened(0.15))
		var number := Label3D.new()
		number.text = str(i + 1)
		number.font = preload("res://menu/fonts/lilita_one.woff2")
		number.font_size = 96
		number.pixel_size = 0.0035
		number.outline_size = 0
		number.modulate = LevelSelect.DARK
		number.rotation.y = PI
		number.position = Vector3(SIDES[i], HEIGHTS[i] - 0.25, -0.76)
		add_child(number)


func _add_block(size: Vector3, at: Vector3, color: Color) -> void:
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	(mesh.mesh as BoxMesh).size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	mesh.material_override = paint
	block.position = at
	block.add_child(shape)
	block.add_child(mesh)
	add_child(block)


func _add_winner(i: int) -> void:
	var entry := cup.standings[i]
	var dummy: Dummy = WorldSync.DUMMY.instantiate()
	dummy.paint = WorldSync.PAINTS[entry.slot]
	dummy.look = entry.look
	dummy.position = Vector3(SIDES[i], HEIGHTS[i] + 0.05, 0)
	add_child(dummy)
	dummy.place_at(Vector3(SIDES[i], HEIGHTS[i] + 0.05, 0), 0.0)
	_dummies.append(dummy)
	var plate := Label3D.new()
	plate.text = StandingsPage.name_of(entry, me)
	plate.font = preload("res://menu/fonts/lilita_one.woff2")
	plate.font_size = 64
	plate.pixel_size = 0.004
	plate.outline_size = 20
	plate.outline_modulate = LevelSelect.DARK
	plate.modulate = COLORS[i].lightened(0.3)
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = true
	plate.position = Vector3(SIDES[i], HEIGHTS[i] + 2.15, 0)
	add_child(plate)


func _new_confetti(side: float) -> CPUParticles3D:
	var confetti := CPUParticles3D.new()
	var paper := QuadMesh.new()
	paper.size = Vector2(0.09, 0.06)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material = paint
	confetti.mesh = paper
	confetti.amount = 130
	confetti.lifetime = 4.0
	confetti.explosiveness = 0.35
	confetti.position = Vector3(side, 0.1, -0.8)
	confetti.direction = Vector3(-signf(side) * 0.35, 1.0, 0.0)
	confetti.spread = 22.0
	confetti.initial_velocity_min = 5.0
	confetti.initial_velocity_max = 9.5
	confetti.gravity = Vector3(0, -4.0, 0)
	confetti.damping_min = 0.6
	confetti.damping_max = 1.6
	confetti.particle_flag_rotate_y = true
	confetti.angle_max = 360.0
	confetti.angular_velocity_min = -400.0
	confetti.angular_velocity_max = 400.0
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = range(CONFETTI.size()).map(func(i: int) -> float: return i / float(CONFETTI.size()))
	colors.colors = CONFETTI
	confetti.color_initial_ramp = colors
	return confetti


func _build_words() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var screen := Control.new()
	screen.theme = preload("res://menu/theme.tres")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	var title := Label.new()
	StandingsPage.write(title, 60, StandingsPage.GOLD)
	var place := cup.place_of(me)
	title.text = "You win the Grand Prix!" if place == 1 else "%s wins the Grand Prix!" % StandingsPage.name_of(cup.standings[0], me)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 26.0
	screen.add_child(title)
	if place > 3:
		var mine := Label.new()
		StandingsPage.write(mine, 28, LevelSelect.CREAM)
		mine.text = "You finished %dth" % place
		mine.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		mine.offset_top = 100.0
		screen.add_child(mine)
	var button := Button.new()
	button.text = "Break Room"
	button.custom_minimum_size.x = 220.0
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_to_group(Gamepad.BACK)
	screen.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)
	button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	button.pressed.connect(closed.emit)
	button.grab_focus()


func _aim(seconds: float) -> void:
	var nearer := 1.0 - exp(-seconds * 0.7)
	var angle := sin(seconds * 0.35) * 0.22
	_camera.look_at_from_position(Vector3(sin(angle), 0.0, -cos(angle)) * lerpf(10.5, 7.2, nearer) + Vector3.UP * lerpf(3.4, 2.3, nearer), Vector3(0, 1.7, 0))


func _process(delta: float) -> void:
	var before := _age
	_age += delta
	_aim(_age)
	if closes_by_itself and before < SECONDS and _age >= SECONDS:
		closed.emit()


## The winner can't stand still, but nobody leaves their block.
func _physics_process(delta: float) -> void:
	for i in _dummies.size():
		_dummies[i].global_position.x = SIDES[i]
		_dummies[i].global_position.z = 0.0
	_until_hop -= delta
	if _until_hop <= 0.0 and _dummies:
		_until_hop = randf_range(0.7, 1.3)
		(_dummies[0] if randf() < 0.7 else _dummies.pick_random()).jump()

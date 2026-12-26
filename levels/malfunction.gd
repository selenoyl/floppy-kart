class_name Malfunction
extends CanvasLayer
## Something in the building breaks for a while, for everyone at once. What it
## is depends on the level.

enum Kind { GRAVITY, FLOOR, BALLS, STAMPEDE, OWN }

const SECONDS := 9.0
const NAMES: Array[String] = ["Gravity offline", "Floor test running", "Ball machine overflowing", "Chicken stampede"]
## The name and the red light don't need to stay for a long one.
const SHOWN_SECONDS := 7.0
const SECONDS_BETWEEN_SIRENS := 14.0
const LOW_GRAVITY := 4.0
const SECONDS_BETWEEN_THUMPS := 1.5
const THUMP := 7.0
const NODE := "Malfunction"
const RED := Color(1.0, 0.12, 0.08)

var _level: Level
var _kind: Kind
var _seconds := SECONDS
var _time := 0.0
var _until_thump := 0.6
var _space: RID
var _gravity := 0.0

var _shade := ColorRect.new()
var _siren := AudioStreamPlayer.new()
var _label := Label.new()
var _until_siren := SECONDS_BETWEEN_SIRENS


static func is_on(level: Level) -> bool:
	return level.has_node(NODE)


static func start(level: Level) -> void:
	if is_on(level):
		return
	var malfunction := Malfunction.new()
	malfunction.name = NODE
	malfunction._level = level
	malfunction._kind = level.malfunction_kind()
	level.add_child(malfunction)


static func stop(level: Level) -> void:
	if is_on(level):
		level.get_node(NODE).free()


func _ready() -> void:
	_space = _level.get_world_3d().space
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	var label := _label
	label.text = _level.malfunction_name() if _kind == Kind.OWN else NAMES[_kind]
	label.theme = preload("res://menu/theme.tres")
	label.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_constant_override("outline_size", 14)
	label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.25))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 104.0
	add_child(label)
	_siren.stream = preload("res://sounds/siren.wav")
	_siren.volume_db = -14.0
	add_child(_siren)
	_siren.play()
	if _kind == Kind.BALLS:
		var rain := BallRain.new()
		rain.level = _level
		add_child(rain)
	if _kind == Kind.STAMPEDE:
		var stampede := Stampede.new()
		stampede.level = _level
		stampede.seconds = SECONDS
		add_child(stampede)
	if _kind == Kind.OWN:
		_seconds = _level.malfunction_seconds()
		_level.begin_malfunction(self)
	if _kind == Kind.GRAVITY:
		_gravity = PhysicsServer3D.area_get_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY)
		PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, LOW_GRAVITY)


## Also when the level closes in the middle of it.
func _exit_tree() -> void:
	if _kind == Kind.GRAVITY:
		PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, _gravity)


func _process(_delta: float) -> void:
	var shown := minf(_seconds, SHOWN_SECONDS if _seconds > SECONDS else INF)
	var fade := clampf((shown - _time) * 2.0, 0.0, 1.0)
	_label.modulate.a = fade
	_shade.color = Color(RED, 0.13 * fade * (0.5 + 0.5 * sin(_time * 7.0)))


func _physics_process(delta: float) -> void:
	_time += delta
	if _time > _seconds:
		queue_free()
		return
	_until_siren -= delta
	if _until_siren < 0.0 and _seconds - _time > 5.0:
		_until_siren = SECONDS_BETWEEN_SIRENS
		_siren.volume_db = -20.0
		_siren.play()
	if _kind == Kind.FLOOR:
		_until_thump -= delta
		if _until_thump <= 0.0:
			_until_thump = SECONDS_BETWEEN_THUMPS
			_thump()


## Everything on the floor jumps. Every PC moves what it runs itself.
func _thump() -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = preload("res://sounds/thud.wav")
	sound.volume_db = -4.0
	add_child(sound)
	sound.play()
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if not kart.is_puppet and kart.is_on_ground():
			kart.shift(Vector3.ZERO, Quaternion.IDENTITY, Vector3.UP * THUMP * randf_range(0.8, 1.1))
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.state == Dummy.State.ON_FOOT and not dummy.is_puppet and dummy.is_on_floor():
			dummy.velocity.y = THUMP
	if _level.items.is_host:
		for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
			prop.sleeping = false
			prop.linear_velocity += Vector3.UP * THUMP * randf_range(0.6, 1.1)

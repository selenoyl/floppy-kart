class_name Slots
extends Node3D
## The slot machines in the corner of the Break Room. The host rolls, and
## everyone sees the same reels turn. Punching one can shake a few coins out,
## but mostly it just sulks.

## For each machine. Seen from the room they go up from left to right.
const PRICES: Array[int] = [30, 40, 50, 20, 15, 10]
enum Kind { NUT, CAN, TIRE, CHICKEN, HEAD }
## Down each reel, as on breakroom/reel.png.
const FACES: Array[Kind] = [Kind.NUT, Kind.CAN, Kind.TIRE, Kind.NUT, Kind.CHICKEN, Kind.CAN, Kind.NUT, Kind.HEAD, Kind.TIRE, Kind.CHICKEN]
## How often each comes up, out of 20.
const CHANCES: Array[int] = [6, 5, 4, 3, 2]
## For three of them, as many times the price. Painted on by tools/make_slots.py.
const PAYS: Array[int] = [5, 10, 20, 40, 100]
## For the first two alike, whatever they are.
const PAIR_PAYS := 1

const DRUM := 0.24
const DRUM_WIDE := 0.19
const DRUMS_AT := Vector3(0, 1.2, 0.02)
const FIRST_STOP := 1.1
const BETWEEN_STOPS := 0.55
const TURNS := 3
const PULL_SECONDS := 0.55
const PUNCH_REACH := 1.25
const SHAKES_LOOSE := 0.12
const MOST_SHAKEN := 25
const TILT_SECONDS := 6.0
## Seconds a win stays on the display.
const SHOW_SECONDS := 4.0
const SEEN_FROM := 9.0

class Machine:
	var price := 0
	var node: Node3D
	var page: SlotPage
	var drums: Array[MeshInstance3D] = []
	var lever: Node3D
	var display: Label3D
	var lamp: MeshInstance3D
	var coins: CPUParticles3D
	var sound: AudioStreamPlayer3D
	## Which of FACES is in front, or will be.
	var stops: Array[int] = [7, 7, 7]
	var before: Array[int] = [7, 7, 7]
	var who := 0
	var prize := 0
	## Since the lever was pulled. Past the end they stand still.
	var age := 100.0
	var stopped := 3
	var tilt := 0.0
	var shown := 0.0

	func is_busy() -> bool:
		return age < FIRST_STOP + BETWEEN_STOPS * 2.0 + 0.15

var machines: Array[Machine] = []
var _was_swinging := {}
## Paid for but not yet given an answer, and won but not yet handed over.
var _paid := 0
var _due := 0

@onready var _level: BreakRoom = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for node: Node3D in get_children():
		parts.append(node.get_node("Lever"))
		parts.append(node.get_node("Lamp"))
	return parts


func _ready() -> void:
	var drum := _new_drum()
	for node: Node3D in get_children():
		var machine := Machine.new()
		machine.node = node
		machine.price = PRICES[machines.size()]
		machine.lever = node.get_node("Lever")
		machine.lamp = node.get_node("Lamp")
		machine.display = node.get_node("Display")
		for i in 3:
			var view := MeshInstance3D.new()
			view.mesh = drum
			view.position = DRUMS_AT + Vector3((i - 1) * (DRUM_WIDE + 0.03), 0, 0)
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.visibility_range_end = SEEN_FROM * 2.0
			node.add_child(view)
			machine.drums.append(view)
			machine.stops[i] = randi() % FACES.size()
			view.rotation.x = _angle_of(machine.stops[i])
		machine.coins = _new_shower()
		node.add_child(machine.coins)
		machine.sound = AudioStreamPlayer3D.new()
		machine.sound.unit_size = 4.0
		machine.sound.max_distance = 16.0
		machine.sound.max_polyphony = 4
		machine.sound.position = DRUMS_AT
		node.add_child(machine.sound)
		machine.page = SlotPage.new(self, machines.size())
		machine.page.place = node.get_node("Mat")
		machines.append(machine)
	if _level.is_show:
		set_physics_process(false)


## What three faces pay.
static func pays(stops: Array[int], price: int) -> int:
	var kinds := stops.map(func(stop: int) -> Kind: return FACES[stop])
	if kinds[0] != kinds[1]:
		return 0
	return price * (PAYS[kinds[0]] if kinds[1] == kinds[2] else PAIR_PAYS)


static func roll() -> Array[int]:
	var stops: Array[int] = []
	for i in 3:
		var left := randi() % 20
		var kind := 0
		while left >= CHANCES[kind]:
			left -= CHANCES[kind]
			kind += 1
		var faces: Array[int] = []
		for face in FACES.size():
			if FACES[face] == kind:
				faces.append(face)
		stops.append(faces.pick_random())
	return stops

#region Playing

## My player pulls the lever.
func pull(which: int) -> void:
	var machine := machines[which]
	if machine.is_busy() or machine.tilt > 0.0 or _paid > 0 or not Wallet.spend(machine.price):
		return
	_paid = machine.price
	_level.coins.changed.emit(-machine.price)
	if multiplayer.is_server():
		_take_pull(which, multiplayer.get_unique_id())
	else:
		_ask.rpc_id(1, which)


@rpc("any_peer", "reliable")
func _ask(which: int) -> void:
	var who := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and _level.sync and who in _level.sync.players and which >= 0 and which < machines.size():
		_take_pull(which, who)


func _take_pull(which: int, who: int) -> void:
	var machine := machines[which]
	if machine.is_busy() or machine.tilt > 0.0:
		if who == multiplayer.get_unique_id():
			_refuse()
		else:
			_refuse.rpc_id(who)
		return
	_tell(_spin, [which, who, roll()])


## Someone else was first.
@rpc("authority", "reliable")
func _refuse() -> void:
	Wallet.add(_paid)
	_level.coins.changed.emit(_paid)
	_paid = 0


func _tell(what: Callable, about: Array) -> void:
	what.callv(about)
	if _level.sync:
		for id: int in _level.sync.people():
			if id != 1:
				rpc_id.callv([id, what.get_method()] + about)


@rpc("authority", "reliable")
func _spin(which: int, who: int, stops: Array) -> void:
	var machine := machines[which]
	machine.before = machine.stops
	machine.stops = []
	machine.stops.assign(stops)
	machine.who = who
	machine.prize = pays(machine.stops, machine.price)
	machine.age = 0.0
	machine.stopped = 0
	machine.shown = 0.0
	machine.display.text = ""
	_play(machine, preload("res://sounds/grab.wav"), 0.8)
	if who == multiplayer.get_unique_id():
		_paid = 0
		_due = machine.prize
		Feats.add("pulls")


func _finish(machine: Machine) -> void:
	var is_mine := machine.who == multiplayer.get_unique_id()
	if machine.prize > 0:
		machine.shown = SHOW_SECONDS
		machine.display.text = "+%d" % machine.prize
		machine.coins.amount = clampi(machine.prize >> 2, 4, 90)
		machine.coins.restart()
		var is_big := machine.prize >= PAYS[Kind.TIRE] * machine.price
		_play(machine, preload("res://sounds/finish.wav") if is_big else preload("res://sounds/coin.wav"), 1.0)
	if is_mine and _due > 0:
		_level.coins.win(_due)
		if _due == PAYS[Kind.HEAD] * machine.price:
			Feats.add("jackpots")
		_due = 0
	machine.page.refresh()


## A race starts in the middle of it.
func _exit_tree() -> void:
	Wallet.add(_paid + _due)
	_paid = 0
	_due = 0

#endregion
#region Punching

func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var is_swinging := dummy.fists.mode == Fists.Mode.SWINGING
		if is_swinging and not _was_swinging.get(dummy, false):
			for i in machines.size():
				var gap := (machines[i].node.global_position - dummy.global_position).slide(Vector3.UP)
				if gap.length() < PUNCH_REACH and gap.normalized().dot(-dummy.global_basis.z) > 0.7:
					_punch(i, dummy)
					break
		_was_swinging[dummy] = is_swinging


func _punch(which: int, by: Dummy) -> void:
	_level.items.happen(Items.Event.CLANG, machines[which].node.to_global(Vector3(0, 1.5, 0.35)))
	if machines[which].tilt > 0.0 or machines[which].is_busy():
		return
	var shaken := randi_range(5, MOST_SHAKEN) if randf() < SHAKES_LOOSE else 0
	_tell(_rattle, [which, shaken])
	if shaken > 0:
		_level.coins.reward(by, shaken)
		if _level.feats:
			_level.feats.credit(by, "shaken")


@rpc("authority", "reliable")
func _rattle(which: int, shaken: int) -> void:
	var machine := machines[which]
	if shaken > 0:
		machine.shown = SHOW_SECONDS
		machine.display.text = "+%d" % shaken
		machine.coins.amount = shaken
		machine.coins.restart()
	else:
		machine.tilt = TILT_SECONDS
		machine.display.text = "TILT"
	machine.page.refresh()

#endregion
#region Looks

static func _angle_of(stop: int) -> float:
	return -stop * TAU / FACES.size()


func _process(delta: float) -> void:
	for machine in machines:
		var was_busy := machine.stopped < 3
		machine.age += delta
		if was_busy:
			_turn(machine)
		var pulled := sin(clampf(machine.age / PULL_SECONDS, 0.0, 1.0) * PI)
		machine.lever.rotation.x = pulled * 1.3
		if machine.tilt > 0.0:
			machine.tilt -= delta
			machine.lamp.visible = fmod(machine.tilt, 0.5) > 0.25
			if machine.tilt <= 0.0:
				_rest(machine)
		elif machine.shown > 0.0:
			machine.shown -= delta
			machine.lamp.visible = fmod(machine.shown, 0.3) > 0.15
			if machine.shown <= 0.0:
				_rest(machine)
		else:
			machine.lamp.visible = true


func _rest(machine: Machine) -> void:
	machine.lamp.visible = true
	if not machine.is_busy():
		machine.display.text = "%d COINS" % machine.price
	machine.page.refresh()


## The reels stop one after another, each a little past its place and back.
func _turn(machine: Machine) -> void:
	for i in range(machine.stopped, 3):
		var stops_at := FIRST_STOP + BETWEEN_STOPS * i
		var share := clampf(machine.age / stops_at, 0.0, 1.0)
		var from := _angle_of(machine.before[i])
		var to := _angle_of(machine.stops[i]) + (TURNS + i * 2) * TAU
		var eased := 1.0 - pow(1.0 - share, 1.6)
		machine.drums[i].rotation.x = lerpf(from, to + 0.12 * sin(share * PI * 0.5) * (1.0 - smoothstep(0.93, 1.0, share)), eased)
		if share >= 1.0:
			machine.drums[i].rotation.x = _angle_of(machine.stops[i])
			machine.stopped = i + 1
			_play(machine, preload("res://sounds/click.wav"), 0.8 + 0.15 * i)
	if machine.stopped == 3:
		_finish(machine)
		if machine.prize == 0:
			_rest(machine)


func _play(machine: Machine, sound: AudioStream, pitch: float) -> void:
	if _level.is_show:
		return
	machine.sound.stream = sound
	machine.sound.pitch_scale = pitch
	machine.sound.play()


## Lies along x, with the first face in front and the next ones below it.
func _new_drum() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := FACES.size() * 3
	for i in steps + 1:
		var share := float(i) / steps
		var angle := TAU * (0.5 / FACES.size() - share)
		var out := Vector3(0, sin(angle), cos(angle))
		for side: int in [0, 1]:
			tool.set_normal(out)
			tool.set_uv(Vector2(side, share))
			tool.add_vertex(out * DRUM + Vector3((side - 0.5) * DRUM_WIDE, 0, 0))
	for i in steps:
		for corner: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(i * 2 + corner)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://breakroom/reel.png")
	paint.roughness = 0.6
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.35
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tool.set_material(paint)
	return tool.commit()


## Coins pouring out of the tray. Only for show, the player already has them.
func _new_shower() -> CPUParticles3D:
	var shower := CPUParticles3D.new()
	var coin := CylinderMesh.new()
	coin.top_radius = 0.05
	coin.bottom_radius = 0.05
	coin.height = 0.014
	coin.radial_segments = 12
	coin.rings = 0
	coin.material = StandardMaterial3D.new()
	coin.material.albedo_color = Color(1.0, 0.76, 0.2)
	coin.material.metallic = 0.4
	coin.material.roughness = 0.35
	shower.mesh = coin
	shower.emitting = false
	shower.one_shot = true
	shower.lifetime = 1.4
	shower.explosiveness = 0.35
	shower.position = Vector3(0, 0.72, 0.4)
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shower.emission_box_extents = Vector3(0.22, 0.02, 0.02)
	shower.direction = Vector3(0, 0.8, 1)
	shower.spread = 35.0
	shower.initial_velocity_min = 1.0
	shower.initial_velocity_max = 2.6
	shower.gravity = Vector3(0, -9.0, 0)
	shower.angle_max = 360.0
	shower.angular_velocity_max = 500.0
	return shower

#endregion

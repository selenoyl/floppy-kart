class_name FortWorks
extends Node3D
## Everything at the fort that moves: the boards on the gates, the oil in the
## tank, the sentries on the corners and the press in the south lane. Shows what
## HordeMatch says. The host also lets the sentries shoot and the press drop.

const HIGH := 1.12
const PLATE := Vector3(9.8, 0.9, 4.0)
## Its bottom, when it hangs there. Everyone fits under it.
const HANGS := 5.0
const DROPS_IN := 0.16
const STAYS := 0.9
const RISES_IN := 3.0
const BEAM := 7.1
const SENTRY_SIGHT := 27.0
const SENTRY_RELOAD := 0.65
## For each level of the upgrade.
const SENTRY_FASTER := 0.17
const SENTRY_HARDER := 0.2
const SENTRY_FURTHER := 3.0
## Or the plates along the edge would be in the way.
const SENTRY_HIGH := 1.75
const OIL := Color(0.85, 0.44, 0.05)

var battle: HordeBattle

var _boards: Array = []
var _shapes: Array[CollisionShape3D] = []
var _was_boards: Array[float] = [0.0, 0.0, 0.0]
var _oil := MeshInstance3D.new()
var _level := 1.0
var _bubbles := CPUParticles3D.new()
var _plate := Node3D.new()
var _pistons: Array[MeshInstance3D] = []
var _lever := Node3D.new()
## Seconds since the press was let go, or INF while it hangs there.
var _dropped := INF
var _dropped_by: Dummy
var _has_hit := true
var _guns: Array[Node3D] = []
var _reloads: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _targets: Array = [null, null, null, null]
var _until_look := 0.0
var _slam := AudioStreamPlayer3D.new()
## Boards that were knocked off: node, speed, turn and seconds.
var _flying: Array = []


func _ready() -> void:
	name = "Works"
	for which in battle.shell.gates.size():
		_build_gate(which)
	_build_tank()
	_build_press()
	for spot in FortShell.SENTRY_SPOTS:
		_build_sentry(spot)
	_slam.unit_size = 18.0
	_slam.max_distance = 140.0
	_slam.position = FortShell.CRUSHER
	add_child(_slam)


func _paint(color: Color, rough := 0.7) -> StandardMaterial3D:
	return battle.shell._paint(color, rough)


func _piece(mesh: Mesh, place: Transform3D, paint: Material, to: Node3D = self) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.transform = place
	shown.material_override = paint
	to.add_child(shown)
	return shown


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _rod(radius: float, tall: float, sides := 12, top := -1.0) -> CylinderMesh:
	var rod := CylinderMesh.new()
	rod.bottom_radius = radius
	rod.top_radius = radius if top < 0.0 else top
	rod.height = tall
	rod.radial_segments = sides
	rod.rings = 1
	return rod


func _build_gate(which: int) -> void:
	var gate: FortShell.Gate = battle.shell.gates[which]
	var here := Transform3D(Basis(Vector3.UP, atan2(gate.out.x, gate.out.y)), gate.at)
	var wood: Material = battle.shell._wood(FortShell.DARK_WOOD)
	for side: float in [-1.0, 1.0]:
		_piece(_box(Vector3(0.2, 1.5, 0.2)), here.translated_local(Vector3(side * (gate.half - 0.1), 0.75, 0)), wood)
	var rows := int(FortShell.BOARDS[which]) / 2
	var luck := RandomNumberGenerator.new()
	luck.seed = which + 5
	var planks: Array[MeshInstance3D] = []
	for i in int(FortShell.BOARDS[which]):
		var back := -1.0 if i % 2 else 1.0
		var tall := HIGH / rows - 0.03
		var place := here.translated_local(Vector3(luck.randf_range(-0.05, 0.05), (i / 2 + 0.5) * HIGH / rows, back * 0.14)) * Transform3D(Basis(Vector3.BACK, luck.randf_range(-0.007, 0.007)))
		var plank := _piece(_box(Vector3(gate.half * 2.0 - 0.06, tall, 0.07)), place, battle.shell._wood([FortShell.WOOD, FortShell.WOOD.darkened(0.15), FortShell.WOOD.lightened(0.08)][luck.randi() % 3], 7.0))
		planks.append(plank)
	# The ones at the bottom go last.
	_boards.append(planks)
	var body := StaticBody3D.new()
	var holder := CollisionShape3D.new()
	holder.shape = BoxShape3D.new()
	holder.shape.size = Vector3(gate.half * 2.0, HIGH, 0.4)
	holder.position.y = HIGH / 2.0
	body.transform = here
	body.add_child(holder)
	add_child(body)
	_shapes.append(holder)


func _build_tank() -> void:
	var inside := _rod(FortShell.GLASS.x - 0.05, 1.0, 24)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = OIL
	paint.roughness = 0.25
	paint.emission_enabled = true
	paint.emission = OIL
	paint.emission_energy_multiplier = 0.35
	_oil = _piece(inside, Transform3D.IDENTITY, paint)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.9, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shown := _piece(_rod(FortShell.GLASS.x, FortShell.GLASS.y + 0.04, 24), Transform3D(Basis.IDENTITY, FortShell.TANK + Vector3.UP * (FortShell.GLASS_FROM + FortShell.GLASS.y / 2.0)), glass)
	shown.mesh.cap_top = false
	shown.mesh.cap_bottom = false
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It leaks when someone hits it.
	_bubbles.emitting = false
	_bubbles.one_shot = true
	_bubbles.amount = 14
	_bubbles.lifetime = 0.6
	_bubbles.explosiveness = 0.7
	var drop := SphereMesh.new()
	drop.radius = 0.06
	drop.height = 0.12
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = paint
	_bubbles.mesh = drop
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_bubbles.emission_ring_axis = Vector3.UP
	_bubbles.emission_ring_radius = 1.75
	_bubbles.emission_ring_inner_radius = 1.6
	_bubbles.emission_ring_height = 0.4
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 60.0
	_bubbles.gravity = Vector3.DOWN * 12.0
	_bubbles.initial_velocity_min = 2.0
	_bubbles.initial_velocity_max = 4.5
	_bubbles.position = FortShell.TANK + Vector3.UP * 1.1
	add_child(_bubbles)


func _build_press() -> void:
	add_child(_plate)
	_piece(_box(PLATE), Transform3D(Basis.IDENTITY, Vector3.UP * PLATE.y / 2.0), _paint(FortShell.STEEL), _plate)
	for i in 7:
		for side: float in [-1.0, 1.0]:
			_piece(_box(Vector3(0.7, PLATE.y * 0.6, 0.04)), Transform3D(Basis(Vector3.BACK, 0.0), Vector3(-4.2 + i * 1.4, PLATE.y / 2.0, side * (PLATE.z / 2.0 + 0.015))), _paint(FortShell.HAZARD), _plate)
	for side: float in [-1.0, 1.0]:
		_pistons.append(_piece(_rod(0.24, 1.0, 12), Transform3D.IDENTITY, _paint(Color(0.66, 0.67, 0.7), 0.35)))
	add_child(_lever)
	_lever.position = FortShell.LEVER + Vector3.UP * 0.92
	_piece(_rod(0.045, 0.8, 8), Transform3D(Basis.IDENTITY, Vector3.UP * 0.4), _paint(Color(0.7, 0.7, 0.72), 0.4), _lever)
	var knob := SphereMesh.new()
	knob.radius = 0.11
	knob.height = 0.22
	knob.radial_segments = 10
	knob.rings = 5
	_piece(knob, Transform3D(Basis.IDENTITY, Vector3.UP * 0.82), _paint(Color(0.85, 0.12, 0.08), 0.4), _lever)


func _build_sentry(at: Vector3) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.hide()
	add_child(stand)
	_piece(_rod(0.07, SENTRY_HIGH - 0.2, 10), Transform3D(Basis.IDENTITY, Vector3.UP * (SENTRY_HIGH / 2.0 + 0.0)), _paint(FortShell.STEEL), stand)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0)
		_piece(_box(Vector3(0.07, 0.72, 0.07)), Transform3D(turn * Basis(Vector3.RIGHT, 0.62), turn * Vector3(0, 0.34, 0.22)), _paint(FortShell.STEEL), stand)
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = SENTRY_HIGH
	stand.add_child(head)
	_piece(_box(Vector3(0.3, 0.16, 0.34)), Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0.05)), _paint(FortShell.HAZARD), head)
	var gun: Node3D = Item.MODELS[Item.Kind.TENNIS].instantiate()
	gun.scale = Vector3.ONE * 1.35
	gun.position.y = 0.16
	head.add_child(gun)
	_guns.append(stand)


## For the loading screen to draw: what isn't there from the start.
func hidden_looks() -> Array[Node3D]:
	return [_guns[0].duplicate()]


func _physics_process(delta: float) -> void:
	var fight := battle.fight
	_dropped += delta
	_until_look -= delta
	var looks := _until_look <= 0.0
	if looks:
		_until_look = 0.3
	for i in _guns.size():
		_guns[i].visible = fight.sentries[i]
		if fight.sentries[i]:
			_run_sentry(i, delta, looks)
	if multiplayer.is_server() and not _has_hit and _dropped >= DROPS_IN:
		_has_hit = true
		_crush()


func _process(delta: float) -> void:
	var fight := battle.fight
	for which in _boards.size():
		var left := ceili(fight.boards[which])
		if fight.boards[which] < _was_boards[which] - 0.01 and ceili(_was_boards[which]) > left:
			for i in range(left, ceili(_was_boards[which])):
				_knock_off(_boards[which][i], battle.shell.gates[which])
		_was_boards[which] = fight.boards[which]
		for i in _boards[which].size():
			_boards[which][i].visible = i < left
		_shapes[which].disabled = left == 0
		# No higher than what is left, to shoot and look over. Two boards make a row.
		var high := HIGH * ceilf(left / 2.0) * 2.0 / FortShell.BOARDS[which]
		if left > 0 and not is_equal_approx(_shapes[which].shape.size.y, high):
			_shapes[which].shape.size.y = high
			_shapes[which].position.y = high / 2.0
	for plank: Array in _flying.duplicate():
		plank[3] -= delta
		if plank[3] <= 0.0:
			plank[0].queue_free()
			_flying.erase(plank)
			continue
		plank[1].y -= 16.0 * delta
		plank[0].position += plank[1] * delta
		if plank[0].position.y < 0.08:
			plank[0].position.y = 0.08
			plank[1] = Vector3.ZERO
			continue
		plank[0].rotate(plank[2], delta * 5.0)
	var price := "CLOSED" if fight.stage == HordeMatch.Stage.FIGHT and fight.is_on() else "%d SCRAP" % fight.oil_price() if fight.oil_price() > 0 else "FULL"
	if not battle.shell.oil_sign.text.ends_with("\n" + price):
		battle.shell.oil_sign.text = "FILL HER UP\n" + price
	_say(battle.shell.spare_sign, "SPARE BODY\n%d SCRAP" % fight.spare_price())
	for which in Bunker.STATIONS.size():
		var next := fight.perk_price(battle.player, which)
		_say(battle.shell.bunker.prices[which], "%d SCRAP" % next if next else "SOLD OUT")
		_say(battle.shell.bunker.levels[which], "%d / %d" % [fight.perk_of(battle.player, which), Arsenal.MOST])
	var goal := clampf(fight.oil / 100.0, 0.0, 1.0)
	if goal < _level - 0.002 and not _bubbles.emitting and goal > 0.0:
		_bubbles.restart()
	_level = move_toward(_level, goal, delta * 0.25)
	var high := maxf(FortShell.GLASS.y * _level, 0.01)
	_oil.transform = Transform3D(Basis.from_scale(Vector3(1.0, high, 1.0)), FortShell.TANK + Vector3.UP * (FortShell.GLASS_FROM + high / 2.0))
	_oil.visible = _level > 0.004
	var bottom := HANGS
	if _dropped < DROPS_IN:
		bottom = HANGS * (1.0 - pow(_dropped / DROPS_IN, 2.0))
	elif _dropped < DROPS_IN + STAYS:
		bottom = 0.02
	elif _dropped < DROPS_IN + STAYS + RISES_IN:
		bottom = HANGS * smoothstep(0.0, 1.0, (_dropped - DROPS_IN - STAYS) / RISES_IN)
	_plate.position = FortShell.CRUSHER + Vector3.UP * bottom
	for i in 2:
		var long := BEAM + 0.1 - bottom - PLATE.y
		_pistons[i].transform = Transform3D(Basis.from_scale(Vector3(1.0, long, 1.0)), FortShell.CRUSHER + Vector3(3.0 * (i * 2 - 1), bottom + PLATE.y + long / 2.0, 0))
	# Back up when it can be used again.
	_lever.rotation.x = lerp_angle(_lever.rotation.x, 0.75 if fight.crusher_in > 0.0 else -0.55, minf(delta * 10.0, 1.0))


func _knock_off(plank: MeshInstance3D, gate: FortShell.Gate) -> void:
	var loose := _piece(plank.mesh, plank.transform, plank.material_override)
	_flying.append([loose, Vector3(-gate.out.x * randf_range(1.0, 3.5), randf_range(2.0, 4.5), -gate.out.y * randf_range(1.0, 3.5)), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), 2.4])


## Only when it changes, as every new text has to be drawn.
func _say(label: Label3D, text: String) -> void:
	if label.text != text:
		label.text = text


#region Sentries

func _run_sentry(which: int, delta: float, looks: bool) -> void:
	var head: Node3D = _guns[which].get_node("Head")
	var from := head.global_position + Vector3.UP * 0.16
	if looks:
		_targets[which] = _pick_target(from)
	_reloads[which] -= delta
	var target: Horde.Attacker = _targets[which]
	if target == null or target not in battle.horde.all:
		_targets[which] = null
		return
	var at := target.middle() + Vector3.UP * (0.25 if target.kind != Horde.Kind.TINY else 0.0)
	var seconds := at.distance_to(from) / Weapon.SPEED[Weapon.Shot.BALL]
	at += Vector3(target.speed.x, 0, target.speed.y) * seconds * 0.9
	var way := (at - from + Vector3.UP * Weapon.fallen(Weapon.Shot.BALL, seconds)).normalized()
	head.global_basis = head.global_basis.slerp(Basis.looking_at(way), minf(delta * 9.0, 1.0)).orthonormalized()
	if not multiplayer.is_server() or _reloads[which] > 0.0 or not battle.game.is_on() or -head.global_basis.z.dot(way) < 0.97:
		return
	_reloads[which] = SENTRY_RELOAD * (1.0 - SENTRY_FASTER * battle.fight.sentry_level)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.02
	battle.items.fire_from(from - head.global_basis.z * 0.9, (way + off).normalized(), Weapon.Shot.BALL, battle.fight.owner_of(which), 1.0 + SENTRY_HARDER * battle.fight.sentry_level)


func _pick_target(from: Vector3) -> Horde.Attacker:
	var best: Horde.Attacker = null
	var closest := SENTRY_SIGHT + SENTRY_FURTHER * battle.fight.sentry_level
	for one in battle.horde.all:
		var gap := one.middle().distance_to(from)
		if gap < closest and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, one.middle() + Vector3.UP * 0.3, Dummy.WORLD)).is_empty():
			closest = gap
			best = one
	return best

#endregion
#region The press

## Host only.
func drop(by: Dummy) -> void:
	_dropped_by = by
	_has_hit = false
	_let_go()
	if battle.sync:
		for id: int in battle.sync.people():
			if id != 1:
				_let_go.rpc_id(id)


@rpc("authority", "reliable")
func _let_go() -> void:
	_dropped = 0.0
	_slam.stream = preload("res://sounds/boom.wav")
	_slam.play()
	get_tree().call_group("cameras", "shake", FortShell.CRUSHER, 0.8)


func _is_under(at: Vector3, more := 0.0) -> bool:
	var gap := at - FortShell.CRUSHER
	return absf(gap.x) < PLATE.x / 2.0 + more and absf(gap.z) < PLATE.z / 2.0 + more and at.y < 3.0


## Whoever is under it is a lot flatter now.
func _crush() -> void:
	var by: Dummy = _dropped_by if is_instance_valid(_dropped_by) else null
	var count := 0
	for one: Horde.Attacker in battle.horde.all.duplicate():
		if _is_under(one.at, Horde.WIDE[one.kind] * 0.5) and battle.horde.hurt(one, 12.0, by, Vector2(randf_range(-1, 1), randf_range(-1, 1))):
			count += 1
	battle.items.happen(Items.Event.STOMP, FortShell.CRUSHER + Vector3.UP * 1.2)
	for i in count:
		get_tree().call_group("feats", "credit", by, "crushed")
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if _is_under(kart.global_position):
			battle.items.hurt_ride(kart, 5.0, true, by)
	for there in battle.game.players:
		if there.back_in < 0.0 and is_instance_valid(there.dummy) and _is_under(there.dummy.torso.global_position):
			battle.hurt(null, there.dummy, 5.0)

#endregion

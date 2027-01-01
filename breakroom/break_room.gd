class_name BreakRoom
extends Level
## Where everyone waits between races: a bar, weapons, and no rules. Walking
## into one of the race doors goes to that race.

## The host, or a player alone, stood in a race door long enough.
signal door_taken(which: int)

## A shutter rolls up when the host is this close to it, but not for walking past
## down the middle of the hall.
const DOOR_REACH := 2.5
const DOOR_SPEED := 4.5
const DOOR_HEIGHT := 2.55
## How far behind the wall the race starts.
const THROUGH := 2.6
## Regulars this close to a fight may join in.
const HEARD_FROM := 9.0
## Where 13 and up start. The wall is right behind the third row.
const TO_THE_SIDES: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(4, 0), Vector2i(-2, 0), Vector2i(4, 2), Vector2i(-1, 1), Vector2i(4, 1), Vector2i(-2, 1), Vector2i(5, 1)]
## Between one sip and the next, at least and at most, and how long a sip takes.
const LEAST_THIRST := 9.0
const MOST_THIRST := 38.0
const SIP_SECONDS := 2.6
## Metres between a shopper and the wheels they look at.
const KART_ASIDE := 0.95
const KART_SCALE := 0.52
const WHEEL_ASIDE := 0.8
## The long ones are shown smaller, and the small ones bigger.
const GUN_SCALES := {Item.Kind.SNIPER: 0.62, Item.Kind.MACHINE_GUN: 0.68, Item.Kind.BAZOOKA: 0.72, Item.Kind.RIFLE: 0.82, Item.Kind.BLUNDERBUSS: 0.85, Item.Kind.TENNIS: 0.9, Item.Kind.MINE: 1.6, Item.Kind.GRENADE: 1.8, Item.Kind.DYNAMITE: 1.5}
## On the wall under the safety sign.
const SHELF := Vector3(-14.99, 1.5, -0.6)
## A tuxedo, a pencil mustache and slicked back hair.
const DEALER_LOOK := 8 << 20 | 1 << 16 | 9 << 4
## A walrus mustache and a monocle, shades and a grin, and a wizard's beard.
const GOLFER_LOOKS: Array[int] = [3 << 16 | 10 << 8, 7 << 8 | 7 << 12, 5 << 16 | 1 << 8]

var _patrons: Array[Dummy] = []
## The ones on the patio, who play golf.
var golfers: Array[Dummy] = []
var _mugs: Array[Node3D] = []
## For each of them, seconds until the next sip. Below 0 they are drinking.
var _until_sip: Array[float] = []
var _has_left := false
var _shop := ShopPage.new()
var _armory := ArmoryPage.new()
## What lies on the workbench of the armory while somebody shops there.
var _shown_gun: Node3D
var _gun_turn := 0.0
## The set of wheels somebody is looking at in the wardrobe, next to them.
var _shown_kart: Node3D
var _shown_wheel := MeshInstance3D.new()
var _pages: Array[StandPage] = []
var _wheel_turn := 0.0
var _incidents := 0
var _was_down := {}

## As Tracks numbers them.
@onready var _doors: Array[Node3D] = [$Doors/LabTrack, $Doors/GolfTrack, $Doors/WestTrack, $Doors/ArmyTrack, $Doors/MineTrack,
		$Doors/SpaceTrack, $Doors/HouseTrack, $Doors/TreeTrack, $Doors/HighwayTrack, $Doors/BayTrack, $Doors/MoonTrack, $Doors/SoccerArena, $Doors/IslandBattle, $Doors/SnowBattle, $Doors/CityBattle, $Doors/HordeBattle, $Doors/RollerRink, $Doors/StuntBowl]
@onready var _sign: Label3D = $Incidents/Count


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for door in _doors:
		for part: String in ["Shutter", "Light", "ShutLight"]:
			parts.append(door.get_node(part))
	return parts


func _ready() -> void:
	has_endless_ammo = true
	add_to_group("crowd")
	var stools := $PatronStools.get_children()
	for i in stools.size():
		var patron: Dummy = $Patrons.get_child(i)
		patron.stool = stools[i].global_position
		patron.stool_yaw = stools[i].global_rotation.y
		patron.look = Outfit.random(0.35, 40 + i)
		_patrons.append(patron)
		var mug: Node3D = preload("res://breakroom/held_mug.tscn").instantiate()
		add_child(mug)
		_mugs.append(mug)
	golfers.assign($Golfers.get_children())
	for i in golfers.size():
		golfers[i].look = GOLFER_LOOKS[i]
		golfers[i].add_to_group("golfers")
	# She only pours. Nobody asks her to race.
	$Bartender/Brain.free()
	$Dealer.look = DEALER_LOOK
	super()
	_shop.place = $Wardrobe
	_armory.place = $Armory
	_armory.shown.connect(_show_gun)
	_armory.armor_shown.connect(_show_armor)
	var shelf := TrophyShelf.new()
	shelf.position = SHELF
	shelf.rotation.y = PI / 2.0
	add_child(shelf)
	_show_locks()
	_pages = [_shop, _armory, $Jukebox.page, $Poker.page, $Blackjack.page]
	for machine: Slots.Machine in $Slots.machines:
		_pages.append(machine.page)
	for page in _pages:
		add_child(page)
		page.closed.connect(_leave_page)
	_shop.tried_on.connect(func(look: int) -> void: player.look = look)
	_shop.chosen.connect(change_look)
	_shop.wheels_shown.connect(_show_wheel)
	_shop.kart_shown.connect(_show_kart)
	add_child(_shown_wheel)
	_shown_wheel.hide()
	_shop.turned.connect(func(by: float) -> void: $FollowCamera.yaw += by)


func first_kart() -> Kart:
	return null


## The middle of the room, the hall, and two outside. See WarmUp.
func look_spots() -> Array[Vector3]:
	return [$Entrance.global_position + Vector3(0.0, 2.2, 2.0), Vector3(0.0, 1.9, 0.0), Vector3(11.0, 2.0, -2.0), Vector3(17.0, 2.0, 0.0), Vector3(25.0, 2.0, 0.0), Vector3(11.0, 2.4, 17.0), Vector3(5.0, 3.0, 34.0)]


## In a loose crowd by the entrance.
func spot(slot: int) -> Vector3:
	var place := Vector2i(slot % 4, slot >> 2)
	if slot >= 12:
		place = TO_THE_SIDES[slot % TO_THE_SIDES.size()]
	return $Entrance.global_position + Vector3(place.x * 1.4 - 2.1, 0.0, place.y * 1.4)


## A few to get someone started, and one that takes some reaching.
func coin_spots() -> Array:
	return [
		[Vector3(-13.8, 0.7, 10.0), Coins.SILVER], [Vector3(9.3, 0.7, -10.2), Coins.SILVER], [Vector3(-8.6, 0.7, -10.3), Coins.SILVER],
		[Vector3(10.5, 0.7, 9.8), Coins.SILVER], [Vector3(-9.6, 0.6, 9.4), Coins.SILVER], [Vector3(0.0, 0.7, -9.6), Coins.GOLD],
		[Vector3(-14.6, 0.7, 14.2), Coins.SILVER], [Vector3(23.2, 0.7, 40.6), Coins.SILVER], [Vector3(3.1, 0.3, 30.7), Coins.GOLD],
	]


func player_arrived(id: int, _dummy: Dummy, _slot: int) -> void:
	$Pool.show_to(id)
	$Pool2.show_to(id)
	$Jukebox.show_to(id)
	$Poker.show_to(id)
	$Blackjack.show_to(id)
	$Patio/Golf.show_to(id)


## The ones who sit at the poker table. They come last.
func poker_regulars() -> Array[Dummy]:
	return _patrons.slice(-PokerTable.REGULARS.size())


func _show_wheel(which: int) -> void:
	_shown_wheel.visible = which != Wheels.ORDINARY
	if which == Wheels.ORDINARY:
		return
	_shown_wheel.mesh = Wheels.mesh(which)
	create_tween().tween_property(_shown_wheel, "scale", Vector3.ONE, 0.5).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show_kart(which: int) -> void:
	if _shown_kart:
		_shown_kart.queue_free()
		_shown_kart = null
	if which == Showroom.HOMEMADE:
		return
	_shown_kart = Showroom.model(Showroom.karts()[which - 1])
	add_child(_shown_kart)
	_shown_kart.scale = Vector3.ONE * KART_SCALE


func _show_gun(kind: Item.Kind, is_golden: bool) -> void:
	if _shown_gun:
		_shown_gun.queue_free()
		_shown_gun = null
	if kind == Item.Kind.NONE:
		return
	_shown_gun = Item.MODELS[kind].instantiate()
	if is_golden:
		Gilding.gild(_shown_gun, Weapon.loose_parts(kind))
	Welder.weld_alike(_shown_gun, Weapon.loose_parts(kind))
	add_child(_shown_gun)
	_shown_gun.scale = Vector3.ONE * GUN_SCALES.get(kind, 1.0)
	_turn_gun(0.0)


func _show_armor() -> void:
	_show_gun(Item.Kind.NONE, false)
	_shown_gun = MeshInstance3D.new()
	_shown_gun.mesh = load("res://outfits/plates.res")
	add_child(_shown_gun)
	_shown_gun.scale = Vector3.ONE * 1.15
	_turn_gun(0.0)


func _turn_gun(delta: float) -> void:
	if _shown_gun:
		_gun_turn += delta
		var facing := Basis(Vector3.UP, PI / 2.0 + sin(_gun_turn * 0.8) * 0.6) * Basis(Vector3.RIGHT, 0.12)
		_shown_gun.global_transform = Transform3D(facing.scaled(_shown_gun.scale), $Armory/Show.global_position + Vector3.UP * sin(_gun_turn * 1.7) * 0.02)


## It stands beside whoever is shopping, as seen from the camera, and turns.
func _turn_wheel(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if _shown_kart:
		_wheel_turn += delta
		var facing := Basis(Vector3.UP, camera.global_rotation.y + PI - 0.7 + sin(_wheel_turn * 0.9) * 0.5)
		_shown_kart.global_transform = Transform3D(facing.scaled(Vector3.ONE * KART_SCALE), player.global_position + camera.global_basis.x * KART_ASIDE + Vector3(0, 0.3, 0))
	if not _shown_wheel.visible:
		return
	_wheel_turn += delta
	var turned := Basis(Vector3.UP, camera.global_rotation.y - PI / 2.0 + sin(_wheel_turn * 0.9) * 0.7) * Basis(Vector3.RIGHT, _wheel_turn * 1.5)
	_shown_wheel.global_transform = Transform3D(turned.scaled(_shown_wheel.scale), player.global_position + camera.global_basis.x * WHEEL_ASIDE + Vector3(0, 0.5, 0))


func _process(delta: float) -> void:
	super(delta)
	_turn_wheel(delta)
	_turn_gun(delta)
	_drink(delta)
	_move_shutters(delta)
	for page in _pages:
		if page.watch(player, _input.is_listening, delta):
			_enter_page(page)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var is_down := dummy.state == Dummy.State.LIMP
		if is_down and not _was_down.get(dummy, false):
			_incidents += 1
			_sign.text = str(_incidents)
		_was_down[dummy] = is_down


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server() or _has_left:
		return
	for i in _doors.size():
		if _is_open(i) and _doors[i].to_local(player.torso.global_position).z < -THROUGH and _is_in_tunnel(player, _doors[i]):
			_has_left = true
			door_taken.emit(i)


## The one who can start races.
func _leader() -> Dummy:
	if sync == null or multiplayer.is_server():
		return player
	return sync.players[1].dummy if 1 in sync.players else null


func _is_in_tunnel(dummy: Dummy, door: Node3D) -> bool:
	var local := door.to_local(dummy.torso.global_position)
	return absf(local.x) < 1.6 and local.z < -0.4 and local.z > -7.0


## In games online it goes by what the host has opened.
func _is_open(which: int) -> bool:
	if sync and not multiplayer.is_server():
		return online.open_tracks >> which & 1
	return Tracks.is_open(which)


func _show_locks() -> void:
	for i in _doors.size():
		var is_open := _is_open(i)
		_doors[i].get_node("Light").visible = is_open
		_doors[i].get_node("ShutLight").visible = not is_open
		if not is_open:
			_doors[i].get_node("What").text = Tracks.TO_OPEN[i]
		elif i in Tracks.TO_OPEN:
			_doors[i].get_node("What").text = "Race"


## They stay up while somebody is underneath or behind.
func _move_shutters(delta: float) -> void:
	var leader := _leader()
	for i in _doors.size():
		var door := _doors[i]
		var is_open := _is_open(i) and leader != null and leader.torso.global_position.distance_to(door.global_position) < DOOR_REACH
		for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
			is_open = is_open or _is_in_tunnel(dummy, door)
		var shutter: Node3D = door.get_node("Shutter")
		shutter.position.y = move_toward(shutter.position.y, DOOR_HEIGHT if is_open else 0.0, DOOR_SPEED * delta)
		door.get_node("Block/Shape").set_deferred("disabled", shutter.position.y > DOOR_HEIGHT * 0.6)


## Turns the player to face the camera there, or the thing itself.
func _enter_page(page: StandPage) -> void:
	set_listening(false)
	var way := page.place.global_basis.z
	if not page.faces_camera:
		way = -way
	$FollowCamera.yaw = atan2(-way.x, -way.z)
	player.global_rotation = Vector3(0, $FollowCamera.yaw, 0)
	page.place.get_node("Camera").make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _leave_page() -> void:
	$FollowCamera.make_current()
	set_listening(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Everyone's own PC does this, since nothing depends on it.
func _drink(delta: float) -> void:
	while _until_sip.size() < _patrons.size():
		_until_sip.append(randf_range(1.0, MOST_THIRST))
	for i in _patrons.size():
		var patron := _patrons[i]
		_until_sip[i] -= delta
		if _until_sip[i] < -SIP_SECONDS:
			# Now and then one goes straight down after another.
			_until_sip[i] = 0.6 if randf() < 0.12 else randf_range(LEAST_THIRST, MOST_THIRST)
		var share := maxf(-_until_sip[i], 0.0) / SIP_SECONDS
		patron.sip = smoothstep(0.0, 0.27, share) * (1.0 - smoothstep(0.73, 1.0, share))
		_mugs[i].visible = patron.is_sitting()
		if _mugs[i].visible:
			var facing := Basis(Vector3.UP, patron.global_rotation.y) * Basis(Vector3.RIGHT, 1.1 * patron.sip)
			_mugs[i].global_transform = Transform3D(facing, patron.hand_drawn_at() + facing * Vector3(-0.06, 0.02, -0.1))


## Whoever sees a punch nearby may feel like throwing one too.
func see_punch(by: Dummy, victim: Dummy) -> void:
	for patron: Dummy in _patrons + golfers:
		if patron != by and patron != victim and patron.global_position.distance_to(victim.global_position) < HEARD_FROM:
			patron.get_node("Brain").hear_fight(by, victim)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(spot(0), 0.0)


func show_players() -> void:
	super()
	_show_locks()
	_online_label.text += "\nEsc: race settings and start" if multiplayer.is_server() else "\nWaiting for the host to pick a race"

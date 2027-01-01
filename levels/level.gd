class_name Level
extends Node3D
## What every place you can play in shares: the player, the camera, the
## on-screen text and online play.

## The bar at the bottom goes from one to the other.
const PROGRESS_STARTS := Color(1.0, 0.75, 0.1)
const PROGRESS_ENDS := Color(0.95, 0.2, 0.15)

const KART := preload("res://karts/kart.tscn")

@export var garage: Array[KartStats]
const EVERYWHERE := 900.0
## No map is this wide, and other PCs can't be told about anything further out.
const FAR_OUT := 425.0
## Things to drive that nobody starts a race in. They stand about in the level.
const MOTOR_POOL: Array[KartStats] = [preload("res://karts/stats/humvee.tres"), preload("res://karts/stats/tank.tres"), preload("res://karts/stats/landing_boat.tres"), preload("res://karts/stats/flak.tres"), preload("res://karts/stats/plane.tres"), preload("res://karts/stats/resurfacer.tres")]
## How many of those are at home anywhere there is ground.
const ON_LAND := 2

## What someone has to have done for the little bell: for Feats, where battles
## have their own word for it, which leaves out friends.
var rings_for := "blowups"
## Set before adding the level to play with others.
var online: Online
## Only something to look at behind the start menu. Nobody plays it.
var is_show := false
## Guns run dry out on the tracks.
var has_endless_ammo := false
## Guns have to be reloaded.
var has_magazines := false
## Whether people carry more than one thing, see Items.stock.
var has_pockets := false
## Whether people can take a few hits, see hurt.
var has_health := false
## What crates hold here now and then, besides the usual.
var crate_extras: Array[Item.Kind] = []
## Set by a house rule: the only thing crates hold.
var only_item: Item.Kind = Item.Kind.NONE
## What everyone gets back when they have nothing else. Never lies about, and
## makes way for anything better.
var spare_gun: Item.Kind = Item.Kind.NONE
## Whether people can see through their dummy's own eyes here.
var has_first_person := false
## How far people can zoom in here.
var zoom := 1.0
var sync: WorldSync
var items: Items
var coins: Coins
## People beside the track, if there are any.
var crowd: Crowd
## Where the player's shots will go. Not there behind the start menu.
var crosshair: Crosshair
## Not there behind the start menu.
var feats: FeatWatcher
var _last_shown := Item.Kind.NONE

@onready var player: Dummy = $Player
@onready var _input: PlayerInput = $Player/PlayerInput
@onready var _tuning: TuningPanel = $HUD/Tuning
## How far the player is with dragging a driver out.
@onready var _progress: ProgressBar = $HUD/Progress
@onready var _progress_fill: StyleBoxFlat = _progress.get_theme_stylebox("fill")
@onready var _item_slot: Panel = $HUD/Item
@onready var _item_icon: TextureRect = $HUD/Item/Icon
@onready var _ammo_label: Label = $HUD/Item/Ammo
@onready var _spare_label: Label = $HUD/Item/Spare
@onready var _pie: PieSplat = $HUD/Pie
@onready var _online_label: Label = $HUD/Online


func _enter_tree() -> void:
	if online:
		_add_karts_for_everyone()


func _ready() -> void:
	add_to_group("levels")
	Dummy.ladders = []
	items = Items.new()
	items.name = "Items"
	add_child(items)
	coins = Coins.new()
	coins.name = "Coins"
	add_child(coins)
	_add_counter()
	player.look = Wallet.look
	player.takes_items = true
	player.kart_changed.connect(_on_kart_changed)
	if online:
		player.position = spot(0)
		_start_online()
	else:
		if first_kart():
			player.get_in(first_kart())
		else:
			player.position = spot(0)
	Welder.weld(self, weld_cell(), loose_parts(), zoom)
	for prop: Node3D in get_tree().get_nodes_in_group("props"):
		if is_ancestor_of(prop):
			Welder.weld_alike(prop)
	FarThings.hide_in(self, zoom)
	_light_evenly()
	if is_show:
		_be_a_show()
	else:
		feats = FeatWatcher.new()
		feats.name = "Feats"
		add_child(feats)
		crosshair = Crosshair.new()
		crosshair.name = "Crosshair"
		crosshair.level = self
		$HUD.add_child(crosshair)
		$HUD.move_child(crosshair, 0)


## The graphics card needs every material in another version for each kind of
## light that reaches it: none, lamps, spotlights or both. Making one can freeze
## the game for seconds, and people walk from one kind into the next all the
## time. So where there are any, a far too weak one of each reaches everything,
## and then there is only one version.
func _light_evenly() -> void:
	for kind: String in ["OmniLight3D", "SpotLight3D"]:
		if find_children("*", kind, true, false).is_empty():
			continue
		var light: Light3D = OmniLight3D.new() if kind == "OmniLight3D" else SpotLight3D.new()
		light.name = "Everywhere" + kind
		light.light_energy = 0.0001
		light.light_specular = 0.0
		if light is OmniLight3D:
			light.omni_range = EVERYWHERE
		else:
			light.spot_range = EVERYWHERE * 2.0
			light.spot_angle = 89.0
			light.position.y = EVERYWHERE
			light.rotation.x = -PI / 2.0
		add_child(light)


## Scenery that moves or blinks. See Welder.
func loose_parts() -> Array[Node3D]:
	return []


## Scenery this close together is drawn as one.
func weld_cell() -> float:
	return 45.0


func _process(_delta: float) -> void:
	_show_item()
	# Pulling someone out, lifting them or winding up a punch.
	var progress := player.pull_progress
	if player.fists.mode == Fists.Mode.WINDING:
		progress = player.fists.charge
	_progress.visible = progress > 0.0 or player.fists.is_in_position
	_progress.value = progress
	var colour := progress
	if player.fists.mode == Fists.Mode.WINDING and not player.pool_ball.is_finite():
		# Changes at once when it is enough to knock someone out.
		colour = 1.0 if progress >= Fists.KNOCKS_OUT_FROM else 0.0
	_progress_fill.bg_color = PROGRESS_STARTS.lerp(PROGRESS_ENDS, colour)


## No text, no buttons and not a sound.
func _be_a_show() -> void:
	for layer: CanvasLayer in find_children("*", "CanvasLayer", true, false):
		layer.hide()
	_input.is_listening = false
	_input.process_mode = Node.PROCESS_MODE_DISABLED
	for sound: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		sound.volume_db = -80.0
	var ears := AudioListener3D.new()
	ears.position = Vector3.DOWN * 9000.0
	add_child(ears)
	ears.make_current()


func _show_item() -> void:
	_pie.is_on = player.is_pied
	var kind := player.item
	if player.is_blowing:
		kind = Item.Kind.BLOWER
	elif player.is_fizzing:
		kind = Item.Kind.SODA
	elif player.is_jetting:
		kind = Item.Kind.JETPACK
	elif player.is_wrapped and kind == Item.Kind.NONE:
		kind = Item.Kind.WRAP
	# At the gun of a humvee or a tank, that is the one that counts.
	_item_slot.visible = kind != Item.Kind.NONE and not is_done(player) and not player.has_gun_away()
	_item_slot.modulate.a = 1.0 if kind == player.item else 0.55
	if has_health:
		# The bar goes under it.
		_item_slot.position.y = _item_slot.get_parent_area_size().y - _item_slot.size.y - 48.0
	_item_icon.texture = Item.ICONS[kind]
	if kind != _last_shown:
		_last_shown = kind
		if not Weapon.is_gun(kind):
			# The next one of the same kind is another gun.
			items.my_gun = Item.Kind.NONE
		# How many are left in a used one may have been told already.
		if items.my_gun != kind:
			items.my_gun = kind
			items.my_ammo = items.full(kind, player.kit)
			items.my_loaded = Arsenal.magazine(kind, player.kit)
	_ammo_label.visible = Weapon.is_gun(kind) and not has_endless_ammo
	_spare_label.visible = _ammo_label.visible
	# What is left, out of the most there can be: until the next magazine for guns
	# that never run dry, and all together for everything else.
	var is_endless := has_pockets and kind in Weapon.ENDLESS
	var left := items.my_loaded if is_endless else items.my_ammo
	var most := maxi(Arsenal.magazine(kind, player.kit) if is_endless else items.full(kind, player.kit), left)
	_ammo_label.text = str(left)
	_spare_label.text = "/ %d" % most
	# Nearly out.
	var is_low := left < most and left <= ceili(most * 0.25)
	_ammo_label.add_theme_color_override("font_color", PROGRESS_ENDS.lightened(0.2) if is_low else Color.WHITE)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.y < -10.0:
			_rescue_kart(kart)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var there := dummy.global_position.abs()
		if dummy.global_position.y < -10.0 or maxf(maxf(there.x, there.y), there.z) > FAR_OUT:
			_rescue_dummy(dummy)


## Where to look around from behind the loading screen, in a place without a
## flight around it.
func look_spots() -> Array[Vector3]:
	return [player.global_position + Vector3.UP * 2.0]


## Whether a shot meets something flying on its way, and where. Vector3.INF is
## nowhere.
func hit_sky(_from: Vector3, _to: Vector3, _kind: Weapon.Shot, _by: Dummy) -> Vector3:
	return Vector3.INF


## Whether a shot meets one of a horde on its way, and where. It hurts them.
func hit_crowd(_from: Vector3, _to: Vector3, _shot: Items.Shot) -> Vector3:
	return Vector3.INF


## Whoever is in front of a blunderbuss.
func blast_crowd(_by: Dummy, _from: Vector3, _way: Vector3) -> void:
	pass


## Something one of a horde shot or dropped goes off.
func hostile_bang(_at: Vector3, _kind: Weapon.Shot) -> void:
	pass


## Buries a landmine in front of someone, where there is ground for it. Returns
## whether it did.
func bury_mine(_dummy: Dummy) -> bool:
	return false


## Whether a shot meets a landmine on its way, and where. It goes off.
func hit_mine(_from: Vector3, _to: Vector3, _by: Dummy) -> Vector3:
	return Vector3.INF


## The kart the player starts in when alone.
func first_kart() -> Kart:
	return $Kart


## Everything there is to drive, by number, to tell other PCs.
func stats_number(stats: KartStats) -> int:
	var number := garage.find(stats)
	if number < 0 and stats in Showroom.karts():
		return garage.size() + Showroom.karts().find(stats)
	return number if number >= 0 else garage.size() + Showroom.FILES.size() + MOTOR_POOL.find(stats)


func stats_from(number: int) -> KartStats:
	return (garage + Showroom.karts() + MOTOR_POOL)[number]


## The homemade karts, and the one from the showroom if they have one.
func _rides_of(dummy: Dummy) -> Array[KartStats]:
	var rides: Array[KartStats] = garage.duplicate()
	var bought: int = Showroom.ridden(dummy.look)
	if bought != Showroom.HOMEMADE:
		rides.append(Showroom.karts()[bought - 1])
	return rides


## Whoever bought a kart gets to use it. Races do this before the start.
func give_own_kart(_dummy: Dummy) -> void:
	pass


## How often crates hold a malfunction, compared to other maps.
func malfunction_share() -> float:
	return 1.0


## What goes wrong here when someone sets off a malfunction.
func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.GRAVITY


## For levels with a malfunction of their own, which is Kind.OWN. Every PC runs
## it at the same time. What gets added below the malfunction leaves with it.
func begin_malfunction(_malfunction: Malfunction) -> void:
	pass


func malfunction_name() -> String:
	return ""


func malfunction_seconds() -> float:
	return Malfunction.SECONDS


## Where coins lie, each with what it is worth.
func coin_spots() -> Array:
	return []


func _add_counter() -> void:
	var counter := CoinCounter.new()
	counter.name = "CoinCounter"
	$HUD.add_child(counter)
	var vignette := ColorRect.new()
	vignette.material = ShaderMaterial.new()
	vignette.material.shader = preload("res://levels/vignette.gdshader")
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.add_to_group("fancy")
	$HUD.add_child(vignette)
	$HUD.move_child(vignette, 0)
	counter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	counter.grow_vertical = Control.GROW_DIRECTION_BEGIN
	coins.changed.connect(counter.on_change)


## Puts new clothes on the player, for everyone to see.
func change_look(look: int) -> void:
	player.look = look
	Feats.reach("clothes", Wallet.owned.keys().filter(func(thing: String) -> bool: return not Wheels.is_owned_name(thing) and not Showroom.is_owned_name(thing)).size())
	Feats.reach("worn_at_once", Outfit.Slot.values().filter(func(slot: Outfit.Slot) -> bool: return Outfit.worn(look, slot) != Outfit.NOTHING).size())
	Feats.reach("dyes", int(look >> Outfit.DYES_FROM_BIT & (1 << Outfit.DYE_BITS) - 1 != 0))
	Feats.reach("wheel_sets", range(1, Wheels.SETS.size() + 1).filter(func(which: int) -> bool: return Wheels.owned_name(which) in Wallet.owned).size())
	Feats.reach("showroom_karts", Wallet.owned.keys().filter(Showroom.is_owned_name).size())
	Feats.reach("best_upgrade", Upgrades.Kind.values().map(func(kind: Upgrades.Kind) -> int: return Upgrades.level(look, kind)).max())
	if sync:
		sync.change_look(look)


## Where a player starts on foot when online. Slots count from 0.
func spot(_slot: int) -> Vector3:
	return Vector3.ZERO


## Host only: a player is about to take this slot.
func make_room(_slot: int) -> void:
	pass


## 0 for whoever is winning, 1 for whoever is last. Losers get better items.
func place_share(_dummy: Dummy) -> float:
	return 0.5


## Whether someone's shots do nothing to someone else, such as a friend.
func spares(_by: Dummy, _victim: Dummy) -> bool:
	return false


## Host only, and only with health: takes this much off what is left of someone,
## which starts at 1. Returns whether that was the end of them.
func hurt(_by: Dummy, _victim: Dummy, _amount: float) -> bool:
	return false


## Host only: someone has just been taken out by someone else's shot or bang.
func shot_down(_by: Dummy, _victim: Dummy) -> void:
	pass


## Puts a dummy who can't find a kart back into one.
func give_kart(_dummy: Dummy) -> void:
	pass


## Host only: someone has just joined.
func player_arrived(_id: int, _dummy: Dummy, _slot: int) -> void:
	pass


## Whether this one's race is over, so their buttons do nothing.
func is_done(_dummy: Dummy) -> bool:
	return false


## Whether this one's coins are counted, so they neither find nor lose any.
func is_past_coins(_dummy: Dummy) -> bool:
	return false


## Steering and throttle for a kart whose driver is done.
func drive_itself(_kart: Kart) -> Vector2:
	return Vector2.ZERO


## Does what a player's buttons ask for. The host does this for everyone.
func press(dummy: Dummy, presses: int) -> void:
	if presses & PlayerInput.JUMP:
		dummy.jump()
	if presses & PlayerInput.FLOP:
		dummy.flop()
	if presses & PlayerInput.USE:
		# Does nothing with full hands.
		if dummy.item != Item.Kind.JETPACK:
			dummy.fists.wind_up()
	if dummy.obeys_host:
		return
	if presses & PlayerInput.INTERACT:
		dummy.interact()
	if presses & PlayerInput.USE:
		if dummy.held:
			dummy.use_item()
		else:
			items.use(dummy, dummy.kart != null and dummy.kart.throttle < -0.1)
	if presses & PlayerInput.DROP:
		items.drop(dummy)
	if presses & PlayerInput.SWAP:
		items.swap(dummy)
	for i in PlayerInput.PICKS.size():
		if presses & PlayerInput.PICKS[i]:
			items.pick(dummy, i)
	if presses & PlayerInput.SWAP_SEAT:
		dummy.swap_seat()
	if presses & PlayerInput.WHEELS and dummy.state == Dummy.State.DRIVING and dummy.spot == 0:
		dummy.kart.toggle_wheels()
	if presses & PlayerInput.RESET and not (dummy.kart == null and items.reload(dummy)):
		_reset(dummy)
	if presses & PlayerInput.NEXT_KART and dummy.kart and dummy.kart.stats not in MOTOR_POOL:
		# With := here the level scripts fail to load, as they need each other.
		var rides: Array[KartStats] = _rides_of(dummy)
		dummy.kart.stats = rides[(rides.find(dummy.kart.stats) + 1) % rides.size()]
		if dummy == player:
			_on_kart_changed(dummy.kart)


## Stops the player's buttons from working while a menu is open.
func set_listening(on: bool) -> void:
	_input.is_listening = on
	# Or a click beside a menu's buttons would take the mouse away from it.
	$FollowCamera.set_process_unhandled_input(on)


func _add_karts_for_everyone() -> void:
	pass


func _rescue_kart(kart: Kart) -> void:
	kart.place_at(Vector3.UP, 0.0)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(Vector3.UP, 0.0)


func _reset(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart(INF)
	if kart:
		kart.flip_upright()


func _start_online() -> void:
	_tuning.set_process_unhandled_input(false)
	sync = WorldSync.new()
	sync.name = "WorldSync"
	sync.level = self
	sync.me = player
	sync.my_input = _input
	sync.players_changed.connect(show_players)
	sync.refused.connect(func(reason: String) -> void: online.lost.emit(reason))
	add_child(sync)


func show_players() -> void:
	var count := sync.people().size()
	_online_label.text = "%d player%s" % [count, "" if count == 1 else "s"]
	if online.code:
		_online_label.text = "Join code: %s\n%s" % [online.code, _online_label.text]


func _on_kart_changed(kart: Kart) -> void:
	if kart:
		_tuning.kart = kart
		_tuning.show_stats()

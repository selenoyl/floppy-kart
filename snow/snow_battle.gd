class_name SnowBattle
extends IslandBattle
## The battle for Cold Snap. The same as on Crash Island, in the snow. Wheels
## have little to hold on to on the lake.

const ON_ICE := 0.3
## How fast one has to be at the end of the ski jump for it to count.
const FLIES_FROM := 12.0
## How much more it takes to be thrown out around there.
const SOFT_LANDING := 2.4
const LANDS_WITHIN := Vector2(16.0, 32.0)


func _init() -> void:
	counts_as = "snow_matches"


func _new_land() -> IslandLand:
	return SnowLand.new()


func _new_shell() -> IslandShell:
	return SnowShell.new()


func chart() -> Texture2D:
	return preload("res://snow/snow_map.jpg")


func _ready() -> void:
	super()
	add_child(Flakes.new())


func _physics_process(delta: float) -> void:
	super(delta)
	for kart in _karts:
		if kart.stats.flies or kart.stats.floats:
			continue
		var at := kart.global_position
		# Tracks bite into it.
		var is_on_ice := not kart.stats.has_treads and at.y < SnowLand.ICE + 1.6 and IslandGround.land.is_ice(at.x, at.z)
		kart.grip_share = ON_ICE if is_on_ice else 1.0
		# The ski jump is there to be jumped off, so nobody falls out at the end.
		kart.sturdiness = SOFT_LANDING if absf(at.x) < LANDS_WITHIN.x and absf(at.z - SnowShell.JUMP[-1].x) < LANDS_WITHIN.y else 1.0
	_watch_the_jump()


## Everybody counts their own jumps.
func _watch_the_jump() -> void:
	if player == null or player.kart == null or is_show:
		return
	var kart := player.kart
	var end: Vector2 = SnowShell.JUMP[-1]
	var at := kart.global_position
	var before := at.z - kart.linear_velocity.z / 60.0
	if before > end.x and at.z <= end.x and absf(at.x) < SnowShell.JUMP_HALF and at.y > end.y and kart.linear_velocity.z < -FLIES_FROM and not kart.stats.flies:
		Feats.add("ski_jumps")

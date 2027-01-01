class_name Weapon
## The things lying about in the Break Room. They are held like items, but
## using one doesn't use it up. The first few are swung with the fists' own
## swing, then come the guns, and a jetpack that only burns once.

## How much further than a fist each reaches, and how much wider.
const REACH := {Item.Kind.CLUB: 0.55, Item.Kind.CHICKEN: 0.4, Item.Kind.LID: 0.15, Item.Kind.CUE: 0.7}
const WIDER := {Item.Kind.CLUB: 0.3, Item.Kind.CHICKEN: 0.15, Item.Kind.LID: 0.25, Item.Kind.CUE: 0.1}
## A swing of the club sends people flying at this speed, plus this much more
## for a full charge.
const DRIVE := Vector2(11.0, 8.0)
const DRIVE_CHARGED := Vector2(13.0, 5.0)
## Shots in a gun out on a track. In the Break Room they never run out.
const AMMO := {Item.Kind.BLUNDERBUSS: 4, Item.Kind.TENNIS: 45, Item.Kind.RIFLE: 60, Item.Kind.BAZOOKA: 5, Item.Kind.SNIPER: 8, Item.Kind.GRENADE: 3, Item.Kind.DYNAMITE: 2, Item.Kind.MACHINE_GUN: 100, Item.Kind.MINE: 2}
const RELOAD := {Item.Kind.BLUNDERBUSS: 0.9, Item.Kind.TENNIS: 0.14, Item.Kind.RIFLE: 0.11, Item.Kind.BAZOOKA: 1.3, Item.Kind.SNIPER: 1.3, Item.Kind.GRENADE: 0.7, Item.Kind.DYNAMITE: 0.6, Item.Kind.MACHINE_GUN: 0.1, Item.Kind.MINE: 0.8}
## These go on shooting for as long as the button is held.
const AUTOMATIC: Array[Item.Kind] = [Item.Kind.TENNIS, Item.Kind.RIFLE, Item.Kind.MACHINE_GUN]
## How much wider these spray than a rifle.
const SPRAYS := {Item.Kind.MACHINE_GUN: 2.4}
## Needs both hands.
const LONG: Array[Item.Kind] = [Item.Kind.RIFLE, Item.Kind.BAZOOKA, Item.Kind.SNIPER, Item.Kind.MACHINE_GUN]
## How far the view zooms in when aiming, in degrees.
const ZOOMED_FOV := {Item.Kind.BLUNDERBUSS: 54.0, Item.Kind.TENNIS: 50.0, Item.Kind.RIFLE: 42.0, Item.Kind.BAZOOKA: 50.0, Item.Kind.SNIPER: 13.0, Item.Kind.MACHINE_GUN: 46.0}

## Where the level has magazines (see Level): shots in one, how many there are
## all together, and how long putting in a new one takes.
const MAGAZINE := {Item.Kind.BLUNDERBUSS: 2, Item.Kind.TENNIS: 30, Item.Kind.RIFLE: 30, Item.Kind.BAZOOKA: 1, Item.Kind.SNIPER: 5, Item.Kind.GRENADE: 1, Item.Kind.DYNAMITE: 1, Item.Kind.MACHINE_GUN: 100, Item.Kind.MINE: 1}
const POUCH := {Item.Kind.BLUNDERBUSS: 14, Item.Kind.TENNIS: 120, Item.Kind.RIFLE: 150, Item.Kind.BAZOOKA: 5, Item.Kind.SNIPER: 20, Item.Kind.GRENADE: 3, Item.Kind.DYNAMITE: 2, Item.Kind.MACHINE_GUN: 200, Item.Kind.MINE: 2}
const MAGAZINE_SECONDS := {Item.Kind.BLUNDERBUSS: 2.2, Item.Kind.TENNIS: 2.0, Item.Kind.RIFLE: 1.9, Item.Kind.BAZOOKA: 2.6, Item.Kind.SNIPER: 2.4, Item.Kind.GRENADE: 0.8, Item.Kind.DYNAMITE: 1.2, Item.Kind.MACHINE_GUN: 3.8, Item.Kind.MINE: 1.2}
## Where people have pockets: these never run out, and the others come back one
## at a time, after this many seconds.
const ENDLESS: Array[Item.Kind] = [Item.Kind.RIFLE, Item.Kind.BLUNDERBUSS, Item.Kind.SNIPER, Item.Kind.MACHINE_GUN, Item.Kind.TENNIS]
const COMES_BACK := {Item.Kind.BAZOOKA: 14.0, Item.Kind.GRENADE: 12.0, Item.Kind.DYNAMITE: 16.0, Item.Kind.MINE: 25.0}
## What comes off a gun when it is loaded, and from where it goes back on.
const LOADS := {
	Item.Kind.RIFLE: ["Magazine"], Item.Kind.BAZOOKA: ["Rocket", "Nose"],
	Item.Kind.TENNIS: ["Ball0", "Ball1", "Ball2", "Ball3"],
	Item.Kind.MACHINE_GUN: ["Box", "BoxLid", "Round0", "Round1", "Round2", "Round3", "Round4", "Link0", "Link1", "Link2", "Link3", "Link4"],
}
const LOADS_FROM := {
	Item.Kind.RIFLE: Vector3(0, -0.45, -0.08), Item.Kind.BAZOOKA: Vector3(0, 0, -0.5), Item.Kind.TENNIS: Vector3(0, 0.45, 0),
	Item.Kind.MACHINE_GUN: Vector3(-0.1, -0.45, 0.05),
}
## Where the right hand goes on each model, and the left one on the long ones.
const HANDLES := {
	Item.Kind.BLUNDERBUSS: Vector3(0, -0.12, 0.25), Item.Kind.TENNIS: Vector3(0, -0.14, 0.2),
	Item.Kind.RIFLE: Vector3(0, -0.13, 0.12), Item.Kind.BAZOOKA: Vector3(0, -0.16, 0.05), Item.Kind.SNIPER: Vector3(0, -0.12, 0.2),
	Item.Kind.GRENADE: Vector3(0, -0.02, 0.06), Item.Kind.DYNAMITE: Vector3(0, -0.04, 0.1),
	Item.Kind.MACHINE_GUN: Vector3(0, -0.14, 0.18), Item.Kind.MINE: Vector3(0, -0.03, 0.12),
}
const GRIPS := {Item.Kind.RIFLE: Vector3(0, -0.07, -0.27), Item.Kind.BAZOOKA: Vector3(0, -0.14, -0.28), Item.Kind.SNIPER: Vector3(0, -0.08, -0.22), Item.Kind.MACHINE_GUN: Vector3(0, -0.085, -0.38)}
## Where the eye goes to look down the sights, and how far the view then closes in.
const SIGHTS := {
	Item.Kind.BLUNDERBUSS: Vector3(0, 0.26, 0.36), Item.Kind.TENNIS: Vector3(-0.23, 0.175, 0.46),
	Item.Kind.RIFLE: Vector3(0, 0.138, 0.36), Item.Kind.BAZOOKA: Vector3(-0.2, 0.185, 0.25), Item.Kind.SNIPER: Vector3(0, 0.14, 0.3),
	Item.Kind.MACHINE_GUN: Vector3(0, 0.166, 0.33),
}
const SIGHTS_FOV := {Item.Kind.BLUNDERBUSS: 60.0, Item.Kind.TENNIS: 58.0, Item.Kind.RIFLE: 52.0, Item.Kind.BAZOOKA: 56.0, Item.Kind.SNIPER: 13.0, Item.Kind.MACHINE_GUN: 56.0}
## Seen from outside, the gun is on the shoulder, not in the middle of the face.
const SHOULDERED := Vector3(0.1, -0.05, 0.0)

enum Shot { NUTS, BALL, BULLET, ROCKET, SLUG, SHELL, GRENADE, CHARGE, FLAK, BOMB, WRIST }

## The last one is for mechs, see Horde.
## A mine isn't thrown but buried, see Mines. Robots aim with it as with dynamite.
const SHOT_OF := {Item.Kind.BLUNDERBUSS: Shot.NUTS, Item.Kind.TENNIS: Shot.BALL, Item.Kind.RIFLE: Shot.BULLET, Item.Kind.BAZOOKA: Shot.ROCKET, Item.Kind.SNIPER: Shot.SLUG, Item.Kind.GRENADE: Shot.GRENADE, Item.Kind.DYNAMITE: Shot.CHARGE, Item.Kind.MACHINE_GUN: Shot.BULLET, Item.Kind.MINE: Shot.CHARGE}
## Tossed, and they lie about before they go off: a grenade by itself, and
## dynamite when whoever threw it says so.
const TOSSED: Array[Shot] = [Shot.GRENADE, Shot.CHARGE]
## What each does: metres per second, how fast it falls, and for how long it flies.
const SPEED: Array[float] = [30.0, 27.0, 95.0, 42.0, 240.0, 72.0, 21.0, 13.5, 130.0, 2.0, 21.0]
const FALL: Array[float] = [9.0, 9.0, 3.5, 0.0, 15.0, 3.0, 18.0, 15.0, 0.0, 18.0, 0.0]
## Seconds a shot flies straight before it starts to fall.
const FALLS_AFTER := {Shot.SLUG: 0.35}
## For these the crosshair is right up to so many seconds away: the shooter has
## to aim higher at what is further off.
const SIGHTED_IN := {Shot.BULLET: 0.27, Shot.SLUG: 0.35}
const SECONDS: Array[float] = [0.7, 2.5, 1.6, 4.0, 1.1, 3.0, 2.3, 90.0, 1.5, 9.0, 5.0]
## How close to the line of fire someone has to be for a shot to bend towards
## them, as a cosine. On foot and from a kart.
const HELP: Array[float] = [2.0, 0.998, 0.9992, 0.9996, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0, 2.0]
const HELP_DRIVING: Array[float] = [2.0, 0.95, 0.992, 0.992, 0.9985, 0.998, 2.0, 2.0, 0.998, 2.0, 2.0]
## Where people have health: what one hit takes off, of 1. A blunderbuss and
## bangs take more from up close. The bullet is a rifle's.
const HURTS: Array[float] = [0.0, 0.17, 0.14, 0.0, 0.6, 0.0, 0.0, 0.0, 0.45, 0.0, 0.0]
## Bullets of other guns: carried by the Heavy, and bolted onto something.
const SPRAY_HURTS := 0.105
const BIG_GUN_HURTS := 0.3
## In the head: from a gun someone carries, and from a big one.
const IN_THE_HEAD := 0.6
const BIG_IN_THE_HEAD := 1.0
## Small bullets lose some of it on the way, between these many metres.
const FADES := Vector2(35.0, 110.0)
const FADED := 0.65
## The same for a plane.
const HURTS_PLANES: Array[float] = [0.0, 0.0, 0.035, 1.0, 0.22, 1.0, 0.0, 0.0, 0.12, 0.0, 0.0]
## The same for what drives, if it can blow up. Armor keeps most of it out.
const HURTS_RIDES: Array[float] = [0.0, 0.0, 0.03, 0.0, 0.16, 0.0, 0.0, 0.0, 0.1, 0.0, 0.0]
const BIG_GUN_ON_RIDES := 0.06
const BANG_ON_RIDES := 1.4
## Many little ones, that only sting.
const SMALL: Array[Shot] = [Shot.BULLET, Shot.FLAK]


## What a gun that is bolted onto something shoots.
static func shot_of_big(gun: KartStats.Gun) -> Shot:
	return Shot.SHELL if gun == KartStats.Gun.CANNON else Shot.FLAK if gun == KartStats.Gun.FLAK else Shot.BULLET


## How far below a straight line a shot is after that long.
static func fallen(kind: Shot, seconds: float) -> float:
	var falling := maxf(seconds - FALLS_AFTER.get(kind, 0.0), 0.0)
	return 0.5 * FALL[kind] * falling * falling


static func is_one(kind: Item.Kind) -> bool:
	return kind >= Item.Kind.CLUB and kind != Item.Kind.GOLDEN_WHEEL


static func is_swung(kind: Item.Kind) -> bool:
	return kind in REACH


static func is_long(kind: Item.Kind) -> bool:
	return kind in LONG


static func is_gun(kind: Item.Kind) -> bool:
	return kind in RELOAD


## The place of a gun with its sights in front of this eye.
static func at_eye(kind: Item.Kind, eye: Transform3D) -> Transform3D:
	return Transform3D(eye.basis, eye * -(SIGHTS[kind] as Vector3))


## The parts that come off, as paths. The same everywhere, as models share meshes.
static func loose_parts(kind: Item.Kind) -> Array[String]:
	var paths: Array[String] = []
	paths.assign(LOADS.get(kind, []))
	return paths

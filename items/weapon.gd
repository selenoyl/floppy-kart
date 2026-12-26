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
const AMMO := {Item.Kind.BLUNDERBUSS: 4, Item.Kind.TENNIS: 45, Item.Kind.RIFLE: 60, Item.Kind.BAZOOKA: 5, Item.Kind.SNIPER: 8}
const RELOAD := {Item.Kind.BLUNDERBUSS: 0.9, Item.Kind.TENNIS: 0.14, Item.Kind.RIFLE: 0.11, Item.Kind.BAZOOKA: 1.3, Item.Kind.SNIPER: 1.3}
## These go on shooting for as long as the button is held.
const AUTOMATIC: Array[Item.Kind] = [Item.Kind.TENNIS, Item.Kind.RIFLE]
## Needs both hands.
const LONG: Array[Item.Kind] = [Item.Kind.RIFLE, Item.Kind.BAZOOKA, Item.Kind.SNIPER]
## How far the view zooms in when aiming, in degrees.
const ZOOMED_FOV := {Item.Kind.BLUNDERBUSS: 54.0, Item.Kind.TENNIS: 50.0, Item.Kind.RIFLE: 42.0, Item.Kind.BAZOOKA: 50.0, Item.Kind.SNIPER: 13.0}

enum Shot { NUTS, BALL, BULLET, ROCKET, SLUG, SHELL }

const SHOT_OF := {Item.Kind.BLUNDERBUSS: Shot.NUTS, Item.Kind.TENNIS: Shot.BALL, Item.Kind.RIFLE: Shot.BULLET, Item.Kind.BAZOOKA: Shot.ROCKET, Item.Kind.SNIPER: Shot.SLUG}
## What each does: metres per second, how fast it falls, and for how long it flies.
const SPEED: Array[float] = [30.0, 27.0, 95.0, 42.0, 240.0, 72.0]
const FALL: Array[float] = [9.0, 9.0, 1.0, 0.0, 0.0, 3.0]
const SECONDS: Array[float] = [0.7, 2.5, 1.6, 4.0, 1.1, 3.0]
## How close to the line of fire someone has to be for a shot to bend towards
## them, as a cosine. On foot and from a kart.
const HELP: Array[float] = [2.0, 0.998, 0.9992, 0.9996, 2.0, 2.0]
const HELP_DRIVING: Array[float] = [2.0, 0.95, 0.992, 0.992, 0.9985, 0.998]


static func is_one(kind: Item.Kind) -> bool:
	return kind >= Item.Kind.CLUB and kind != Item.Kind.GOLDEN_WHEEL


static func is_swung(kind: Item.Kind) -> bool:
	return kind in REACH


static func is_long(kind: Item.Kind) -> bool:
	return kind in LONG


static func is_gun(kind: Item.Kind) -> bool:
	return kind in RELOAD

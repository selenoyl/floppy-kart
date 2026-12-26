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
const AMMO := {Item.Kind.BLUNDERBUSS: 4, Item.Kind.TENNIS: 45}
const RELOAD := {Item.Kind.BLUNDERBUSS: 0.9, Item.Kind.TENNIS: 0.14}


static func is_one(kind: Item.Kind) -> bool:
	return kind >= Item.Kind.CLUB and kind != Item.Kind.GOLDEN_WHEEL


static func is_swung(kind: Item.Kind) -> bool:
	return kind in REACH


static func is_gun(kind: Item.Kind) -> bool:
	return kind in RELOAD

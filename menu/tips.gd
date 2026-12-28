class_name Tips
## Shown while a level loads. Some of them even help. Keep them short: a level
## may only take a second or two.

const ALL: Array[String] = [
	# Useful.
	"Hop as you leave a ramp to do a trick. Land it for a boost.",
	"Hit the gas right on GO for a boost. Too early and the engine chokes.",
	"Boosts stack. Pile up as many as you can.",
	"Orange drift sparks beat blue ones. Hold on a little longer.",
	"While drifting, steer the other way to swing across and keep your charge.",
	"Hold S while using an item to send it backward.",
	"Soda dropped behind you is a mine. Soda on foot is a bomb.",
	"A goose chases the nearest driver. That might be you.",
	"Superglue sticks both ways.",
	"Lost a wheel? A toolbox puts it back.",
	"Guns and jetpacks are hidden around the tracks.",
	"Guns work from the driver's seat. Aim with the mouse.",
	"The regulars at the poker table are test dummies too. They still bluff better than you.",
	"Losing at poker? Somebody at that table is within punching distance.",
	"Got the golden wheel? Click like your warranty depends on it.",
	"A jetpack has no off switch.",
	"The Big House: the bed is bouncy. The toaster is bouncier.",
	"Mini golf: green flag, further ahead. Red flag, further back. They swap.",
	"Boomtown: the first one over the bridge lights the fuse. Don't be second.",
	"Bridge out? Floor it.",
	"Camp Crumple: that tank isn't locked.",
	"Right click with a gun to look down the sights.",
	"Red rings on the road mean mortars. Be somewhere else.",
	"Fuel barrels don't like being shot. Drivers near fuel barrels like it less.",
	"The cargo plane is open at both ends.",
	"Crumple Mine: the carts' bridge is a shortcut. The carts think so too.",
	"The saloon is a shortcut. Wipe your wheels.",
	"Sand slows you down. Boost to get through it.",
	"Grab a kart with right click and hang on. It's yours in 2 seconds.",
	"Someone hanging on to your kart? Turn hard to shake them off.",
	"Hold left click to charge a haymaker. Let go to ruin someone's day.",
	"A trash can lid stops punches, clubs, nuts and tennis balls.",
	"You can cut the course. Just don't skip half a lap.",
	"Knocked-out dummies drop coins. This is not a suggestion.",
	"Red coins are worth 50.",
	"Golf and pool: click to get in position, then hold, drag back and let go.",
	"Press Q to drop what you're holding.",
	"Hold V to talk to whoever is close by. Trash talk works best at bumper range.",
	"Lose a fight by the edge and they may see you off. The track, that is.",
	"Going limp on purpose doesn't cost you any coins.",
	"Subject Zero does not move for karts. Go around.",
	# Not useful.
	"Wear your seat belt. We didn't.",
	"If you can read this, you are not currently crashing.",
	"The brake is the other one.",
	"Walls are not shortcuts. We checked 4,000 times.",
	"Airbags are best enjoyed from the outside.",
	"The chickens are fine.",
	"The army would like its tank back.",
	"Nowhere Rock: the laser blinks before it fires. That is the polite part.",
	"That was a warning shot. So were the other 59.",
	"The windmill was here first.",
	"The train has never been late. You have.",
	"Your arm will grow back. Probably.",
	"In case of fire, drive faster.",
	"Side effects may include flopping.",
	"Loading a more aerodynamic dummy.",
	"No dummies were harmed. They were extremely harmed. They're fine.",
	"Aim for the hay bales. There are no hay bales.",
	"Remember: the ground always wins.",
	"If you fall out of the tree, enjoy the view.",
	"The Dummy Dome has karts of its own. Switch between them like any other.",
	"In the Dummy Dome, hop without steering to jump. Hop again in the air to dodge.",
	"On Crash Island, the radio in the bunker calls in planes when its light is green.",
	"On Crash Island, jeeps and boats have room for friends. The first one in the back of a jeep gets the gun.",
	"On Crash Island, a landing boat is let down when its driver steps on it. Wait for your friends first.",
	"On Crash Island, sit down at an anti-air gun when you hear the siren. Aim a little ahead of the planes.",
	"On Crash Island there are planes on both ships and at both ends of the runway. They go where you look.",
	"On Crash Island, planes carry two bombs. Let go of them a little before the target.",
	"On Crash Island, jump out of a plane whenever you like. There is a parachute in your back.",
	"On Crash Island, stand by a flag to take it. More friends make it quicker.",
	"On Crash Island, press C to see through your dummy's eyes or over its shoulder.",
	"On Crash Island guns have magazines. Reload with R before you turn the corner. The mouse wheel swaps guns.",
	"In the Stunt Bowl, do one stunt right after another. Each more multiplies your points.",
	"In the Stunt Bowl, drifts score too. Long ones are worth much more than short ones.",
	"In the Stunt Bowl you can drive right up the walls. There is a deck on top.",
	"On Rush Hour, squeezing right past traffic gives a boost.",
	"A car carrier with its ramp down is a jump.",
	"Technically, everyone else is going the right way.",
	"You miss 100% of the pedestrians you don't aim for.",
]

static var _left: Array[String] = []


## A different one every time, until they have all been shown.
static func next() -> String:
	if _left.is_empty():
		_left = ALL.duplicate()
		_left.shuffle()
	var tip: String = _left.pop_back()
	return Gamepad.tip(tip)

extends "res://tools/make_explosives.gd"
## Builds items/machine_gun.tscn, the big one with the belt.
## Run: godot --headless --path . -s tools/make_machine_gun.gd

const STEEL := Color(0.13, 0.14, 0.15)
const OLIVE := Color(0.34, 0.4, 0.2)
const ORANGE := Color(1.0, 0.42, 0.08)
const BRASS := Color(0.86, 0.66, 0.24)


func _initialize() -> void:
	var ahead := Basis(Vector3.RIGHT, PI / 2.0)
	_start("MachineGun")
	_box("Body", Vector3(0.1, 0.15, 0.52), _at(0, 0, 0), STEEL)
	_box("Lid", Vector3(0.112, 0.045, 0.34), _at(0, 0.09, -0.06), STEEL.lightened(0.08))
	_box("Stock", Vector3(0.07, 0.12, 0.2), _at(0, -0.02, 0.35), OLIVE)
	_box("Butt", Vector3(0.075, 0.21, 0.12), _at(0, -0.045, 0.49), OLIVE)
	_box("Pad", Vector3(0.08, 0.215, 0.025), _at(0, -0.045, 0.56), STEEL)
	_box("Handle", Vector3(0.05, 0.17, 0.07), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, -0.15, 0.17)), STEEL)
	_box("Guard", Vector3(0.09, 0.08, 0.26), _at(0, -0.025, -0.38), OLIVE)
	_tube("Barrel", 0.026, 0.66, Transform3D(ahead, Vector3(0, 0.035, -0.58)), STEEL.lightened(0.05))
	# Rings that keep it cool.
	for i in 6:
		_tube("Ring%d" % i, 0.036, 0.018, Transform3D(ahead, Vector3(0, 0.035, -0.54 - i * 0.045)), STEEL)
	_tube("Gas", 0.018, 0.34, Transform3D(ahead, Vector3(0, -0.028, -0.66)), STEEL)
	_box("GasBlock", Vector3(0.045, 0.11, 0.045), _at(0, 0.002, -0.82), STEEL)
	_tube("Tip", 0.04, 0.09, Transform3D(ahead, Vector3(0, 0.035, -0.93)), ORANGE)
	# Folded up under the barrel.
	for side: float in [-1.0, 1.0]:
		_box("Leg%s" % ("L" if side < 0.0 else "R"), Vector3(0.018, 0.018, 0.36), _at(side * 0.034, -0.065, -0.65), STEEL.lightened(0.12))
		_box("Foot%s" % ("L" if side < 0.0 else "R"), Vector3(0.026, 0.04, 0.03), _at(side * 0.034, -0.07, -0.475), STEEL.lightened(0.12))
	_box("LegBar", Vector3(0.09, 0.03, 0.03), _at(0, -0.055, -0.82), STEEL)
	# To carry it by, off to the right so that it is not in front of the sights.
	_box("CarryPost", Vector3(0.05, 0.02, 0.025), _at(0.05, 0.05, -0.34), STEEL)
	_box("Carry", Vector3(0.028, 0.028, 0.15), _at(0.085, 0.05, -0.34), OLIVE)
	_box("Sight", Vector3(0.016, 0.1, 0.03), _at(0, 0.1, -0.82), STEEL)
	_box("Bead", Vector3(0.011, 0.028, 0.011), _at(0, 0.162, -0.82), ORANGE)
	_box("RearL", Vector3(0.013, 0.05, 0.02), _at(-0.024, 0.145, 0.08), STEEL)
	_box("RearR", Vector3(0.013, 0.05, 0.02), _at(0.024, 0.145, 0.08), STEEL)
	_box("RearFoot", Vector3(0.061, 0.018, 0.024), _at(0, 0.119, 0.08), STEEL)
	_box("Box", Vector3(0.13, 0.15, 0.17), _at(-0.115, -0.105, -0.06), OLIVE.darkened(0.15))
	_box("BoxLid", Vector3(0.138, 0.02, 0.178), _at(-0.115, -0.028, -0.06), OLIVE)
	# The belt comes out of the box and goes in at the side.
	for i in 5:
		var share := i / 4.0
		var turn := lerpf(0.0, 1.25, share)
		var at := Vector3(-0.118 + 0.075 * share * share, -0.01 + 0.085 * sin(share * PI / 2.0), -0.06)
		_tube("Round%d" % i, 0.0125, 0.1, Transform3D(ahead, at), BRASS)
		_box("Link%d" % i, Vector3(0.03, 0.012, 0.045), Transform3D(Basis(Vector3.BACK, turn), at), STEEL)
	_finish("machine_gun")
	quit()


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

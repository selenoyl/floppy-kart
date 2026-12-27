"""Writes the scenes of the Stunt Bowl. Run from anywhere with the project
folder as the only argument. The stadium itself is built by stunt_shell.gd."""
import math
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])


def at(x, y, z, turn=0):
    """Turned by quarters around y."""
    c, s = round(math.cos(turn * math.pi / 2), 5), round(math.sin(turn * math.pi / 2), 5)
    return f"transform = Transform3D({c}, 0, {s}, 0, 1, 0, {-s}, 0, {c}, {x}, {y}, {z})"


def bowl():
    base = (ROOT / "soccer/soccer_arena.tscn").read_text()
    environment = base[base.index('[sub_resource type="ShaderMaterial" id="s0"]'):base.index('[sub_resource type="PhysicsMaterial" id="s3"]')]
    environment = environment.replace("fog_density = 0.0011", "fog_density = 0.0007")
    paper = base[base.index('[sub_resource type="StandardMaterial3D" id="s7"]'):base.index('[sub_resource type="StandardMaterial3D" id="s9"]')]
    lights = base[base.index('[node name="Environment"'):base.index('[node name="Karts"')].replace("directional_shadow_max_distance = 90.0", "directional_shadow_max_distance = 110.0")
    confetti = base[base.index('[node name="Confetti"'):base.index('[node name="Cheer"')]
    used = [
        ("Script", "stunts/stunt_bowl.gd", "bowl"), ("Script", "dummies/player_input.gd", "input"), ("Script", "levels/follow_camera.gd", "camera"),
        ("PackedScene", "dummies/dummy.tscn", "dummy"), ("PackedScene", "levels/hud.tscn", "hud"), ("PackedScene", "levels/boost_pad.tscn", "pad"),
        ("PackedScene", "items/item_crate.tscn", "crate"), ("Script", "items/weapon_spot.gd", "weapon"), ("Script", "karts/kart_stats.gd", "stats"),
        ("Resource", "karts/stats/office_chair.tres", "chair"), ("Resource", "karts/stats/bathtub.tres", "tub"), ("Resource", "karts/stats/shopping_trolley.tres", "trolley"),
        ("Shader", "golf/sky.gdshader", "e13"), ("Texture2D", "levels/noise.png", "e14"), ("AudioStream", "sounds/cheer.wav", "cheer"),
        ("PackedScene", "ads/billboard_dentissimo.tscn", "ad0"), ("PackedScene", "ads/billboard_ohmy.tscn", "ad1"), ("PackedScene", "ads/billboard_brickwell.tscn", "ad2"),
        ("PackedScene", "levels/cone.tscn", "cone"), ("PackedScene", "levels/cardboard_box.tscn", "box"),
    ]
    out = ["[gd_scene format=3]\n"]
    out += [f'[ext_resource type="{kind}" path="res://{path}" id="{key}"]' for kind, path, key in used]
    out += ["", environment + paper]
    node = lambda name, parent, body="", kind='type="Node3D"': out.append(f'[node name="{name}" {kind}{f" parent={chr(34)}{parent}{chr(34)}" if parent else ""}]\n{body}\n')
    thing = lambda name, parent, key, body: out.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{key}")]\n{body}\n')
    node("StuntBowl", "", 'script = ExtResource("bowl")\ngarage = Array[ExtResource("stats")]([ExtResource("chair"), ExtResource("tub"), ExtResource("trolley")])')
    out.append(lights)
    for name in ["Karts", "Springs", "Pins"]:
        node(name, ".")
    thing("Player", ".", "dummy", at(0, 0.1, 36))
    out.append('[node name="PlayerInput" type="Node" parent="Player" node_paths=PackedStringArray("camera")]\nscript = ExtResource("input")\ncamera = NodePath("../../FollowCamera")\n')
    out.append('[node name="FollowCamera" type="Camera3D" parent="." node_paths=PackedStringArray("target")]\ncurrent = true\nfar = 420.0\nscript = ExtResource("camera")\ntarget = NodePath("../Player")\n')
    node("Pads", ".")
    # Turned by half, a pad boosts towards positive z.
    pads = [(-43, 55, 0), (-33.4, 28.2, 0.3), (-20, -31, 0), (42, 57, 0), (42, -31, 2), (-48.4, -51, 2.3), (0, 31, 0),
            (50, 20, 3), (-54, -5, 1), (27, 46, 0)]
    for i, (x, z, turn) in enumerate(pads):
        thing(f"Pad{i}", "Pads", "pad", at(x, 0.02, z, turn) + "\nseconds = 1.0")
    # On the crest of the tower, to get over the hill from there.
    thing("PadTop", "Pads", "pad", at(0, 12.5, -61.6, 2) + "\nseconds = 1.3")
    node("ItemCrates", ".")
    top = 7.44
    crates = [(-3, 3.52, 0), (3, 3.52, 0), (0, 3.52, 3), (0, 3.52, -3), (-10, 0, 72), (10, 0, 72), (35, 0, -12), (-27, 0, 22), (-27, 0, -22), (35, 0, -45), (-52, 0, 60),
              (66, top, 0), (-66, top, 0), (0, top, 99), (0, top, -99), (66, top, 45), (-66, top, -45)]
    for i, (x, y, z) in enumerate(crates):
        thing(f"Crate{i}", "ItemCrates", "crate", at(x, y, z))
    node("Weapons", ".")
    # Tennis cannon, blunderbuss, jetpack, bazooka, golf club, trash can lid.
    weapons = [(8, 0.3, 48, 19), (-8, 0.3, 48, 18), (66, top + 0.3, 20, 21), (-66, top + 0.3, 20, 21), (0, 3.8, 0, 24), (20, top + 0.3, -99, 19), (-20, top + 0.3, 99, 21), (14, 0.3, 48, 15), (-14, 0.3, 48, 16)]
    for i, (x, y, z, kind) in enumerate(weapons):
        node(f"Spot{i}", "Weapons", at(x, y, z) + f'\nscript = ExtResource("weapon")\nkind = {kind}\nseconds = 12.0', 'type="Marker3D"')
    node("Props", ".")
    for i in range(8):
        thing(f"Cone{i}", "Props", "cone", at([-38.4, -47.6][i % 2], 0, 51.5) if i < 2 else at([18, 26][i % 2], 0, -47 + (i // 2)) if i < 4 else at([-16, -24][i % 2], 0, -34.5) if i < 6 else at([36, 48][i % 2], 0, 54))
    for i, (x, y) in enumerate([(-1.7, 0), (-0.55, 0), (0.6, 0), (-1.1, 1), (0.05, 1), (-0.5, 2)]):
        thing(f"Box{i}", "Props", "box", at(-30 + x, 0.5 + y * 0.92, 70))
    node("Ads", ".")
    for i, z in enumerate([-44, 0, 44]):
        thing(f"AdL{i}", "Ads", f"ad{i}", at(-79.2, 13.45, z, 1))
        thing(f"AdR{i}", "Ads", f"ad{(i + 1) % 3}", at(79.2, 13.45, z, 3))
    out.append(confetti)
    node("Cheer", ".", 'stream = ExtResource("cheer")\nvolume_db = -9.0', 'type="AudioStreamPlayer"')
    thing("HUD", ".", "hud", "")
    (ROOT / "stunts/stunt_bowl.tscn").write_text("\n".join(out))


def pin():
    # A bowling pin about as tall as a kart is long.
    outline = [(0.0, 0.0), (0.33, 0.0), (0.42, 0.25), (0.55, 0.75), (0.5, 1.15), (0.3, 1.65), (0.22, 1.95), (0.3, 2.25), (0.3, 2.45), (0.16, 2.66), (0.0, 2.72)]
    (ROOT / "stunts/pin.tscn").write_text(f"""[gd_scene format=3]

[ext_resource type="Script" path="res://levels/loose_thing.gd" id="e0"]
[ext_resource type="AudioStream" path="res://sounds/grab.wav" id="e1"]
[ext_resource type="Script" path="res://stunts/pin_mesh.gd" id="e2"]

[sub_resource type="CylinderShape3D" id="s0"]
height = 1.5
radius = 0.46

[sub_resource type="CapsuleShape3D" id="s1"]
height = 1.5
radius = 0.27

[node name="Pin" type="RigidBody3D" groups=["props"]]
collision_layer = 32
collision_mask = 63
mass = 14.0
center_of_mass_mode = 1
center_of_mass = Vector3(0, 0.85, 0)
script = ExtResource("e0")

[node name="Mesh" type="MeshInstance3D" parent="."]
script = ExtResource("e2")

[node name="Shape" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.75, 0)
shape = SubResource("s0")

[node name="NeckShape" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.96, 0)
shape = SubResource("s1")

[node name="Knock" type="AudioStreamPlayer3D" parent="."]
unit_size = 9.0
max_distance = 70.0
stream = ExtResource("e1")
""")
    spots = ", ".join(f"Vector2({r}, {h})" for r, h in outline)
    (ROOT / "stunts/pin_mesh.gd").write_text(f"""extends MeshInstance3D
## A bowling pin with two red bands.

const OUTLINE: Array[Vector2] = [{spots}]
const SIDES := 16
const WHITE := Color(0.97, 0.95, 0.9)
const RED := Color(0.85, 0.1, 0.1)
## The band goes between these heights.
const BAND := Vector2(1.6, 2.0)

static var _made: Mesh


func _init() -> void:
	if _made == null:
		_made = _make()
	mesh = _made


func _make() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in OUTLINE.size() - 1:
		var low := OUTLINE[i]
		var high := OUTLINE[i + 1]
		var along := high - low
		var color := RED if low.y >= BAND.x and high.y <= BAND.y else WHITE
		for side in SIDES:
			var one := TAU * side / SIDES
			var two := TAU * (side + 1) / SIDES
			var corners := [[low, one], [low, two], [high, two], [high, one]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var angle: float = corners[k][1]
				var out := Vector3(cos(angle), 0, sin(angle))
				tool.set_normal((out * along.y - Vector3.UP * along.x).normalized())
				tool.set_color(color)
				tool.add_vertex(out * corners[k][0].x + Vector3.UP * corners[k][0].y)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.35
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()
""")


bowl()
pin()

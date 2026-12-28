"""Writes the scene of the roller rink. Run from anywhere with the project
folder as the only argument. The hall itself is built by rink_shell.gd."""
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
TOP = 7.44


def at(x, y, z, turn=0):
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][turn % 4]
    return f"transform = Transform3D({c}, 0, {s}, 0, 1, 0, {-s}, 0, {c}, {x}, {y}, {z})"


used = [
    ("Script", "rink/roller_rink.gd", "rink"), ("Script", "dummies/player_input.gd", "input"), ("Script", "levels/follow_camera.gd", "camera"),
    ("PackedScene", "dummies/dummy.tscn", "dummy"), ("PackedScene", "levels/hud.tscn", "hud"), ("PackedScene", "levels/boost_pad.tscn", "pad"),
    ("PackedScene", "items/item_crate.tscn", "crate"), ("Script", "items/weapon_spot.gd", "weapon"), ("Script", "karts/kart_stats.gd", "stats"),
    ("Resource", "karts/stats/office_chair.tres", "chair"), ("Resource", "karts/stats/bathtub.tres", "tub"), ("Resource", "karts/stats/shopping_trolley.tres", "trolley"),
    ("AudioStream", "sounds/cheer.wav", "cheer"), ("AudioStream", "sounds/go.wav", "go"), ("AudioStream", "sounds/whistle_stop.wav", "whistle"),
    ("PackedScene", "levels/cone.tscn", "cone"),
]
out = ["[gd_scene format=3]\n"]
out += [f'[ext_resource type="{kind}" path="res://{path}" id="{key}"]' for kind, path, key in used]
out.append("""
[sub_resource type="Environment" id="hall"]
background_mode = 1
background_color = Color(0.05, 0.03, 0.1, 1)
ambient_light_source = 2
ambient_light_color = Color(0.74, 0.68, 1, 1)
ambient_light_energy = 0.75
tonemap_mode = 2
tonemap_exposure = 1.08
tonemap_white = 4.0
glow_enabled = true
glow_intensity = 0.8
glow_strength = 1.0
glow_bloom = 0.03
glow_hdr_threshold = 1.0
adjustment_enabled = true
adjustment_contrast = 1.05
adjustment_saturation = 1.12
""")


def node(name, parent, body="", kind='type="Node3D"'):
    above = f' parent="{parent}"' if parent else ""
    out.append(f'[node name="{name}" {kind}{above}]\n{body}\n')


def thing(name, parent, key, body):
    out.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{key}")]\n{body}\n')


node("RollerRink", "", 'script = ExtResource("rink")\ngarage = Array[ExtResource("stats")]([ExtResource("chair"), ExtResource("tub"), ExtResource("trolley")])')
node("Environment", ".", 'environment = SubResource("hall")', 'type="WorldEnvironment"')
# Steep, like lamps on the ceiling. The ceiling has no shadow of its own.
node("Light", ".", "transform = Transform3D(0.88295, -0.44147, 0.15979, 0, 0.34034, 0.94030, -0.46947, -0.83025, 0.30051, 0, 20, 0)\n"
     "light_color = Color(1, 0.95, 0.98, 1)\nlight_energy = 0.75\nshadow_enabled = true\nshadow_bias = 0.05\ndirectional_shadow_mode = 0\ndirectional_shadow_max_distance = 70.0", 'type="DirectionalLight3D"')
for name in ["Karts", "Springs", "Pins"]:
    node(name, ".")
thing("Player", ".", "dummy", at(33, 0.1, 30))
out.append('[node name="PlayerInput" type="Node" parent="Player" node_paths=PackedStringArray("camera")]\nscript = ExtResource("input")\ncamera = NodePath("../../FollowCamera")\n')
out.append('[node name="FollowCamera" type="Camera3D" parent="." node_paths=PackedStringArray("target")]\ncurrent = true\nfar = 260.0\nscript = ExtResource("camera")\ntarget = NodePath("../Player")\n')
node("Pads", ".")
# Turned by half, a pad boosts towards positive z; by one quarter, to the left.
pads = [(33, 4, 0), (-33, -8, 2), (23, 33.5, 0), (23, -29.5, 2), (-25, 21.5, 0), (-20, 36, 3), (0, -57, 1), (0, 57, 3), (0, 19, 0), (0, -19, 2)]
for i, (x, z, turn) in enumerate(pads):
    thing(f"Pad{i}", "Pads", "pad", at(x, 0.02, z, turn) + "\nseconds = 1.0")
node("ItemCrates", ".")
crates = [(-2.5, 3.02, 0), (2.5, 3.02, 0), (0, 3.02, 2.5), (0, 3.02, -2.5), (8, 0, -50), (-8, 0, -50), (8, 0, 49), (-4, 0, 49), (-34, 0, 30), (34, 0, -30), (-9, 0, 25), (9, 0, -25),
          (50, TOP, 20), (-50, TOP, -20), (50, TOP, -40), (-50, TOP, 40), (18, TOP, -74), (-18, TOP, 74)]
for i, (x, y, z) in enumerate(crates):
    thing(f"Crate{i}", "ItemCrates", "crate", at(x, y, z))
node("Weapons", ".")
# Tennis cannon, blunderbuss, jetpack, golf club, trash can lid.
weapons = [(0, 3.3, 0, 21), (50, TOP + 0.3, 40, 19), (-50, TOP + 0.3, -40, 18), (-18, TOP + 0.3, -74, 21), (18, TOP + 0.3, 74, 19), (-14, 0.3, 27, 15), (14, 0.3, -27, 16)]
for i, (x, y, z, kind) in enumerate(weapons):
    node(f"Spot{i}", "Weapons", at(x, y, z) + f'\nscript = ExtResource("weapon")\nkind = {kind}\nseconds = 12.0', 'type="Marker3D"')
node("Props", ".")
for i, (x, z) in enumerate([(18, 30), (28, 30), (-30, 18), (-20, 18), (15.5, -29.5), (15.5, -42.5), (-18, 29.8), (-18, 42.2)]):
    thing(f"Cone{i}", "Props", "cone", at(x, 0, z))
for name, key, volume in [("Cheer", "cheer", -9.0), ("Go", "go", -4.0), ("Whistle", "whistle", -4.0)]:
    node(name, ".", f'stream = ExtResource("{key}")\nvolume_db = {volume}', 'type="AudioStreamPlayer"')
thing("HUD", ".", "hud", "")
(ROOT / "rink/roller_rink.tscn").write_text("\n".join(out))

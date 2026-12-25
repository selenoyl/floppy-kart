# Floppy Kart

Crash test dummies, terrible karts. Working title.

## Play

1. Install Godot 4.8 or newer (the standard version).
2. In Godot, choose Import and pick `project.godot`.
3. Press F5.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Accelerate / brake and reverse | W / S | Right / left trigger |
| Steer | A / D | Left stick |
| Flip upright | R | Back |
| Next kart | Tab | Y |

## Change how a kart handles

Open a file in `karts/stats` and edit the numbers in the Inspector. To add a kart,
duplicate one, give it a body scene, and add it to the Garage list on the root node of
`levels/test_box.tscn`.

## Test

    godot --headless --fixed-fps 60 --path . -s tests/drive_test.gd

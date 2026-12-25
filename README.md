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
| Hop / drift | Space, hold while turning | A |
| Flip upright | R | Back |
| Next kart | Tab | Y |
| Tuning sliders | T | |

Hold a drift until the sparks turn blue or orange, then let go for a boost. Orange lasts longer.

## Change how a kart handles

Press T while playing, move the sliders, and press Save to write them to that kart's file.
Saving works when you run the game from the Godot editor. You can also edit the files in
`karts/stats` directly. To add a kart,
duplicate one, give it a body scene, and add it to the Garage list on the root node of
`levels/test_box.tscn`.

## Test

    godot --headless --fixed-fps 60 --path . -s tests/drive_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/stunt_test.gd

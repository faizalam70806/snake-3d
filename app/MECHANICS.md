# Snake / Third Dimension

This is the existing Godot snake project upgraded to a 3D arena. `main.gd`
retains the grid simulation, scoring, collision rules, input buffering, saved
high score, and procedural sounds. `arena.gd` supplies the 3D meshes, camera,
lighting, animation, effects, and interface. No downloaded assets or plugins
are required.

## Run

Open `project.godot` in Godot 4.4 or later and press F6 (main scene) or F5.
The title screen waits until you press Space, Enter, a direction, or the
Enter the arena button.

- Arrows / WASD: steer on the board (up moves toward the far edge).
- On-screen arrow buttons: mouse or touch steering.
- Space / P / Escape: pause and resume.
- R / Restart: new round. Space also restarts after a loss.
- Sound button: mute or unmute effects.
- Losing application focus pauses an active game.

## Rules

The board has 24 × 20 cells. Start with three segments moving right from
(6, 10). Red fruit gives 10 points and one segment; golden fruit gives 30
points and one segment. Golden fruit has a 20% spawn chance after eating red
fruit and lasts seven seconds of active play. The initial movement interval
is 0.14 seconds, decreasing by 0.003 per fruit to a minimum of 0.07.

Two turns can be buffered. Immediate reversals are rejected. Walls and body
collisions end the round; moving into a tail cell that vacates is allowed.
Filling all 480 cells wins. Pause freezes movement and the bonus timer.
Personal best is saved locally in `user://snake_highscore.dat`.

## Validation

`godot --headless --path app --script res://tests/gameplay_test.gd`

From this project's parent directory, the command runs deterministic checks
for movement, growth, score display, direction buffering, wall/body/tail
collisions, bonus fruit, pause/resume, restart, and full-board victory.

The original CLI hooks are retained:
`-- --self-test /tmp/snake-test.json` and
`-- --screenshot /tmp/snake-preview.png` (requires a graphical display).
Test and screenshot modes do not write the personal best.

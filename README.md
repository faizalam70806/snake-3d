# Snake / Third Dimension

[![Play in your browser](https://img.shields.io/badge/▶_play-in_your_browser-b9f77a?style=for-the-badge)](https://faizalam70806.github.io/snake-3d/)

A classic snake game in a lit 3D arena, built with Godot. This project extends
the original snake game's movement, scoring, collision rules, and generated
sound effects with 3D graphics and a new interface.

[![3D snake arena](capture/snake-3d.png)](https://faizalam70806.github.io/snake-3d/)

## Play

### In your browser

Open **[faizalam70806.github.io/snake-3d](https://faizalam70806.github.io/snake-3d/)** and press
**Space** or click **Enter the arena**. Nothing to install: it runs in any
current browser with WebGL 2. It plays best with a keyboard; on a phone,
hold it sideways and steer with the on-screen arrows.

### In Godot

1. Install Godot 4.4 or later (verified with Godot 4.4.1).
2. Import `app/project.godot` in Godot's project manager.
3. Open the project and press **F5**.
4. Press **Space** or click **Enter the arena**.

No external assets, plugins, or package installation are needed.

| Control | Action |
| --- | --- |
| WASD / arrow keys | Steer along the board |
| On-screen arrows | Mouse or touch steering |
| Space / P / Escape | Pause or resume |
| R / Restart button | Start a new round |
| Space after game over | Play again |
| Sound button | Mute or unmute effects |

Eat fruit to grow. Normal fruit awards 10 points, and timed golden fruit
awards 30. Each fruit increases the pace. Avoid the walls and your own body;
fill all 480 cells to win. Your personal best is saved locally (in the
browser's storage on the web version). Switching away from the application
or browser tab pauses an active game.

## Project files

- `app/project.godot` — engine configuration and project entry point.
- `app/export_presets.cfg` — single-threaded Web export preset.
- `app/main.tscn` — main scene.
- `app/main.gd` — gameplay, input, score persistence, and CLI checks.
- `app/arena.gd` — 3D arena, snake, food, lighting, effects, and interface.
- `app/sound_generator.gd` — procedural sound effects.
- `app/icon.svg`, `app/icon.svg.import`, and `app/*.uid` — project icon,
  import settings, and stable resource identifiers.
- `app/MECHANICS.md` and `app/mechanics.json` — game rules and parameters.
- `app/tests/gameplay_test.gd` — 23 deterministic gameplay checks.
- `capture/snake-3d.png` — staged gameplay preview.
- `.github/workflows/pages.yml` — builds the web version and deploys it to
  GitHub Pages.

Godot regenerates its `.godot` cache when importing the project. The root
`.gitignore` excludes editor caches and unrelated local workspace records.

## Command-line use

Run these commands from the repository root with your Godot executable on
PATH as `godot` (use `godot4` or its absolute path if necessary):

```bash
# Launch the game.
godot --path app

# Run gameplay checks.
godot --headless --path app --script res://tests/gameplay_test.gd

# Run the original movement, food, and HUD self-test.
godot --headless --path app -- --self-test /tmp/snake-test.json

# Capture a staged preview; requires a graphical display.
godot --path app -- --screenshot /tmp/snake-preview.png

# Export the web version (needs the Godot 4.4.1 Web export template).
godot --headless --path app --export-release Web "$PWD/build/web/index.html"
```

## Publishing

The web version is built from `app/` by GitHub Actions on every push to
`main` that changes the game, and published to GitHub Pages. It uses
Godot's single-threaded Web template, so it needs no cross-origin isolation
headers and runs on any static host: serve the exported `build/web` folder
to try a local build.

For a standalone desktop download, export the project for the target
platform from Godot and attach that build to a GitHub Release.

## Feedback

If you enjoyed it, a ⭐ helps other people find it. Found a bug or have an idea for a new mode? Open an [issue](https://github.com/faizalam70806/snake-3d/issues).

## License

[MIT](LICENSE).

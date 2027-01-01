# Powerless: The Secrets of Ilya — Godot 4 port

This folder is the native Godot 4 project. It is separate from the web game in the parent folder.
The web game files are not used at runtime here. Art and voices were baked from the web game.

## Run

Use the portable Godot 4.8 editor in `tools/godot/` (ignored by git):

```
tools/godot/Godot_v4.8-stable_win64.exe --path godot            # play
tools/godot/Godot_v4.8-stable_win64.exe --path godot --editor   # open in the editor
```

Or open `godot/project.godot` in any Godot 4.4+ editor.

## Tests (headless)

```
tools/godot/Godot_v4.8-stable_win64.exe --headless --path godot -s res://tests/test_rules.gd
tools/godot/Godot_v4.8-stable_win64.exe --headless --path godot -s res://tests/smoke.gd
```

- `test_rules.gd`: rules, saves, endings, river, roads, reachability, voice hashes (ported from `tests/*.test.ts` plus voice check).
- `smoke.gd`: builds the real scene and drives the UI flows (menu, prologue, dialogue, wrong/right puzzle, chapter advance, board, atlas, satchel, pause, timeline, settings, help, ending).

Note: the smoke test writes `user://ilya-save.json`. Delete it after a test run if you do not want a Continue button on first launch.

## Regenerating assets from the web code

```
node tools/export/export_data.mjs    # src/story.ts + src/lines.ts -> godot/data/*.json
node tools/bake/bake.mjs             # Canvas art (high-res) -> godot/assets/art/*.png + manifest.json
python tools/bake/ui_gen.py          # web CSS UI textures -> godot/assets/ui/*.png
python tools/check_voice.py          # checks that every spoken line has a voice file
```

Voices in `godot/assets/voice/` were decoded from `public/voice.js` (same hash keys as the web game).

## Layout and scaling

The game sets `content_scale_mode` to canvas items with factor 1 on desktop and the screen
density on mobile. The logical size is therefore the window size in CSS-like pixels, the same
as the web page. Breakpoints match the web CSS: compact at width <= 700 or height <= 520,
short screens at height <= 520 or mobile landscape. World zoom, font sizes, sheet widths and
grid columns follow the same rules as the web version.

## Screenshots

`tests/shots.gd` opens the real scene in a window, saves 1280x720, 520x900 and 900x420 PNGs
to `tools/shots/godot/` for comparison with the web screenshots in `tools/shots/preview/`.

## Structure

```
godot/
  project.godot, export_presets.cfg
  scenes/main.tscn            root scene (script: scripts/game.gd)
  scripts/game.gd             state, UI screens, dialogue flow, saves, settings, input
  scripts/ui_kit.gd           fonts, 9-slice styles, theme (buttons, scroll panels, scrollbar, progress)
  scripts/world_view.gd       map, camera, player, NPCs, effects, pins, arrows, input
  scripts/room_view.gd        room backgrounds, flames, dust, actors
  scripts/splash.gd           animated splash screen and Begin button
  scripts/synth.gd            software synth at 44.1 kHz (music, ambience, effects, UI blips, haptics) from src/audio.ts
  scripts/voice.gd            voice lookup and playback (FNV-1a hash)
  scripts/rules.gd            pure rules and collision (from src/state.ts + art.ts)
  scripts/board_lines.gd      evidence board link lines
  data/story.json, lines.json exact text and data exported from the web sources
  assets/art/*.png            high-res baked map, portraits, sprites, rooms, clouds + manifest.json
  assets/ui/*.png             generated 9-slice cards, scroll panels, pins, icons, scrollbar
  assets/fonts/*.ttf          Crimson Text (SIL Open Font License)
  assets/voice/*.mp3          85 voice lines + manifest.json
  tests/                      headless tests + screenshot harness (shots.gd)
```

Saves: `user://ilya-save.json` with the same JSON shape as the web `localStorage` key `ilya-save`.
Settings: `user://ilya-settings.json` (arrows, fx, calm, ui sounds, vibration, tour seen).

## Not yet verified

- Touch input and performance on a real phone or emulator.
- Audio by ear (synth port and voice balance); voice files and timing fallbacks are tested by code.
- Exported builds (export templates are not installed).
- Final side-by-side check of every screen at every size; desktop, compact and short layouts were checked with the screenshot harness.

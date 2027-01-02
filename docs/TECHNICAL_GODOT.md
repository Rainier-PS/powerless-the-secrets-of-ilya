# Powerless: The Secrets of Ilya — Technical Documentation (Godot)

Status: 2 January 2027. Route: standalone version, Godot 4.8, isolated in the `godot/` folder. The web game is unchanged and still passes its tests and build.

## 1. Overview

This folder is the native Godot 4 project. It is separate from the web game in the parent folder. The web game files are not used at runtime here. Art and voices were baked from the web game.

- Engine: Godot 4.8 (GDScript).
- Portable editor: `tools/godot/Godot_v4.8-stable_win64.exe` (git-ignored).
- Open any Godot 4.4+ editor with `godot/project.godot`.

## 2. Run

```
tools/godot/Godot_v4.8-stable_win64.exe --path godot            # play
tools/godot/Godot_v4.8-stable_win64.exe --path godot --editor   # open in the editor
```

## 3. Tests (headless)

```
tools/godot/Godot_v4.8-stable_win64.exe --headless --path godot -s res://tests/test_rules.gd
tools/godot/Godot_v4.8-stable_win64.exe --headless --path godot -s res://tests/smoke.gd
```

- `test_rules.gd`: rules, saves, endings, river, roads, reachability, voice hashes (based on `tests/*.test.ts` plus voice check).
- `smoke.gd`: builds the real scene and drives the UI flows (menu, prologue, dialogue, wrong/right puzzle, chapter advance, board, atlas, satchel, pause, timeline, settings, help, ending).

Note: the smoke test writes `user://ilya-save.json`. Delete it after a test run if you do not want a Continue button on first launch.

## 4. Regenerating assets from the web code

```
node tools/export/export_data.mjs    # src/story.ts + src/lines.ts -> godot/data/*.json
node tools/bake/bake.mjs             # Canvas art (high-res) -> godot/assets/art/*.png + manifest.json
python tools/bake/ui_gen.py          # web CSS UI textures -> godot/assets/ui/*.png
python tools/check_voice.py          # checks that every spoken line has a voice file
```

Voices in `godot/assets/voice/` were decoded from `public/voice.js` (same hash keys as the web game).

## 5. Layout and scaling

The game sets `content_scale_mode` to canvas items with factor 1 on desktop and the screen density on mobile. The logical size is therefore the window size in CSS-like pixels, the same as the web page. Breakpoints match the web CSS: compact at width <= 700 or height <= 520, short screens at height <= 520 or mobile landscape. World zoom, font sizes, sheet widths and grid columns follow the same rules as the web version.

## 6. What is done

| Item | Where | Notes |
|---|---|---|
| Godot 4.8-stable portable (Windows editor) | `tools/godot/Godot_v4.8-stable_win64.exe` | Runs. Folder is git-ignored. |
| 85 voice lines as MP3 + manifest | `godot/assets/voice/` | Decoded from `public/voice.js`. Lookup uses the same hash. |
| 91 high-res art PNGs + manifest | `godot/assets/art/` | Re-baked at 4x map, 4x rooms, 2x portraits, 2x clouds, 4x nearest sprites; mipmaps on. A smaller `map_mobile.png` is used by the atlas. |
| UI textures, font | `godot/assets/ui/`, `godot/assets/fonts/` | Cards, scroll panels, pins, icons, scrollbar, progress bar and vignette generated from the web CSS (`tools/bake/ui_gen.py`); Crimson Text fonts (OFL). |
| UI kit and responsive layout | `godot/scripts/ui_kit.gd`, `game.gd` | 9-slice parchment buttons, scroll panels with rods, wall board, pins, icons. Logical size equals window size in CSS pixels (content scale factor = screen density on mobile), so compact (<= 700 px or <= 520 px) and short layouts match the web CSS breakpoints. |
| Story and text data | `godot/data/story.json`, `lines.json` | Exported from `src/story.ts` and `src/lines.ts` by `tools/export/export_data.mjs`. Exact text. |
| Rules, collision, saves | `godot/scripts/rules.gd` | Based on `src/state.ts` and the collision part of `src/art.ts`. |
| Software synth | `godot/scripts/synth.gd` | Based on `src/audio.ts` at 44.1 kHz with biquad noise filters: music loop, 5 chapter keys, zone ambience, all effects (new UI, back, clue and bad sounds), ducking, mute, hold. UI blips use a separate player so they still play while the game is paused. Haptic vibration on clue, bad, UI and back actions. Button-sound and vibration settings. |
| Splash screen | `godot/scripts/splash.gd` | Animated night sky (twinkling stars, clouds, embers), emblem with rotating ring, title, hero portraits, gold frame and Begin button. Matches the web splash layout on desktop, compact and short screens. |
| First-time tour | `godot/scripts/game.gd` | Six-step spotlight tour (hero, chapter plaque, map, evidence, satchel, menu) after the prologue, and Take the tour in Help. Saved in settings as `toured`. |
| Voices | `godot/scripts/voice.gd` | FNV-1a hash lookup, 2.4 s fallback, duck music, pause on hidden window. |
| World view | `godot/scripts/world_view.gd` | Baked map, camera follow and clamp, zoom by screen size, keyboard/mouse/touch movement, collision slide, footsteps, actors, guards, rain, waterfall, fountains, smoke, lamps, shades, motes, wind, lead diamonds, wayfinder arrows with name tag, touch joystick ring. |
| Rooms | `godot/scripts/room_view.gd` | Baked room backgrounds, bobbing actors, flame glow and shapes, dust. |
| UI screens | `godot/scripts/game.gd`, `board_lines.gd` | Menu, hero picker, prologue cinema, flyover with Skip, chapter cards, HUD with goal box and dock, Examine button, dialogue with portrait, typing and choices, evidence board with link lines, travel atlas with pins (locked pins show a lock icon and add the place name beside it when tapped), satchel, pause menu, timeline with progress bar, settings, help, thin-case warning, ending cards, `Step away`. |
| Input and keys | `godot/scripts/game.gd`, `world_view.gd` | WASD/arrows, E/Space/Enter advance or examine, Esc close or pause, H/M/J/I shortcuts. Mouse hold walks, touch drag is a joystick, touch tap walks to a point, arrow pin click shows the name. |
| Save and settings | `user://ilya-save.json`, `user://ilya-settings.json` | Same save JSON shape as the web `localStorage` key `ilya-save`. Settings: arrows, effects, reduced motion. |
| Export presets | `godot/export_presets.cfg` | Windows, Linux, macOS, Android, iOS, Web. Builds are not tested: export templates are not installed. |
| Headless rules tests | `godot/tests/test_rules.gd` | All pass: 3 endings for both heroes, save validation, puzzles, river and bridges, roads clear, all leads reachable, 85 of 85 voice hashes and files. |
| Headless UI smoke test | `godot/tests/smoke.gd` | All 36 checks pass: menu, hero picker, prologue, chapter card, room, wrong answer retry, right answer, clue, chapter advance, board connect with real cards, atlas travel, satchel, pause freeze, timeline, settings toggles, help, ending card, save file. |
| Screenshot harness | `godot/tests/shots.gd` | Saves desktop (1280x720), compact (520x900) and short (900x420) screenshots to `tools/shots/godot/`. Compared by eye with web reference shots in `tools/shots/preview/`. |
| Code comments | all `godot/**/*.gd`, `project.godot` | Removed per request. Only plain code remains. |

## 7. Known small differences from the web build

- Audio: voices are the same MP3 files; the synth runs at 44.1 kHz like the web. Voice timing uses file length plus a 1 s guard with a 2.4 s minimum fallback.
- Atlas map and room scenes use nearest filtering on the pixel art, like the web `image-rendering: pixelated`; other art uses linear filtering with mipmaps for smooth scaling.
- Vignette is a per-pixel shader that matches the web 130 px blur / 24 px spread inset shadow (the old baked texture caused ring banding).
- Focus ring and minor animation timings can differ.

## 8. Structure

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

## 9. Screenshots

`tests/shots.gd` opens the real scene in a window, saves 1280x720, 520x900 and 900x420 PNGs to `tools/shots/godot/` for comparison with the web screenshots in `tools/shots/preview/`.

## 10. What you need to do

Nothing is needed to continue. For later builds and checks:

1. **Export templates** (about 1 GB): download `Godot_v4.8-stable_export_templates.tpz` from the Godot site and install from the editor (Editor > Manage Export Templates).
2. **Android build:** Android Studio or command-line tools plus JDK 17.
3. **iOS build:** a Mac with Xcode. Not possible on Windows.
4. **Testing:** one Android phone or emulator for touch, safe areas, and speed.
5. **Ears:** listen to music, ambience, effects, and voice mix.
6. **Eyes:** compare screenshots with the web build (screenshot diff).
7. **Rights:** unofficial fan project tied to a book. Check permission before a public release.

## 11. Next steps

1. Install export templates and build Windows, then Android; test touch on a device.
2. Listen to audio on a real device and tune the mix if needed.
3. Check the final look on a phone or emulator.

## 12. Not yet verified

- Touch input and performance on a real phone or emulator.
- Audio by ear (synth and voice balance); voice files and timing fallbacks are tested by code.
- Exported builds (export templates are not installed).
- Final side-by-side check of every screen at every size; desktop, compact and short layouts were checked with the screenshot harness.

## 13. Known limits

- Exported Godot builds are not tested: export templates are not installed.
- Touch input and audio by ear are not yet verified on a real device.
- See `docs/TECHNICAL_WEB.md` for the web version's limits.

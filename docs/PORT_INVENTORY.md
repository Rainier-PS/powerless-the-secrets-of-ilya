# Godot Port Inventory

Status: 2 January 2027. Route: native port, Godot 4.8, isolated in the `godot/` folder. The web game is unchanged and still passes its tests and build.

## 1. Done

| Item | Where | Notes |
|---|---|---|
| Godot 4.8-stable portable (Windows editor) | `tools/godot/Godot_v4.8-stable_win64.exe` | Runs. Folder is git-ignored. |
| 85 voice lines as MP3 + manifest | `godot/assets/voice/` | Decoded from `public/voice.js`. Lookup uses the same hash. |
| 91 high-res art PNGs + manifest | `godot/assets/art/` | Re-baked at 4x map, 4x rooms, 2x portraits, 2x clouds, 4x nearest sprites; mipmaps on. A smaller `map_mobile.png` is used by the atlas. |
| UI textures, font | `godot/assets/ui/`, `godot/assets/fonts/` | Cards, scroll panels, pins, icons, scrollbar, progress bar and vignette generated from the web CSS (`tools/bake/ui_gen.py`); Crimson Text fonts (OFL). |
| UI kit and responsive layout | `godot/scripts/ui_kit.gd`, `game.gd` | 9-slice parchment buttons, scroll panels with rods, wall board, pins, icons. Logical size equals window size in CSS pixels (content scale factor = screen density on mobile), so compact (<= 700 px or <= 520 px) and short layouts match the web CSS breakpoints. |
| Story and text data | `godot/data/story.json`, `lines.json` | Exported from `src/story.ts` and `src/lines.ts` by `tools/export/export_data.mjs`. Exact text. |
| Rules, collision, saves | `godot/scripts/rules.gd` | Port of `src/state.ts` and the collision part of `src/art.ts`. |
| Software synth | `godot/scripts/synth.gd` | Port of `src/audio.ts` at 44.1 kHz with biquad noise filters: music loop, 5 chapter keys, zone ambience, all effects (new UI, back, clue and bad sounds), ducking, mute, hold. UI blips use a separate player so they still play while the game is paused. Haptic vibration on clue, bad, UI and back actions. Button-sound and vibration settings. |
| Splash screen | `godot/scripts/splash.gd` | Animated night sky (twinkling stars, clouds, embers), emblem with rotating ring, title, hero portraits, gold frame and Begin button. Matches the web splash layout on desktop, compact and short screens. |
| First-time tour | `godot/scripts/game.gd` | Six-step spotlight tour (hero, chapter plaque, map, evidence, satchel, menu) after the prologue, and Take the tour in Help. Saved in settings as `toured`. |
| Voices | `godot/scripts/voice.gd` | FNV-1a hash lookup, 2.4 s fallback, duck music, pause on hidden window. |
| World view | `godot/scripts/world_view.gd` | Baked map, camera follow and clamp, zoom by screen size, keyboard/mouse/touch movement, collision slide, footsteps, actors, guards, rain, waterfall, fountains, smoke, lamps, shades, motes, wind, lead diamonds, wayfinder arrows with name tag, touch joystick ring. |
| Rooms | `godot/scripts/room_view.gd` | Baked room backgrounds, bobbing actors, flame glow and shapes, dust. |
| UI screens | `godot/scripts/game.gd`, `board_lines.gd` | Menu, hero picker, prologue cinema, flyover with Skip, chapter cards, HUD with goal box and dock, Examine button, dialogue with portrait, typing and choices, evidence board with link lines, travel atlas with pins, satchel, pause menu, timeline with progress bar, settings, help, thin-case warning, ending cards, `Step away`. |
| Input and keys | `godot/scripts/game.gd`, `world_view.gd` | WASD/arrows, E/Space/Enter advance or examine, Esc close or pause, H/M/J/I shortcuts. Mouse hold walks, touch drag is a joystick, touch tap walks to a point, arrow pin click shows the name. |
| Save and settings | `user://ilya-save.json`, `user://ilya-settings.json` | Same save JSON shape as the web `localStorage` key `ilya-save`. Settings: arrows, effects, reduced motion. |
| Export presets | `godot/export_presets.cfg` | Windows, Linux, macOS, Android, iOS, Web. Builds are not tested: export templates are not installed. |
| Headless rules tests | `godot/tests/test_rules.gd` | All pass: 3 endings for both heroes, save validation, puzzles, river and bridges, roads clear, all leads reachable, 85 of 85 voice hashes and files. |
| Headless UI smoke test | `godot/tests/smoke.gd` | All 36 checks pass: menu, hero picker, prologue, chapter card, room, wrong answer retry, right answer, clue, chapter advance, board connect with real cards, atlas travel, satchel, pause freeze, timeline, settings toggles, help, ending card, save file. |
| Screenshot harness | `godot/tests/shots.gd` | Saves desktop (1280x720), compact (520x900) and short (900x420) screenshots to `tools/shots/godot/`. Compared by eye with web reference shots in `tools/shots/preview/`. |
| Code comments | all `godot/**/*.gd`, `project.godot` | Removed per request. Only plain code remains. |
| Notes | `godot/README.md` | How to run, test, rebuild data and assets. |

## 2. Known small differences from the web build

- Audio: voices are the same MP3 files; the synth runs at 44.1 kHz like the web. Voice timing uses file length plus a 1 s guard with a 2.4 s minimum fallback.
- Atlas map and room scenes use nearest filtering on the pixel art, like the web `image-rendering: pixelated`; other art uses linear filtering with mipmaps for smooth scaling.
- Vignette is a per-pixel shader that matches the web 130 px blur / 24 px spread inset shadow (the old baked texture caused ring banding).
- Focus ring and minor animation timings can differ.
## 3. What you need to do

Nothing is needed to continue. For later builds and checks:

1. **Export templates** (about 1 GB): download `Godot_v4.8-stable_export_templates.tpz` from the Godot site and install from the editor (Editor > Manage Export Templates).
2. **Android build:** Android Studio or command-line tools plus JDK 17.
3. **iOS build:** a Mac with Xcode. Not possible on Windows.
4. **Testing:** one Android phone or emulator for touch, safe areas, and speed.
5. **Ears:** listen to music, ambience, effects, and voice mix.
6. **Eyes:** compare screenshots with the web build (screenshot diff).
7. **Rights:** unofficial fan project tied to a book. Check permission before a public release.

## 4. Next steps

1. Install export templates and build Windows, then Android; test touch on a device.
2. Listen to audio on a real device and tune the mix if needed.
3. Check the final look on a phone or emulator.

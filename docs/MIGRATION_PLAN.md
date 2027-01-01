# Migration Plan: From Web Code to a Game Engine (Godot or Unity)

Report date: 31 December 2026
Companion document: `docs/TECHNICAL.md`

## 1. Short answer

Yes, it can be done. But "perfectly the same" needs care.

This game is not made of game assets. It is made of:
- code that draws all art (map, characters, interiors),
- code that synthesises all music and effects,
- DOM HTML/CSS that runs every menu, dialogue box, board, map, and journal,
- one large base64 voice file,
- plain TypeScript rules and text data.

A game engine can run the same rules and text. However, it cannot run Canvas 2D draw code, Web Audio synth code, or HTML/CSS screens as they are. Those three parts must be **ported** (rewritten in engine code) or **wrapped** (embedded web view).

So there are two honest paths:

| Path | What it is | Same look and feel? | Real engine project? |
|---|---|---|---|
| A. Embedded WebView | Put the current web build inside a Godot or Unity WebView plugin | Exact, pixel for pixel | No. It is a shell around the web game. |
| B. Native port | Rewrite art, audio, and UI in engine code or native assets; reuse data and rules | Close, not identical, unless every generator is ported line by line | Yes |

Decision (31 December 2026): **take Path B, native port, in Godot 4**. Path A stays in this report only as a reference and fallback. Section 8 gives the agent-assisted method for Path B.

## 2. What is in the game now

| Part | Size / form | Engine-friendly? |
|---|---|---|
| Story rules and content (`story.ts`, `state.ts`, `lines.ts`) | About 90 lines of plain data and pure functions | Yes. Port almost line for line. |
| World map and collisions (`art.ts`) | Procedural Canvas 2D code, seeded PRNG, 1402 × 1122 map | No. Must port draw calls or bake images. |
| Character sprites and portraits (`art.ts`) | Procedural pixel drawing code | No. Same as above. |
| Interiors (`rooms.ts`) | Procedural Canvas 2D, 8 scenes | No. Same as above. |
| Menus, dialogue, board, map, satchel, timeline (`main.ts` + `index.html`) | DOM + CSS + SVG | No. Must rebuild as engine UI. |
| Music, ambience, sound effects (`audio.ts`) | Web Audio oscillators and noise | No. Must port synth or bake audio. |
| Voices (`public/voice.js`) | Base64 MP3 in one JS file | Yes. Decode to MP3/WAV files and import. |
| Saves | JSON in `localStorage` | Yes. Same JSON shape works in `user://` or `Application.persistentDataPath`. |
| Tests | 3 Vitest logic tests | Yes. Port logic tests to the engine or keep a JS data layer. |
| Font and page shell | Google Fonts (Crimson Text), CSS | Mostly yes. Font file can be bundled if the license allows. |

Total source is about 700 lines, but several lines are dense and hold many drawing operations. Do not judge effort by line count.

## 3. Engine choice: Godot 4 or Unity

Both can do the job. The table compares them for this specific game.

| Criterion | Godot 4 (GDScript or C#) | Unity |
|---|---|---|
| Engine cost and license | Free, MIT, no revenue tiers | Free Personal tier; Pro for larger revenue; terms can change |
| Project size and speed | Small editor, fast start, small exports | Larger editor, slower start, larger exports |
| 2D pixel workflow | Strong. Pixel snapping, Canvas layers, `TextureRect` | Strong. Use URP 2D or Built-in |
| Drawing code port | `CanvasItem._draw()` and `draw_rect` / `draw_colored_polygon` map well to the current Canvas 2D calls | `OnGUI` / `Graphics.DrawTexture` or generate textures with `Texture2D.SetPixels`; more work |
| UI system | Control nodes and theme. Rebuild CSS in Godot Theme and StyleBoxes | uGUI or UI Toolkit. Drag-and-drop in editor. |
| Web export | Good, grows with features | Good |
| Desktop/mobile export | Good | Good |
| Voice and audio | `AudioStreamPlayer` with OGG/MP3 | `AudioSource` with clips |
| WebView option for Path A | Community plugin (e.g. WebView for Godot) — extra setup, platform limits | Paid or free WebView plugins — extra setup, platform limits |
| Text-heavy custom UI | Needs more manual layout code | Better visual editor for complex UI |
| C# support | Yes, but web export has limits in some versions | Native |

Chosen engine: **Godot 4** (GDScript).

- It is free (MIT) and small.
- Its `_draw()` API is the closest match to the current Canvas 2D draw code.
- It exports to desktop, mobile, and web from one project.
- Unity is not used for this port.

The port plan below uses Godot terms only.

## 4. Two migration paths in detail

### Path A — WebView shell (fast, exact)

Steps:
1. Build the web game with `npm run build` to `dist/`.
2. Add `dist/` as a web asset folder in the engine project.
3. Add a WebView plugin. On desktop, load `dist/index.html` from local files. On mobile, load from the app bundle or a local server.
4. Make the WebView fill the window. Set safe areas. Pass through keyboard and touch input.
5. Add platform extras: app icon, splash, pause when backgrounded, back-button handling.

Pros:
- Visuals, sound, controls, saves, and bugs stay exactly the same.
- Very low effort (days, not weeks).
- Web build stays as the single source.

Cons and risks:
- It is not a real engine port. No native scene tree, no engine editor content.
- WebView plugins have gaps on some platforms and store policies.
- Performance is browser-level, not native.
- `localStorage` saves stay inside the web layer. You must point them at the same storage or accept separate saves.
- Audio start still needs a user gesture (same as now).

Use this only if "engine" means "a packaged app".

### Path B — Native port (true engine project)

This path reuses data and rules and rebuilds the three engine-hostile parts. To keep "the same", treat every generator as a spec, not as a starting point to redesign.

#### B1. Port data and rules first (easy)

- Copy `story.ts`, `state.ts`, and `lines.ts` content to engine resources (Godot `Resource` / JSON, Unity `ScriptableObject` / JSON).
- Port `fresh`, `spots`, `resolve`, `connect`, `blocked`, `load`, and `hit` as plain functions with no rendering code.
- Port the 3 logic tests. Keep the exact rules: chapter needs, puzzle answers, link pairs, ending conditions, save validation, bridge gaps.
- Keep the save JSON shape `{v, hero, chapter, clues, links, done, x, y, ending, pact}` so old browser saves can be imported with a small converter.

Risk: low. This is the safe core.

#### B2. Art: choose one of three methods (hardest part)

Current art is drawn at runtime with Canvas 2D calls: about 2 500+ draw operations across `art.ts` and `rooms.ts`, plus 8 animated interiors and 8 character sprites and 8 portraits.

1. **Bake to image assets (recommended for parity with less code)**
   - Run the existing `world()`, `sprite()`, `portrait()`, and `drawRoom()` static layers in a headless browser or in Node with a canvas library.
   - Export PNGs: one map at 2× (2804 × 2244), sprite sheets (front/back/side + walk frames), 8 portraits, 8 interior backgrounds, the cloud texture, and a few light/shadow textures.
   - Import them into the engine. Rebuild animations as engine logic (flame flicker, water shimmer, dust, smoke, lamps, mist, wind) using the same values and timings.
   - Pros: fastest, preserves the exact pixel look, makes assets editable.
   - Cons: map is one large texture (can be sliced). Dynamic effects must be recreated.

2. **Port the draw code (closest to "same behaviour", more work)**
   - Recreate the seeded PRNG and every drawing helper (`R`, `oval`, `pick`, `house`, `rock`, `ruin`, `shelf`, etc.) with engine draw calls.
   - Generate the map at load time or at first run, same as now.
   - Pros: same algorithm, same randomness, tiny package, easy to tweak.
   - Cons: slow load on low-end hardware, large porting effort, must match floating point and draw order to look the same.
   - Godot `_draw()` makes this practical. Unity needs texture generation via `SetPixels` or a custom drawn layer.

3. **Redraw by hand**
   - Not recommended for parity. It will change the look.

Recommendation: **bake assets (method 1)** for the map, portraits, rooms, and sprites. Then recreate only the small animated overlays in engine code, copying the parameters from `main.ts` and `rooms.ts`. Keep the bake scripts in the repo so assets can be rebuilt when the web game changes.

#### B3. UI: rebuild DOM/CSS as engine UI (medium)

Every screen is a DOM element. Rebuild each as a scene or prefab:

- Title/main menu, hero picker, prologue cinema, chapter cards, ending card.
- HUD: goal box, Map / Evidence / Satchel / Menu buttons, Examine button.
- Dialogue box with portrait, speaker name, typed text, choices, Continue, Step away.
- Investigation board: clue cards on a wall with SVG pin lines between linked pairs. Use a `Control` with Line2D / draw_line. Keep pair highlighting and selection order.
- Travel atlas: map image with place pins; locked pins show lock and label on tap; open pin moves the player and closes the map.
- Satchel, Pause menu, How to play, Timeline (with progress bar and per-lead check marks), Settings (sound, reduced motion, effects, hint arrows).
- Map-screen flyover with map pan and zoom animation, plus Skip.

Style: copy parchment colours (`#241a26`, `#e9dcc6`, `#c59b55`), ornate borders, scrollbars, focus states, and the mobile layout from `index.html`. Either rebuild the button border as a 9-slice image or reuse the inline SVG card border baked to a texture.

Risks: text wrapping, focus order, safe areas, and responsive rules are more manual in engines. Budget the most UI time here.

#### B4. World gameplay: rebuild the loop (medium)

Port these behaviours from `main.ts`:

- Movement speed `0.11` px per ms, axis-separated collision with slide, walk animation frames, footstep timing (290 ms) and surface zones (wood/stone/grass).
- Camera follow with clamp and `1 - 0.88^(dt/16)` easing. Zoom `S` from screen size and DPR, max DPR 2.
- Mouse hold-to-walk, touch joystick (drag threshold 10 px, radius 40–48), tap-to-walk goal.
- Lead markers (gold diamonds), wayfinder arrows that fan out when close, arrow pins clickable within 24 px, name tags.
- Proximity radius 40 px to show the Examine prompt.
- Ambient effects: rain drops on river, waterfall, fountain, chimney smoke, lamp glow, mist, floating motes, wind lines, leaves near forest. Copy colours, timings, and density.
- Idle slowdown and pause on modal/hidden window.
- Reduced motion and effects toggles must keep working.
- Autosave triggers stay the same.

#### B5. Audio: port synth or bake (medium)

Option 1 — **Port the synth**: Godot has `AudioStreamGenerator`; Unity can generate `AudioClip` at runtime. Recreate `tone()`, `noise()`, `hiss()`, the 8-bar music loop, zone ambience events, and all `sfx` functions with the same frequencies, durations, wave types, envelopes, and random ranges. This keeps the exact sound character and zero audio files.

Option 2 — **Bake audio**: capture the existing Web Audio output (offline render or browser record) for each sound effect and a long ambience loop per zone. Music is procedural per chapter key, so record 5 keys or keep the 5 keys as transposed tracks. Simpler in the engine, but files are bigger and random ambience becomes a loop.

Recommendation: port the synth for effects (they are short functions). For music and ambience, a synth port in Godot is also small. Keep `duck()` on voice playback.

#### B6. Voices: easy

- Decode `public/voice.js` into real `.mp3` files named by hash, or name them by speaker and index.
- Import them into the engine. Lookup uses the same hash function. If you port line text exactly, the same keys work. If you change any text, regenerate voices with the existing `scripts/voices.py` pipeline.
- Keep the 2.4 s fallback when a line has no audio.
- Keep music ducking and pause-on-background.

#### B7. Save, settings, and platform

- Save JSON to `user://ilya-save.json` (Godot) or `Application.persistentDataPath` (Unity).
- Keep settings keys in an engine config file or in the same JSON.
- Optional: add a "Continue from browser save" import. It is only possible if the packaged app can read that storage — usually not. A paste-JSON import is simpler.
- Add fullscreen, back/quit handling, and mobile safe areas. Web version can be exported from the engine later if wanted.

## 5. Parity checklist (what "same" means)

Use this as the acceptance list for Path B:

Visuals
- [ ] Same map layout, colours, pixel scale, and tile placement.
- [ ] Same 8 characters, 2 heroes, 3 directions, walk frames, 8 portraits.
- [ ] Same 8 interiors with the same props and flame/dust animation.
- [ ] Same overlays: rain, waterfall, fountain, smoke, lamp glow, mist, motes, wind, leaves, vignette.
- [ ] Same fonts and parchment style, borders, focus glow, and responsive layouts.

Rules
- [ ] 2 heroes, 5 chapters, 11 clues, 5 clue pairs, 4 puzzles with the same answers.
- [ ] Chapter locks, optional leads that vanish on close, `only` hero spots.
- [ ] `pact` choice stored, 3 endings with exact conditions.
- [ ] Third-link warning before the throne room.
- [ ] Wrong puzzle answer line and retry.
- [ ] Exact dialogue text and speaker switching (`H`/`O`).

Systems
- [ ] Input parity: keys, mouse hold, touch joystick, tap-to-walk, arrow pin clicks.
- [ ] Camera clamp and follow feel, collision slide and bridge crossing.
- [ ] Same sound effects, music moods per chapter, zone ambience, voice lines, ducking.
- [ ] Same save shape, autosave points, bad-save rejection, one slot.
- [ ] Reduced motion, effects toggle, hint arrows toggle, sound toggle.

## 6. Phases and effort estimate

Estimates assume one developer who knows the chosen engine. They are planning numbers, not guarantees.

| Phase | Work | Estimate |
|---|---|---|
| 0 | Decide Path A or B. Set up engine project, export targets, repo folders. | 0.5–1 day |
| 1 | Port data, rules, save, and logic tests. | 2–4 days |
| 2 | Bake art assets and rebuild world rendering, sprites, rooms, effects. | 1–2 weeks |
| 3 | Rebuild all UI screens and responsive styles. | 1.5–3 weeks |
| 4 | Port input, movement, camera, pins, arrows, interactions. | 4–7 days |
| 5 | Port audio synth and voices. | 3–6 days |
| 6 | Platform wrap: mobile safe areas, desktop, pause, exports. | 3–5 days |
| 7 | Parity pass against the checklist, both heroes, all puzzles, all endings. | 1 week |

Total for Path B: about **5 to 8 weeks** for one experienced developer. Add buffer for visual matching and mobile testing.

Total for Path A: about **2 to 5 days** (plus plugin setup and store packaging).

Cost drivers: UI rebuild (Phase 3) and art parity (Phase 2). Both are bigger than they look from the 700 lines of source.

## 7. Main risks and how to reduce them

| Risk | Impact | Reduction |
|---|---|---|
| Art differs from the web version | Players see a changed game | Bake the current rendering into PNGs before porting. Compare screenshots at fixed camera points. |
| Procedural randomness differs | Map and rooms look different | Prefer baked images. If porting generators, copy the PRNG and seed exactly. |
| Dense draw code hides details | Missed props or effects | Take before/after screenshots of each room and map region. Port one scene at a time. |
| UI text and layout shift | Broken mobile or long lines | Keep the CSS rules as a written spec. Test on the same small screen sizes. |
| Audio synth sounds different | Mood changes | Port one function at a time and compare by ear. Keep original frequency and envelope numbers. |
| Voice keys break after text edits | Silent lines | Freeze the text before generating voices. Add a build check for missing voice keys. |
| Godot/Unity web export limits | Web build slows or breaks | Keep web as the main target until the port is at parity. Test exports early. |
| Store/licensing | Release blocked | This is an unofficial fan project tied to an existing book. Check rights before selling or publishing widely. |

## 8. Using an AI coding agent for the Godot port

An agent like the one that wrote this report can do most of the port work. It cannot promise a certified exact copy without a human checking the result on real screens and devices.

### 8.1 What the agent can do well

- Copy and port the plain logic: `story.ts`, `state.ts`, `lines.ts` to GDScript resources and pure functions. This is mechanical and verifiable with the 3 existing logic tests.
- Write the bake script that runs the current `world()`, `sprite()`, `portrait()`, and `drawRoom()` code and saves PNGs. Asset output is then exact, because it comes from the current code.
- Rebuild every UI scene from the CSS and DOM, screen by screen. This is slow but mechanical.
- Port the audio synth function by function with the same numbers.
- Decode `public/voice.js` to MP3 files and write the voice lookup.
- Write the game loop, input, camera, collisions, effects, and save system.
- Write GUT tests for rules, reachability, and save validation.
- Set up export presets for Windows, Linux, macOS, Android, iOS, and web.

### 8.2 What the agent cannot verify alone

- **What the game looks like.** The agent can write the code. It needs Godot 4 installed, a way to run the project, and screenshots to compare with the web build. `godot --headless` builds and runs tests, but it does not show the screen.
- **Touch feel on a phone.** The joystick, tap-to-walk, safe areas, and frame rate need a real device or an emulator.
- **Sound by ear.** The agent can match numbers. A human must listen to music, ambience, and voice balance.
- **Store and platform rules.** Signing, icons, privacy, and store review are human steps.
- **"Exactly the same" as a guarantee.** The agent cannot prove it by itself. It can only meet a checklist and a screenshot diff.

### 8.3 What makes it work

1. Keep the current web build as the reference. Run it at fixed camera points and fixed chapter states, and save screenshots. Use the same list for the Godot build.
2. Compare screenshots with an image diff. Aim for zero or near-zero changed pixels on static views, and compare animated views frame by frame.
3. Port in the order of section 6. Do not let the agent "improve" anything. Freeze content and voices first.
4. Give the agent a way to run Godot: install Godot 4 and confirm `godot --version`, then run the project and capture viewport images from a debug scene.
5. Keep the rules tests and the reachability tests. Add a golden-screenshot test per room and per map region.
6. Test mobile early on an Android emulator or device. Do not leave it to the end.

### 8.4 Realistic result

| Goal | Agent alone | Agent plus human checks and device access |
|---|---|---|
| Rules, saves, text, voices | Exact, tested | Exact, tested |
| Map, rooms, sprites, portraits | Exact if baked from current code | Exact |
| Animated effects, music, ambience | Close from copied numbers | Close to exact after side-by-side tuning |
| UI layout on desktop | Close | Near exact after screenshot diff |
| UI layout on phones and tablets | Not proven | Needs real device tests |
| Exports for all desktop and mobile targets | Set up | Proven after install and launch tests |

Answer to the question: an agent can build the Godot project from start to finish and make it match closely. It can make it fully the same only when a human gives it the engine, screenshots, and devices, and confirms the parity checklist. A one-shot "make it exact everywhere" without those checks is not reliable.

One practical limit for this project: an agent needs the Godot editor or command line tool on this machine to build and export. Plan to install it first.

## 9. Recommendation

1. Take **Path B** in **Godot 4**: baked art assets, ported audio synth, ported rules and UI, voices as MP3 files.
2. Use **Path A** (WebView shell) only as a temporary packaging step if a store release is needed before the port is done.
3. Do **not** start with a hand redraw.
4. If an **AI agent** does the work: set up Godot, the reference web build, a screenshot diff, and at least one Android device or emulator. Then let the agent work phase by phase against the parity checklist.

A safe sequence is: freeze content and regenerate voices first, then port rules and tests, then bake art, then UI, then audio, then platform packaging. At each phase, compare against the current web build as the reference.

## 10. Files touched in a migration

| Current file | Engine home (Godot example) |
|---|---|
| `src/story.ts`, `src/state.ts` | `scripts/game_rules.gd` + JSON/Resource content files |
| `src/lines.ts` | `resources/dialogue/` JSON or text files |
| `src/art.ts` | Baked PNGs in `art/` + `scripts/world.gd` for effects and collision |
| `src/rooms.ts` | Baked interior PNGs + `scripts/room.gd` for flame/dust animation |
| `src/audio.ts` | `scripts/audio.gd` using `AudioStreamGenerator` |
| `src/voice.ts`, `public/voice.js` | `voice/*.mp3` + `scripts/voice.gd` |
| `src/main.ts`, `index.html` | Scenes and UI scenes under `scenes/` and `ui/` |
| `tests/*` | GUT tests (Godot) or Unity Test Framework for rules and reachability |
| `index.html` CSS | `ui/theme.tres` and style resources |

## 11. Conclusion

The migration is **possible** and the game is small enough to port. The hard part is not the story or rules. The hard part is that the look and sound are generated by code, and the entire interface is web HTML/CSS. With baked assets and an honest port of the UI and audio, the game can be very close to the same.

The chosen route is a native Godot 4 port (Path B). Plan for about 5–8 weeks of work for one developer, less calendar time with an agent doing the code and a human doing visual and device checks. Build all targets (Windows, Linux, macOS, Android, iOS, web) from one Godot project. Pixel-exact identity on all screens needs a screenshot diff and real device tests. It is not something an agent can guarantee alone.

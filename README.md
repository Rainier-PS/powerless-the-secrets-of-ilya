# Powerless: The Secrets of Ilya (playable core)
Unofficial project based on the supplied brief. TypeScript and Vite with a small custom canvas renderer (Phaser was removed to cut load size). Answer key: docs/ANSWER_KEY.md.

    npm install
    npm run dev      # play locally
    npm test
    npm run build    # static site in dist/

## Where things are
- `src/story.ts`: chapters, clues, dialogue, puzzles (edit content here)
- `src/state.ts`: progression, endings, collision, saves
- `src/main.ts`: Phaser scene and interface

## Art and sound
All art is drawn in code (src/art.ts) and all audio synthesised (src/audio.ts). No image files.

## Not done
Tiled maps and interiors, facial expression variants, volume slider, optional side missions, full docs set. Browser play has not been tested.

## Voices
Pre-recorded with Kokoro-82M (Apache 2.0) into public/voice.js. After editing dialogue: `DUMP=1 npx vitest run scripts`, then `python3 scripts/voices.py MODEL_DIR`.

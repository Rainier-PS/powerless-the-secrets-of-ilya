// Export the web game's story and text data to JSON for the Godot port.
// Usage: node tools/export/export_data.mjs
// Reads src/story.ts and src/lines.ts directly (Node type stripping), writes godot/data/*.json.
import fs from 'node:fs'
import path from 'node:path'

const ROOT = path.resolve(import.meta.dirname, '../..')
const OUT = path.join(ROOT, 'godot/data')
const story = await import('../../src/story.ts')
const lines = await import('../../src/lines.ts')

fs.mkdirSync(OUT, {recursive: true})
const storyOut = {clues: story.clues, links: story.links, chapters: story.chapters}
const linesOut = {
  open: lines.open, shut: lines.shut, talk: lines.talk,
  prologue: lines.prologue, guide: lines.guide, endings: lines.endings,
}
fs.writeFileSync(path.join(OUT, 'story.json'), JSON.stringify(storyOut, null, 1))
fs.writeFileSync(path.join(OUT, 'lines.json'), JSON.stringify(linesOut, null, 1))
console.log('story.json:', Object.keys(storyOut.clues).length, 'clues,', storyOut.links.length, 'links,', storyOut.chapters.length, 'chapters')
console.log('lines.json:', Object.keys(linesOut.talk).length, 'talk groups,', Object.keys(linesOut.endings).length, 'endings')

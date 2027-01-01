import { chapters, links, Hero, Spot } from "./story";
export interface State {
  v: 1;
  hero: Hero;
  chapter: number;
  clues: string[];
  links: number[];
  done: string[];
  x: number;
  y: number;
  ending?: string;
}
export const fresh = (hero: Hero): State => ({
  v: 1,
  hero,
  chapter: 0,
  clues: [],
  links: [],
  done: [],
  x: 700,
  y: 380,
});
export const spots = (s: State) =>
  chapters[s.chapter].spots.filter((p) => !p.only || p.only === s.hero);
export function resolve(s: State, p: Spot, pick?: number) {
  if (s.ending || (p.puzzle && pick !== p.puzzle.answer)) return false;
  if (!s.done.includes(p.id)) s.done.push(p.id);
  if (p.clue && !s.clues.includes(p.clue)) s.clues.push(p.clue);
  if (p.id === "t") {
    s.ending =
      s.links.length < 3
        ? "The Unfinished Case"
        : pick === 0
          ? "The Truth Revealed"
          : "The Silent Agreement";
    return true;
  }
  const c = chapters[s.chapter];
  if (
    c.need.every((n) => s.clues.includes(n)) &&
    (s.chapter !== 2 || s.done.includes("w"))
  )
    s.chapter++;
  return true;
}
export function connect(s: State, a: string, b: string) {
  const i = links.findIndex(
    (l) => (l[0] === a && l[1] === b) || (l[0] === b && l[1] === a),
  );
  if (i < 0 || !s.clues.includes(a) || !s.clues.includes(b)) return false;
  if (!s.links.includes(i)) s.links.push(i);
  return true;
}
const river = [
  [545, 455],
  [430, 562],
  [430, 628],
  [470, 668],
  [580, 720],
  [720, 750],
  [850, 795],
  [950, 815],
  [1010, 775],
];
export function blocked(x: number, y: number) {
  if (x < 30 || y < 30 || x > 1370 || y > 1090) return true;
  if (
    (Math.abs(x - 430) < 48 && Math.abs(y - 590) < 20) ||
    Math.hypot(x - 950, y - 815) < 45
  )
    return false;
  return river.slice(1).some(([bx, by], i) => {
    const [ax, ay] = river[i],
      dx = bx - ax,
      dy = by - ay;
    const t = Math.max(
      0,
      Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)),
    );
    return Math.hypot(x - ax - t * dx, y - ay - t * dy) < 20;
  });
}
export function load(raw: string | null): State | null {
  try {
    const s = JSON.parse(raw!);
    return s?.v === 1 &&
      (s.hero === "kai" || s.hero === "paedyn") &&
      chapters[s.chapter] &&
      [s.clues, s.links, s.done].every(Array.isArray) &&
      Number.isFinite(s.x) &&
      Number.isFinite(s.y)
      ? s
      : null;
  } catch {
    return null;
  }
}

import { test, expect } from "vitest";
import { fresh, spots, resolve, connect, load, blocked } from "../src/state";
import { links, Hero } from "../src/story";
function run(hero: Hero, link: boolean, pick: number) {
  const s = fresh(hero);
  for (let i = 0; i < 20 && !s.ending; i++) {
    if (link) links.forEach((l) => connect(s, l[0], l[1]));
    for (const p of spots(s)) {
      const c = s.chapter;
      resolve(s, p, p.puzzle ? p.puzzle.answer : pick);
      if (s.chapter !== c || s.ending) break;
    }
  }
  return s.ending;
}
test("three endings, both heroes", () => {
  for (const h of ["paedyn", "kai"] as Hero[]) {
    expect(run(h, true, 0)).toBe("The Truth Revealed");
    expect(run(h, true, 1)).toBe("The Silent Agreement");
    expect(run(h, false, 0)).toBe("The Unfinished Case");
  }
});
test("bad saves, wrong answers, river", () => {
  expect(load("{")).toBeNull();
  expect(load('{"v":0}')).toBeNull();
  const s = fresh("kai");
  expect(load(JSON.stringify(s))).toEqual(s);
  expect(resolve(s, spots(s)[2], 0)).toBe(false);
  expect(blocked(580, 720)).toBe(true);
  expect(blocked(430, 595)).toBe(false);
});

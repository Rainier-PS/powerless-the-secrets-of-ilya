import { test, expect } from "vitest";
import { world, hit } from "../src/art";
import { chapters } from "../src/story";
test("every lead and map destination is reachable on foot", () => {
  const ctx: any = new Proxy(
    {},
    { get: () => () => ({ addColorStop() {} }), set: () => true },
  );
  (globalThis as any).document = {
    createElement: () => ({ getContext: () => ctx }),
  };
  world();
  const seen = new Set<string>(["700,380"]),
    q = [[700, 380]];
  while (q.length) {
    const [x, y] = q.pop()!;
    for (const [a, b] of [
      [x + 4, y],
      [x - 4, y],
      [x, y + 4],
      [x, y - 4],
    ])
      if (!seen.has(a + "," + b) && !hit(a, b)) {
        seen.add(a + "," + b);
        q.push([a, b]);
      }
  }
  const pts = [...seen].map((k) => k.split(",").map(Number));
  const goals = [
    ...chapters.flatMap((c) => c.spots.map((s) => s.at)),
    [700, 330],
    [990, 310],
    [715, 575],
    [1050, 575],
    [305, 465],
    [300, 860],
    [730, 905],
    [1150, 905],
  ];
  expect(
    goals.filter(
      ([x, y]) => !pts.some(([a, b]) => Math.hypot(a - x, b - y) < 30),
    ),
  ).toEqual([]);
}, 60000);

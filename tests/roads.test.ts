import { test, expect } from "vitest";
import { world, paths, houses, hit } from "../src/art";
test("every road is clear of buildings and obstacles", () => {
  const ctx: any = new Proxy(
    {},
    { get: () => () => ({ addColorStop() {} }), set: () => true },
  );
  (globalThis as any).document = {
    createElement: () => ({ getContext: () => ctx }),
  };
  world();
  const bad = new Map<string, string>();
  paths.forEach((p, n) => {
    for (let i = 0; i < p.length - 2; i += 2) {
      const dx = p[i + 2] - p[i],
        dy = p[i + 3] - p[i + 1],
        L = Math.hypot(dx, dy);
      for (let d = 0; d <= L; d += 4)
        for (const o of [-10, 0, 10]) {
          const x = p[i] + (dx * d) / L - (dy / L) * o,
            y = p[i + 1] + (dy * d) / L + (dx / L) * o;
          const h = houses.find(
            ([l, t, w, k]) => x > l && x < l + w && y > t && y < t + k,
          );
          if (h)
            bad.set(
              "house " + h.map(Math.round),
              `road ${n} at ${x | 0},${y | 0}`,
            );
          else if (hit(x, y))
            bad.set(
              "solid road " + n + " seg " + i / 2,
              `at ${x | 0},${y | 0}`,
            );
        }
    }
  });
  expect([...bad]).toEqual([]);
});

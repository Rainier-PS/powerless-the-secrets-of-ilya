import { blocked } from "./state";
type C = CanvasRenderingContext2D;
export const solids: number[][] = [],
  houses: number[][] = [];
let g: C,
  seed = 7;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const INK = "#221a24";
const mk = (w: number, h: number) => {
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  return c;
};
const h2 = (v: number) => Math.round(v * 2) / 2;
const R = (x: number, y: number, w: number, h: number, c: string) => {
  g.fillStyle = c;
  g.fillRect(h2(x), h2(y), h2(w), h2(h));
};
const oval = (
  x: number,
  y: number,
  rx: number,
  ry: number,
  c: string,
  st = 0.5,
) => {
  for (let j = -ry; j < ry; j += st) {
    const w = rx * Math.sqrt(Math.max(0, 1 - ((j + st / 2) / ry) ** 2));
    R(x - w, y + j, w * 2, st, c);
  }
};
const pick = <T>(a: T[]) => a[(rnd() * a.length) | 0];
export const paths = [
  [700, 290, 700, 420, 772, 450, 772, 545, 715, 600],
  [700, 360, 560, 350, 470, 320, 440, 250],
  [700, 420, 990, 420, 990, 300],
  [715, 600, 900, 640, 1050, 575, 1240, 560],
  [715, 440, 530, 532, 500, 595, 360, 595, 300, 640, 305, 465, 190, 470],
  [300, 640, 300, 860],
  [900, 640, 930, 740, 950, 815, 1010, 880, 1150, 905],
  [950, 815, 850, 900, 730, 905],
];
export const rivers = [
  [
    545, 450, 430, 562, 430, 628, 470, 668, 580, 720, 720, 750, 850, 795, 950,
    815, 1010, 775, 1060, 740,
  ],
  [1215, 240, 1340, 330, 1290, 430, 1170, 445],
  [150, 600, 230, 660, 120, 720, 20, 730],
];
const walk = (p: number[], f: (x: number, y: number) => void, st = 5) => {
  for (let i = 0; i < p.length - 2; i += 2) {
    const n = Math.hypot(p[i + 2] - p[i], p[i + 3] - p[i + 1]) / st;
    for (let k = 0; k <= n; k++)
      f(
        p[i] + ((p[i + 2] - p[i]) * k) / n,
        p[i + 1] + ((p[i + 3] - p[i + 1]) * k) / n,
      );
  }
};
function stone(x: number, y: number, r: number) {
  oval(x, y + 1, r + 1, r * 0.7 + 1, INK);
  oval(x, y, r, r * 0.7, pick(["#6d6368", "#7c7074", "#5c545c"]));
  oval(x - r * 0.3, y - r * 0.25, r * 0.45, r * 0.25, "#a2959288");
}
function stamp(k: number) {
  const c = mk(128, 152),
    old = g;
  g = c.getContext("2d")!;
  g.scale(2, 2);
  const col = [
    ["#26382f", "#38503a", "#506b42", "#728554"],
    ["#2b3a2c", "#46583a", "#657444", "#8c9259"],
    ["#1f302e", "#2e4540", "#40594a", "#5d745a"],
  ][k % 3];
  oval(36, 66, 24, 8, "#0004");
  R(29, 46, 7, 22, "#3e2c28");
  R(29, 46, 2, 22, "#6a4c3a");
  R(25, 65, 15, 3, "#3e2c28");
  const blobs = [
    [32, 36, 26, 22],
    [18, 40, 15, 14],
    [46, 40, 15, 14],
    [32, 20, 19, 17],
  ];
  for (const [x, y, a, b] of blobs) oval(x, y, a + 1, b + 1, INK);
  for (const [x, y, a, b] of blobs) {
    oval(x, y, a, b, col[0]);
    for (let i = 0; i < (a * b) / 2.6; i++) {
      const u = rnd() * 6.28,
        d = Math.sqrt(rnd()) * 0.92,
        px = x + Math.cos(u) * a * d,
        py = y + Math.sin(u) * b * d,
        l = (py - y) / b + ((px - x) / a) * 0.5;
      const t = col[l < -0.6 ? 3 : l < 0 ? 2 : 1];
      R(px, py, 3, 1.5, t);
      R(px + 0.5, py + 1.5, 1.5, 1, t);
    }
  }
  g = old;
  return c;
}
function glow(x: number, y: number, r: number) {
  const q = g.createRadialGradient(x, y, 0, x, y, r);
  q.addColorStop(0, "#ffcf7a55");
  q.addColorStop(1, "#ffcf7a00");
  g.fillStyle = q;
  g.fillRect(x - r, y - r, r * 2, r * 2);
}
function win(x: number, y: number) {
  R(x - 1, y - 1, 10, 15, "#d3c3a6");
  oval(x + 4, y + 1, 5, 4, "#d3c3a6");
  R(x, y + 1, 8, 12, INK);
  oval(x + 4, y + 2, 4, 3, INK);
  R(x + 1, y + 2, 6, 10, pick(["#e8ad55", "#f4c974", "#6d7f93"]));
  R(x + 1, y + 2, 2, 9, "#fff3");
  R(x + 3.5, y, 1, 12, INK);
  R(x + 1, y + 6, 6, 1, INK);
  R(x - 2, y + 13, 12, 2, "#8d8076");
}
function house(
  x: number,
  b: number,
  w: number,
  h: number,
  roof = "#393348",
  wall = "#bcab91",
  steep = 0.52,
) {
  const l = x - w / 2,
    t = b - h,
    rh = w * steep;
  houses.push([x - w / 2 - 8, t - rh - 9, w + 16, h + rh + 15]);
  solids.push([l, t, w, h]);
  R(l + 9, b - 5, w, 13, "#0004");
  R(l - 1.5, t, w + 3, h + 1.5, INK);
  R(l, t, w, h, wall);
  for (let y = t; y < b - 5; y += 5)
    for (let i = l + (y % 10 ? 0 : 5); i < l + w - 1; i += 10) {
      const q = Math.min(9, l + w - i);
      R(i, y, q, 4.5, pick(["#ffffff12", "#0000", "#00000012", "#5a3f3018"]));
      R(i, y + 4.5, q, 0.5, "#3b2c3055");
    }
  R(l + w * 0.74, t, w * 0.26, h, "#2a1c3040");
  R(l, b - 6, w, 6, "#6f645f");
  for (let i = l; i < l + w; i += 8) R(i, b - 6, 0.5, 6, INK);
  R(l, t, w, 4, "#0004");
  if (w > 44) {
    chim.push([l + w * 0.72 + 4, t - rh * 0.8]);
    R(l + w * 0.72, t - rh * 0.8, 8, rh * 0.6, INK);
    R(l + w * 0.72 + 1, t - rh * 0.8 + 1, 6, rh * 0.6, "#7d5a50");
    R(l + w * 0.72 - 1, t - rh * 0.8, 10, 3, "#4a3a3c");
  }
  for (let j = 0; j < rh; j += 0.5) {
    const s = ((w / 2 + 7) * j) / rh,
      y = t - rh + j;
    R(x - s - 1.5, y, s * 2 + 3, 0.5, INK);
    R(x - s, y, s * 2, 0.5, roof);
    R(x - s, y, s, 0.5, "#ffffff10");
    if (j % 4 < 0.5) R(x - s, y, s * 2, 1, "#140e1c88");
    else
      for (let i = -s + (((j / 4) | 0) % 2) * 3; i < s; i += 6)
        R(x + i, y, 0.5, 0.5, "#140e1c99");
  }
  R(x - w / 2 - 8, t - 1, w + 16, 2.5, INK);
  R(x - 0.5, t - rh - 9, 1, 10, INK);
  oval(x, t - rh - 9, 2, 2, "#d5ad5c");
  if (w > 50 && h > 40) {
    oval(x, t - rh * 0.3, 7, 7, INK);
    oval(x, t - rh * 0.3, 5.5, 5.5, "#e8b862");
    R(x - 0.5, t - rh * 0.3 - 6, 1, 12, INK);
    R(x - 6, t - rh * 0.3 - 0.5, 12, 1, INK);
  }
  for (let y = t + 8; y < b - 30; y += 23)
    for (let i = l + 6; i <= l + w - 14; i += 18) win(i, y);
  for (const i of [l + 6, l + w - 14]) if (w > 44) win(i, b - 24);
  R(x - 10, b - 23, 20, 23, "#d3c3a6");
  oval(x, b - 23, 10, 8, "#d3c3a6");
  R(x - 7.5, b - 20, 15, 20, INK);
  oval(x, b - 20, 7.5, 6, INK);
  R(x - 6, b - 19, 12, 19, "#5c3b30");
  for (let i = -3; i < 6; i += 3) R(x + i, b - 22, 0.5, 22, "#2c1b18");
  R(x + 2, b - 9, 2, 2, "#d5ad5c");
  R(x - 11, b, 22, 3, "#a99d91");
  R(x - 13, b + 3, 26, 3, "#8b8078");
}
function banner(x: number, y: number) {
  R(x - 7, y - 2, 14, 2, "#c99d4e");
  R(x - 6, y, 12, 30, INK);
  R(x - 5, y, 10, 29, "#7c2b36");
  R(x - 5, y, 2, 29, "#a84450");
  oval(x, y + 11, 3, 4, "#d9ae4c");
  R(x - 2, y + 27, 4, 3, INK);
}
function tower(x: number, b: number, h: number, w = 38) {
  house(x, b, w, h, "#2e2940", "#aa9a85", 1.25);
  banner(x, b - h + 32);
}
function wall(x: number, y: number, w: number) {
  solids.push([x, y - 20, w, 24]);
  R(x, y + 2, w, 8, "#0003");
  R(x, y - 22, w, 26, INK);
  R(x, y - 20, w, 23, "#8f847c");
  for (let j = y - 20; j < y + 1; j += 6)
    for (let i = x + (j % 12 ? 0 : 7); i < x + w - 6; i += 14) {
      R(i, j, 13, 5, pick(["#a1958a", "#978b82", "#877d78"]));
      R(i, j, 13, 1, "#c1b4a4");
    }
  for (let i = x; i < x + w - 6; i += 13) {
    R(i, y - 29, 9, 9, INK);
    R(i + 1, y - 28, 7, 8, "#a1958a");
  }
}
function lamp(x: number, y: number) {
  lamps.push([x, y - 26]);
  glow(x, y - 24, 26);
  oval(x, y, 5, 2, "#0004");
  R(x - 1, y - 22, 2, 22, INK);
  R(x - 4, y - 30, 8, 9, INK);
  R(x - 2.5, y - 28, 5, 6, "#ffd27e");
}
function barrel(x: number, y: number) {
  oval(x, y + 7, 7, 3, "#0004");
  R(x - 6, y - 8, 12, 15, INK);
  R(x - 5, y - 7, 10, 13, "#80563a");
  R(x - 3, y - 7, 2, 13, "#a5764c");
  R(x - 6, y - 4, 12, 2, "#3c3438");
  R(x - 6, y + 2, 12, 2, "#3c3438");
  oval(x, y - 8, 5, 2, "#5a3a2a");
}
function crate(x: number, y: number) {
  R(x - 7, y - 7, 14, 14, INK);
  R(x - 6, y - 6, 12, 12, "#9a7349");
  for (let i = -5; i < 5; i += 1) R(x + i, y + i, 2, 1.5, "#5f432c");
  R(x - 6, y - 6, 12, 2, "#b98f5f");
}
function fountain(x: number, y: number) {
  solids.push([x - 34, y - 16, 68, 38]);
  oval(x + 4, y + 8, 42, 24, "#0003");
  for (const [r, c] of [
    [40, INK],
    [38, "#b9ad9c"],
    [32, "#7d726c"],
    [29, "#55788c"],
  ] as const)
    oval(x, y, r, r * 0.62, c);
  for (let i = 0; i < 22; i++)
    R(x - 22 + rnd() * 42, y - 10 + rnd() * 22, 5, 0.5, "#bfe0e6aa");
  R(x - 5, y - 32, 10, 34, INK);
  R(x - 3.5, y - 31, 7, 32, "#c9bda9");
  for (const [dy, r] of [
    [-30, 17],
    [-46, 10],
  ]) {
    oval(x, y + dy, r + 1, r * 0.45 + 1, INK);
    oval(x, y + dy, r, r * 0.45, "#c9bda9");
    oval(x, y + dy - 1, r - 3, r * 0.3, "#8fc0d0");
  }
  R(x - 1.5, y - 60, 3, 14, "#d8f0f4");
  for (const d of [-15, 15]) {
    R(x + d, y - 29, 1.5, 27, "#d8f0f4bb");
    oval(x + d, y - 2, 4, 1.5, "#fff8");
  }
}
function rock(x: number, b: number, w: number, h: number) {
  const p = [[x - w / 2, b]];
  for (let i = 1; i < 7; i++) {
    const a = Math.PI * (1 - i / 7);
    p.push([
      x + ((Math.cos(a) * w) / 2) * (0.9 + rnd() * 0.2),
      b - Math.sin(a) ** 0.7 * h * (0.75 + rnd() * 0.35),
    ]);
  }
  p.push([x + w / 2, b]);
  const m = [x - w * 0.08 + rnd() * w * 0.16, b - h * 0.45],
    poly = (q: number[][], c: string) => {
      g.beginPath();
      q.forEach(([a, d], i) => (i ? g.lineTo(a, d) : g.moveTo(a, d)));
      g.closePath();
      g.fillStyle = c;
      g.fill();
    };
  poly(p, pick(["#777074", "#6d666e", "#807879"]));
  poly([p[1], p[2], p[3], m], "#9a9293");
  poly([p[0], p[1], m, [x - w * 0.15, b]], "#847c7f");
  poly([p[3], p[4], m], "#888083");
  poly([p[4], p[5], p[6], p[7], [x + w * 0.18, b], m], "#544d57");
  g.strokeStyle = INK;
  g.lineWidth = 1.5;
  g.beginPath();
  p.forEach(([a, d], i) => (i ? g.lineTo(a, d) : g.moveTo(a, d)));
  g.closePath();
  g.stroke();
  g.lineWidth = 0.6;
  g.beginPath();
  g.moveTo(p[2][0], p[2][1]);
  g.lineTo(m[0], m[1]);
  g.lineTo(x + w * 0.1, b - h * 0.1);
  g.stroke();
  for (let i = 0; i < (w * h) / 90; i++)
    R(
      x - w * 0.3 + rnd() * w * 0.6,
      b - rnd() * h * 0.6,
      1,
      0.5,
      pick(["#aaa2a2", "#484149"]),
    );
  for (let i = 0; i < w / 4; i++) {
    const [a, d] = p[2 + ((rnd() * 2) | 0)];
    R(
      a - 5 + rnd() * 11,
      d + 1 + rnd() * 4,
      2.5,
      1.5,
      pick(["#4c6040", "#697c4a"]),
    );
  }
}
function crag(x: number, b: number, w: number, h: number) {
  solids.push([x - w / 2, b - h * 0.6, w, h * 0.6]);
  oval(x + 7, b, w * 0.6, 9, "#0004");
  rock(x, b - h * 0.16, w * 0.74, h * 0.85);
  rock(x - w * 0.27, b, w * 0.52, h * 0.52);
  rock(x + w * 0.25, b + 3, w * 0.55, h * 0.44);
  for (let i = 0; i < w / 10; i++)
    stone(x - w / 2 + rnd() * w, b + 2 + rnd() * 7, 2 + rnd() * 4);
}
function ruin(x: number, b: number, w: number, h: number) {
  solids.push([x, b - 16, w, 16]);
  R(x + 6, b - 2, w, 10, "#0004");
  for (let i = 0; i < w; i += 7) {
    const t = b - h - (rnd() < 0.6 ? 0 : rnd() * 15) + (rnd() < 0.2 ? 12 : 0);
    R(x + i - 1, t - 1, 9, b - t + 2, INK);
    R(x + i, t, 7, b - t, "#948c80");
    R(x + i, t, 7, 2.5, "#c6beaf");
    for (let j = t + 6; j < b; j += 6) {
      R(x + i, j, 7, 0.5, "#4f4850");
      R(x + i + (j % 12 < 6 ? 2 : 5), j - 5, 0.5, 5, "#5f575c");
      if (rnd() < 0.2) R(x + i, j - 4, 6, 3, pick(["#aaa294", "#7e766f"]));
    }
  }
  const n = Math.max(1, (w / 34) | 0),
    d = w / n;
  for (let k = 0; k < n; k++) {
    const c = x + d * (k + 0.5),
      r = d * 0.27,
      sp = b - h * 0.52;
    oval(c, sp, r + 3.5, r + 3.5, "#c6beaf");
    R(c - r - 3.5, sp, r * 2 + 7, b - sp, "#c6beaf");
    oval(c, sp, r, r, "#2a232e");
    R(c - r, sp, r * 2, b - sp, "#2a232e");
    R(c - r, b - 7, r * 2, 7, "#55604a");
    for (let a = 3.3; a < 6.2; a += 0.4)
      R(c + Math.cos(a) * (r + 2), sp + Math.sin(a) * (r + 2), 1, 2, INK);
    R(c - 2, sp - r - 5, 4, 6, "#e0d8c7");
  }
  for (let k = 0; k <= n; k++) {
    const c = x + d * k;
    R(c - 4, b - h - 5, 8, h + 5, INK);
    R(c - 3, b - h - 4, 6, h + 3, "#a9a193");
    R(c - 3, b - h - 4, 2, h + 3, "#cec6b6");
    R(c - 5, b - h - 8, 10, 4, "#c6beaf");
    R(c - 5, b - 5, 10, 5, "#7d756d");
  }
  for (let k = 0; k < w; k++)
    R(
      x + rnd() * w,
      b - rnd() * rnd() * h,
      2.5,
      2,
      pick(["#4f6b3e", "#718652", "#3c5636"]),
    );
}
export const lamps: number[][] = [],
  chim: number[][] = [];
export function world(Q = 2) {
  const c = mk(1402 * Q, 1122 * Q);
  g = c.getContext("2d")!;
  g.scale(Q, Q);
  grid = null;
  lamps.length = 0;
  chim.length = 0;
  solids.length = 0;
  houses.length = 0;
  seed = 7;
  R(0, 0, 1402, 1122, "#57684a");
  for (let i = 0; i < 700; i++)
    oval(
      rnd() * 1402,
      rnd() * 1122,
      12 + rnd() * 30,
      8 + rnd() * 16,
      pick(["#4a5b4333", "#6d7b4b33", "#7f7a4c22"]),
    );
  for (let i = 0; i < 26000; i++) {
    const x = rnd() * 1402,
      y = rnd() * 1122,
      q = pick(["#3f513b", "#738253", "#849058", "#4b5f41"]);
    R(x, y, 0.5, 2.5, q);
    R(x + 1.5, y + 0.5, 0.5, 2, q);
    R(x + 0.5, y + 2, 1, 0.5, q);
  }
  for (let i = 0; i < 500; i++) {
    const x = rnd() * 1402,
      y = rnd() * 1122,
      q = pick(["#d9a2a6", "#e7d7a0", "#e8e2d6", "#9d8fc0"]);
    for (let k = 0; k < 4; k++) {
      const a = x + rnd() * 14,
        b = y + rnd() * 9;
      R(a, b, 1.5, 1.5, q);
      R(a + 0.5, b + 1.5, 0.5, 2, "#3f513b");
    }
  }
  for (const [q, r] of [
    ["#5f4c3c", 22],
    ["#8e724f", 20],
    ["#b59771", 17],
    ["#bea17a", 10],
  ] as const)
    paths.forEach((p) =>
      walk(p, (x, y) => oval(x + rnd() * 2, y + rnd() * 2, r, r * 0.85, q), 4),
    );
  paths.forEach((p) =>
    walk(p, (x, y) => {
      for (let k = 0; k < 3; k++) {
        const a = x + rnd() * 28 - 14,
          b = y + rnd() * 24 - 12;
        R(a, b + 1, 4, 2, "#7d6247aa");
        R(a, b, 4, 1.5, pick(["#d0b791", "#a98c68", "#c4aa85"]));
      }
    }),
  );
  for (const [q, r] of [
    ["#342c34", 29],
    ["#544a50", 25],
    ["#35546b", 20],
    ["#426880", 15],
    ["#507a8e", 7],
  ] as const)
    rivers.forEach((p) => walk(p, (x, y) => oval(x, y, r, r * 0.9, q), 3));
  rivers.forEach((p) =>
    walk(
      p,
      (x, y) => {
        for (let k = 0; k < 2; k++)
          R(
            x + rnd() * 18 - 9,
            y + rnd() * 16 - 8,
            3 + rnd() * 5,
            0.5,
            pick(["#7aa3ae", "#2e4a60"]),
          );
      },
      9,
    ),
  );
  for (const p of rivers)
    for (let i = 0; i < p.length - 2; i += 2) {
      const dx = p[i + 2] - p[i],
        dy = p[i + 3] - p[i + 1],
        L = Math.hypot(dx, dy);
      for (let d = 0; d < L; d += 11) {
        const o = (rnd() < 0.5 ? -1 : 1) * (27 + rnd() * 3);
        stone(
          p[i] + (dx * d) / L - (dy / L) * o,
          p[i + 1] + (dy * d) / L + (dx / L) * o,
          3 + rnd() * 3,
        );
      }
    }
  for (const [bx, by, a, w, l] of [
    [430, 595, 0, 26, 44],
    [950, 815, 1, 33, 32],
  ]) {
    g.save();
    g.translate(bx, by);
    if (!a) g.rotate(Math.PI / 2);
    R(-w - 3, -l, w * 2 + 6, l * 2 + 2, INK);
    for (let j = 1 - l; j < l; j += 5) {
      R(-w, j, w * 2, 4.5, a ? "#a89c8e" : "#8f6d4b");
      R(-w, j, w * 2, 1, "#d6c4a666");
    }
    for (const d of [-w - 5, w - 3]) {
      R(d, -l - 4, 8, l * 2 + 8, INK);
      R(d + 1, -l - 3, 6, l * 2 + 6, "#7a6a5e");
      for (const e of [-l - 2, 0, l]) {
        R(d - 1, e - 4, 10, 9, INK);
        R(d, e - 3, 8, 6, "#b4a493");
      }
    }
    g.restore();
  }
  for (const [x, y, w, h] of [
    [555, 395, 320, 225],
    [625, 268, 150, 120],
    [1080, 860, 140, 80],
    [950, 540, 200, 60],
  ]) {
    R(x - 2, y - 2, w + 4, h + 4, "#6b5a4c");
    R(x, y, w, h, "#948572");
    for (let j = y; j < y + h - 4; j += 7)
      for (let i = x + (j % 14 ? 6 : 0); i < x + w - 9; i += 12) {
        R(i, j, 11, 6, pick(["#ab9a82", "#a29079", "#b5a48c"]));
        R(i, j, 11, 1, "#cdbca0");
      }
  }
  for (let i = 0; i < 6; i++) {
    R(664 - i * 2, 300 + i * 7, 72 + i * 4, 7, "#beb09b");
    R(664 - i * 2, 305 + i * 7, 72 + i * 4, 2, "#6f645f");
  }
  const bush = (x: number, y: number) => {
    solids.push([x - 8, y - 6, 16, 12]);
    oval(x, y + 3, 9, 5, "#0003");
    oval(x, y, 9, 8, INK);
    oval(x, y, 8, 7, "#2f4a37");
    for (let k = 0; k < 14; k++)
      R(
        x + rnd() * 12 - 6,
        y + rnd() * 9 - 6,
        2,
        1.5,
        pick(["#4c6b45", "#677f4d"]),
      );
  };
  for (let x = 885; x <= 1095; x += 11) {
    bush(x, 188);
    if (Math.abs(x - 990) > 35) bush(x, 335);
  }
  for (let y = 199; y < 330; y += 11) {
    bush(885, y);
    bush(1095, y);
  }
  for (const x of [915, 1035])
    for (const y of [212, 285]) {
      for (let i = 0; i < 34; i += 9) {
        bush(x + i, y);
        bush(x + i, y + 20);
      }
      for (let k = 0; k < 20; k++)
        oval(
          x + rnd() * 28,
          y + 5 + rnd() * 10,
          1.5,
          1.5,
          pick(["#c8707c", "#e3b7bd", "#efe6da"]),
        );
    }
  fountain(990, 258);
  fountain(715, 498);
  wall(505, 292, 140);
  wall(755, 292, 100);
  house(540, 262, 90, 62);
  house(862, 262, 80, 62);
  tower(588, 268, 130);
  tower(812, 268, 130);
  house(628, 262, 72, 100);
  house(772, 262, 72, 100);
  tower(657, 250, 165, 32);
  tower(743, 250, 165, 32);
  house(700, 268, 92, 140, "#332e44", "#c6b59a", 0.7);
  for (const x of [668, 732]) banner(x, 190);
  tower(645, 300, 62, 24);
  tower(755, 300, 62, 24);
  const roofs = ["#77403a", "#5d3a46", "#87503a", "#454b63"];
  for (const [x, y, w, h] of [
    [585, 462, 60, 46],
    [860, 595, 52, 36],
    [610, 665, 56, 40],
    [955, 540, 64, 48],
    [1125, 505, 70, 54],
    [1205, 525, 58, 48],
    [980, 712, 54, 34],
    [1170, 660, 62, 40],
    [505, 448, 44, 34],
  ])
    house(x, y, w, h, pick(roofs), pick(["#bcab91", "#a98d72", "#c9bca6"]));
  house(1052, 495, 74, 88, "#332e44");
  for (const [x, y, q] of [
    [628, 558, "#96403c"],
    [815, 592, "#a7783a"],
    [825, 515, "#465f74"],
  ] as const) {
    solids.push([x - 24, y - 8, 48, 16]);
    oval(x, y + 10, 30, 7, "#0004");
    R(x - 24, y - 32, 3, 40, INK);
    R(x + 21, y - 32, 3, 40, INK);
    R(x - 25, y - 8, 50, 16, INK);
    R(x - 23, y - 6, 46, 12, "#8a623f");
    for (let i = 0; i < 24; i++) {
      const a = x - 20 + (i % 12) * 3.6,
        b = y - 9 + ((i / 12) | 0) * 4;
      oval(a, b, 2.5, 2.2, pick(["#c4553f", "#d9a441", "#7a9045", "#8a4a6a"]));
      R(a - 1, b - 1, 1, 1, "#fff7");
    }
    for (let i = 0; i < 8; i++) {
      const a = x - 28 + i * 7;
      R(a, y - 42, 7, 13, i % 2 ? "#e3d3b5" : q);
      oval(a + 3.5, y - 29, 3.5, 3, i % 2 ? "#e3d3b5" : q);
    }
    R(x - 29, y - 44, 58, 3, INK);
  }
  for (const [x, y] of [
    [660, 540],
    [652, 458],
    [885, 560],
  ]) {
    barrel(x, y);
    crate(x + 15, y + 3);
  }
  for (const [x, y] of [
    [672, 410],
    [728, 410],
    [665, 610],
    [765, 610],
    [1095, 590],
    [1000, 540],
    [676, 345],
    [724, 345],
    [1120, 930],
    [1182, 930],
  ])
    lamp(x, y);
  for (let j = 722; j < 838; j += 9)
    for (let i = 188 + (j % 18 ? 6 : 0); i < 402; i += 13)
      if (rnd() < 0.8) {
        R(i, j, 12, 8, pick(["#8d857a", "#999083", "#817a72"]));
        R(i, j, 12, 1, "#b7ae9f");
      }
  ruin(198, 766, 84, 50);
  ruin(318, 766, 88, 50);
  ruin(186, 834, 96, 60);
  ruin(318, 834, 70, 60);
  house(422, 866, 44, 32, "#3b3346", "#a79c8a");
  for (let i = 0; i < 80; i++) {
    const x = 186 + rnd() * 230;
    if (Math.abs(x - 300) > 20) stone(x, 842 + rnd() * 36, 2 + rnd() * 4);
  }
  oval(730, 888, 124, 12, "#0004");
  rock(730, 888, 226, 100);
  rock(668, 888, 92, 72);
  rock(795, 888, 94, 70);
  rock(704, 832, 58, 36);
  rock(764, 834, 54, 34);
  const hole = (r: number, h: number, c: string) => {
    oval(730, 888 - h + r, r, r, c);
    R(730 - r, 888 - h + r, r * 2, h - r, c);
  };
  hole(42, 60, INK);
  hole(40, 58, "#b0a6a4");
  for (let a = 3.14; a < 6.3; a += 0.3) {
    const x = Math.cos(a),
      y = Math.sin(a);
    for (let d = 31; d < 40; d += 1) R(730 + x * d, 870 + y * d, 1, 1, INK);
  }
  hole(31, 49, "#120d16");
  for (let i = 0; i < 3; i++)
    R(700 - i * 5, 887 + i * 5, 60 + i * 10, 4, i % 2 ? "#8b8188" : "#a39a9c");
  solids.push([622, 800, 70, 88], [768, 800, 70, 88], [692, 800, 76, 40]);
  for (const x of [684, 776]) {
    glow(x, 858, 34);
    R(x - 2, 860, 4, 24, "#4a3328");
    oval(x, 857, 4, 6, "#f29a40");
    oval(x, 858, 2, 3, "#ffe09a");
  }
  for (const [x, a, b] of [
    [1035, 772, 860],
    [1265, 772, 860],
    [505, 200, 285],
    [855, 200, 285],
  ]) {
    solids.push([x - 7, a, 14, b - a]);
    for (let j = a; j < b; j += 11) {
      R(x - 8, j - 1, 16, 13, INK);
      R(x - 7, j, 14, 11, "#958b83");
      R(x - 7, j, 14, 3, "#c2b6a6");
    }
  }
  for (let i = 0; i < 5; i++) {
    R(1128 - i * 3, 942 + i * 6, 44 + i * 6, 6, "#bfb19c");
    R(1128 - i * 3, 946 + i * 6, 44 + i * 6, 2, "#6f645f");
  }
  wall(1035, 862, 62);
  wall(1203, 862, 62);
  tower(1078, 852, 150);
  tower(1222, 852, 150);
  tower(1106, 848, 185, 30);
  tower(1194, 848, 185, 30);
  house(1150, 848, 108, 132, "#302b44", "#c6b59a", 0.72);
  R(1136, 852, 28, 90, "#d9ae4c");
  R(1138, 852, 24, 90, "#85282f");
  R(128, 478, 64, 104, "#453c46");
  for (let i = 0; i < 60; i++)
    stone(
      pick([122, 132, 188, 200]) + rnd() * 8,
      470 + rnd() * 120,
      5 + rnd() * 8,
    );
  for (let i = 0; i < 70; i++)
    R(
      140 + rnd() * 38,
      480 + rnd() * 90,
      1,
      8 + rnd() * 18,
      pick(["#d9eef4", "#8fbccc", "#5f91aa"]),
    );
  oval(155, 595, 36, 20, "#507a8e");
  for (let i = 0; i < 80; i++)
    oval(
      128 + rnd() * 56,
      576 + rnd() * 14,
      1 + rnd() * 3,
      1 + rnd() * 2,
      "#e8f4f6bb",
    );
  solids.push([120, 505, 75, 110]);
  const clear = [
    [490, 40, 420, 340],
    [860, 165, 260, 200],
    [540, 390, 350, 240],
    [930, 400, 320, 260],
    [180, 680, 265, 215],
    [600, 735, 260, 200],
    [1030, 630, 240, 330],
    [100, 440, 130, 185],
    [150, 440, 190, 60],
    [485, 370, 50, 50],
  ];
  const inside = (x: number, y: number) =>
    clear.some(([l, t, w, h]) => x > l && x < l + w && y > t && y < t + h);
  const line: number[][] = [];
  paths.forEach((p) => walk(p, (x, y) => line.push([x, y, 22]), 8));
  rivers.forEach((p) => walk(p, (x, y) => line.push([x, y, 30]), 8));
  const free = (l: number, t: number, w: number, h: number) =>
    !line.some(
      ([x, y, m]) => x > l - m && x < l + w + m && y > t - m && y < t + h + m,
    );
  const trees = [0, 1, 2, 3, 4, 5].map(stamp),
    items: [number, () => void][] = [];
  const hills = [
    [50, 1110, 130, 84],
    [175, 1120, 150, 96],
    [320, 1105, 120, 70],
    [450, 1118, 160, 104],
    [575, 1060, 120, 76],
    [690, 1115, 170, 92],
    [850, 1108, 140, 100],
    [975, 1060, 120, 72],
    [1070, 1116, 160, 94],
    [1220, 1108, 150, 108],
    [1350, 1090, 130, 90],
    [520, 960, 90, 60],
    [920, 985, 90, 58],
    [30, 300, 80, 70],
    [34, 460, 84, 64],
    [40, 880, 96, 82],
    [1368, 520, 90, 76],
    [1372, 680, 86, 70],
    [1362, 900, 100, 88],
    [70, 70, 130, 80],
    [240, 56, 110, 60],
  ].filter(([x, y, w, h]) => free(x - w / 2, y - h, w, h));
  for (const [x, y, w, h] of hills) items.push([y, () => crag(x, y, w, h)]);
  for (let y = 40; y < 1150; y += 29)
    for (let x = 18; x < 1402; x += 36) {
      const a = x + rnd() * 24 - 12 + (y % 58 < 29 ? 17 : 0),
        b = y + rnd() * 14 - 7;
      if (
        inside(a, b) ||
        !free(a - 22, b - 52, 44, 54) ||
        hills.some(
          ([c, d, w, h]) =>
            Math.abs(a - c) < w * 0.7 && b > d - h * 1.1 && b < d + 56,
        )
      )
        continue;
      const meadow =
        Math.sin(a * 0.017) + Math.cos(b * 0.021 + a * 0.008) > 0.95;
      items.push([
        b,
        () => {
          if (meadow) {
            if (rnd() < 0.2) stone(a, b, 3 + rnd() * 5);
            else if (rnd() < 0.25) bush(a, b - 12);
          } else {
            g.drawImage(trees[(rnd() * 6) | 0], a - 32, b - 66, 64, 76);
            solids.push([a - 22, b - 50, 44, 52]);
          }
        },
      ]);
    }
  items.sort((a, b) => a[0] - b[0]).forEach((i) => i[1]());
  g.globalCompositeOperation = "multiply";
  R(0, 0, 1402, 1122, "#eaded6");
  g.globalCompositeOperation = "source-over";
  return c;
}
export const cast: Record<
  string,
  {
    n: string;
    h: string;
    d: string;
    s: string;
    e: string;
    c: string;
    t: string;
    k: string;
    m?: boolean;
  }
> = {
  paedyn: {
    n: "Paedyn Gray",
    h: "#dcd8da",
    d: "#a49ca8",
    s: "#e9c1a6",
    e: "#5a86b4",
    c: "#322a34",
    t: "#9a7650",
    k: "long",
  },
  kai: {
    n: "Kai Azer",
    h: "#2b2430",
    d: "#141017",
    s: "#d9a98c",
    e: "#8d98a4",
    c: "#231e29",
    t: "#b9b2ab",
    k: "short",
    m: true,
  },
  kitt: {
    n: "Kitt Azer",
    h: "#cfaa6e",
    d: "#94743f",
    s: "#e8bd9d",
    e: "#3f8a5c",
    c: "#2d2934",
    t: "#d8b46a",
    k: "short",
    m: true,
  },
  adena: {
    n: "Adena",
    h: "#70402b",
    d: "#46271c",
    s: "#b97d5a",
    e: "#5a3420",
    c: "#456280",
    t: "#efe4d2",
    k: "long",
  },
  elara: {
    n: "Elara Venn",
    h: "#684232",
    d: "#402822",
    s: "#d6a488",
    e: "#5d5348",
    c: "#36513f",
    t: "#cfa95a",
    k: "bun",
  },
  voss: {
    n: "Lord Alistair Voss",
    h: "#2c2329",
    d: "#160f14",
    s: "#d3a78f",
    e: "#69727c",
    c: "#1f1922",
    t: "#d6a93e",
    k: "short",
    m: true,
  },
  guard: {
    n: "Palace guard",
    h: "#5b4a3c",
    d: "#33271f",
    s: "#c99676",
    e: "#443",
    c: "#6d2b33",
    t: "#b9b2ab",
    k: "short",
    m: true,
  },
  shop: {
    n: "Shopkeeper",
    h: "#8a8079",
    d: "#5c544f",
    s: "#cf9f80",
    e: "#443",
    c: "#6b5138",
    t: "#d8c6a4",
    k: "short",
    m: true,
  },
};
export function sprite(id: string, dir: number, f: number) {
  const p = cast[id],
    t = mk(32, 46);
  g = t.getContext("2d")!;
  seed = 11;
  const O = (x: number, y: number, a: number, b: number, c: string) =>
      oval(x, y, a, b, c, 1),
    long = p.k === "long";
  if (long && dir !== 1) {
    O(9, 22, 5, 13, p.d);
    O(23, 22, 5, 13, p.d);
    O(8, 21, 3, 11, p.h);
    O(24, 21, 3, 11, p.h);
  }
  for (const [x, up] of [
    [11, f === 1],
    [17, f === 2],
  ] as const) {
    const y = up ? 41 : 43;
    R(x, 34, 4, y - 35, "#332832");
    R(x - 1, y - 4, 6, 5, "#4a3430");
    R(x - 1, y - 4, 6, 1, "#8a6a4a");
  }
  for (let j = 23; j < 38; j++) {
    const w = 6 + (j - 23) * 0.35;
    R(16 - w, j, w * 2, 1, p.c);
    R(16 - w, j, 2, 1, "#ffffff22");
    R(16 + w - 4, j, 4, 1, "#0005");
  }
  for (const x of [6, 23]) {
    R(x, 24, 3, 9, p.c);
    R(x, 31, 3, 1, p.t);
    R(x, 33, 3, 2, p.s);
  }
  R(10, 30, 12, 2, "#5a3f30");
  R(15, 30, 3, 2, "#d9ae4c");
  R(11, 35, 1, 3, "#0005");
  R(20, 34, 1, 4, "#0005");
  if (dir !== 1) {
    R(14, 23, 4, 6, p.t);
    R(12, 23, 2, 3, p.t);
    R(18, 23, 2, 3, p.t);
    R(13, 26, 1, 1, "#d9ae4c");
    R(18, 26, 1, 1, "#d9ae4c");
    R(14, 27, 4, 1, "#d9ae4c");
  }
  O(16, 13, 10, 11, p.s);
  O(16, 9, 11, 9, p.h);
  R(5, 9, 4, 10, p.h);
  R(23, 9, 4, 10, p.h);
  if (dir === 1) {
    O(16, 13, 11, 11, p.h);
    if (long) {
      O(16, 24, 9, 11, p.h);
      for (const x of [11, 15, 19]) R(x, 17, 1, 16, p.d);
    }
  } else {
    const eyes = dir === 2 ? [20] : [11, 18];
    for (const x of eyes) {
      R(x, 13, 4, 1, INK);
      R(x, 14, 3, 4, "#f4ece6");
      R(x + 1, 14, 2, 4, p.e);
      R(x + 1, 15, 2, 2, INK);
      R(x + 1, 14, 1, 1, "#fff");
      R(x, 11, 4, 1, p.d);
      R(x - 1, 18, 2, 1, "#d98a7e");
    }
    R(dir === 2 ? 22 : 15, 20, 3, 1, "#8f4a48");
    R(8, 8, 6, 4, p.h);
    R(7, 11, 3, 4, p.h);
    R(17, 7, 7, 4, p.h);
    R(22, 10, 3, 5, p.h);
    if (dir === 2) O(9, 13, 6, 9, p.h);
    if (id === "elara") {
      g.strokeStyle = "#d8bc72";
      for (const x of eyes) {
        g.strokeRect(x - 1.5, 12.5, 6, 7);
      }
      R(15, 15, 3, 1, "#d8bc72");
      R(20, 27, 2, 6, "#d8bc72");
    }
  }
  for (let i = 0; i < 22; i++)
    R(
      7 + rnd() * 17,
      2 + rnd() * 7,
      1,
      2 + rnd() * 3,
      rnd() < 0.5 ? p.d : "#ffffff44",
    );
  if (p.k === "bun") {
    O(16, 3, 6, 4, p.h);
    R(12, 3, 8, 1, p.d);
  }
  if (id === "adena") {
    R(5, 11, 4, 3, "#dfe4ea");
    R(23, 11, 4, 3, "#dfe4ea");
  }
  const s = mk(32, 46),
    sg = s.getContext("2d")!;
  sg.drawImage(t, 0, 0);
  sg.globalCompositeOperation = "source-in";
  sg.fillStyle = INK;
  sg.fillRect(0, 0, 32, 46);
  const o = mk(32, 46),
    og = o.getContext("2d")!;
  og.fillStyle = "#0004";
  og.beginPath();
  og.ellipse(16, 43, 10, 3, 0, 0, 7);
  og.fill();
  for (const [x, y] of [
    [1, 0],
    [-1, 0],
    [0, 1],
    [0, -1],
  ])
    og.drawImage(s, x, y);
  og.drawImage(t, 0, 0);
  return o;
}
const cache: Record<string, string> = {};
export function portrait(id: string) {
  if (cache[id]) return cache[id];
  const p = cast[id],
    c = mk(480, 560);
  g = c.getContext("2d")!;
  g.scale(2, 2);
  seed = 23;
  g.lineCap = "round";
  const grad = (a: string, b: string, y1: number, y2: number) => {
    const q = g.createLinearGradient(0, y1, 60, y2);
    q.addColorStop(0, a);
    q.addColorStop(1, b);
    return q;
  };
  const S = (d: string, fill: string | CanvasGradient, line = INK, w = 1.3) => {
    const q = new Path2D(d);
    if (fill) {
      g.fillStyle = fill;
      g.fill(q);
    }
    if (line) {
      g.strokeStyle = line;
      g.lineWidth = w;
      g.stroke(q);
    }
  };
  const E = (
    x: number,
    y: number,
    a: number,
    b: number,
    f: string | CanvasGradient,
    r = 0,
  ) => {
    g.fillStyle = f;
    g.beginPath();
    g.ellipse(x, y, a, b, r, 0, 7);
    g.fill();
  };
  const hair = (d: string, n = 150) => {
    S(d, grad(p.h, p.d, 30, 270), "");
    g.save();
    g.clip(new Path2D(d));
    for (let i = 0; i < n; i++) {
      const x = 20 + rnd() * 200,
        y = 15 + rnd() * 230,
        v = (x - 120) * 0.25;
      S(
        `M${x} ${y}q${v * 0.2} ${18 + rnd() * 14} ${v * 0.7 + rnd() * 12 - 6} ${36 + rnd() * 26}`,
        "",
        pick([p.d, p.d, p.h, "#ffffff40"]),
        0.4 + rnd() * 1.4,
      );
    }
    g.restore();
    S(d, "");
  };
  R(0, 0, 240, 280, "#b9a7a4");
  S(
    "M14 280V100C14 40 60 8 120 8S226 40 226 100V280Z",
    grad("#d9cbc0", "#6d5c6a", 0, 280),
    "#8a6f62",
    3,
  );
  for (let i = 0; i < 40; i++) {
    const x = 20 + rnd() * 200,
      y = 20 + rnd() * 170;
    E(x, y, 0.7, 2 + rnd() * 2, "#fff6");
    E(x, y, 2 + rnd() * 2, 0.7, "#fff6");
  }
  if (p.k === "long")
    hair(
      "M86 58C40 70 52 120 36 160C20 196 52 216 30 280L210 280C188 222 222 196 202 160C186 122 204 74 154 56Z",
      190,
    );
  const coat = "M12 280C24 214 56 190 98 178L142 178C184 190 216 214 230 280Z";
  S(coat, grad(p.c, "#120d14", 190, 300));
  g.save();
  g.clip(new Path2D(coat));
  for (let i = 0; i < 22; i++) {
    const x = 20 + i * 10;
    S(
      `M${x} ${200 + rnd() * 20}q${rnd() * 16 - 8} 40 ${rnd() * 24 - 12} 90`,
      "",
      i % 2 ? "#ffffff1c" : "#00000055",
      2 + rnd() * 4,
    );
  }
  S(
    "M94 180L112 280L128 280L146 180L120 196Z",
    id === "adena" ? "#efe4d2" : "#ffffff14",
    p.t,
    2,
  );
  if (id === "voss" || id === "kitt")
    for (const d of [-1, 1])
      for (let i = 0; i < 13; i++) {
        const x = 120 + d * (24 + i * 1.2),
          y = 190 + i * 7;
        E(x + d * 5, y, 6, 2.2, p.t, d * -0.7);
        E(x - d * 3, y + 3, 4, 1.6, p.t, d * 0.7);
        E(x, y + 2, 1, 5, p.t);
      }
  if (id === "adena")
    for (const x of [70, 152]) S(`M${x} 186h18l4 94h-18Z`, "#385069", INK);
  if (id === "paedyn" || id === "elara")
    S("M60 196L176 280M72 190L188 274", "", "#6b4a34", 7);
  g.restore();
  S("M103 140V186Q120 204 137 186V140Z", p.s);
  E(120, 162, 17, 10, "#6b2f2a44");
  for (const d of [-1, 1]) {
    const X = (v: number) => 120 + d * v;
    S(
      `M${X(16)} 166L${X(36)} 172L${X(30)} 204L${X(2)} 210Z`,
      grad(p.c, "#17111a", 160, 220),
      p.t,
      2,
    );
    S(`M${X(34)} 182C${X(62)} 190 ${X(80)} 204 ${X(96)} 236`, "", p.t, 1.5);
  }
  if (["kai", "kitt", "voss"].includes(id))
    for (const dip of [34, 52])
      for (let i = 0; i <= 22; i++) {
        const u = i / 22,
          x = 68 + 104 * u,
          y = 206 + dip * Math.sin(u * 3.14) * 0.9;
        g.strokeStyle = p.t;
        g.lineWidth = 1.6;
        g.beginPath();
        g.ellipse(x, y, 3.4, 2.2, i % 2, 0, 7);
        g.stroke();
      }
  E(120, 208, 10, 10, INK);
  E(120, 208, 8.5, 8.5, grad("#f1d58a", "#8a6328", 198, 218));
  E(120, 208, 3.5, 3.5, p.e);
  if (id === "elara")
    for (const [x, y] of [
      [126, 218],
      [142, 226],
    ]) {
      S(`M${x} ${y}l8 34m-2-8l7-2m-9-4l7-2`, "", "#d8bc72", 3);
      g.beginPath();
      g.arc(x - 1, y - 3, 5, 0, 7);
      g.stroke();
    }
  const face = p.m
    ? "M80 84C78 130 90 152 106 167Q120 177 134 167C150 152 162 130 160 84C156 40 84 40 80 84Z"
    : "M82 86C80 128 96 154 111 167Q120 174 129 167C144 154 160 128 158 86C156 42 84 42 82 86Z";
  for (const d of [-1, 1]) E(120 + d * 39, 113, 6, 11, p.s);
  S(face, grad(p.s, p.s, 0, 200));
  g.save();
  g.clip(new Path2D(face));
  S("M146 60C172 110 146 152 122 176L175 180V60Z", "#7a2f2a26", "");
  E(120, 62, 48, 24, "#4a1f2a30");
  for (const x of [97, 143]) E(x, 126, 11, 6, "#d0605a2c");
  g.restore();
  for (const d of [-1, 1]) {
    const x = 120 + d * 19;
    g.save();
    g.translate(x, 108);
    g.scale(d, 1);
    const eye = "M-12 1Q-3 -8 11 -3Q7 6 -3 6Q-9 5 -12 1Z";
    S(eye, "#f1e9e4", "");
    g.save();
    g.clip(new Path2D(eye));
    E(0, 0, 5.6, 6.4, grad("#1d1620", p.e, -6, 6));
    E(0, 0, 2.3, 2.8, INK);
    E(0, -4, 12, 3, "#3a203055");
    g.restore();
    E(-2 * d, -2, 1.6, 1.6, "#fff");
    S("M-13 2Q-3 -10 12 -4L16 -7M11 -3L15 -2", "", INK, 2.3);
    S("M-9 -10Q0 -14 11 -10", "", "#8a524866", 1);
    S("M-6 7Q1 8 7 5", "", "#8a524899", 0.8);
    const tilt = id === "voss" ? 5 : p.m ? 1 : -2;
    for (let i = 0; i < 9; i++)
      S(`M${-11 + i * 2.7} ${-15 + tilt * (1 - i / 6)}l5 -1.5`, "", p.d, 1.6);
    g.restore();
  }
  S("M122 104Q121 120 117 131Q120 135 125 133", "", "#8a5348", 1);
  E(125, 122, 2.5, 10, "#ffffff22");
  S("M108 147Q115 143 120 146Q125 143 132 147Q120 150 108 147Z", "#9d5356", "");
  S("M110 148Q120 158 130 148Q120 151 110 148Z", "#bd7370", "");
  S(
    id === "adena" ? "M106 145Q120 152 134 145" : "M107 147Q120 149 133 147",
    "",
    "#6e3238",
    1.1,
  );
  E(120, 153, 4, 1.3, "#fff5");
  if (p.k === "short") {
    hair(
      "M76 112C54 74 68 42 90 36L86 26L104 30Q126 14 146 30L164 28L160 40C186 56 182 90 166 118L160 84L150 70L144 92L136 66C128 82 112 90 100 94L110 70C100 86 90 92 82 96Z",
      120,
    );
    for (const x of [96, 112, 130, 146])
      S(`M${x} 34q-4 22 -18 40`, "", "#ffffff38", 1.6);
  } else {
    hair(
      "M118 40C76 36 62 76 70 118C74 148 58 170 66 208C84 184 76 152 80 124C84 94 108 84 118 44Z",
      70,
    );
    hair(
      "M118 40C164 34 180 76 170 118C166 150 184 172 174 212C156 184 166 154 160 120C154 90 128 82 118 44Z",
      70,
    );
    for (let i = 0; i < 5; i++)
      S(
        `M${90 + i * 4} ${52 + i * 2}Q${66 + i * 3} ${100 + i * 12} ${74 + i * 2} ${160 + i * 14}M${150 - i * 4} ${52 + i * 2}Q${176 - i * 3} ${100 + i * 12} ${166 - i * 2} ${160 + i * 14}`,
        "",
        i % 2 ? p.d : "#ffffff55",
        0.9,
      );
  }
  if (p.k === "bun") {
    hair("M92 42C76 4 120 4 122 14C146 0 170 20 148 46Q122 26 92 42Z", 50);
    S("M96 26q24-18 48 4M104 12q14 8 34 4", "", p.d, 2);
  }
  if (id === "adena") {
    for (let i = 0; i < 9; i++) {
      const x = 68 - i * 1.5 + (i % 2) * 5,
        y = 168 + i * 12;
      E(x, y, 11, 9, INK);
      E(x, y, 10, 8, i % 2 ? p.h : p.d, i % 2 ? 0.6 : -0.6);
      E(x - 2, y - 2, 4, 2, "#ffffff30");
    }
    for (const [x, y] of [
      [78, 70],
      [56, 270],
    ])
      S(
        `M${x} ${y}l-16-9v19ZM${x} ${y}l16-9v19ZM${x} ${y}l-7 24M${x} ${y}l9 22`,
        "#dfe4ea",
        INK,
      );
  }
  if (id === "elara") {
    g.strokeStyle = "#c9ab62";
    g.lineWidth = 1.8;
    for (const x of [101, 139]) {
      g.beginPath();
      g.arc(x, 109, 16.5, 0, 7);
      g.stroke();
      E(x - 6, 102, 4, 1.5, "#fff6", -0.7);
    }
    S(
      "M117 107Q120 103 123 107M84 107L80 104M156 107L160 104",
      "",
      "#c9ab62",
      1.8,
    );
  }
  return (cache[id] = c.toDataURL());
}
let grid: Map<string, number[][]> | null;
export const hit = (x: number, y: number) => {
  if (!grid) {
    grid = new Map();
    for (const q of solids) {
      const [l, t, w, h] = q;
      for (let i = (l - 6) >> 6; i <= (l + w + 6) >> 6; i++)
        for (let j = (t - 12) >> 6; j <= (t + h) >> 6; j++) {
          const k = i + "," + j,
            a = grid.get(k);
          if (a) a.push(q);
          else grid.set(k, [q]);
        }
    }
  }
  return (
    blocked(x, y) ||
    !!grid
      .get((x >> 6) + "," + (y >> 6))
      ?.some(
        ([l, t, w, h]) =>
          x > l - 5 && x < l + w + 5 && y + 11 > t && y + 7 < t + h,
      )
  );
};
const dry = (x: number, y: number) =>
  (Math.abs(x - 430) > 42 || Math.abs(y - 595) > 36) &&
  Math.hypot(x - 950, y - 815) > 52;
export function wet(x: number, y: number) {
  let d = Math.min(
    Math.hypot(x - 155, y - 570) / 2,
    Math.hypot(x - 715, y - 498),
    Math.hypot(x - 990, y - 258),
  );
  for (const p of rivers)
    walk(
      p,
      (a, b) => {
        d = Math.min(d, Math.hypot(a - x, b - y));
      },
      20,
    );
  return Math.max(0, 1 - d / 150);
}
export function clouds() {
  const c = mk(768, 768);
  g = c.getContext("2d")!;
  seed = 5;
  for (let i = 0; i < 380; i++) {
    const x = rnd() * 768,
      y = rnd() * 768,
      r = 28 + rnd() * 90,
      [q, a] = pick<[string, number]>([
        ["230,216,204", 0.2],
        ["152,132,150", 0.26],
        ["62,50,74", 0.34],
      ]);
    for (const dx of [-768, 0, 768])
      for (const dy of [-768, 0, 768]) {
        if (
          x + dx + r < 0 ||
          x + dx - r > 768 ||
          y + dy + r < 0 ||
          y + dy - r > 768
        )
          continue;
        const f = g.createRadialGradient(x + dx, y + dy, 0, x + dx, y + dy, r);
        f.addColorStop(0, `rgba(${q},${a})`);
        f.addColorStop(1, `rgba(${q},0)`);
        g.fillStyle = f;
        g.fillRect(x + dx - r, y + dy - r, r * 2, r * 2);
      }
  }
  return c.toDataURL();
}

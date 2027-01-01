import { sprite } from "./art";
type C = CanvasRenderingContext2D;
let g: C,
  seed = 3,
  flames: number[][] = [];
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647,
  pick = <T>(a: T[]) => a[(rnd() * a.length) | 0];
const R = (x: number, y: number, w: number, h: number, c: string) => {
  g.fillStyle = c;
  g.fillRect(x | 0, y | 0, Math.ceil(w), Math.ceil(h));
};
const E = (x: number, y: number, a: number, b: number, c: string) => {
  g.fillStyle = c;
  g.beginPath();
  g.ellipse(x, y, a, b, 0, 0, 7);
  g.fill();
};
const P = (p: number[], c: string, line = "#1e1620") => {
  g.beginPath();
  for (let i = 0; i < p.length; i += 2)
    i ? g.lineTo(p[i], p[i + 1]) : g.moveTo(p[i], p[i + 1]);
  g.closePath();
  g.fillStyle = c;
  g.fill();
  if (line) {
    g.strokeStyle = line;
    g.lineWidth = 1.5;
    g.stroke();
  }
};
const blocks = (
  x: number,
  y: number,
  w: number,
  h: number,
  c: string[],
  bw: number,
  bh: number,
) => {
  R(x, y, w, h, "#241c28");
  for (let j = 0; j < h; j += bh)
    for (let i = j % (bh * 2) ? -bw / 2 : 0; i < w; i += bw) {
      const a = x + Math.max(0, i),
        n = Math.min(bw + Math.min(0, i), x + w - a) - 1;
      R(a, y + j, n, bh - 1, pick(c));
      R(a, y + j, n, 1, "#ffffff20");
      if (rnd() < 0.3) R(a + rnd() * n, y + j + rnd() * bh, 3, 1, "#0005");
    }
};
const floor = (c: string[]) => {
  R(0, 160, 480, 110, "#1e1620");
  for (let y = 160, h = 7; y < 270; y += h, h += 3) {
    const w = h * 4;
    for (let x = 240 - w * 16; x < 480; x += w) {
      P(
        [
          x,
          y,
          x + w - 1,
          y,
          x + w - 1 + (x + w - 240) * 0.06,
          y + h - 1,
          x + (x - 240) * 0.06,
          y + h - 1,
        ],
        pick(c),
        "",
      );
      R(x, y, w - 2, 1, "#ffffff18");
    }
  }
};
const arch = (
  x: number,
  y: number,
  w: number,
  h: number,
  frame: string,
  fill: string,
) => {
  const r = w / 2;
  E(x, y + r, r + 5, r + 5, frame);
  R(x - r - 5, y + r, w + 10, h - r, frame);
  E(x, y + r, r, r, fill);
  R(x - r, y + r, w, h - r, fill);
};
const night = (x: number, y: number, w: number, h: number) => {
  arch(x, y, w, h, "#a2968a", "#1d2745");
  for (let i = 0; i < 14; i++)
    R(x - w / 2 + rnd() * w, y + 6 + rnd() * (h - 8), 1, 1, "#dfe8ff");
  E(x + w * 0.18, y + w * 0.45, 5, 5, "#efe9d2");
  R(x - 0.5, y, 1, h, "#a2968a");
  R(x - w / 2, y + h * 0.55, w, 1, "#a2968a");
};
const flame = (x: number, y: number, s: number) => flames.push([x, y, s]);
const candle = (x: number, y: number) => {
  R(x - 1, y, 3, 8, "#e8dcc0");
  flame(x, y - 2, 1);
};
const torch = (x: number, y: number) => {
  R(x - 2, y, 4, 18, "#4a3328");
  R(x - 4, y, 8, 3, "#8a6a3a");
  flame(x, y - 4, 2.4);
};
const banner = (x: number, y: number, h = 70) => {
  R(x - 13, y - 3, 26, 3, "#c59b55");
  P(
    [x - 11, y, x + 11, y, x + 11, y + h, x, y + h - 10, x - 11, y + h],
    "#7c2b36",
  );
  R(x - 8, y, 3, h - 8, "#a84450");
  P([x, y + 18, x + 6, y + 28, x, y + 38, x - 6, y + 28], "#d9ae4c");
};
const pillar = (x: number, w = 18) => {
  R(x - w / 2 - 1, 0, w + 2, 166, "#1e1620");
  R(x - w / 2, 0, w, 165, "#a89c8c");
  R(x - w / 2, 0, 4, 165, "#cfc3ae");
  R(x + w / 4, 0, w / 4, 165, "#6f6470");
  for (const y of [14, 152]) {
    R(x - w / 2 - 4, y, w + 8, 9, "#c3b6a2");
    R(x - w / 2 - 4, y + 8, w + 8, 2, "#5d525e");
  }
};
const barrel = (x: number, y: number) => {
  E(x, y + 24, 15, 5, "#0006");
  P(
    [
      x - 12,
      y - 6,
      x + 12,
      y - 6,
      x + 15,
      y + 9,
      x + 12,
      y + 24,
      x - 12,
      y + 24,
      x - 15,
      y + 9,
    ],
    "#80563a",
  );
  for (const i of [-7, 0, 7]) R(x + i, y - 5, 1, 28, "#4a3020");
  R(x - 14, y, 28, 3, "#3c3438");
  R(x - 14, y + 17, 28, 3, "#3c3438");
  E(x, y - 6, 12, 4, "#5a3a2a");
};
const crate = (x: number, y: number, s = 28) => {
  P([x, y, x + s, y, x + s, y + s, x, y + s], "#9a7349");
  R(x + 2, y + 2, s - 4, 4, "#b98f5f");
  for (let i = 3; i < s - 4; i++) R(x + i, y + i, 4, 2, "#5f432c");
};
const shelf = (x: number, y: number, w: number, rows: number, empty = 0) => {
  R(x - 4, y - 6, w + 8, rows * 27 + 10, "#1e1620");
  R(x - 3, y - 5, w + 6, rows * 27 + 8, "#5a3d2c");
  for (let j = 0; j < rows; j++) {
    const b = y + j * 27 + 24;
    R(x, b - 23, w, 23, "#2b1c1c");
    for (let i = x + 1; i < x + w - 5;) {
      const n = (3 + rnd() * 4) | 0,
        h = 13 + rnd() * 9;
      if (!(j === empty - 1 && i > x + w * 0.2 && i < x + w * 0.85)) {
        const c = pick([
          "#7c2b36",
          "#35503f",
          "#3f5470",
          "#8a6236",
          "#54405e",
          "#b59a70",
        ]);
        R(i, b - h, n, h, c);
        R(i, b - h + 3, n, 1, "#d9ae4c");
        R(i, b - 4, n, 1, "#d9ae4c");
        R(i, b - h, 1, h, "#ffffff30");
      }
      i += n + 1;
    }
    R(x - 3, b, w + 6, 3, "#8a6248");
  }
};
const table = (x: number, y: number, w: number) => {
  E(x + w / 2, y + 34, w * 0.55, 7, "#0005");
  R(x + 6, y + 8, 7, 26, "#3e2a20");
  R(x + w - 13, y + 8, 7, 26, "#3e2a20");
  P([x + 8, y - 6, x + w - 8, y - 6, x + w, y + 6, x, y + 6], "#8a6040");
  R(x, y + 6, w, 7, "#5a3d2c");
};
const paper = (x: number, y: number) => {
  P([x, y, x + 16, y - 2, x + 18, y + 6, x + 2, y + 8], "#eadfc4");
  for (let i = 1; i < 6; i += 2) R(x + 3, y + i, 11, 1, "#8a7a66");
};
const shaft = (x: number, y: number) =>
  P([x - 14, y, x + 14, y, x + 80, 250, x - 10, 250], "#cfe0ff14", "");
const paint: Record<string, () => void> = {
  archive() {
    blocks(0, 0, 480, 160, ["#5a4c5c", "#625362", "#51445a"], 30, 14);
    floor(["#5c4232", "#6a4c38", "#523a2e"]);
    night(240, 14, 54, 98);
    shelf(12, 16, 120, 5);
    shelf(348, 16, 120, 5);
    shelf(144, 54, 56, 4, 3);
    shelf(282, 54, 56, 4, 2);
    for (const x of [138, 146]) R(x, 60, 2, 110, "#8a6040");
    for (let y = 70; y < 170; y += 12) R(138, y, 10, 2, "#8a6040");
    table(326, 150, 92);
    paper(340, 144);
    paper(378, 145);
    candle(408, 134);
    candle(36, 160);
    shaft(240, 40);
  },
  study() {
    blocks(0, 0, 480, 160, ["#4a2f2a", "#54362f", "#442a27"], 22, 80);
    R(0, 110, 480, 6, "#c59b55");
    floor(["#4c3550", "#553c58"]);
    night(86, 18, 48, 88);
    R(186, 24, 108, 74, "#c59b55");
    R(192, 30, 96, 62, "#2c3a44");
    P(
      [214, 74, 210, 46, 228, 60, 240, 40, 252, 60, 270, 46, 266, 74],
      "#d9ae4c",
    );
    shelf(366, 18, 100, 5);
    banner(150, 20);
    banner(330, 20);
    table(310, 148, 130);
    R(350, 162, 30, 16, "#6a4830");
    R(362, 168, 6, 3, "#d9ae4c");
    paper(318, 142);
    paper(392, 143);
    candle(424, 132);
    candle(432, 136);
    torch(40, 70);
  },
  hall() {
    blocks(0, 0, 480, 160, ["#8d8190", "#978a95", "#837786"], 34, 16);
    floor(["#8f8478", "#a0947f", "#7f766e"]);
    for (const x of [150, 240, 330]) {
      arch(x, 16, 40, 104, "#c9bda9", "#3b4a6e");
      for (let i = 0; i < 30; i++)
        R(
          x - 18 + rnd() * 34,
          24 + rnd() * 90,
          4,
          5,
          pick(["#a84450", "#d9ae4c", "#4f7a8a", "#5f7a4c"]),
        );
      R(x - 1, 18, 2, 102, "#c9bda9");
    }
    banner(96, 24, 84);
    banner(384, 24, 84);
    for (const x of [40, 195, 285, 440]) pillar(x);
    P([205, 160, 275, 160, 340, 270, 140, 270], "#7c2b36");
    for (const d of [0, 1])
      P(
        [
          212 + d * 56,
          160,
          216 + d * 56,
          160,
          d ? 320 : 164,
          270,
          d ? 312 : 156,
          270,
        ],
        "#d9ae4c",
        "",
      );
  },
  throne() {
    paint.hall();
    R(196, 108, 88, 70, "#1e1620");
    for (let i = 0; i < 3; i++)
      R(
        188 - i * 12,
        148 + i * 9,
        104 + i * 24,
        9,
        i % 2 ? "#a39684" : "#c3b6a2",
      );
    P(
      [214, 148, 214, 66, 226, 50, 240, 62, 254, 50, 266, 66, 266, 148],
      "#c59b55",
    );
    R(222, 70, 36, 72, "#7c2b36");
    R(216, 124, 48, 8, "#a84450");
    E(240, 52, 5, 5, "#a84450");
    torch(176, 92);
    torch(304, 92);
  },
  storage() {
    for (let x = 0; x < 480; x += 16) {
      R(x, 0, 15, 160, pick(["#5c4030", "#67482f", "#50372b"]));
      R(x, 0, 1, 160, "#ffffff18");
      R(x + 7, rnd() * 150, 2, 3, "#1e1620");
    }
    floor(["#4a372c", "#554032"]);
    for (const y of [46, 88]) {
      R(20, y, 120, 5, "#8a6248");
      for (let x = 26; x < 130; x += 18)
        E(x, y - 9, 6, 9, pick(["#6f8a7a", "#a87a4a", "#7a5a70"]));
    }
    arch(240, 36, 76, 124, "#8a7a6a", "#3e2a20");
    for (let x = 214; x < 280; x += 13) R(x, 56, 2, 104, "#221816");
    for (const [x, c] of [
      [220, 0],
      [240, 1],
      [260, 2],
    ]) {
      E(x, 108, 9, 9, "#c59b55");
      E(x, 108, 6, 6, "#2b2030");
      if (c === 1) E(x, 108, 3, 3, "#ffd36b");
      else P([x - 4, 111, x, 103 + c, x + 4, 111], "#d9d2c0", "");
    }
    crate(354, 132, 40);
    crate(392, 142, 30);
    crate(366, 100, 32);
    barrel(60, 142);
    barrel(96, 150);
    barrel(442, 146);
    for (const x of [118, 142]) E(x, 166, 13, 16, "#a58a62");
    torch(186, 70);
    torch(294, 70);
  },
  ruin() {
    R(0, 0, 480, 160, "#24304e");
    for (let i = 0; i < 90; i++) R(rnd() * 480, rnd() * 70, 1, 1, "#dfe8ff");
    E(400, 30, 11, 11, "#efe9d2");
    for (let x = 0; x < 480; x += 24)
      blocks(
        x,
        30 + rnd() * 34,
        24,
        130,
        ["#7d766e", "#8a8278", "#6f6964"],
        14,
        11,
      );
    for (const x of [96, 240, 384]) arch(x, 66, 56, 94, "#b0a698", "#1d2745");
    floor(["#6d665e", "#7a7268", "#615c58"]);
    for (const x of [30, 168, 312, 450]) pillar(x, 20);
    for (let i = 0; i < 520; i++) {
      const x = pick([30, 100, 168, 312, 390, 450]) + rnd() * 30 - 15;
      R(x, rnd() * rnd() * 170, 3, 3, pick(["#3f5a36", "#56703f", "#6f8a4c"]));
    }
    for (let i = 0; i < 40; i++) {
      const x = rnd() * 480,
        y = 170 + rnd() * 30;
      P([x, y, x + 5, y - 6, x + 13, y - 3, x + 11, y + 3], "#8a8278");
    }
    shaft(96, 70);
    shaft(384, 70);
  },
  shrine() {
    paint.ruin();
    for (const [i, x] of [180, 240, 300].entries()) {
      arch(x, 48, 42, 70, "#b0a698", "#4a4450");
      g.strokeStyle = "#ffd36b";
      g.lineWidth = 2.5;
      g.beginPath();
      if (i === 0) {
        [
          [-12, 92],
          [-12, 72],
          [-5, 82],
          [0, 68],
          [5, 82],
          [12, 72],
          [12, 92],
          [-12, 92],
        ].forEach(([a, b], n) => (n ? g.lineTo(x + a, b) : g.moveTo(x + a, b)));
      } else if (i === 1) {
        g.rect(x - 12, 72, 12, 20);
        g.rect(x, 72, 12, 20);
        for (const y of [77, 82, 87]) {
          g.moveTo(x - 9, y);
          g.lineTo(x - 3, y);
          g.moveTo(x + 3, y);
          g.lineTo(x + 9, y);
        }
      } else {
        g.ellipse(x - 6, 88, 6, 9, 0.7, 0, 5.2);
        g.moveTo(x + 12, 74);
        g.ellipse(x + 6, 74, 6, 9, 0.7, 0, 5.2);
      }
      g.stroke();
      candle(x, 128);
    }
  },
  cave() {
    R(0, 0, 480, 270, "#2a2230");
    for (let i = 0; i < 150; i++) {
      const x = rnd() * 500 - 10,
        y = rnd() * 165,
        r = 10 + rnd() * 24;
      P(
        [
          x - r,
          y,
          x - r * 0.4,
          y - r * 0.8,
          x + r * 0.6,
          y - r * 0.6,
          x + r,
          y + r * 0.3,
          x,
          y + r * 0.7,
        ],
        pick(["#4a404c", "#564b55", "#3f3644", "#60545c"]),
      );
      R(x - r * 0.4, y - r * 0.6, r * 0.8, 2, "#ffffff18");
    }
    arch(70, 62, 60, 102, "#6a5e66", "#0d0a10");
    floor(["#4c4248", "#574b4e", "#423a42"]);
    for (let i = 0; i < 24; i++) {
      const x = i * 21 + rnd() * 9,
        h = 14 + rnd() * 34;
      P([x - 8, 0, x + 8, 0, x + 1, h], "#5d525c");
    }
    for (const x of [168, 208, 272, 312]) {
      R(x - 9, 116, 18, 36, "#4a3024");
      R(x - 7, 120, 14, 3, "#8a6040");
    }
    table(142, 148, 196);
    P([206, 144, 268, 143, 274, 153, 200, 154], "#d9c9a4");
    for (let i = 0; i < 14; i++)
      R(208 + rnd() * 56, 145 + rnd() * 7, 6, 1, "#7c2b36");
    paper(164, 144);
    paper(296, 145);
    for (const x of [190, 286, 316]) candle(x, 134);
    torch(28, 82);
    torch(116, 82);
    torch(420, 80);
    crate(424, 140, 34);
    barrel(392, 146);
  },
};
let bg = document.createElement("canvas");
bg.width = 480;
bg.height = 270;
const cache: Record<string, HTMLCanvasElement> = {};
let current = "";
export function roomBg(kind: string) {
  const b = document.createElement("canvas");
  b.width = 480;
  b.height = 270;
  seed = 3;
  flames = [];
  g = b.getContext("2d")!;
  paint[kind]();
  const v = g.createRadialGradient(240, 115, 90, 240, 135, 300);
  v.addColorStop(0, "#0000");
  v.addColorStop(1, "#0c0810dd");
  g.fillStyle = v;
  g.fillRect(0, 0, 480, 270);
  return { bg: b, flames: flames.map((f) => [...f]) };
}
export function drawRoom(
  c: HTMLCanvasElement,
  kind: string,
  t: number,
  hero: string,
  npc?: string,
) {
  if (current !== kind) {
    current = kind;
    const r = roomBg(kind);
    bg = r.bg;
    flames = r.flames;
  }
  g = c.getContext("2d")!;
  g.imageSmoothingEnabled = false;
  g.drawImage(bg, 0, 0);
  const actor = (id: string, x: number) => {
    E(x, 184, 26, 6, "#0007");
    g.save();
    g.translate(x, 188 + (Math.sin(t / 600 + x) > 0.6 ? -1 : 0));
    g.drawImage((cache[id] ??= sprite(id, 0, 0)), -42, -118, 84, 121);
    g.restore();
  };
  actor(hero, npc ? 196 : 240);
  if (npc) actor(npc, 286);
  g.globalCompositeOperation = "lighter";
  for (const [x, y, s] of flames) {
    const f = Math.sin(t / 90 + x) * 1.5 + Math.sin(t / 41 + y),
      r = s * 17 + f,
      q = g.createRadialGradient(x, y, 0, x, y, r);
    q.addColorStop(0, "#ff9a3c55");
    q.addColorStop(1, "#ff9a3c00");
    g.fillStyle = q;
    g.fillRect(x - r, y - r, r * 2, r * 2);
  }
  g.globalCompositeOperation = "source-over";
  for (const [x, y, s] of flames) {
    const f = Math.sin(t / 70 + x + y);
    E(x + f * 0.4, y, s * 1.4, s * 2.6 + f * 0.5, "#f29a40");
    E(x, y + s * 0.6, s * 0.7, s * 1.3, "#ffe9a8");
  }
  for (let i = 0; i < 46; i++) {
    const x = (i * 97 + t * 0.006 * (1 + (i % 3))) % 480,
      y = (i * 53 + 270 - ((t * 0.004) % 270)) % 200;
    R(x, y, 1, 1, i % 3 ? "#ffe2a066" : "#fff5");
  }
}

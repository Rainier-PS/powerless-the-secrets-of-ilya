export function splash(c: HTMLCanvasElement, still: () => boolean) {
  const bg = document.createElement("canvas");
  bg.width = 480;
  bg.height = 270;
  let g = bg.getContext("2d")!,
    seed = 9,
    on = true;
  const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const R = (x: number, y: number, w: number, h: number, f: string) => {
    g.fillStyle = f;
    g.fillRect(x | 0, y | 0, w, h);
  };
  const P = (p: number[], f: string) => {
    g.beginPath();
    for (let i = 0; i < p.length; i += 2) g.lineTo(p[i], p[i + 1]);
    g.fillStyle = f;
    g.fill();
  };
  const E = (x: number, y: number, a: number, b: number, f: string) => {
    g.fillStyle = f;
    g.beginPath();
    g.ellipse(x, y, a, b, 0, 0, 7);
    g.fill();
  };
  const sky = g.createLinearGradient(0, 0, 0, 210);
  [
    ["#0d0a1c", 0],
    ["#2a1e3e", 0.45],
    ["#5b3a58", 0.75],
    ["#b0705c", 1],
  ].forEach(([f, o]) => sky.addColorStop(o as number, f as string));
  g.fillStyle = sky;
  g.fillRect(0, 0, 480, 270);
  const stars = Array.from({ length: 150 }, () => [
    (rnd() * 480) | 0,
    (rnd() * 140) | 0,
    rnd() * 7,
  ]);
  for (const [r, a] of [
    [52, "12"],
    [36, "1c"],
    [27, "33"],
  ] as const)
    E(296, 104, r, r, "#f6e7c0" + a);
  E(296, 104, 21, 21, "#f3e6c4");
  for (const [x, y, r] of [
    [289, 98, 5],
    [304, 111, 4],
    [301, 94, 2],
  ])
    E(x, y, r, r, "#d8c7a4");
  for (const [y, amp, f] of [
    [150, 34, "#3d2c4e"],
    [170, 26, "#2d2140"],
    [192, 18, "#201830"],
  ] as const) {
    const p = [0, 270];
    for (let x = 0; x <= 490; x += 14) p.push(x, y - rnd() * amp);
    p.push(480, 270);
    P(p, f);
  }
  g.translate(0, 26);
  P([96, 270, 150, 208, 196, 196, 286, 196, 336, 210, 390, 270], "#171022");
  const tower = (x: number, top: number, w: number, b = 205) => {
    R(x - w / 2, top, w, b - top, "#1b1328");
    R(x - w / 2, top, 2, b - top, "#5a4466");
    P([x - w / 2 - 4, top, x, top - w * 1.5, x + w / 2 + 4, top], "#120c1c");
    P([x - w / 2 - 4, top, x, top - w * 1.5, x - w / 2 + 1, top], "#3a2a4c");
    R(x, top - w * 1.5 - 9, 1, 10, "#c59b55");
    R(x + 1, top - w * 1.5 - 9, 7, 4, "#8d2f35");
    for (let y = top + 6; y < b - 6; y += 11)
      for (let i = x - w / 2 + 4; i < x + w / 2 - 4; i += 8)
        if (rnd() < 0.65) {
          R(i, y, 3, 5, "#f4bd62");
          R(i, y, 3, 1, "#fff0c0");
        }
  };
  tower(178, 168, 20);
  tower(302, 168, 20);
  tower(198, 150, 24);
  tower(282, 150, 24);
  tower(240, 140, 56);
  tower(216, 124, 16, 170);
  tower(264, 124, 16, 170);
  tower(240, 112, 22, 150);
  R(160, 192, 160, 16, "#140e20");
  for (let x = 160; x < 320; x += 10) R(x, 187, 6, 6, "#140e20");
  E(240, 208, 9, 13, "#f4bd62");
  R(231, 208, 18, 8, "#f4bd62");
  P([232, 214, 248, 214, 268, 270, 212, 270], "#3a2838");
  g.translate(0, -26);
  for (let i = 0; i < 110; i++) {
    const x = rnd() * 480,
      near = Math.abs(x - 240) < 70,
      h = (near ? 12 : 24) + rnd() * 26,
      y = 250 + rnd() * 26;
    for (let k = 0; k < 3; k++)
      P(
        [
          x - h * 0.28 * (1 - k * 0.2),
          y - k * h * 0.24,
          x,
          y - h * 0.55 - k * h * 0.24,
          x + h * 0.28 * (1 - k * 0.2),
          y - k * h * 0.24,
        ],
        i % 2 ? "#0c0913" : "#120d1b",
      );
  }
  g = c.getContext("2d")!;
  const tick = (t: number) => {
    if (!on) return;
    const m = still() ? 0 : t;
    g.drawImage(bg, 0, 0);
    for (const [x, y, p] of stars) {
      g.globalAlpha = 0.25 + 0.6 * Math.abs(Math.sin(m / 900 + p));
      R(x, y, 1, 1, "#fff6dc");
    }
    g.globalAlpha = 1;
    for (let i = 0; i < 5; i++)
      E(
        ((i * 150 + m * 0.006 * (1 + (i % 2))) % 640) - 80,
        188 + i * 13,
        90,
        7,
        "#c9a7c414",
      );
    for (let i = 0; i < 40; i++) {
      const u = (i * 0.137 + m * 0.000035 * (1 + (i % 3))) % 1;
      g.globalAlpha = 1 - u;
      R(
        ((i * 83) % 480) + Math.sin(m / 700 + i) * 6,
        262 - u * 150,
        1,
        1 + (i % 2),
        "#ffc56e",
      );
    }
    g.globalAlpha = 1;
    requestAnimationFrame(tick);
  };
  tick(0);
  return () => {
    on = false;
  };
}

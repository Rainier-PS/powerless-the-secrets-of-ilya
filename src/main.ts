import { chapters, clues, links, Spot, Hero } from "./story";
import { State, fresh, spots, resolve, connect, blocked, load } from "./state";
import {
  world,
  sprite,
  portrait,
  cast,
  hit,
  wet,
  clouds,
  rivers,
  lamps,
  chim,
} from "./art";
import { drawRoom } from "./rooms";
import { splash } from "./splash";
import {
  sfx,
  start,
  mute,
  ambience,
  setKey,
  hold,
  prefs,
  setPref,
} from "./audio";
import { open, shut, talk, prologue, endings } from "./lines";
import { speak, hush, voiceOn, voicePause } from "./voice";
const $ = (i: string) => document.getElementById(i)!;
const KEY = "ilya-save";
let s: (State & { pact?: number }) | null = null,
  near: Spot | undefined,
  map: HTMLCanvasElement,
  timer = 0,
  advance: (() => void) | null = null;
const read = () => {
  try {
    return load(localStorage.getItem(KEY));
  } catch {
    return null;
  }
};
const save = () => {
  try {
    localStorage.setItem(KEY, JSON.stringify(s));
  } catch {}
};
const el = (tag: string, text = "", cls = "") => {
  const e = document.createElement(tag);
  e.textContent = text;
  e.className = cls;
  return e;
};
const btn = (t: string, f: () => void, cls = "") => {
  const b = el("button", t, cls);
  b.onclick = () => {
    start();
    /^(Back|Close|Resume|Step away|Skip)/.test(t) ? sfx.back() : sfx.ui();
    f();
  };
  return b;
};
const busy = () => !$("ov").hidden || !$("dlg").hidden || !$("tour").hidden;
const pix = (rows: string) => {
  const r = rows.split(" ");
  return (
    `<svg viewBox="0 0 ${r[0].length} ${r.length}" width="${r[0].length * 3}" height="${r.length * 3}" shape-rendering="crispEdges" fill="currentColor" aria-hidden="true">` +
    r
      .map((l, y) =>
        [...l]
          .map((c, x) =>
            c === "#" ? `<rect x="${x}" y="${y}" width="1" height="1"/>` : "",
          )
          .join(""),
      )
      .join("") +
    "</svg>"
  );
};
let audible = true;
const speaker = () =>
  pix(
    audible
      ? "....#.... ...##..#. ####.#..# ####..#.# ####..#.# ####.#..# ...##..#. ....#...."
      : "....#.... ...##.... ####.#.#. ####..#.. ####.#.#. ####..... ...##.... ....#....",
  );
const paint = () =>
  document.querySelectorAll(".snd").forEach((e) => (e.innerHTML = speaker()));
const soundBtn = () => {
  const b = btn(
    "",
    () => {
      audible = mute();
      voiceOn(audible);
      paint();
    },
    "snd",
  );
  b.setAttribute("aria-label", "Sound on or off");
  b.innerHTML = speaker();
  return b;
};
addEventListener("pointerdown", start);
addEventListener("keydown", start);
addEventListener("pointerover", (e) => {
  if ((e.target as HTMLElement).tagName === "BUTTON") sfx.hover();
});
let drawn = false,
  paused = false,
  raf = 0,
  activeAt = 0,
  goal: number[] | null = null;
let effects = true,
  calm = false,
  arrows = true;
try {
  arrows = localStorage.getItem("ilya-arrows") !== "0";
} catch {}
try {
  effects = localStorage.getItem("ilya-fx") !== "0";
  calm = localStorage.getItem("ilya-calm") === "1";
} catch {}
const applyCalm = () => document.documentElement.classList.toggle("calm", calm);
applyCalm();
const motionBtn = (refresh: () => void) =>
  btn(calm ? "Motion: reduced" : "Motion: full", () => {
    calm = !calm;
    try {
      localStorage.setItem("ilya-calm", calm ? "1" : "0");
    } catch {}
    applyCalm();
    refresh();
  });
const lock = (on: boolean) => {
  $("hud").inert = $("act").inert = on;
};
const freeze = (on: boolean) => {
  if (paused === on) return;
  paused = on;
  hold(on);
  if (on) cancelAnimationFrame(raf);
  else raf = requestAnimationFrame(frame);
};
document.addEventListener("visibilitychange", () => {
  hold(document.hidden || paused);
  voicePause(document.hidden);
  if (document.hidden) {
    if (raf) {
      cancelAnimationFrame(raf);
      raf = 0;
    }
  } else if (!paused && raf === 0) {
    raf = requestAnimationFrame(frame);
  }
});
const close = () => {
  $("tour").hidden = true;
  freeze(false);
  lock(false);
  hush();
  $("ov").hidden = $("dlg").hidden = true;
  advance = null;
  clearInterval(timer);
};
function sheet(title: string, cls: string, ...kids: Node[]) {
  close();
  const o = $("ov");
  o.hidden = false;
  const b = el("section", "", cls);
  b.append(el("h1", title), ...kids);
  o.replaceChildren(b);
  o.setAttribute("aria-label", title);
  lock(true);
  b.querySelector("button")?.focus({ preventScroll: true });
  return b;
}
const row = (...k: Node[]) => {
  const n = el("nav");
  n.append(...k);
  return n;
};
function say(
  lines: string[],
  done: () => void,
  choices?: [string, () => void][],
) {
  close();
  sfx.page();
  const d = $("dlg");
  d.hidden = false;
  lock(true);
  let i = 0;
  const show = () => {
    const [w, text] = lines[i].split("|"),
      id =
        w === "H"
          ? s!.hero
          : w === "O"
            ? s!.hero === "kai"
              ? "paedyn"
              : "kai"
            : w,
      who = cast[id];
    const img = el("img") as HTMLImageElement;
    if (who) img.src = portrait(id);
    img.hidden = !who;
    img.alt = "";
    const p = el("p"),
      box = el("div", "", "box"),
      nav = row();
    box.append(el("h2", who ? who.n : "Investigation"), p, nav);
    d.replaceChildren(img, box);
    speak(id || "narrator", text);
    p.setAttribute("aria-hidden", "true");
    $("sr").textContent = (who ? who.n + ": " : "") + text;
    let n = 0;
    clearInterval(timer);
    const finish = () => {
      clearInterval(timer);
      timer = 0;
      p.textContent = text;
      queueMicrotask(() => {
        if (choices && i === lines.length - 1) {
          nav.tabIndex = -1;
          nav.focus();
        } else nav.querySelector("button")?.focus();
      });
      const last = i === lines.length - 1;
      if (last && choices) {
        advance = null;
        nav.replaceChildren(
          ...choices.map((c) => btn(c[0], c[1])),
          btn("Step away", close, "quiet"),
        );
      } else {
        advance = () => {
          if (last) {
            close();
            done();
          } else {
            i++;
            show();
          }
        };
        nav.replaceChildren(btn("Continue", () => advance?.()));
      }
    };
    timer = window.setInterval(() => {
      p.textContent = text.slice(0, (n += 2));
      if (n >= text.length) finish();
    }, 18);
    advance = finish;
  };
  show();
}
const narrate = (
  title: string,
  text: string,
  next: () => void,
  spoken = text,
) => {
  sfx.chapter();
  sheet(title, "story", el("p", text), row(btn("Continue", next)));
  speak("narrator", spoken);
};
const intro = () =>
  narrate(
    `Chapter ${s!.chapter + 1}: ${chapters[s!.chapter].title}`,
    open[s!.chapter],
    close,
  );
function ending() {
  const e = s!.ending!;
  const t = endings[e];
  narrate(
    e,
    t +
      (s!.pact === 0
        ? " The palace, trusted early, remembers who brought it the first pages."
        : " The secrets you kept between yourselves are the one thing no court can take."),
    menu,
    t,
  );
}
let room: { kind: string; npc?: string } | null = null;
const roomOf: Record<string, string> = {
  r: "archive",
  d: "study",
  k: "hall",
  s: "storage",
  o: "ruin",
  h: "shrine",
  u: "cave",
  t: "throne",
};
const leaveRoom = () => {
  room = null;
  $("room").hidden = true;
};
function examine(p: Spot) {
  room = roomOf[p.id] ? { kind: roomOf[p.id], npc: who[p.id] } : null;
  $("room").hidden = !room;
  const act = (n?: number) => {
    const before = s!.chapter;
    if (p.id === "w") s!.pact = n;
    if (!resolve(s!, p, n)) {
      sfx.bad();
      say(["|That does not fit. Read the clue again."], () => examine(p));
      return;
    }
    save();
    sfx.clue();
    const after = () => {
      if (s!.ending) ending();
      else if (s!.chapter > before)
        narrate(`${chapters[before].title}, closed`, shut[before], intro);
      else close();
    };
    say(
      [
        `|${p.clue ? "Evidence recorded. " + clues[p.clue] : p.id === "t" ? "The court has heard you." : "You agree on a course, for now."}`,
      ],
      after,
    );
  };
  const opts = p.puzzle?.options ?? p.choice;
  const go = () =>
    say(
      [
        ...(talk[p.id] ?? []),
        `${p.id === "s" || p.id === "w" ? "" : (p.who ?? "")}|${p.text}${p.puzzle ? " " + p.puzzle.q : ""}`,
      ],
      () => act(),
      opts?.map((o, i) => [o, () => act(i)]),
    );
  if (p.id === "t" && s!.links.length < 3)
    sheet(
      "Your case is thin",
      "story",
      el(
        "p",
        `You have ${s!.links.length} of the 3 deductions needed. Confronting Voss now ends the story unresolved.`,
      ),
      row(
        btn("Return to the board", () => board()),
        btn("Confront him anyway", go, "quiet"),
      ),
    );
  else go();
}
function board(first?: string) {
  const wall = el("div", "", "wall"),
    svg = document.createElementNS("http://www.w3.org/2000/svg", "svg"),
    cards: Record<string, HTMLElement> = {};
  wall.append(svg);
  for (const c of s!.clues) {
    cards[c] = btn(
      clues[c],
      () => {
        if (!first) return board(c);
        if (connect(s!, first, c)) {
          save();
          sfx.connect();
          board();
        } else {
          sfx.bad();
          board();
        }
      },
      "card" + (c === first ? " on" : ""),
    );
    wall.append(cards[c]);
  }
  const found = el("ul");
  s!.links.forEach((i) => found.append(el("li", links[i][2])));
  sheet(
    "Investigation board",
    "wide",
    el(
      "p",
      first
        ? "Choose the clue it connects to."
        : `Choose two related clues. ${s!.links.length} deductions found; three prove the case.`,
    ),
    s!.clues.length
      ? wall
      : el("p", "No evidence yet. Follow the gold markers."),
    found,
    row(btn("Close", close)),
  );
  for (const i of s!.links) {
    const [a, b] = links[i].map((k) => cards[k as string]),
      l = document.createElementNS(svg.namespaceURI, "line");
    Object.entries({
      x1: a.offsetLeft + a.offsetWidth / 2,
      y1: a.offsetTop + 8,
      x2: b.offsetLeft + b.offsetWidth / 2,
      y2: b.offsetTop + 8,
    }).forEach(([k, v]) => l.setAttribute(k, String(v)));
    svg.append(l);
  }
}
const items: Record<string, string> = {
  doc: "Torn royal decree",
  seal: "Adviser’s seal",
  letter: "Archive letter",
  ribbon: "Gold thread",
  ledger: "Hidden ledger",
  notes: "Meeting notes",
  order: "Removal order",
};
function satchel() {
  const g = el("div", "", "grid");
  s!.clues
    .filter((c) => items[c])
    .forEach((c) => {
      const d = el("article");
      d.append(el("h2", items[c]), el("p", clues[c]));
      g.append(d);
    });
  sheet(
    "Satchel",
    "wide",
    g.childElementCount ? g : el("p", "Nothing collected yet."),
    row(btn("Close", close)),
  );
}
const places: [string, number, number, number][] = [
  ["Royal Palace", 700, 330, 0],
  ["Palace Gardens", 990, 310, 0],
  ["Marketplace", 715, 575, 1],
  ["Residential Area", 1050, 575, 1],
  ["Whispering Forest", 305, 465, 2],
  ["Old Archives", 300, 860, 2],
  ["Underground Chamber", 730, 905, 3],
  ["Throne Room", 1150, 905, 4],
];
function atlas() {
  sfx.map();
  const m = el("div", "", "atlas"),
    c = el("canvas") as HTMLCanvasElement;
  c.width = 1402;
  c.height = 1122;
  c.getContext("2d")!.drawImage(map, 0, 0, 1402, 1122);
  m.append(c);
  let z = 1;
  for (const [n, x, y, ch] of places) {
    const open = s!.chapter >= ch,
      b: HTMLElement = btn(
        open ? n : "",
        () => {
          const r = b.getBoundingClientRect(),
            covered =
              b.style.zIndex !== String(z) &&
              [...m.querySelectorAll(".pin")].some((o) => {
                const q = o.getBoundingClientRect();
                return (
                  o !== b &&
                  q.left < r.right &&
                  q.right > r.left &&
                  q.top < r.bottom &&
                  q.bottom > r.top
                );
              });
          b.style.zIndex = String(++z);
          m.querySelectorAll(".lock.show").forEach((o) => {
            if (o !== b) {
              o.classList.remove("show");
              o.setAttribute("aria-expanded", "false");
            }
          });
          if (!open) {
            b.setAttribute("aria-expanded", String(b.classList.toggle("show")));
            return;
          }
          if (covered) return;
          s!.x = x;
          s!.y = y;
          save();
          close();
        },
        open ? "pin" : "pin lock",
      );
    if (!open) {
      b.innerHTML = pix(
        "..###.. .#...#. .#...#. ####### ###.### ###.### #######",
      );
      b.append(el("span", n));
      b.setAttribute("aria-label", n + ", sealed");
      b.setAttribute("aria-expanded", "false");
    }
    b.style.left = x / 14.02 + "%";
    b.style.top = y / 11.22 + "%";
    m.append(b);
  }
  sheet("The kingdom of Ilya", "wide", m, row(btn("Close", close)));
}
function pause() {
  sheet(
    "Paused",
    "story",
    el("p", "Sound and animation are stopped while you are here."),
    row(
      btn("Resume", close),
      btn("About", () => about(pause)),
      btn("Timeline", timeline),
      btn("Settings", () => settings(pause)),
      btn("Main menu", menu, "quiet"),
    ),
  );
  freeze(true);
}
function timeline() {
  const list = el("ol", "", "timeline"),
    over = !!s!.ending;
  let part = 0,
    found = "";
  chapters.forEach((ch, i) => {
    const past = over || i < s!.chapter,
      now = !over && i === s!.chapter,
      li = el("li", "", past ? "past" : now ? "now" : "later");
    li.append(
      el(
        "h2",
        `Chapter ${i + 1}: ${past || now ? ch.title : "Sealed"}${past ? " · complete" : now ? " · in progress" : ""}`,
      ),
      el(
        "p",
        past
          ? (shut[i] ?? `The story closed with: ${s!.ending}.`)
          : now
            ? open[i]
            : "This part of the story has not unfolded yet.",
      ),
    );
    if (past || now) {
      const u = el("ul"),
        key = (q: Spot) => i === 4 || q.id === "w" || ch.need.includes(q.clue!),
        shown = now
          ? spots(s!)
          : ch.spots.filter((q) => s!.done.includes(q.id));
      for (const q of shown)
        u.append(
          el(
            "li",
            `${s!.done.includes(q.id) ? "✓" : "○"} ${q.name}${key(q) ? "" : " (optional)"}`,
          ),
        );
      if (now) {
        const main = shown.filter(key),
          got = main.filter((q) => s!.done.includes(q.id)).length;
        part = got / main.length;
        found = `${got} of ${main.length} main leads followed`;
      }
      li.append(u);
    }
    list.append(li);
  });
  const bar = el("progress") as HTMLProgressElement;
  bar.max = 5;
  bar.value = over ? 5 : s!.chapter + part;
  bar.setAttribute("aria-label", "Story progress");
  sheet(
    "Your investigation",
    "wide",
    el(
      "p",
      `${Math.round(bar.value * 20)}% of the story · ${over ? "case closed" : found} · ${s!.clues.length} clues · ${s!.links.length} of 3 connections needed`,
    ),
    bar,
    list,
    row(btn("Back", pause)),
  );
  freeze(true);
}
let step = 0;
function tour(force = false) {
  if (!s) return;
  try {
    if (!force && localStorage.getItem("ilya-toured")) return;
    localStorage.setItem("ilya-toured", "1");
  } catch {}
  close();
  step = 0;
  showStep();
}
function showStep() {
  const steps = [
    [
      "hero",
      "Your investigator",
      touchy
        ? "Tap the ground to walk there, or drag for a joystick."
        : "Walk with WASD or the arrow keys, or hold the mouse. Press E at a gold diamond.",
    ],
    [
      "goal",
      "Your chapter",
      "Tap this plaque to see the objective and the leads still open.",
    ],
    ["map", "Map", "See the kingdom and travel to places you have unlocked."],
    [
      "board",
      "Evidence",
      "Connect related clues. Three connections are needed to prove the case.",
    ],
    ["bag", "Satchel", "Documents and objects you have collected."],
    [
      "menu",
      "Menu",
      "Pause, review your Timeline, or change Settings. Gold arrows around you point to distant leads.",
    ],
  ];
  const [id, title, text] = steps[step],
    t = $("tour"),
    last = step === steps.length - 1;
  const r =
    id === "hero"
      ? new DOMRect(
          (s!.x - camX) * unit() + innerWidth / 2 - 46,
          (s!.y - camY) * unit() + innerHeight / 2 - 58,
          92,
          110,
        )
      : $(id).getBoundingClientRect();
  const spot = el("div", "", "spot"),
    card = el("section", "", "tip"),
    next = btn(last ? "Start exploring" : "Next", () => {
      if (last) close();
      else {
        step++;
        showStep();
      }
    });
  Object.assign(spot.style, {
    left: r.x - 6 + "px",
    top: r.y - 6 + "px",
    width: r.width + 12 + "px",
    height: r.height + 12 + "px",
  });
  card.setAttribute("role", "dialog");
  card.setAttribute("aria-label", title);
  card.append(
    el("small", `${step + 1} of ${steps.length}`),
    el("h2", title),
    el("p", text),
    row(...(last ? [] : [btn("Skip tour", close, "quiet")]), next),
  );
  t.hidden = false;
  lock(true);
  t.replaceChildren(spot, card);
  const h = card.offsetHeight,
    want = r.y < innerHeight / 2 ? r.bottom + 16 : r.y - 16 - h;
  card.style.top = Math.max(10, Math.min(innerHeight - h - 10, want)) + "px";
  card.style.left =
    Math.max(
      10,
      Math.min(
        innerWidth - card.offsetWidth - 10,
        r.x + r.width / 2 - card.offsetWidth / 2,
      ),
    ) + "px";
  next.focus({ preventScroll: true });
}
addEventListener("resize", () => {
  if (!$("tour").hidden) setTimeout(showStep, 60);
});
function settings(back: () => void) {
  const paused_ = back === pause;
  const fx = btn(effects ? "Effects: on" : "Effects: off", () => {
    effects = !effects;
    try {
      localStorage.setItem("ilya-fx", effects ? "1" : "0");
    } catch {}
    settings(back);
  });
  sheet(
    "Settings",
    paused_ ? "story" : "main",
    row(
      soundBtn(),
      motionBtn(() => settings(back)),
      ...(paused_ ? [fx] : []),
      btn(prefs.ui ? "Button sounds: on" : "Button sounds: off", () => {
        setPref("ui", !prefs.ui);
        sfx.ui();
        settings(back);
      }),
      ...(touchy && "vibrate" in navigator
        ? [
            btn(prefs.buzz ? "Vibration: on" : "Vibration: off", () => {
              setPref("buzz", !prefs.buzz);
              sfx.ui();
              settings(back);
            }),
          ]
        : []),
      btn(arrows ? "Hint arrows: on" : "Hint arrows: off", () => {
        arrows = !arrows;
        try {
          localStorage.setItem("ilya-arrows", arrows ? "1" : "0");
        } catch {}
        settings(back);
      }),
      btn("Back", back),
    ),
  );
  if (paused_) freeze(true);
}
const about = (next: () => void) => {
  const move = touchy
    ? "Tap a spot on the ground to walk there. Drag on the screen for a joystick."
    : "WASD or arrow keys to walk. Hold the mouse button to walk toward the cursor.";
  const examine = touchy
    ? "Tap the Examine button when a lead is near."
    : "Press E, Space, or Enter to examine a nearby lead.";
  const map = touchy ? "Map button: travel to unlocked places." : "Map (M): travel to unlocked places.";
  const bag = touchy ? "Satchel button: view collected items." : "Satchel (I): view collected items.";
  const menus = touchy
    ? "Menu button: Pause, Timeline, Settings, About."
    : "Pause (Esc or Menu): Timeline, Settings, About.";
  const html = [
    "<strong>HOW TO PLAY</strong>",
    "",
    "<strong>Movement</strong>",
    move,
    "",
    "<strong>Examine</strong>",
    examine,
    "",
    "<strong>Leads and clues</strong>",
    "Gold diamonds mark leads. Gold arrows point to distant ones; tap or click an arrow to see its name.",
    "Optional leads close with the chapter, so visit them early.",
    "",
    "<strong>Evidence board (J)</strong>",
    "Click or tap a clue, then a related one. Make three connections before facing Lord Voss, or the case stays unfinished.",
    "",
    "<strong>Travel and items</strong>",
    map,
    bag,
    "",
    "<strong>Menus</strong>",
    menus,
    "H opens this About screen.",
    "",
    "<strong>Saving</strong>",
    "The game saves automatically.",
  ].join("\n");
  const how = el("p", "", "help");
  how.style.whiteSpace = "pre-line";
  how.innerHTML = html;
  const legal = el("p", "© 2027 Rainier Pearson Saputra. All rights reserved.\nUnofficial fan project. Not affiliated with the author or publisher of the source material.");
  legal.style.fontSize = "14px";
  legal.style.opacity = "0.7";
  legal.style.whiteSpace = "pre-line";
  legal.style.overflow = "visible";
  legal.style.textAlign = "center";
  legal.style.marginTop = "12px";
  sheet(
    "About",
    "story",
    how,
    legal,
    row(
      btn("Got it", next),
      ...(s
        ? [
            btn("Take the tour", () => {
              close();
              tour(true);
            }),
          ]
        : []),
    ),
  );
  if (next === pause) freeze(true);
};
function menu() {
  if (s) save();
  s = null;
  scene.overview();
  const old = read();
  sheet(
    "Powerless",
    "main",
    el("p", "The Secrets of Ilya", "sub"),
    row(
      ...(old
        ? [
            btn("Continue", () => {
              s = old;
              scene.play();
              s.ending ? ending() : close();
            }),
          ]
        : []),
      btn("New investigation", choose),
      btn("About", () => about(menu)),
      btn("Settings", () => settings(menu)),
    ),
  );
}
function choose() {
  const pickers = el("div", "", "pick");
  for (const h of ["paedyn", "kai"] as Hero[]) {
    const b = btn(
        "",
        () => {
          s = fresh(h);
          save();
          cinema();
        },
        "hero",
      ),
      i = el("img") as HTMLImageElement;
    i.src = portrait(h);
    i.alt = "";
    b.append(
      i,
      el("h2", cast[h].n),
      el(
        "span",
        h === "kai"
          ? "Royal access. Guards and courtiers answer to him."
          : "Sharp eyes. She finds what others overlook.",
      ),
    );
    pickers.append(b);
  }
  sheet(
    "Choose your investigator",
    "title",
    pickers,
    row(btn("Back", menu, "quiet")),
  );
}
function cinema() {
  close();
  sfx.chapter();
  const d = el("div", "", "cine");
  const lines = prologue.split("|"),
    ps = lines.map((t) => {
      const p = el("p", t);
      p.style.animationPlayState = "paused";
      d.append(p);
      return p;
    });
  const next = (i: number) => {
    if (i >= ps.length || !d.isConnected) return;
    ps[i].style.animationPlayState = "running";
    speak("narrator", lines[i], () => setTimeout(() => next(i + 1), 350));
  };
  setTimeout(() => next(0), 300);
  d.append(
    btn("Enter Ilya", () => {
      close();
      sfx.chapter();
      scene.flyover(() =>
        narrate(`Chapter 1: ${chapters[0].title}`, open[0], () => {
          close();
          tour();
        }),
      );
    }),
  );
  $("ov").hidden = false;
  $("ov").replaceChildren(d);
}
$("skip").onclick = () => scene.skip();
for (const [id, icon] of [
  ["map", ".#####. ##...## ##.#.## ##...## .##.##. ..###.. ...#..."],
  ["board", ".###... #...#.. #...#.. #...#.. .###... ....##. .....##"],
  ["bag", "..###.. .#...#. ####### #.....# #..#..# #.....# #######"],
  ["menu", "####### ....... ####### ....... #######"],
])
  $(id).innerHTML = pix(icon) + `<span>${$(id).textContent}</span>`;
$("goal").onclick = () =>
  $("goal").setAttribute(
    "aria-expanded",
    String($("goal").classList.toggle("open")),
  );
$("map").onclick = () => s && atlas();
$("board").onclick = () => s && board();
$("bag").onclick = () => s && satchel();
$("menu").onclick = () => s && pause();
$("act").onclick = () => {
  start();
  near && !busy() && examine(near);
};
addEventListener("keydown", (e) => {
  const k = e.key.toLowerCase();
  if (!s || e.repeat || scene.wide) {
    if (e.key === "Escape" && !$("banner").hidden) scene.skip();
    return;
  }
  if (k === "e" || k === " " || k === "enter") {
    if (document.activeElement?.tagName === "BUTTON" && k !== "e") return;
    e.preventDefault();
    if (advance) advance();
    else if (!busy() && near) examine(near);
  } else if (k === "escape") busy() ? close() : pause();
  else if (!busy()) {
    if (k === "h") about(close);
    if (k === "m") atlas();
    if (k === "j") board();
    if (k === "i") satchel();
  }
});
const cv = document.createElement("canvas"),
  c = cv.getContext("2d", { alpha: false })!;
$("game").append(cv);
cv.setAttribute("role", "img");
cv.setAttribute(
  "aria-label",
  "Map of Ilya. Move with arrow keys or WASD, press E to examine a nearby lead.",
);
const Q = ((navigator as any).deviceMemory ?? 8) <= 2 ? 1 : 2,
  touchy = matchMedia("(pointer:coarse)").matches;
let S = 4,
  camX = 700,
  camY = 380,
  T = 0,
  last = 0,
  stepT = 0,
  amb = 0,
  face = 0,
  flip = false;
let ptr: {
  x: number;
  y: number;
  ox: number;
  oy: number;
  touch: boolean;
} | null = null;
const held = new Set<string>();
addEventListener("keydown", (e) => held.add(e.key.toLowerCase()));
addEventListener("keyup", (e) => held.delete(e.key.toLowerCase()));
addEventListener("blur", () => {
  held.clear();
  ptr = null;
});
cv.onpointerdown = (e) => {
  const pin = pins.find(
    (p) => Math.hypot(e.clientX - p.x, e.clientY - p.y) < 24,
  );
  if (pin) {
    shown = shown === pin.id ? "" : pin.id;
    sfx.ui();
    return;
  }
  goal = null;
  cv.setPointerCapture(e.pointerId);
  ptr = {
    x: e.clientX,
    y: e.clientY,
    ox: e.clientX,
    oy: e.clientY,
    touch: e.pointerType !== "mouse",
  };
};
cv.onpointermove = (e) => {
  cv.style.cursor = pins.some(
    (p) => Math.hypot(e.clientX - p.x, e.clientY - p.y) < 24,
  )
    ? "pointer"
    : "";
  if (ptr) {
    ptr.x = e.clientX;
    ptr.y = e.clientY;
  }
};
cv.onpointerup = (e) => {
  if (ptr?.touch && Math.hypot(e.clientX - ptr.ox, e.clientY - ptr.oy) < 10)
    goal = [
      camX + (e.clientX - innerWidth / 2) / unit(),
      camY + (e.clientY - innerHeight / 2) / unit(),
    ];
  ptr = null;
};
cv.onpointercancel = () => {
  ptr = null;
};
const resize = () => {
  drawn = false;
  const d = Math.min(devicePixelRatio || 1, 2);
  cv.width = innerWidth * d;
  cv.height = innerHeight * d;
  S = 2 * Math.max(2, Math.round(Math.min(cv.width, cv.height) / 450));
};
addEventListener("resize", resize);
resize();
const unit = () => (S * innerWidth) / cv.width;
const soft = (rgb: string, a: number) => {
  const k = document.createElement("canvas");
  k.width = k.height = 64;
  const x = k.getContext("2d")!,
    q = x.createRadialGradient(32, 32, 0, 32, 32, 32);
  q.addColorStop(0, `rgba(${rgb},${a})`);
  q.addColorStop(1, `rgba(${rgb},0)`);
  x.fillStyle = q;
  x.fillRect(0, 0, 64, 64);
  return k;
};
const glow = soft("255,196,110", 0.55),
  shade = soft("20,14,34", 0.3),
  puff = soft("214,206,212", 0.5);
const sprites: Record<string, HTMLCanvasElement> = {};
function actor(id: string, x: number, y: number, d = 0, f = 0, mirror = false) {
  const k = id + d + f;
  c.save();
  c.translate(x, y);
  if (mirror) c.scale(-1, 1);
  c.drawImage((sprites[k] ??= sprite(id, d, f)), -8, -11.5, 16, 23);
  c.restore();
}
const tri = (
  a: number,
  b: number,
  d: number,
  e: number,
  f: number,
  h: number,
) => {
  c.beginPath();
  c.moveTo(a, b);
  c.lineTo(d, e);
  c.lineTo(f, h);
  c.fill();
};
const drops: number[][] = [];
for (const p of rivers)
  for (let i = 0; i < p.length - 2; i += 2) {
    const dx = p[i + 2] - p[i],
      dy = p[i + 3] - p[i + 1],
      L = Math.hypot(dx, dy),
      n = (L / 12) | 0;
    for (let k = 0; k < n; k++)
      drops.push([
        p[i],
        p[i + 1],
        dx,
        dy,
        L,
        ((k * 37 + i * 11) % 25) - 12,
        k / n,
      ]);
  }
const scene = {
  wide: true,
  skip: () => {},
  overview() {
    leaveRoom();
    this.wide = true;
    const v = $("vista"),
      m = $("vmap");
    v.hidden = false;
    v.classList.remove("zooming");
    m.style.transition = "none";
    m.style.transform = "translate(-50%,-50%)";
  },
  play() {
    drawn = false;
    this.wide = false;
    $("vista").hidden = true;
    camX = s!.x;
    camY = s!.y;
    ptr = null;
  },
  flyover(done: () => void) {
    const m = $("vmap"),
      x = s!.x,
      y = s!.y;
    this.overview();
    $("banner").hidden = false;
    let t1 = 0,
      t2 = 0;
    const end = () => {
      if (!this.wide) return;
      clearTimeout(t1);
      clearTimeout(t2);
      $("banner").hidden = true;
      this.play();
      done();
    };
    this.skip = end;
    t1 = window.setTimeout(() => {
      if (calm) return end();
      const u = m.clientWidth / 1402,
        k = unit() / u;
      $("vista").classList.add("zooming");
      m.style.transition = "transform 4.5s ease-in-out";
      m.style.transform = `translate(-50%,-50%) translate(${-(x - 701) * u * k}px,${-(y - 561) * u * k}px) scale(${k})`;
    }, 2800);
    t2 = window.setTimeout(end, 7400);
  },
};
const who: Record<string, string> = {
  g: "guard",
  m: "shop",
  a: "adena",
  s: "elara",
  w: "kai",
  o: "elara",
  k: "kitt",
  t: "voss",
};
const arrow = new Path2D("M20 0L-6 -14L-1 -4L-16 -6L-10 0L-16 6L-1 4L-6 14Z"),
  head = new Path2D("M14 0L-1 -7L3 0L-1 7Z");
const pins: { x: number; y: number; id: string }[] = [];
let shown = "";
function wayfinder(q: Spot, used: number[]) {
  const d = cv.width / innerWidth,
    hx = (s!.x - camX) * unit() + innerWidth / 2,
    hy = (s!.y - camY) * unit() + innerHeight / 2,
    a = Math.atan2(q.at[1] - s!.y, q.at[0] - s!.x);
  const r =
    68 +
    24 *
      used.filter(
        (u) => Math.abs(Math.atan2(Math.sin(a - u), Math.cos(a - u))) < 0.6,
      ).length +
    Math.sin(T / 220) * 3;
  used.push(a);
  c.save();
  c.setTransform(d, 0, 0, d, 0, 0);
  c.lineJoin = "round";
  c.save();
  const ax = hx + Math.cos(a) * r,
    ay = hy + Math.sin(a) * r;
  pins.push({ x: ax, y: ay, id: q.id });
  c.translate(ax, ay);
  c.rotate(a);
  c.scale(0.6, 0.6);
  c.shadowColor = "#000a";
  c.shadowBlur = 8;
  c.strokeStyle = "#3b2414";
  c.lineWidth = 5;
  c.stroke(arrow);
  c.shadowBlur = 0;
  c.fillStyle = "#f3e4c2";
  c.fill(arrow);
  c.fillStyle = "#b8862f";
  c.fill(head);
  c.restore();
  if (shown !== q.id) {
    c.restore();
    return;
  }
  c.font = "700 14px 'Crimson Text',Georgia,serif";
  c.textAlign = "center";
  c.textBaseline = "middle";
  const text = `✦ ${q.name}`,
    w = c.measureText(text).width / 2 + 9,
    x = Math.max(
      w + 12,
      Math.min(
        innerWidth - w - 12,
        hx + Math.cos(a) * (r + 28 + Math.abs(Math.cos(a)) * w),
      ),
    ),
    y = Math.max(84, Math.min(innerHeight - 130, hy + Math.sin(a) * (r + 32)));
  const tag = new Path2D(
    `M${x - w} ${y - 12}Q${x} ${y - 15} ${x + w} ${y - 12}L${x + w + 9} ${y}L${x + w} ${y + 12}Q${x} ${y + 15} ${x - w} ${y + 12}L${x - w - 9} ${y}Z`,
  );
  c.fillStyle = "#f0dfba";
  c.fill(tag);
  c.strokeStyle = "#3b2414";
  c.lineWidth = 2;
  c.stroke(tag);
  c.fillStyle = "#3b2414";
  c.fillText(text, x, y + 1);
  c.restore();
}
function frame(now: number) {
  raf = requestAnimationFrame(frame);
  if (now - last < (now - activeAt > 4000 ? 32 : 15)) return;
  const dt = Math.min(50, now - last);
  last = now;
  T += dt;
  $("act").hidden = true;
  $("hud").hidden = !s || scene.wide;
  if (room && s) {
    if ($("dlg").hidden && $("ov").hidden) {
      leaveRoom();
      drawn = false;
    } else {
      $("hud").hidden = true;
      const box = $("dlg").querySelector(".box") as HTMLElement | null,
        pad = $("dlg").hidden || !box ? "0px" : box.offsetHeight + 26 + "px";
      if ($("room").style.paddingBottom !== pad)
        $("room").style.paddingBottom = pad;
      drawRoom(
        $("room") as HTMLCanvasElement,
        room.kind,
        calm || !effects ? 0 : T,
        s.hero,
        room.npc,
      );
      return;
    }
  }
  if (!s || scene.wide || (!$("ov").hidden && drawn)) return;
  drawn = true;
  let dx =
      +(held.has("d") || held.has("arrowright")) -
      +(held.has("a") || held.has("arrowleft")),
    dy =
      +(held.has("s") || held.has("arrowdown")) -
      +(held.has("w") || held.has("arrowup"));
  if (dx || dy) goal = null;
  if (goal && !ptr) {
    const x = goal[0] - s.x,
      y = goal[1] - s.y;
    if (Math.hypot(x, y) < 3) goal = null;
    else {
      dx = x;
      dy = y;
    }
  }
  if (ptr && !dx && !dy) {
    const x = ptr.touch
        ? ptr.x - ptr.ox
        : camX + (ptr.x - innerWidth / 2) / unit() - s.x,
      y = ptr.touch
        ? ptr.y - ptr.oy
        : camY + (ptr.y - innerHeight / 2) / unit() - s.y;
    if (Math.hypot(x, y) > 8) {
      dx = x;
      dy = y;
    }
  }
  const len = Math.hypot(dx, dy),
    moving = len > 0 && !busy();
  if (moving || ptr) activeAt = now;
  if (moving) {
    const v = (dt * 0.11) / len,
      stuck = hit(s.x, s.y);
    if (stuck || !hit(s.x + dx * v, s.y)) s.x += dx * v;
    if (stuck || !hit(s.x, s.y + dy * v)) s.y += dy * v;
    if (goal && hit(s.x + dx * v, s.y) && hit(s.x, s.y + dy * v)) goal = null;
    face = Math.abs(dx) > Math.abs(dy) ? 2 : dy < 0 ? 1 : 0;
    flip = face === 2 && dx < 0;
    if ((stepT += dt) > 290) {
      stepT = 0;
      sfx.step(
        Math.hypot(s.x - 430, s.y - 595) < 45 ||
          Math.hypot(s.x - 950, s.y - 815) < 45
          ? "wood"
          : s.x > 555 && s.x < 875 && s.y > 260 && s.y < 620
            ? "stone"
            : "grass",
      );
    }
  }
  const vw = cv.width / S,
    vh = cv.height / S,
    clamp = (v: number, view: number, max: number) =>
      view > max ? max / 2 : Math.max(view / 2, Math.min(max - view / 2, v)),
    ease = 1 - Math.pow(0.88, dt / 16);
  camX = clamp(camX + (s.x - camX) * ease, vw, 1402);
  camY = clamp(camY + (s.y - camY) * ease, vh, 1122);
  const ox = Math.round(cv.width / 2 - camX * S),
    oy = Math.round(cv.height / 2 - camY * S),
    x0 = -ox / S,
    y0 = -oy / S;
  const seen = (x: number, y: number, m = 30) =>
    x > x0 - m && x < x0 + vw + m && y > y0 - m && y < y0 + vh + m;
  c.setTransform(1, 0, 0, 1, 0, 0);
  c.imageSmoothingEnabled = false;
  c.fillStyle = "#1d1620";
  c.fillRect(0, 0, cv.width, cv.height);
  c.setTransform(S, 0, 0, S, ox, oy);
  const sx = Math.max(0, x0),
    sy = Math.max(0, y0),
    sw = Math.min(1402 - sx, vw + 2),
    sh = Math.min(1122 - sy, vh + 2);
  c.drawImage(map, sx * Q, sy * Q, sw * Q, sh * Q, sx, sy, sw, sh);
  const leaf = s.x < 470 && s.y < 660;
  if (effects) {
    c.strokeStyle = "#cfe8ee";
    c.globalAlpha = 0.65;
    c.lineWidth = 1;
    c.beginPath();
    for (const [px, py, ax, ay, L, o, p] of drops) {
      const u = (p + (T * 0.02) / L) % 1,
        x = px + ax * u - (ay / L) * o,
        y = py + ay * u + (ax / L) * o;
      if (
        seen(x, y) &&
        (Math.abs(x - 430) > 42 || Math.abs(y - 595) > 36) &&
        Math.hypot(x - 950, y - 815) > 52
      ) {
        c.moveTo(x, y);
        c.lineTo(
          x + (ax / L) * (4 + (Math.abs(o) % 4)),
          y + (ay / L) * (4 + (Math.abs(o) % 4)),
        );
      }
    }
    c.stroke();
    c.globalAlpha = 1;
    if (seen(155, 540, 90)) {
      c.fillStyle = "#d9eef4";
      for (let i = 0; i < 34; i++)
        c.fillRect(
          139 + ((i * 13) % 40),
          479 + ((T * 0.09 + i * 31) % 92),
          1.5,
          10,
        );
      for (let i = 0; i < 14; i++) {
        const u = (T / 700 + i / 14) % 1;
        c.globalAlpha = 1 - u;
        c.beginPath();
        c.arc(136 + ((i * 17) % 42), 576 + u * 14, 1.5 + u * 3, 0, 7);
        c.fill();
      }
      c.globalAlpha = 1;
    }
    for (const [x, y] of [
      [990, 258],
      [715, 498],
    ])
      if (seen(x, y, 70)) {
        c.fillStyle = "#e4f6fa";
        for (let i = 0; i < 30; i++) {
          const u = (T / 900 + i / 30) % 1;
          c.fillRect(
            x + (i % 2 ? 1 : -1) * u * (12 + (i % 3) * 5),
            y - 60 - u * 18 + u * u * 76,
            1.8,
            2.6,
          );
        }
        const u = (T / 1200) % 1;
        c.strokeStyle = "#e4f6fa";
        c.globalAlpha = 1 - u;
        c.beginPath();
        c.ellipse(x, y, 10 + u * 18, 6 + u * 11, 0, 0, 7);
        c.stroke();
        c.globalAlpha = 1;
      }
  }
  const active = s.ending ? [] : spots(s);
  let near_: Spot | undefined;
  const people: [number, () => void][] = [
    [
      s.y,
      () =>
        actor(
          s!.hero,
          s!.x,
          s!.y,
          face,
          moving ? 1 + ((T / 150) & 1) : 0,
          flip,
        ),
    ],
  ];
  for (const q of active) {
    const id = who[q.id],
      x = q.at[0] + 20,
      y = q.at[1];
    if (id && !(q.id === "w" && s.hero === "kai") && seen(x, y))
      people.push([y, () => actor(id, x, y + Math.sin(T / 600 + x) * 0.5)]);
  }
  for (const [a, y, b] of [
    [565, 432, 665],
    [1000, 430, 840],
  ]) {
    const u = (T / 6000) % 2,
      x = a + (b - a) * (u < 1 ? u : 2 - u);
    if (seen(x, y))
      people.push([
        y,
        () => actor("guard", x, y, 2, 1 + ((T / 220) & 1), b < a === u < 1),
      ]);
  }
  people.sort((a, b) => a[0] - b[0]).forEach((p) => p[1]());
  if (effects) {
    for (const [x, y] of chim)
      if (seen(x, y, 50))
        for (let i = 0; i < 4; i++) {
          const u = (T / 3200 + i / 4 + x * 0.01) % 1,
            r = 5 + u * 12;
          c.globalAlpha = 1 - u;
          c.drawImage(puff, x - r / 2 + u * 14, y - u * 34 - r / 2, r, r);
        }
    c.globalCompositeOperation = "lighter";
    for (const [x, y] of lamps)
      if (seen(x, y, 40)) {
        const r = 44 + Math.sin(T / 130 + x) * 3 + Math.sin(T / 47 + y) * 2;
        c.globalAlpha = 0.7;
        c.drawImage(glow, x - r / 2, y - r / 2, r, r);
      }
    c.globalCompositeOperation = "source-over";
    c.globalAlpha = 1;
    for (let i = 0; i < 6; i++) {
      const x = ((i * 310 + T * 0.009) % 1800) - 300,
        y = (i * 227) % 1100;
      if (seen(x + 150, y + 90, 220)) c.drawImage(shade, x, y, 300, 180);
    }
    const mod = (a: number, m: number) => ((a % m) + m) % m;
    for (let i = 0; i < 28; i++) {
      const x = x0 + mod(i * 137.5 + T * (leaf ? 0.012 : 0.005) - x0, vw),
        y = y0 + mod(i * 89.7 + T * (leaf ? 0.016 : -0.004) - y0, vh);
      c.fillStyle = leaf ? (i % 2 ? "#b59a54" : "#7f9457") : "#ffe2a0";
      c.globalAlpha = 0.35 + 0.5 * Math.abs(Math.sin(T / 700 + i));
      c.fillRect(x + Math.sin(T / 500 + i) * 3, y, leaf ? 2.5 : 1, 1);
    }
    c.globalAlpha = 1;
    c.strokeStyle = "#241a26";
    c.beginPath();
    for (let i = 0; i < 5; i++) {
      const x = ((T * 0.035 + i * 14 + (i % 2) * 6) % 2200) - 200,
        y = 250 + i * 9 + Math.sin(T / 900) * 30,
        f = Math.sin(T / 110 + i) * 2;
      if (seen(x, y)) {
        c.moveTo(x - 3, y - f);
        c.lineTo(x, y);
        c.lineTo(x + 3, y - f);
      }
    }
    c.stroke();
  }
  const used: number[] = [];
  pins.length = 0;
  for (const q of active) {
    const [x, y] = q.at,
      by = y - 22 + Math.sin(T / 300),
      done = s.done.includes(q.id);
    if (!done) {
      c.fillStyle = "#241a26";
      tri(x - 3, by, x, by - 4.5, x + 3, by);
      tri(x - 3, by, x, by + 4.5, x + 3, by);
      c.fillStyle = "#ffd36b";
      tri(x - 2, by, x, by - 3, x + 2, by);
      tri(x - 2, by, x, by + 3, x + 2, by);
      c.strokeStyle = "#ffd36b";
      c.globalAlpha = 0.4 + 0.3 * Math.sin(T / 300);
      c.beginPath();
      c.ellipse(x, y + 10, 9 + Math.sin(T / 300), 3.5, 0, 0, 7);
      c.stroke();
      c.globalAlpha = 1;
    }
    if (Math.hypot(x - s.x, y - s.y) < 40) near_ = q;
    else if (arrows && !done && !busy() && Math.hypot(x - s.x, y - s.y) > 130)
      wayfinder(q, used);
  }
  if (ptr?.touch) {
    const d = cv.width / innerWidth,
      a = Math.atan2(ptr.y - ptr.oy, ptr.x - ptr.ox),
      r = Math.min(40, Math.hypot(ptr.x - ptr.ox, ptr.y - ptr.oy));
    c.setTransform(d, 0, 0, d, 0, 0);
    c.strokeStyle = "#eadfce";
    c.fillStyle = "#eadfce88";
    c.lineWidth = 2;
    c.beginPath();
    c.arc(ptr.ox, ptr.oy, 48, 0, 7);
    c.stroke();
    c.beginPath();
    c.arc(ptr.ox + Math.cos(a) * r, ptr.oy + Math.sin(a) * r, 18, 0, 7);
    c.fill();
  }
  near = near_;
  if ((amb += dt) > 250) {
    amb = 0;
    const { x, y } = s;
    setKey(s.chapter);
    ambience(
      leaf
        ? "forest"
        : y < 380 && x > 860 && x < 1120
          ? "garden"
          : (y < 380 && x > 480 && x < 880) || (x > 1030 && y > 640)
            ? "palace"
            : x > 540 && x < 890 && y > 390 && y < 630
              ? "market"
              : x > 580 && x < 880 && y > 760
                ? "cave"
                : x < 460 && y > 660
                  ? "ruin"
                  : "field",
      wet(x, y),
    );
  }
  const ch = chapters[s.chapter],
    left = active.filter((q) => !s!.done.includes(q.id)).map((q) => q.name),
    info = `Chapter ${s.chapter + 1}: ${ch.title}|${ch.goal} Leads: ${left.join(", ") || "none"}.`;
  if ($("goal").dataset.v !== info) {
    $("goal").dataset.v = info;
    const [a, b] = info.split("|");
    $("goal").replaceChildren(el("b", a), el("span", b));
  }
  if (near && !busy()) {
    $("act").hidden = false;
    const t = `Examine: ${near.name}${touchy ? "" : " (E)"}`;
    if ($("act").textContent !== t) $("act").textContent = t;
  }
}
const stopSplash = splash($("sky") as HTMLCanvasElement, () => calm);
setTimeout(() => {
  map = world(Q);
  map.id = "vmap";
  $("vista").insertBefore(map, $("vista").lastElementChild);
  document.documentElement.style.setProperty("--cloud", `url(${clouds()})`);
  menu();
  raf = requestAnimationFrame(frame);
  $("ov").inert = true;
  const begin = $("begin") as HTMLButtonElement;
  for (const h of ["paedyn", "kai"])
    ($("sp-" + h) as HTMLImageElement).src = portrait(h);
  $("load").classList.add("ready");
  begin.disabled = false;
  begin.textContent = "Begin";
  begin.focus({ preventScroll: true });
  begin.onclick = () => {
    start();
    sfx.chapter();
    const l = $("load");
    l.classList.add("out");
    setTimeout(
      () => {
        stopSplash();
        l.remove();
      },
      calm ? 0 : 700,
    );
    $("ov").inert = false;
    $("ov").querySelector("button")?.focus({ preventScroll: true });
  };
}, 40);
addEventListener("pagehide", () => s && save());
addEventListener("keydown", (e) => {
  if (e.key === "Tab" || e.key.startsWith("Arrow"))
    document.documentElement.classList.add("kb");
});
addEventListener("pointerdown", () =>
  document.documentElement.classList.remove("kb"),
);
addEventListener("click", (e) => {
  if ((e.target as Element).closest("#hud button,#act")) sfx.ui();
});

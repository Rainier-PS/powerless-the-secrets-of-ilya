export const open = [
  "The kingdom of Ilya has always been divided. Some are born with extraordinary abilities; others are left to live without them. Now a collection of royal records has vanished, and what looks like a simple theft may be something much bigger.",
  "If someone took the records unnoticed, they knew the palace well. But secrets rarely stay inside palace walls. Sometimes the people outside know far more than those within.",
  "These were no ordinary documents. They held decisions made many years ago, decisions that shaped countless lives, and someone had made sure the truth would never be found.",
  "A missing collection of records had become something far more serious. The evidence pointed toward people of influence, and the closer you come, the harder it gets.",
  "Every secret eventually comes at a price. The truth is finally within reach. Now comes the hardest question: should it be revealed, even if it changes everything?",
];
export const shut = [
  "The records were not stolen for their value. Someone wanted them gone, and whatever they contained was clearly worth protecting.",
  "Everyone had a different version of what happened. But the missing records were connected to people far beyond the palace.",
  "The truth had been hidden for years, but the evidence was surfacing. Whoever was responsible would not simply allow it to be revealed.",
  "You finally know who was involved. But knowing the truth and proving it are two very different things.",
];
export const talk: Record<string, string[]> = {
  g: [
    "guard|Your Highness. I didn’t expect you at this hour.",
    "H|Clearly. Who was on the archive door last night?",
  ],
  f: [
    "H|Something is caught beneath the basin.",
    "O|If it’s another love letter, I’m not reading it aloud.",
  ],
  r: [
    "H|The shelf is bare, and the dust stops in a clean line. Whoever did this knew exactly which volumes to take.",
    "O|So not a thief. A librarian with bad intentions.",
  ],
  m: [
    "H|You were open the night the records vanished?",
    "shop|Open, shut. A man forgets.",
  ],
  a: [
    "adena|There you are! You look like you haven’t slept.",
    "H|I’ve been busy being suspicious of everyone.",
    "adena|Not of me, I hope. I found something.",
  ],
  s: [
    "elara|I shouldn’t be seen with you. If they learn I kept a copy of the index…",
    "H|Then why are you here?",
    "elara|Because someone has to remember what was on those shelves.",
  ],
  w: [
    "H|Every page we find makes this worse.",
    "O|Worse for whom? That is the question, isn’t it?",
  ],
  o: [
    "elara|This place was never entered in the royal register. That is rather the point of it.",
  ],
  h: [
    "O|Carvings, a sealed niche and ominous silence. You take me to the loveliest places.",
  ],
  u: [
    "H|A table, six chairs, and candle wax still soft. They met here recently.",
  ],
  k: [
    "kitt|You’ve been busy. Half the court has noticed.",
    "H|And the other half?",
    "kitt|Is pretending it hasn’t. That half concerns me.",
  ],
  d: ["H|The drawer is shallower inside than out."],
  t: [
    "voss|So. The thief of my quiet evenings.",
    "H|You removed the records.",
    "voss|I removed a match from a room full of oil.",
  ],
};
export const prologue =
  "Ilya was built on a simple law: the gifted rise, and the Ordinary are not spoken of.|For years, no one dared ask who paid for it.|Last night, while the palace slept, the royal records vanished.|No broken lock. No alarm. No witness willing to speak.|Someone would do anything to keep those pages in the dark. You are going to find them.";
export const guide =
  "HOW TO PLAY\n\nMovement\nWASD or arrow keys to walk. Hold the mouse button to walk toward the cursor. On touch screens, tap a spot to walk there, or drag for a joystick.\n\nExamine\nPress E, Space, or Enter to examine a nearby lead. On touch, tap the Examine button.\n\nLeads and clues\nGold diamonds mark leads. Gold arrows point to distant ones; tap or click an arrow to see its name. Optional leads close with the chapter, so visit them early.\n\nEvidence board (J)\nClick or tap a clue, then a related one. Make three connections before facing Lord Voss, or the case stays unfinished.\n\nTravel and items\nMap (M): travel to unlocked places. Satchel (I): view collected items.\n\nMenus\nPause (Esc or Menu): Timeline, Settings, About. H opens this About screen.\n\nSaving\nThe game saves automatically.";
export const endings: Record<string, string> = {
  "The Truth Revealed":
    "For the first time in years, the people of Ilya were given the chance to question what they had always been told. The truth had finally come to light. Whether the kingdom would change because of it was another story entirely.",
  "The Silent Agreement":
    "The records are recovered, but the truth stays hidden from the public. Revealing everything could have broken the kingdom. You will have to live with deciding that for them.",
  "The Unfinished Case":
    "Some of the records are recovered, but important parts of the conspiracy remain unresolved. Voss leaves the throne room a free man.",
};

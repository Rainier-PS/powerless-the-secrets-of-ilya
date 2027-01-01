export type Hero = "paedyn" | "kai";
export interface Spot {
  id: string;
  at: [number, number];
  name: string;
  who?: string;
  text: string;
  clue?: string;
  only?: Hero;
  puzzle?: { q: string; options: string[]; answer: number };
  choice?: [string, string];
}
export interface Chapter {
  title: string;
  goal: string;
  need: string[];
  spots: Spot[];
}
export const clues: Record<string, string> = {
  doc: "Damaged document: an old royal decision on the treatment of Ordinaries.",
  seal: "A royal seal pressed with an adviser’s mark.",
  guard: "The night guard was ordered off the archive door.",
  witness: "A sealed package was carried away from the palace.",
  letter: "A letter asking for archive records to be “retired”.",
  ribbon: "Adena recognises gold thread from an adviser’s coat.",
  cut: "Pages were deliberately cut from the official archive.",
  ledger: "A hidden ledger lists the removed records.",
  notes: "Meeting notes signed with the initials A.V.",
  kitt: "Kitt confirms Voss controlled the archive keys.",
  order: "An administrative order in Voss’s hand.",
};
export const links: [string, string, string][] = [
  ["doc", "seal", "The seal marks who handled the decision."],
  ["witness", "ribbon", "The package carrier wore an adviser’s gold."],
  ["cut", "ledger", "The removal was planned, not accidental."],
  ["notes", "order", "Voss directed the conspiracy."],
  ["letter", "kitt", "Only Voss could retire those records."],
];
export const chapters: Chapter[] = [
  {
    title: "The Disappearance",
    goal: "Search the palace, gardens and archives.",
    need: ["doc", "seal"],
    spots: [
      {
        id: "g",
        at: [700, 330],
        name: "Palace guard",
        text: "“I was told to leave the archive door at midnight. I did not ask who told the captain.”",
        clue: "guard",
        only: "kai",
      },
      {
        id: "f",
        at: [990, 295],
        name: "Garden fountain",
        text: "Wax glints under the rim. A royal seal, dropped in haste.",
        clue: "seal",
      },
      {
        id: "r",
        at: [610, 300],
        name: "Royal Archives",
        text: "An empty shelf, and one torn page. Put its opening line back together.",
        clue: "doc",
        puzzle: {
          q: "Which order restores the line?",
          options: [
            "Ordinaries the concerning, decreed is it",
            "It is decreed, concerning the Ordinaries",
            "Concerning it, the Ordinaries is decreed",
          ],
          answer: 1,
        },
      },
    ],
  },
  {
    title: "The Suspects",
    goal: "Question the town and open the storage room.",
    need: ["witness", "letter"],
    spots: [
      {
        id: "m",
        at: [715, 575],
        name: "Shopkeeper",
        text: "“A thief in rags took your records.” He will not meet your eye. It sounds rehearsed. A woman at the next stall says, “No. Someone well dressed left the palace with a sealed package.”",
        clue: "witness",
      },
      {
        id: "a",
        at: [1050, 575],
        name: "Adena",
        who: "adena",
        text: "“This thread snagged on my stall. Nobody in town can afford it. Look after each other, all right?”",
        clue: "ribbon",
      },
      {
        id: "s",
        at: [600, 520],
        name: "Locked storage room",
        who: "elara",
        text: "Elara Venn, palace archivist, steps from the shadows. “The lock follows the bells: dawn, noon, dusk.”",
        clue: "letter",
        puzzle: {
          q: "Set the dials.",
          options: [
            "Moon, sun, star",
            "Rising sun, high sun, setting sun",
            "High sun, rising sun, moon",
          ],
          answer: 1,
        },
      },
    ],
  },
  {
    title: "The Hidden Truth",
    goal: "Cross the forest to the abandoned archives.",
    need: ["cut", "ledger"],
    spots: [
      {
        id: "w",
        at: [305, 465],
        name: "Forest path",
        who: "kai",
        text: "Kai: “We take this to the palace now.” Paedyn: “To the people who buried it?”",
        choice: [
          "Trust the evidence to the palace",
          "Keep it between us for now",
        ],
      },
      {
        id: "o",
        at: [300, 860],
        name: "Old Archives",
        who: "elara",
        text: "“Look at the bindings. These pages were cut, not lost.”",
        clue: "cut",
      },
      {
        id: "h",
        at: [190, 470],
        name: "Hidden ruins",
        text: "Three carved symbols guard a niche: a crown, an open book, a broken chain.",
        clue: "ledger",
        puzzle: {
          q: "“First it was written. Then the crown hid it. Truth will break its chains.” Which order?",
          options: [
            "Chain, book, crown",
            "Book, chain, crown",
            "Book, crown, chain",
          ],
          answer: 2,
        },
      },
    ],
  },
  {
    title: "The Conspiracy",
    goal: "Go underground and investigate the administration.",
    need: ["notes", "kitt"],
    spots: [
      {
        id: "u",
        at: [730, 905],
        name: "Secret meeting room",
        text: "Notes under a loose stone. Which initials match the seal’s owner, a senior adviser?",
        clue: "notes",
        puzzle: {
          q: "Choose the signature.",
          options: ["K.A.", "A.V.", "E.V."],
          answer: 1,
        },
      },
      {
        id: "k",
        at: [760, 300],
        name: "Kitt Azer",
        who: "kitt",
        text: "“Be careful what you accuse a court of. But yes. Voss held every archive key.”",
        clue: "kitt",
      },
      {
        id: "d",
        at: [640, 330],
        name: "Adviser’s desk",
        text: "Behind a false drawer, an order to remove the records.",
        clue: "order",
        only: "paedyn",
      },
    ],
  },
  {
    title: "The Truth of Ilya",
    goal: "Confront Lord Voss in the throne room.",
    need: [],
    spots: [
      {
        id: "t",
        at: [1150, 900],
        name: "Lord Alistair Voss",
        who: "voss",
        text: "“A kingdom survives on what it agrees to forget. Show me what you think you can prove.”",
        choice: ["Reveal the records to the kingdom", "Keep them confidential"],
      },
    ],
  },
];

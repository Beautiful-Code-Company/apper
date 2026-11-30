// The real prompts. They live only on the server so they can be tuned without a new app version.
// Ids must match the app's Catalog.swift.

export const moves: Record<string, string> = {
  hiphop: "bouncing to a hip-hop beat with confident head nods",
  shuffle: "doing a goofy side-to-side shuffle, a little clumsy but proud",
  dig: "digging to the beat with both front paws, dirt flying, then posing",
  moonwalk: "strutting and doing a smooth moonwalk",
  robot: "doing the robot dance with stiff, funny moves",
  victory: "doing a happy victory dance, jumping and spinning",
  conga: "dancing in a conga line, one behind the other",
  sprinkler: "doing the sprinkler dance move",
  formation: "standing shoulder to shoulder in a tight line facing the camera, dancing perfectly in sync",
  selfie: "taking a wide-angle selfie with a phone, then dancing into the frame",
};

// Outfits and props. Small and funny, never a brand or logo.
export const looks: Record<string, string> = {
  none: "",
  cool: "wearing dark sunglasses and a chunky gold chain",
  hoodie: "wearing plain black hoodies",
  beanie: "wearing knitted beanies",
  spa: "wearing shower caps and fluffy slippers",
  party: "wearing paper party hats",
};

export const scenes: Record<string, string> = {
  livingroom: "in a cosy real living room with a wooden floor, soft daylight",
  bathroom: "in a bright modern bathroom with a glass shower behind them",
  studio: "in a clean bright photo studio with a soft grey backdrop",
  backyard: "in a sunny green backyard",
  beach: "on a sandy beach at golden hour",
  disco: "on a colourful disco dance floor with lights",
  kitchen: "in a cosy home kitchen",
  snow: "in fresh white snow with soft snowflakes",
};

type MomentDef = { template: string; scene: string; slots: string[]; teamColors?: boolean };

export const moments: Record<string, MomentDef> = {
  gameday: {
    template:
      "{crew} wearing plain football shirts in {colors}, cheering and jumping because their team just won. One waves a plain scarf, one lifts a golden trophy.",
    scene: "backyard",
    slots: ["team"],
    teamColors: true,
  },
  birthday: {
    template:
      "{crew} at a birthday party. One holds up a sign, one blows a party whistle, one wears birthday glasses and holds a balloon. Confetti falls.",
    scene: "studio",
    slots: ["name", "age"],
  },
  congrats: { template: "{crew} celebrating with party hats and a big sign, throwing confetti.", scene: "studio", slots: ["what"] },
  christmas: { template: "{crew} in knitted Christmas sweaters and santa hats, dancing in a conga line.", scene: "snow", slots: [] },
  newyear: { template: "{crew} in shiny party outfits, fireworks in the sky behind them.", scene: "disco", slots: [] },
  friday: { template: "{crew} in sunglasses, dancing like it is Friday.", scene: "beach", slots: [] },
  getwell: { template: "{crew} bringing a bowl of soup and flowers, swaying gently.", scene: "kitchen", slots: ["name"] },
  love: { template: "{crew} dancing with red heart balloons.", scene: "studio", slots: ["name"] },
};

export const teamColors: Record<string, string> = {
  red: "red", white: "white", blue: "royal blue", skyblue: "sky blue", yellow: "yellow",
  green: "green", black: "black", orange: "orange", purple: "purple", claret: "claret",
};

// Real club names typed into the "team" slot are never sent to the AI. They only pick colours.
// Extend this list freely; unknown names fall back to the colours the user picked.
export const knownTeams: Record<string, [string, string]> = {
  liverpool: ["red", "white"], arsenal: ["red", "white"], "manchester united": ["red", "white"], "man utd": ["red", "white"],
  "manchester city": ["skyblue", "white"], "man city": ["skyblue", "white"], chelsea: ["blue", "white"],
  tottenham: ["white", "blue"], spurs: ["white", "blue"], everton: ["blue", "white"], "aston villa": ["claret", "skyblue"],
  "west ham": ["claret", "skyblue"], newcastle: ["black", "white"], barcelona: ["claret", "blue"], "real madrid": ["white", "white"],
  juventus: ["black", "white"], "ac milan": ["red", "black"], inter: ["blue", "black"], "bayern": ["red", "white"],
  dortmund: ["yellow", "black"], psg: ["blue", "red"], ajax: ["white", "red"], celtic: ["green", "white"], rangers: ["blue", "white"],
  rosenborg: ["white", "black"], brann: ["red", "white"], molde: ["blue", "white"], "bodø/glimt": ["yellow", "black"],
  "bodo/glimt": ["yellow", "black"], vålerenga: ["blue", "red"], lillestrøm: ["yellow", "black"], viking: ["blue", "white"],
  norway: ["red", "blue"], norge: ["red", "blue"], brazil: ["yellow", "green"], argentina: ["skyblue", "white"],
  england: ["white", "red"], france: ["blue", "white"], germany: ["white", "black"], spain: ["red", "yellow"],
  sweden: ["yellow", "blue"], denmark: ["red", "white"], netherlands: ["orange", "white"], italy: ["blue", "white"],
  usa: ["white", "blue"], portugal: ["claret", "green"],
};

const blocked = ["fuck", "shit", "bitch", "nazi", "hitler", "porn", "sex", "kill", "nigg", "cunt", "rape", "trump", "biden", "putin", "elon"];

export function cleanSlot(value: unknown): string {
  if (typeof value !== "string") return "";
  const text = value.normalize("NFC").replace(/[^\p{L}\p{N} '\-!.]/gu, "").trim().slice(0, 20);
  const lower = text.toLowerCase();
  return blocked.some((b) => lower.includes(b)) ? "" : text;
}

export const negativePrompt =
  "logo, crest, badge, sponsor, brand, text on clothing, watermark, letters on shirt, humans, people, extra limbs, deformed paws, blurry, low quality";

import { moves, scenes, moments, teamColors, knownTeams, cleanSlot } from "./catalog";

export type JobInput = {
  crew: { id: string; species: string; look: string; photo?: string | null }[];
  moveID: string;
  sceneID: string;
  momentID?: string | null;
  format: string;
  slots?: Record<string, string>;
  teamColors?: string[];
};

const builtInLooks: Record<string, string> = {
  biscuit: "an orange tabby cat", noir: "a sleek black cat", mochi: "a fluffy white cat",
  waffles: "a corgi", pepper: "a pug", duke: "a golden retriever",
};

const aspect: Record<string, string> = { story: "9:16", post: "9:16", square: "1:1", wide: "16:9" };

export function catalogPrompt(input: JobInput) {
  const crew = (input.crew ?? []).slice(0, 3);
  if (crew.length === 0) throw new Error("Pick at least one pet.");
  for (const c of crew) {
    if (!builtInLooks[c.id] && !c.photo) throw new Error("Missing photo.");
    if (c.species !== "cat" && c.species !== "dog") throw new Error("Only cats and dogs.");
  }
  const pets = crew.map((c, i) => builtInLooks[c.id] ?? `the ${c.species} from reference image ${i + 1}`);
  const crewText =
    pets.length === 1 ? capital(pets[0]) : capital(pets.slice(0, -1).join(", ") + " and " + pets[pets.length - 1]);

  const style =
    "Standing upright on hind legs like people, cool and a little dorky, full body in frame, " +
    "keep each animal's real face, fur colour and markings exactly like the reference images. " +
    "Bouncy rhythm around 124 bpm, smooth motion, cinematic lighting, sharp high detail, no text.";

  let text: string;
  const moment = input.momentID ? moments[input.momentID] : undefined;
  if (input.momentID && !moment) throw new Error("Unknown moment.");
  if (moment) {
    let colors = (input.teamColors ?? []).filter((c) => teamColors[c]).slice(0, 2);
    if (moment.teamColors) {
      // A real club name only picks colours. The name itself is never sent to the AI.
      const team = cleanSlot(input.slots?.team).toLowerCase();
      if (knownTeams[team]) colors = knownTeams[team];
      if (colors.length === 0) colors = ["red", "white"];
    }
    const colorText = colors.map((c) => teamColors[c]).join(" and ");
    text = moment.template.replace("{crew}", crewText).replace("{colors}", colorText);
    text += ` ${scenes[moment.scene]}. ${style}`;
  } else {
    const move = moves[input.moveID];
    const scene = scenes[input.sceneID];
    if (!move || !scene) throw new Error("Unknown move or scene.");
    text = `${crewText} ${move} ${scene}. ${style}`;
  }
  return { text, crew, aspectRatio: aspect[input.format] ?? "9:16" };
}

function capital(s: string) {
  return s.charAt(0).toUpperCase() + s.slice(1);
}

import { moves, scenes, looks, moments, teamColors, knownTeams, cleanSlot, negativePrompt } from "./catalog";

export type JobInput = {
  crew: { id: string; species: string; look: string; photo?: string | null }[];
  moveID: string;
  sceneID: string;
  lookID?: string;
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

// hasImage[i] tells if pet i is sent to Kling as a refer_image with id "pet{i+1}".
// Default: every pet has a picture.
export function catalogPrompt(input: JobInput, hasImage?: boolean[]) {
  const crew = (input.crew ?? []).slice(0, 3);
  if (crew.length === 0) throw new Error("Pick at least one pet.");
  for (const c of crew) {
    if (!builtInLooks[c.id] && !c.photo) throw new Error("Missing photo.");
    if (c.species !== "cat" && c.species !== "dog") throw new Error("Only cats and dogs.");
  }
  // Each pet with a picture is named by its Kling reference id (@pet1, @pet2, @pet3).
  const pets = crew.map((c, i) => {
    const withImage = hasImage ? hasImage[i] : true;
    if (!withImage) return builtInLooks[c.id];
    return builtInLooks[c.id] ? `@pet${i + 1} (${builtInLooks[c.id]})` : `the ${c.species} in @pet${i + 1}`;
  });
  const crewText =
    pets.length === 1 ? capital(pets[0]) : capital(pets.slice(0, -1).join(", ") + " and " + pets[pets.length - 1]);

  // Style from the user's references: photoreal real pets (not cartoon), upright on hind legs,
  // deadpan serious faces doing silly moves, ordinary homes, phone-video look, vertical framing.
  const style =
    "Photorealistic real animals, not cartoon, not 3D. Standing upright on hind legs like people, " +
    "front paws free, full body in frame, facing the camera. Deadpan serious faces while doing silly moves: " +
    "cool and a little dorky. Keep each animal's real face, fur colour and markings exactly like its @pet reference image. " +
    "Looks like a real phone video in a real home, soft natural light, eye-level camera, " +
    "bouncy rhythm around 124 bpm, smooth motion, sharp detail, no text, no logos.";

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
    const look = looks[input.lookID ?? "none"] ?? "";
    text = `${crewText}${look ? `, ${look},` : ""} ${move} ${scene}. ${style}`;
  }
  // Kling 4.0 has no negative_prompt field, so the things to avoid go at the end of the prompt.
  text += ` Avoid: ${negativePrompt}.`;
  return { text, crew, aspectRatio: aspect[input.format] ?? "9:16" };
}

function capital(s: string) {
  return s.charAt(0).toUpperCase() + s.slice(1);
}

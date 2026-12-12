// Chladni is a Free shadertown shader, and keeping the credit visible
// on the canvas is what it costs. Removing it - setBadge(false), badge={false},
// or CSS - needs a paid licence: https://www.shadertown.com/pricing. Moving it
// between corners is always fine. Full terms in the LICENSE beside this file.

import { defineShader } from "shadertown";

// Chladni - A singing plate, mapped by the sand on its silent lines
export const chladni = defineShader({
  shader: "chladni",
  params: {
    speed: 1.723,
    scale: 0.6,
    intensity: 2.311,
    vibrancy: 1.365,
    vignette: 0.137,
    warp: 0.63,
    "mode-m": 2,
    "mode-n": 2,
    sand: 0.01,
    sweep: 0.022,
    colorA: "#04140c",
    colorB: "#1fbf6e",
    colorC: "#d8ffe9",
  },
  play: "visible",
});

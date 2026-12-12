// Tunnel is a Free shadertown shader, and keeping the credit visible
// on the canvas is what it costs. Removing it — setBadge(false), badge={false},
// or CSS — needs a paid licence: https://www.shadertown.com/pricing. Moving it
// between corners is always fine. Full terms in the LICENSE beside this file.

import { ShaderCanvas } from "shadertown/react";
import { tunnel } from "./tunnel";

// Tunnel — A corridor flying past lit rings
export function Background() {
  return (
    <div style={{ position: "relative", minHeight: "70vh" }}>
      <ShaderCanvas
        preset={tunnel}
        quality={{ dpr: [1, 1.25] }}
        style={{ position: "absolute", inset: 0 }}
      />
      <div style={{ position: "relative" }}>{/* your content */}</div>
    </div>
  );
}

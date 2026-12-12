import { useState } from "react";
import { ShaderCanvas } from "shadertown/react";
import type { RendererStatus } from "shadertown";
import { tunnel } from "./tunnel";

export function Background() {
  const [status, setStatus] = useState<RendererStatus>("pending");

  if (status === "unsupported" || status === "error") {
    return (
      <div
        aria-hidden="true"
        className="fixed inset-0 z-0 bg-[radial-gradient(ellipse_at_50%_120%,#164e63_0%,#0f172a_48%,#020617_100%)]"
      />
    );
  }

  return (
    <ShaderCanvas
      preset={tunnel}
      quality={{ dpr: [1, 1.25] }}
      onStatusChange={setStatus}
      style={{ position: "fixed", inset: 0, zIndex: 0 }}
    />
  );
}

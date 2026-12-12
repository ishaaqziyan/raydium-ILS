import { useState } from "react";
import { ShaderCanvas } from "shadertown/react";
import type { RendererStatus } from "shadertown";
import { chladni } from "./chladni";

export function Background() {
  const [status, setStatus] = useState<RendererStatus>("pending");

  if (status === "unsupported" || status === "error") {
    return (
      <div
        aria-hidden="true"
        className="fixed inset-0 z-0"
        style={{
          background:
            "radial-gradient(ellipse at 50% 120%, #1fbf6e 0%, #04140c 55%, #020617 100%)",
        }}
      />
    );
  }

  return (
    <ShaderCanvas
      preset={chladni}
      quality={{ dpr: [1, 1.25] }}
      onStatusChange={setStatus}
      style={{ position: "fixed", inset: 0, zIndex: 0 }}
    />
  );
}

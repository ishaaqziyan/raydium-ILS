# Tunnel

A corridor flying past lit rings.

A corrugated corridor seen from inside, curving away into the dark, with bright rings passing overhead at regular intervals. The camera flies forward continuously. The most expensive shader here, and the only one with real depth.

## Files

| File | What it is |
| --- | --- |
| `tunnel.wgsl` | The complete shader. The shared prelude is inlined, so it has no imports and compiles on its own with `vgpu check` or any other WGSL toolchain. |
| `tunnel.ts` | Your tuned preset, typed against this shader's controls. |
| `example.tsx` | A working component using the preset. |
| `LICENSE` | Your licence for this shader. |

## Use it

```tsx
import { ShaderCanvas } from "shadertown/react";
import { tunnel } from "./tunnel";

<ShaderCanvas preset={tunnel} />;
```

The canvas fills its parent, so give the parent a size.

## This preset

_None - this preset uses the catalogue defaults._

## Controls

| Name | Label | Range | Default | What it does |
| --- | --- | --- | --- | --- |
| `speed` | Speed | 0 – 3 | 0.6 | Time multiplier. 0 freezes the shader on its current frame. |
| `scale` | Scale | 0.4 – 2.2 | 1 | Zoom of the underlying field. Lower is bigger, softer shapes. |
| `intensity` | Strength | 0 – 2.5 | 1 | Overall brightness of the effect before the post chain. |
| `vibrancy` | Vibrancy | 0 – 2 | 1 | Saturation. 0 is greyscale, 1 is as authored, 2 is punched. |
| `grain` | Grain | 0 – 0.35 | 0 | Per-pixel noise. A little hides banding on flat gradients. |
| `vignette` | Vignette | 0 – 1 | 0.45 | Darkening towards the edges of the frame. |
| `radius` | Radius | 0.3 – 2.5 | 1 | Width of the corridor. |
| `ribs` | Ribs | 0 – 3 | 1 | Corrugation of the tunnel wall. |
| `rings` | Ring light | 0 – 2 | 0.5 | Brightness of the emissive rings passing by. |
| `fog` | Fog | 0 – 1 | 0.35 | How quickly the far end of the corridor disappears. |

## Colours

| Name | Label | Default | What it is |
| --- | --- | --- | --- |
| `colorA` | Far | `#0a0f1f` | Deep wall shadow. |
| `colorB` | Wall | `#2f6690` | Main wall tone. |
| `colorC` | Ring | `#ff6b35` | The emissive rings. |

## Rendering cost

Heavy. A raymarch or escape-time loop per pixel - cap the pixel ratio, or keep it to a card rather than a fullscreen background.

The runtime shares one GPU context and one frame loop across every canvas on a
page, and stops drawing when nothing is animating. Use `play="visible"` (the
default) so this shader only runs while it is on screen.

## The credit

`ShaderCanvas` draws a small link to this shader's page in the corner of the
canvas. A Free shader is paid for with that link, and its LICENSE asks you to
leave it visible. A paid licence lifts the condition, and one call clears it
from the whole app:

```ts
import { setBadge } from "shadertown";

setBadge(false);
```

Call it at module scope, where the server and the browser both run it - inside
an effect it draws a badge and then removes it. `<ShaderCanvas badge={false} />`
does the same for one canvas.

It sits bottom-right. Name another corner to move it out of the way of your own
controls, which is allowed under either licence:

```tsx
<ShaderCanvas badge="top-left" />
```

## Requirements

WebGPU: Chrome and Edge 113+, Safari 26+, Firefox behind a flag. `ShaderCanvas`
reports an `unsupported` status so you can render a fallback.

---

Tunnel is part of the [shadertown](https://www.shadertown.com) catalogue,
drawn by [vgpu](https://vgpu.sh).

# Chladni

A singing plate, mapped by the sand on its silent lines.

A square plate that sings, mapped by the bright points that gather on the lines which never move - the same way sand walks to the silence on a real vibrating plate. The figure ripples through zero as the plate rings, and sweeping the mode numbers re-solves one figure into the next instead of cutting.

## Files

| File | What it is |
| --- | --- |
| `chladni.wgsl` | The complete shader. The shared prelude is inlined, so it has no imports and compiles on its own with `vgpu check` or any other WGSL toolchain. |
| `chladni.ts` | Your tuned preset, typed against this shader's controls. |
| `example.tsx` | A working component using the preset. |
| `LICENSE` | Your licence for this shader. |

## Use it

```tsx
import { ShaderCanvas } from "shadertown/react";
import { chladni } from "./chladni";

<ShaderCanvas preset={chladni} />;
```

The canvas fills its parent, so give the parent a size.

## What it renders

Chladni is not one pass but a render graph in a single module: a
displacement field, a normal pass, an instanced particle draw, a five-level
bloom chain and a present pass, each declared as its own entry point. The
shadertown runtime allocates the field and HDR targets, encodes every pass
into the frame in that order, and draws the present pass to your canvas.
Through `ShaderCanvas` or `createShaderRenderer` none of that is your
problem: the same one-liner that runs a gradient runs this.

Wiring the WGSL into your own renderer instead means reproducing that graph:
pick each stage by its entry point name (`fs_field`, `fs_normals`,
`vs_particles`/`fs_particles`, `fs_bright`, `fs_blur`, `fs_composite`,
then `fs_main` to present), give each pass its target, and draw the
particles additively - the bindings each stage reads are all declared in the
file.

## This preset

- `speed`: 1.723
- `scale`: 0.6
- `intensity`: 2.311
- `vibrancy`: 1.365
- `vignette`: 0.137
- `warp`: 0.63
- `mode-m`: 2
- `mode-n`: 2
- `sand`: 0.01
- `sweep`: 0.022
- `colorA`: "#04140c"
- `colorB`: "#1fbf6e"
- `colorC`: "#d8ffe9"

## Controls

| Name | Label | Range | Default | What it does |
| --- | --- | --- | --- | --- |
| `speed` | Speed | 0 – 2 | 0.9 | Time multiplier. 0 freezes the shader on its current frame. |
| `scale` | Scale | 0.4 – 2 | 1 | Zoom of the plate in the frame. |
| `intensity` | Strength | 0 – 2.5 | 1 | Overall brightness of the effect before the post chain. |
| `vibrancy` | Vibrancy | 0 – 2 | 1.1 | Saturation. 0 is greyscale, 1 is as authored, 2 is punched. |
| `grain` | Grain | 0 – 0.35 | 0 | Per-pixel noise. A little hides banding on flat gradients. |
| `vignette` | Vignette | 0 – 1 | 0.35 | Darkening towards the edges of the frame. |
| `warp` | Ripple | 0 – 2 | 0.5 | A travelling wave from the driver at the centre, on top of the figure. |
| `mode-m` | Mode m | 1 – 9 | 3 | First mode number. The pair decides which figure the plate sings. |
| `mode-n` | Mode n | 1 – 9 | 5 | Second mode number. Equal numbers cancel to a flat plate. |
| `sand` | Sand | 0 – 2 | 1.1 | How brightly the nodal lines collect the accent colour. |
| `sweep` | Sweep | 0 – 2 | 0.6 | Drifts both mode numbers, morphing one figure into the next. 0 holds still. |

## Colours

| Name | Label | Default | What it is |
| --- | --- | --- | --- |
| `colorA` | Plate | `#101b2e` | The dark metal under everything. |
| `colorB` | Wave | `#3f6fde` | The moving body of the figure. |
| `colorC` | Sand | `#f5e9c8` | The grains on the silent lines. |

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

Chladni is part of the [shadertown](https://www.shadertown.com) catalogue,
drawn by [vgpu](https://vgpu.sh).

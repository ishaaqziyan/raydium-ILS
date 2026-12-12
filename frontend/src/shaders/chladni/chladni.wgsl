// shadertown shared prelude - prepended to every shader at build time.
// One uniform block is the whole ABI: every shader reads the same struct,
// so the runtime can swap shaders without changing a binding.

struct Params {
  resolution : vec2f,
  pointer    : vec2f,
  time       : f32,
  speed      : f32,
  scale      : f32,
  intensity  : f32,
  vibrancy   : f32,
  grain      : f32,
  vignette   : f32,
  warp       : f32,
  a          : f32,
  b          : f32,
  c          : f32,
  d          : f32,
  // 1 on the High tier, 0 on Low. Read it through st_steps, not directly.
  quality    : f32,
  e          : f32,
  f          : f32,
  g          : f32,
  colorA     : vec4f,
  colorB     : vec4f,
  colorC     : vec4f,
  // Appended so existing controls and colors keep their byte offsets.
  h          : f32,
  i          : f32,
  j          : f32,
  k          : f32,
  l          : f32,
  m          : f32,
  n          : f32,
}

@group(0) @binding(0) var<uniform> params : Params;

const PI  : f32 = 3.141592653589793;
const TAU : f32 = 6.283185307179586;

fn st_time() -> f32 {
  return params.time * params.speed;
}

// Centred, aspect-corrected coordinates. y stays in [-0.5, 0.5].
fn st_centered(uv : vec2f) -> vec2f {
  let aspect = params.resolution.x / max(params.resolution.y, 1.0);
  return vec2f((uv.x - 0.5) * aspect, uv.y - 0.5);
}

fn st_aspect() -> f32 {
  return params.resolution.x / max(params.resolution.y, 1.0);
}

fn st_rot(angle : f32) -> mat2x2f {
  let s = sin(angle);
  let c = cos(angle);
  return mat2x2f(c, -s, s, c);
}

// The device-pixel size of one virtual cell, for pixel-art shaders. Cells
// must be a whole number of device pixels: dividing the canvas by the
// requested count directly leaves some cells one pixel fatter than others,
// which the eye reads instantly as a broken grid. Use as:
//   let px = st_pixelSize(params.a);
//   let cell = floor(uv * params.resolution / px);
//   let puv = (cell + 0.5) * px / params.resolution;
fn st_pixelSize(pixels : f32) -> f32 {
  return max(round(params.resolution.y / max(pixels, 8.0)), 1.0);
}

// --- quality ---------------------------------------------------------------
// The runtime draws Low at a device pixel ratio of 1, which is most of the
// saving. These are how a shader halves its own work per pixel as well, so
// that the shaders whose cost is a loop - a march, a fan of rays, a spiral of
// taps - cost half on Low and not merely a quarter of the pixels.

// Whether the runtime asked for the cheaper picture.
fn st_low() -> bool {
  return params.quality < 0.5;
}

// An iteration count for the current tier: n on High, about half on Low, and
// never under three unless n itself is. Give it the bound of every loop whose
// length is cost rather than look. A loop of three curtains or five layers is
// the picture; a loop of ninety-six march steps is the price of it.
fn st_steps(n : i32) -> i32 {
  if (!st_low()) { return n; }
  return max(i32(ceil(f32(n) * 0.5)), min(n, 3));
}

// --- hashing ---------------------------------------------------------------

fn st_hash11(x : f32) -> f32 {
  var p = fract(x * 0.1031);
  p = p * (p + 33.33);
  return fract(p * (p + p));
}

fn st_hash21(p : vec2f) -> f32 {
  var p3 = fract(vec3f(p.xyx) * 0.1031);
  p3 = p3 + dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

fn st_hash22(p : vec2f) -> vec2f {
  var p3 = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
  p3 = p3 + dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

fn st_hash33(p : vec3f) -> vec3f {
  var p3 = fract(p * vec3f(0.1031, 0.1030, 0.0973));
  p3 = p3 + dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

// --- noise -----------------------------------------------------------------

fn st_noise2(p : vec2f) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u = f * f * (3.0 - 2.0 * f);
  let a = st_hash21(i);
  let b = st_hash21(i + vec2f(1.0, 0.0));
  let c = st_hash21(i + vec2f(0.0, 1.0));
  let d = st_hash21(i + vec2f(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn st_noise3(p : vec3f) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let u = f * f * (3.0 - 2.0 * f);
  let n000 = st_hash33(i + vec3f(0.0, 0.0, 0.0)).x;
  let n100 = st_hash33(i + vec3f(1.0, 0.0, 0.0)).x;
  let n010 = st_hash33(i + vec3f(0.0, 1.0, 0.0)).x;
  let n110 = st_hash33(i + vec3f(1.0, 1.0, 0.0)).x;
  let n001 = st_hash33(i + vec3f(0.0, 0.0, 1.0)).x;
  let n101 = st_hash33(i + vec3f(1.0, 0.0, 1.0)).x;
  let n011 = st_hash33(i + vec3f(0.0, 1.0, 1.0)).x;
  let n111 = st_hash33(i + vec3f(1.0, 1.0, 1.0)).x;
  let x00 = mix(n000, n100, u.x);
  let x10 = mix(n010, n110, u.x);
  let x01 = mix(n001, n101, u.x);
  let x11 = mix(n011, n111, u.x);
  return mix(mix(x00, x10, u.y), mix(x01, x11, u.y), u.z);
}

fn st_fbm2(p : vec2f, octaves : i32) -> f32 {
  var value = 0.0;
  var amplitude = 0.5;
  var shifted = p;
  let rotation = st_rot(0.5);
  let count = st_steps(octaves);
  for (var i = 0; i < count; i = i + 1) {
    value = value + amplitude * st_noise2(shifted);
    shifted = rotation * shifted * 2.02;
    amplitude = amplitude * 0.5;
  }
  return value;
}

fn st_fbm3(p : vec3f, octaves : i32) -> f32 {
  var value = 0.0;
  var amplitude = 0.5;
  var shifted = p;
  let count = st_steps(octaves);
  for (var i = 0; i < count; i = i + 1) {
    value = value + amplitude * st_noise3(shifted);
    shifted = shifted * 2.03;
    amplitude = amplitude * 0.5;
  }
  return value;
}

// Ridged noise - sharp crests instead of soft hills.
fn st_ridge2(p : vec2f, octaves : i32) -> f32 {
  var value = 0.0;
  var amplitude = 0.5;
  var shifted = p;
  let rotation = st_rot(0.7);
  let count = st_steps(octaves);
  for (var i = 0; i < count; i = i + 1) {
    let n = 1.0 - abs(st_noise2(shifted) * 2.0 - 1.0);
    value = value + amplitude * n * n;
    shifted = rotation * shifted * 2.11;
    amplitude = amplitude * 0.5;
  }
  return value;
}

// --- colour ----------------------------------------------------------------

// Three-stop ramp built from the user's colours. t is clamped to [0, 1].
fn st_palette(t : f32) -> vec3f {
  let x = clamp(t, 0.0, 1.0);
  let low = mix(params.colorA.rgb, params.colorB.rgb, smoothstep(0.0, 0.5, x));
  return mix(low, params.colorC.rgb, smoothstep(0.5, 1.0, x));
}

// Same ramp, but wrapping - good for cycling and polar shaders.
fn st_paletteCyclic(t : f32) -> vec3f {
  let x = fract(t);
  let tri = 1.0 - abs(x * 2.0 - 1.0);
  return st_palette(tri);
}

fn st_luma(c : vec3f) -> f32 {
  return dot(c, vec3f(0.2126, 0.7152, 0.0722));
}

fn st_saturation(c : vec3f, amount : f32) -> vec3f {
  return mix(vec3f(st_luma(c)), c, amount);
}

fn st_tonemap(c : vec3f) -> vec3f {
  let x = max(c, vec3f(0.0));
  return (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14);
}

// --- shared post chain -----------------------------------------------------
// Every shader ends here, so vibrancy / grain / vignette behave identically
// across the whole catalogue.
fn st_post(color : vec3f, uv : vec2f) -> vec4f {
  var c = st_saturation(max(color, vec3f(0.0)), params.vibrancy);

  if (params.grain > 0.0) {
    let seed = uv * params.resolution + vec2f(params.time * 61.7, params.time * 37.3);
    let n = st_hash21(floor(seed));
    c = c + (n - 0.5) * params.grain;
  }

  if (params.vignette > 0.0) {
    let d = length(uv - vec2f(0.5)) * 1.41421356;
    c = c * (1.0 - params.vignette * smoothstep(0.22, 1.0, d));
  }

  return vec4f(clamp(c, vec3f(0.0), vec3f(1.0)), 1.0);
}

// shadertown graph prelude - prepended (after the shared prelude) to every
// graph shader at build time, whatever its flavour.
//
// A graph shader is not one pass but a whole render graph in a single module,
// each pass its own entry point, and the runtime (src/graph.ts) drives them
// with `draw()` and explicit entry names. This file carries the part every
// flavour shares: the full-screen vertex stage, the present pass, and an
// Unreal-style bloom chain that reads whatever HDR scene the flavour drew.
// `effect()` picks the first vertex and fragment entries, which is why
// `vs_fullscreen` and `fs_main` (the present pass) are declared first.
//
// The flavour prelude that follows this one (src/shaders/graph/<flavour>/)
// declares the passes that draw the scene, and the variant file below that
// supplies the functions the flavour asks for:
//
//   particles  a displacement field, normals, an instanced particle draw
//   drafting   a source layer measured, distance-fielded and drawn as a plate
//   glow       one scene pass of light on dark, bloomed
//   studio     sculpted meshes, ray-traced glass, depth of field and bloom
//   masonry    a floor of slabs as instanced boxes, depth of field and bloom
//
// Bindings are declared once for the whole module; vgpu builds layouts per
// entry point, so each pass only owes the bindings it actually reads. The
// shared passes bind from 20 upward, leaving 1 to 19 to the flavour - the
// drafting flavour spends 1 to 3 on the source prelude.
//
// The bloom chain and present pass are ported from the vgpu `fft-ocean`
// ("Particles ocean") example and keep its behaviour: five blurred octaves
// recombined, linear to sRGB on the way out.

struct BlurUniforms {
  direction : vec2f,
  invSize   : vec2f,
  coeffs0   : vec4f,
  coeffs1   : vec4f,
  coeffs2   : vec4f,
  coeffs3   : vec4f,
  coeffs4   : vec4f,
  coeffs5   : vec4f,
}

struct BloomUniforms {
  threshold   : f32,
  smoothWidth : f32,
  strength    : f32,
  radius      : f32,
  factors0    : vec4f,
  factors1    : vec4f,
}

@group(0) @binding(20) var<uniform> blurU : BlurUniforms;
@group(0) @binding(21) var<uniform> bloomU : BloomUniforms;
@group(0) @binding(22) var t_scene : texture_2d<f32>;
@group(0) @binding(23) var t_input : texture_2d<f32>;
@group(0) @binding(24) var t_blur1 : texture_2d<f32>;
@group(0) @binding(25) var t_blur2 : texture_2d<f32>;
@group(0) @binding(26) var t_blur3 : texture_2d<f32>;
@group(0) @binding(27) var t_blur4 : texture_2d<f32>;
@group(0) @binding(28) var t_blur5 : texture_2d<f32>;
@group(0) @binding(29) var t_bloom : texture_2d<f32>;
@group(0) @binding(30) var linearSampler : sampler;

struct FullscreenOut {
  @builtin(position) position : vec4f,
  @location(0) uv : vec2f,
}

// Same triangle and uv orientation vgpu generates for a plain effect, so the
// fullscreen fragment entries below read uv exactly like every other shader.
@vertex fn vs_fullscreen(@builtin(vertex_index) vi : u32) -> FullscreenOut {
  var pos = array<vec2f, 3>(vec2f(-1.0, -1.0), vec2f(3.0, -1.0), vec2f(-1.0, 3.0));
  var uv = array<vec2f, 3>(vec2f(0.0, 1.0), vec2f(2.0, 1.0), vec2f(0.0, -1.0));
  var out : FullscreenOut;
  out.position = vec4f(pos[vi], 0.0, 1.0);
  out.uv = uv[vi];
  return out;
}

/** sRGB well to linear light, so the present pass's sRGB step undoes it. */
fn st_toLinear(c : vec3f) -> vec3f {
  return pow(max(c, vec3f(0.0)), vec3f(2.2));
}

// --- present ---------------------------------------------------------------
// First fragment entry on purpose: the runtime's `effect()` for this shader
// resolves to it, and the Stage drives it like any other shader's fragment.

@fragment fn fs_main(@location(0) uv : vec2f) -> @location(0) vec4f {
  let scene = textureSample(t_scene, linearSampler, uv);
  let bloom = textureSample(t_bloom, linearSampler, uv);
  // The generator supplies an identity hook unless the flavour opts into
  // tone mapping. Existing emissive graphs retain their original response.
  let linear = max(st_graphTone(scene.rgb + bloom.rgb), vec3f(0.0));
  let lt = linear * 12.92;
  let gt = 1.055 * pow(linear, vec3f(0.41666)) - vec3f(0.055);
  let srgb = select(gt, lt, linear <= vec3f(0.0031308));
  return st_post(srgb, uv);
}

// --- bloom -------------------------------------------------------------------

fn st_luminance(rgb : vec3f) -> f32 {
  return dot(rgb, vec3f(0.299, 0.587, 0.114));
}

@fragment fn fs_bright(@location(0) uv : vec2f) -> @location(0) vec4f {
  // LuminosityHighPassShader, as ported by the fft-ocean example.
  let texel = textureSample(t_scene, linearSampler, uv);
  let gate = smoothstep(bloomU.threshold, bloomU.threshold + bloomU.smoothWidth, st_luminance(texel.xyz));
  return mix(vec4f(vec3f(0.0), 0.0), texel, gate);
}

/**
 * The bloom gate for a scene that says itself what is light: its alpha. A
 * pale mat or a bright ground would otherwise bloom as a whole.
 */
@fragment fn fs_brightAlpha(@location(0) uv : vec2f) -> @location(0) vec4f {
  let texel = textureSample(t_scene, linearSampler, uv);
  return vec4f(texel.rgb * texel.a, texel.a);
}

const ST_BLUR_RADIUS : u32 = 22u;

fn st_blurCoefficient(i : u32) -> f32 {
  let packed = array<vec4f, 6>(
    blurU.coeffs0, blurU.coeffs1, blurU.coeffs2,
    blurU.coeffs3, blurU.coeffs4, blurU.coeffs5,
  );
  return packed[i / 4u][i % 4u];
}

@fragment fn fs_blur(@location(0) uv : vec2f) -> @location(0) vec4f {
  // UnrealBloomPass separable blur: coefficients past each level's radius are
  // zero, so one fixed loop serves all five levels.
  var weightSum = st_blurCoefficient(0u);
  var diffuseSum = textureSample(t_input, linearSampler, uv).rgb * weightSum;
  for (var i = 1u; i < ST_BLUR_RADIUS; i = i + 1u) {
    let w = st_blurCoefficient(i);
    let offset = blurU.direction * blurU.invSize * f32(i);
    let s1 = textureSample(t_input, linearSampler, uv + offset).rgb;
    let s2 = textureSample(t_input, linearSampler, uv - offset).rgb;
    diffuseSum = diffuseSum + (s1 + s2) * w;
  }
  return vec4f(diffuseSum, 1.0);
}

fn st_bloomFactor(i : u32) -> f32 {
  let v = array<f32, 8>(
    bloomU.factors0.x, bloomU.factors0.y, bloomU.factors0.z, bloomU.factors0.w,
    bloomU.factors1.x, bloomU.factors1.y, bloomU.factors1.z, bloomU.factors1.w,
  );
  let mirror = 1.2 - v[i];
  return mix(v[i], mirror, bloomU.radius);
}

@fragment fn fs_composite(@location(0) uv : vec2f) -> @location(0) vec4f {
  // UnrealBloomPass composite, tint colours all white.
  let bloom = 3.0 * bloomU.strength * (
    st_bloomFactor(0u) * textureSample(t_blur1, linearSampler, uv).rgb +
    st_bloomFactor(1u) * textureSample(t_blur2, linearSampler, uv).rgb +
    st_bloomFactor(2u) * textureSample(t_blur3, linearSampler, uv).rgb +
    st_bloomFactor(3u) * textureSample(t_blur4, linearSampler, uv).rgb +
    st_bloomFactor(4u) * textureSample(t_blur5, linearSampler, uv).rgb
  );
  return vec4f(bloom, max(bloom.r, max(bloom.g, bloom.b)));
}

fn st_graphTone(c : vec3f) -> vec3f { return c; }

// shadertown particles prelude - prepended (after the shared and graph
// preludes) to every shader in src/shaders/graph/particles/.
//
// The passes: a displacement field, a normal pass, and an instanced particle
// draw into the HDR scene the shared bloom chain then reads. The variant file
// below this prelude supplies exactly one function:
//
//   fn st_field(p : vec2f, t : f32) -> vec4f
//
// `p` is the world-space position of a grid cell (±worldSize/2), `t` is
// `st_time()`. The return value is displacement xyz in field units (scaled to
// world units by `gu.world.y`) plus an aux channel in w - the shader's own
// meaning of "foam": whatever the accent colour should land on.
//
// The pass structure and camera are ported from the vgpu `fft-ocean`
// ("Particles ocean") example: additive particles into an HDR scene under a
// fixed cinematic camera.

struct GraphUniforms {
  view       : mat4x4f,
  projection : mat4x4f,
  // canvas width, canvas height, point scale, grid resolution
  viewport   : vec4f,
  // world size, height scale, point size, texel spacing (world / grid)
  world      : vec4f,
  // fade near, fade far, fade power, unused
  fade       : vec4f,
  // eye y, eye z, view pitch (radians), projection focal (1 / tan(fov / 2))
  camera     : vec4f,
}

@group(0) @binding(1) var<uniform> gu : GraphUniforms;
@group(0) @binding(4) var t_field : texture_2d<f32>;
@group(0) @binding(5) var t_normal : texture_2d<f32>;

// --- the pointer, in the world --------------------------------------------
// The camera is fixed, so the pointer can be unprojected analytically: undo
// the projection's focal scaling, undo the view's pitch, and the uv the
// runtime delivers becomes a ray from the eye into the scene. Variants
// intersect it with whatever surface they draw on.

struct PointerRay {
  origin : vec3f,
  dir    : vec3f,
}

// The ray through any point of the frame, uv in 0..1 from the top left. Taking
// the position rather than reading `params.pointer` lets a variant aim at a
// place in the frame it picks itself.
fn st_screenRay(uv : vec2f) -> PointerRay {
  let aspect = gu.viewport.x / max(gu.viewport.y, 1.0);
  let f = gu.camera.w;
  let ndc = vec2f(uv.x * 2.0 - 1.0, (1.0 - uv.y) * 2.0 - 1.0);
  let viewDir = normalize(vec3f(ndc.x * aspect / f, ndc.y / f, -1.0));
  // The view rotates the world by `camera.z` about x; the ray rotates back.
  let c = cos(gu.camera.z);
  let s = sin(gu.camera.z);
  var ray : PointerRay;
  ray.origin = vec3f(0.0, gu.camera.x, gu.camera.y);
  ray.dir = vec3f(viewDir.x, c * viewDir.y + s * viewDir.z, -s * viewDir.y + c * viewDir.z);
  return ray;
}

fn st_pointerRay() -> PointerRay {
  return st_screenRay(params.pointer);
}

// Where a point of the frame lands on the y = 0 water plane, in world xz.
fn st_screenOnPlane(uv : vec2f) -> vec2f {
  let ray = st_screenRay(uv);
  let t = -ray.origin.y / min(ray.dir.y, -0.02);
  let hit = ray.origin + ray.dir * t;
  let half = gu.world.x * 0.5;
  return clamp(hit.xz, vec2f(-half), vec2f(half));
}

// Where the pointer lands on the y = 0 water plane, in world xz.
fn st_pointerOnPlane() -> vec2f {
  return st_screenOnPlane(params.pointer);
}

// Where the pointer lands on the vertical plane z = depth, in world xy.
fn st_pointerOnDepth(depth : f32) -> vec2f {
  let ray = st_pointerRay();
  let t = (depth - ray.origin.z) / min(ray.dir.z, -0.02);
  let hit = ray.origin + ray.dir * t;
  let half = gu.world.x * 0.5;
  return vec2f(clamp(hit.x, -half, half), clamp(hit.y, -20.0, 120.0));
}

// --- displacement field ------------------------------------------------------

@fragment fn fs_field(@location(0) uv : vec2f) -> @location(0) vec4f {
  let p = (uv - vec2f(0.5)) * gu.world.x;
  return st_field(p, st_time());
}

// --- normals ----------------------------------------------------------------

fn st_loadField(coord : vec2i) -> vec4f {
  let n = i32(gu.viewport.w);
  let c = clamp(coord, vec2i(0), vec2i(n - 1, n - 1));
  return textureLoad(t_field, c, 0);
}

@fragment fn fs_normals(@builtin(position) position : vec4f) -> @location(0) vec4f {
  let coord = vec2i(position.xy - vec2f(0.5));
  let dx = gu.world.w;
  let s = gu.world.y;
  let r = st_loadField(coord + vec2i(1, 0));
  let l = st_loadField(coord - vec2i(1, 0));
  let t = st_loadField(coord + vec2i(0, 1));
  let b = st_loadField(coord - vec2i(0, 1));
  let dhdx = (r.y - l.y) * s / (2.0 * dx);
  let dhdz = (t.y - b.y) * s / (2.0 * dx);
  let normal = normalize(vec3f(-dhdx, 1.0, -dhdz));
  return vec4f(normal, st_loadField(coord).w);
}

// --- particles ----------------------------------------------------------------

struct ParticleOut {
  @builtin(position) position : vec4f,
  @location(0) pointCoord : vec2f,
  @location(1) aux : f32,
  @location(2) normal : vec3f,
  @location(3) viewDir : vec3f,
  @location(4) height : f32,
  @location(5) fade : f32,
}

fn st_quadCorner(vertexIndex : u32) -> vec2f {
  var corners = array<u32, 6>(0u, 1u, 2u, 2u, 1u, 3u);
  let cornerIndex = corners[vertexIndex % 6u];
  switch (cornerIndex) {
    case 0u: { return vec2f(-1.0, -1.0); }
    case 1u: { return vec2f( 1.0, -1.0); }
    case 2u: { return vec2f(-1.0,  1.0); }
    default: { return vec2f( 1.0,  1.0); }
  }
}

@vertex fn vs_particles(
  @builtin(vertex_index) vertexIndex : u32,
  @builtin(instance_index) instanceIndex : u32,
) -> ParticleOut {
  let resolution = max(1u, u32(gu.viewport.w));
  let i = instanceIndex % resolution;
  let j = instanceIndex / resolution;
  let particleRef = vec2f(f32(i), f32(j)) / f32(resolution);
  let texCoord = vec2u(i, j);

  let raw = textureLoad(t_field, texCoord, 0);
  let disp = raw.xyz * gu.world.y;
  let nf = textureLoad(t_normal, texCoord, 0);

  let halfWorld = gu.world.x * 0.5;
  let base = vec3f(
    particleRef.x * gu.world.x - halfWorld,
    0.0,
    particleRef.y * gu.world.x - halfWorld,
  );
  let pos = base + disp;

  let mv = gu.view * vec4f(pos, 1.0);
  let viewDir = -mv.xyz;
  let dist = -mv.z;
  let f = 1.0 - smoothstep(gu.fade.x, gu.fade.y, dist);
  let fade = pow(clamp(f, 0.0, 1.0), gu.fade.z);

  let projected = gu.projection * mv;
  let ndc = projected.xy / projected.w;

  let corner = st_quadCorner(vertexIndex);
  let pointSizePx = 2.0 * gu.world.z * gu.viewport.z;
  let clipOffset = corner * (pointSizePx / gu.viewport.xy) * projected.w;
  let clip = vec4f(ndc * projected.w + clipOffset, projected.z, projected.w);

  var out : ParticleOut;
  out.position = clip;
  out.pointCoord = corner * 0.5 + vec2f(0.5);
  out.aux = nf.w;
  out.normal = nf.xyz;
  out.viewDir = viewDir;
  out.height = raw.y;
  out.fade = fade;
  return out;
}

@fragment fn fs_particles(in : ParticleOut) -> @location(0) vec4f {
  let cc = in.pointCoord - vec2f(0.5);
  if (dot(cc, cc) > 0.25) { discard; }

  let n = normalize(in.normal);
  let v = normalize(in.viewDir);
  let fresnel = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);

  let aux = clamp(in.aux, 0.0, 1.0);
  let crest = smoothstep(-0.5, 1.5, in.height);

  var color = params.colorA.rgb * 0.5;
  color = color + params.colorB.rgb * crest * 0.5;
  color = color + params.colorB.rgb * fresnel * 0.15;
  color = mix(color, params.colorC.rgb, aux);

  // The source example exposed 512² splats; this grid is 256², so each of the
  // quarter as many splats carries four times the weight to match.
  var alpha = (0.02 + crest * 0.06 + fresnel * 0.04) * 4.0;
  alpha = mix(alpha, 1.0, aux);
  color = color * in.fade * params.intensity;
  alpha = clamp(alpha * in.fade, 0.0, 1.0);
  return vec4f(color, alpha);
}

// ---------------------------------------------------------------------------
// chladni
// ---------------------------------------------------------------------------

// Chladni - a singing plate, and the sand that maps its silence.
//
// The height is a pair of square-plate standing waves, the classic
// cos(mπx)cos(nπy) figures, beating in time. The aux channel is the inverse:
// where the figure crosses zero the plate never moves, and that is where the
// accent colour gathers - the same reason sand walks to the nodal lines of a
// real vibrating plate. Sweep drifts the mode numbers continuously, so the
// figure re-solves itself into the next one instead of cutting.

fn chladniFigure(q : vec2f, m : f32, n : f32) -> f32 {
  // The difference of the two orderings is what draws the diagonals; the sum
  // alone would be a plain checkerboard of humps.
  return cos(m * PI * q.x) * cos(n * PI * q.y) - cos(n * PI * q.x) * cos(m * PI * q.y);
}

fn st_field(p : vec2f, t : f32) -> vec4f {
  // q spans roughly ±1 across the plate; scale zooms the figure.
  let q = p * (params.scale / (gu.world.x * 0.5));

  // Sweep walks both mode numbers on incommensurate clocks, so the figure
  // never repeats a loop the eye can catch.
  let m = params.a + params.d * (0.5 + 0.5 * sin(t * 0.21));
  let n = params.b + params.d * (0.5 + 0.5 * sin(t * 0.13 + 2.1));
  let figure = chladniFigure(q, m, n);

  // The plate rings: the whole figure oscillates through zero, which is what
  // separates a vibration from a relief map of one.
  var h = figure * 0.4 * cos(t * 2.6);

  // A travelling ripple from the driver at the centre, fading toward the rim.
  let r = length(q);
  h = h + params.warp * 0.18 * sin(r * 22.0 - t * 3.0) * exp(-r * 1.6);

  // Sand: bright exactly where the figure is silent. The vibration term does
  // not gate it - nodes hold still at every phase, so the lines hold steady
  // while the plate rings around them.
  let node = 1.0 - smoothstep(0.0, 0.22, abs(figure));
  let aux = clamp(node * params.c * 0.85, 0.0, 1.0);

  return vec4f(0.0, h, 0.0, aux);
}

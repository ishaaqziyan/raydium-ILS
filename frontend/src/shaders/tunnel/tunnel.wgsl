// shadertown shared prelude — prepended to every shader at build time.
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
// that the shaders whose cost is a loop — a march, a fan of rays, a spiral of
// taps — cost half on Low and not merely a quarter of the pixels.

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

// Ridged noise — sharp crests instead of soft hills.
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

// Same ramp, but wrapping — good for cycling and polar shaders.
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

// ---------------------------------------------------------------------------
// tunnel
// ---------------------------------------------------------------------------

// Tunnel — a raymarched corridor with emissive rings and distance fog.

// The corridor centre wanders as you fly down it. Keep the amplitude well
// under the radius, or the ray leaves the tube before it has travelled.
fn tunnelPath(z : f32) -> vec2f {
  return vec2f(sin(z * 0.28) * 0.42, cos(z * 0.21) * 0.34);
}

// Distance from a point to the wall, measured from inside the tube.
fn sceneSdf(pos : vec3f, radius : f32, ribs : f32) -> f32 {
  let q = pos.xy - tunnelPath(pos.z);
  let r = length(q);
  let theta = atan2(q.y, q.x);
  let corrugation = sin(pos.z * 2.4) * 0.05 * ribs + sin(theta * 6.0 + pos.z * 0.5) * 0.05 * ribs;
  return radius + corrugation - r;
}

@fragment fn fs_main(@location(0) uv : vec2f) -> @location(0) vec4f {
  let p = st_centered(uv) * 2.0;
  let t = st_time() * 2.0;

  let ro = vec3f(tunnelPath(t), t);
  // Aim slightly along the corridor so the walls sweep past rather than
  // sitting still around a fixed vanishing point.
  let ahead = tunnelPath(t + 2.0) - tunnelPath(t);
  let rd = normalize(vec3f(p / max(params.scale, 0.2) + ahead * 0.45, 1.6));

  // On Low the march takes half the steps and trusts the distance more, so
  // it still reaches the fogged far end of the corridor.
  var travelled = 0.05;
  var hit = false;
  let steps = st_steps(96);
  let relax = select(0.7, 0.9, st_low());
  for (var i = 0; i < steps; i = i + 1) {
    let d = sceneSdf(ro + rd * travelled, params.a, params.b);
    if (d < 0.004 * travelled) {
      hit = true;
      break;
    }
    travelled = travelled + max(d * relax, 0.01);
    if (travelled > 30.0) { break; }
  }

  if (!hit) {
    return st_post(vec3f(0.0), uv);
  }

  let pos = ro + rd * travelled;
  let q = pos.xy - tunnelPath(pos.z);
  let theta = atan2(q.y, q.x);

  // Wall texture in tunnel space: seams around, plates along. Both are thin
  // lines on a dark wall — wide bands read as a kaleidoscope, not a corridor.
  let seams = 1.0 - smoothstep(0.0, 0.16, abs(fract(theta / TAU * 8.0) - 0.5) * 2.0);
  let plates = 1.0 - smoothstep(0.0, 0.2, abs(fract(pos.z * 0.9) - 0.5) * 2.0);
  let grime = st_fbm2(vec2f(theta * 2.4, pos.z * 0.7), 3);
  let surface = clamp(0.12 + grime * 0.35 + max(seams, plates) * 0.55, 0.0, 1.0);

  // Cheap normal from the SDF gradient, lit from a lamp at the camera.
  let e = vec2f(0.01, 0.0);
  let n = normalize(vec3f(
    sceneSdf(pos + e.xyy, params.a, params.b) - sceneSdf(pos - e.xyy, params.a, params.b),
    sceneSdf(pos + e.yxy, params.a, params.b) - sceneSdf(pos - e.yxy, params.a, params.b),
    sceneSdf(pos + e.yyx, params.a, params.b) - sceneSdf(pos - e.yyx, params.a, params.b),
  ));
  let lamp = clamp(dot(n, -rd), 0.0, 1.0);

  // Falling off with distance as well as with the lamp angle is what makes
  // the near wall read as near.
  let nearness = 1.0 / (1.0 + travelled * 0.35);
  var col = st_palette(clamp(surface, 0.0, 1.0))
    * (0.10 + 1.15 * lamp * nearness) * params.intensity;

  // Emissive rings at fixed intervals down the corridor.
  let ring = pow(1.0 - abs(fract(pos.z * 0.5) * 2.0 - 1.0), 20.0);
  col = col + st_palette(1.0) * ring * params.c * 5.0;

  // Fog swallows the far end.
  col = col * exp(-travelled * 0.10 * (0.4 + params.d * 2.4));

  return st_post(st_tonemap(col), uv);
}

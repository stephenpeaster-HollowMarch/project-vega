shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, depth_prepass_alpha;
#include "light.gdshaderinc"
// The jackpot: every coin is one quad. It shoots out of the score, falls on the
// road, bounces, rolls, tips over, and in the end flies to her. The whole way
// follows from the clock, so nothing has to be moved from outside.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock; // seconds since the burst
uniform vec3 from; // where the score hung
uniform vec3 her; // her chest
uniform float fly = 0.55; // seconds from the road to her
uniform bool shade; // the shadows are the same coins, laid on the road
const float TILT = 0.2443461;
varying flat float frame;
varying flat float glint;
varying float gone;
varying vec3 lamp;
varying vec3 hue;
float hop(float s, float start, float time) { float u = clamp((s - start) / time, 0.0, 1.0); return 4.0 * u * (1.0 - u); }
void vertex() {
 vec3 land = MODEL_MATRIX[3].xyz;
 float size = length(MODEL_MATRIX[0].xyz);
 float seed = COLOR.a;
 float t = clock - INSTANCE_CUSTOM.x;
 float flight = INSTANCE_CUSTOM.y;
 float r = size * 0.48;
 vec3 p;
 float lie = 0.0;
 gone = t < 0.0 ? 1.0 : 0.0;
 if (t < flight) {
  float u = clamp(t / flight, 0.0, 1.0);
  p = mix(from, land, u);
  p.y = mix(from.y, r, u) + INSTANCE_CUSTOM.z * 4.0 * u * (1.0 - u);
 } else {
  // Three bounces, each lower, while it rolls on a little.
  float s = t - flight;
  p = land + vec3((COLOR.g - 0.5) * 3.4, 0.0, (COLOR.b - 0.5) * 3.0) * (1.0 - exp(-s * 2.6));
  float high = 0.55 + INSTANCE_CUSTOM.z * 0.16;
  p.y = r + high * hop(s, 0.0, 0.36) + high * 0.34 * hop(s, 0.36, 0.22) + high * 0.10 * hop(s, 0.58, 0.13);
  // Most tip over, some stay on their edge.
  lie = step(seed, 0.80) * smoothstep(0.70, 0.98, s);
 }
 float leave = INSTANCE_CUSTOM.w;
 float u = clamp((clock - leave) / fly, 0.0, 1.0);
 if (u > 0.0) {
  float e = u * u * (3.0 - 2.0 * u);
  float turn = seed * 6.2831853 + u * 7.5;
  float wide = 1.9 * sin(3.14159 * u);
  p = mix(p, her, e) + vec3(cos(turn) * wide, sin(turn) * wide * 0.55 + 1.7 * sin(3.14159 * u), 0.0);
  size *= 1.0 - 0.5 * u;
  lie *= 1.0 - smoothstep(0.0, 0.18, u);
  if (u >= 1.0) gone = 1.0;
 }
 p.y = mix(p.y, max(p.y - r + 0.05, 0.05), lie);
 vec2 local = vec2(UV.x - 0.5, 0.5 - UV.y) * size;
 float rate = 1.6 + 2.6 * fract(seed * 7.7);
 float spin = fract(clock * rate * (u > 0.0 ? 1.6 : 1.0) + seed);
 frame = lie > 0.35 ? 0.0 : floor(spin * 32.0);
 glint = pow(max(0.0, sin(clock * 9.0 * (0.6 + fract(seed * 3.3)) + seed * 40.0)), 24.0);
 if (shade) {
  float up = max(p.y - 0.05, 0.0);
  VERTEX = vec3(p.x + SUN.x * up + local.x * 1.05, 0.03, p.z + SUN.y * up - local.y * 0.62);
  gone = max(gone, 1.0 - 1.0 / (1.0 + up * 0.28));
 } else {
  vec3 above = normalize(mix(vec3(0.0, cos(TILT), -sin(TILT)), vec3(0.0, 0.06, -1.0), lie));
  VERTEX = p + vec3(local.x, 0.0, 0.0) + above * local.y;
 }
 if (gone > 0.995) VERTEX = vec3(0.0, -80.0, 0.0);
 vec3 cast;
 lamp = lamplight(VERTEX, cast);
 hue = cast;
}
void fragment() {
 vec2 cell = (vec2(mod(frame, 8.0), floor(frame / 8.0)) + clamp(UV, vec2(0.01), vec2(0.99))) * vec2(0.125, 0.25);
 if (shade) {
  float soft = textureLod(sheet, cell, 3.0).a;
  ALBEDO = vec3(0.05, 0.05, 0.12);
  ALPHA = soft * 0.55 * (1.0 - gone);
 } else {
  vec4 c = texture(sheet, cell);
  // All gold here: the pink rings of the arcade coin would turn the rain pink.
  float pink = clamp((min(c.r, c.b) - c.g) * 4.0, 0.0, 1.0);
  float lum = dot(c.rgb, vec3(0.35, 0.50, 0.15));
  c.rgb = mix(c.rgb, vec3(1.0, 0.74, 0.22) * (0.25 + 1.15 * lum), max(pink, 0.35));
  c.rgb = c.rgb * 1.12 + vec3(1.0, 0.92, 0.65) * glint * (0.35 + 0.6 * lum);
  vec2 n = clamp(vec2(UV.x * 2.0 - 1.0, 1.0 - 2.0 * UV.y), -1.0, 1.0);
  ALBEDO = lamplit(sunlit(c.rgb, n * 0.6), lamp * 0.35, hue, n);
  ALPHA = c.a;
 }
}

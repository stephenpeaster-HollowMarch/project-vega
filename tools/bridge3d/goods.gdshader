shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
varying vec3 lamp;
// Every pickup is one quad that faces the lens, all from one sheet: four
// machines in the top row, twelve turns of a cut diamond, then the glass capsule
// of the left belt and the golden vault of the right one, whole and broken.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
varying flat float east;
const float TILT = 0.2443461;
const vec2 SIZE = vec2(2048.0, 1768.0);
const vec4 CAGES[5] = { vec4(8.0, 1264.0, 223.0, 496.0), vec4(247.0, 1237.0, 349.0, 523.0), vec4(612.0, 1487.0, 375.0, 273.0), vec4(1003.0, 1229.0, 405.0, 531.0), vec4(1424.0, 1526.0, 187.0, 234.0) };
varying flat float kind; // 0 to 3 machines, 4 to 8 gem tiers, 9 to 11 locked cages, 12 to 14 open ones, 15 the fallen lid
varying flat vec4 state; // kind, struck, damage, phase
varying flat vec3 tint;
varying flat float reach; // falls once it can no longer be shot
varying vec2 local;
varying float shade;
void vertex() {
 state = INSTANCE_CUSTOM;
 kind = floor(state.x + 0.5);
 tint = COLOR.rgb;
 reach = COLOR.a;
 east = step(0.0, MODEL_MATRIX[3].x);
 local = UV;
 if (kind > 8.5) {
  vec4 cell = CAGES[kind > 14.5 ? 4 : (kind > 11.5 ? 2 : 0) + int(east + 0.5)];
  VERTEX.x *= cell.z / cell.w;
  UV = (cell.xy + UV * cell.zw) / SIZE;
 } else if (kind < 3.5) UV = (vec2(kind, 0.0) + UV) * 512.0 / SIZE;
 else {
  float turn = floor(fract(clock * 0.42 + state.w) * 12.0);
  UV = (vec2(mod(turn, 6.0), floor(turn / 6.0)) * 341.0 + vec2(0.0, 512.0) + UV * 341.0) / SIZE;
 }
 float h = VERTEX.y;
 shade = UV2.x;
 if (shade > 0.5) VERTEX = vec3(VERTEX.x + SUN.x * h * 0.8, 0.004, SUN.y * h * 0.8 - 0.09) + vec3(0.0, sin(TILT), cos(TILT)) * 0.8 / length(MODEL_MATRIX[1].xyz);
 else VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.35;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
float star(vec2 p, vec2 at, float size, float blink) {
 vec2 d = abs(p - at) / size;
 float rays = max(0.0, 1.0 - d.x * 14.0) * max(0.0, 1.0 - d.y) + max(0.0, 1.0 - d.y * 14.0) * max(0.0, 1.0 - d.x);
 return (rays + max(0.0, 1.0 - length(d) * 4.0)) * blink;
}
vec3 rainbow(float t) { return 0.5 + 0.5 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67))); }
void fragment() {
 if (shade > 0.5) {
  float soft = textureLod(sheet, UV, 3.0).a;
  ALBEDO = vec3(0.02, 0.03, 0.08);
  ALPHA = soft * mix(0.58, 0.88, smoothstep(0.55, 1.0, local.y)) * reach;
 } else {
 vec4 c = texture(sheet, UV);
 float beat = 0.5 + 0.5 * sin(clock * 5.0 + state.w * 6.283);
 if (kind > 8.5) {
  // The light inside breathes, and gutters as the shell gives way.
  float lit = smoothstep(0.45, 0.90, max(c.b, c.r)) * (1.0 - smoothstep(0.0, 0.10, abs(local.x - 0.5) - 0.30));
  float gutter = step(0.5, fract(sin(floor(clock * 22.0) * 7.3 + state.w * 40.0) * 91.7)) * state.z;
  c.rgb *= mix(vec3(1.0), tint, 0.55);
  c.rgb *= 1.03 + (0.16 * beat - 0.30 * gutter) * lit * step(kind, 11.5);
  float sheen = smoothstep(0.05, 0.0, abs(fract(local.x * 0.5 + local.y * 0.30 - clock * 0.24 + state.w) - 0.5) - 0.010);
  c.rgb += sheen * 0.20 * c.a * step(kind, 11.5);
 } else if (kind > 3.5) {
  float body = 1.0 - smoothstep(0.70, 0.76, local.y);
  float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
  vec3 cut = tint * (0.25 + 1.15 * lum) + vec3(1.0) * smoothstep(0.72, 1.0, lum) * 0.85;
  if (kind > 7.5) {
   // Platinum throws colour from every facet.
   vec3 fire = rainbow(lum * 2.2 + local.x * 1.4 - clock * 0.5);
   cut = c.rgb * 1.12 + fire * 0.34 * smoothstep(0.35, 0.9, lum);
  }
  c.rgb = mix(c.rgb * mix(vec3(1.0), tint, 0.35), cut, body);
  float glints = 0.0;
  for (int k = 0; k < 4; k++) {
   float f = float(k);
   float life = fract(clock * 0.9 + f * 0.27 + state.w);
   vec2 at = vec2(0.24 + 0.52 * fract(sin(f * 12.9 + floor(clock * 0.9 + f * 0.27 + state.w) * 3.1) * 437.5), 0.12 + 0.42 * fract(f * 0.618 + 0.2));
   glints += star(local, at, kind > 7.5 ? 0.17 : 0.10, sin(life * 3.1416));
  }
  c.rgb += glints * mix(vec3(1.0), tint, 0.25);
  c.a = max(c.a, clamp(glints, 0.0, 1.0));
 } else {
  // Machines hum: lights breathe and a sheen crosses the glass.
  float lit = smoothstep(0.55, 0.95, max(c.r, max(c.g, c.b)));
  c.rgb = c.rgb * mix(vec3(1.0), tint, 0.85) * (1.0 + 0.30 * beat * lit);
  float sheen = smoothstep(0.05, 0.0, abs(fract(local.x * 0.6 + local.y * 0.35 - clock * 0.28 + state.w) - 0.5) - 0.012);
  c.rgb += sheen * 0.28 * c.a;
  // Traps throb red, faster than anything worth shooting.
  if (kind < 1.5) c.rgb = c.rgb * (0.92 + 0.35 * (0.5 + 0.5 * sin(clock * 11.0))) + vec3(0.35, 0.02, 0.0) * (0.5 + 0.5 * sin(clock * 11.0)) * c.a;
 }
 // Damage shows as heat, a hit as a white flash.
 vec3 heat = kind > 8.5 ? mix(vec3(0.45, 0.85, 1.0), vec3(1.0, 0.62, 0.15), east) : vec3(0.9, 0.22, 0.05);
 if (kind < 11.5) c.rgb += heat * state.z * (0.10 + 0.22 * beat);
 c.rgb = mix(c.rgb, vec3(1.0), state.y * 0.8);
 c.rgb = mix(vec3(dot(c.rgb, vec3(.3, .59, .11))) * vec3(.75, .85, 1.0), c.rgb, smoothstep(.1, 1.0, reach));
 vec2 n = clamp(vec2(local.x * 2.0 - 1.0, 0.6 - 1.2 * local.y) * vec2(1.3, 0.8), -1.0, 1.0);
 ALBEDO = lamplit(sunlit(c.rgb, n), lamp, n);
 ALPHA = c.a * reach;
 }
}

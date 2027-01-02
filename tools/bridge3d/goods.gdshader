shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
#include "res://src/goods_sheet.gdshaderinc"
varying vec3 lamp;
varying vec3 hue;
// Every pickup is one quad that faces the lens. The first sheet has the cut
// diamond, 36 pictures of half a turn, and the broken capsule and vault. The second one has the six
// machines filmed on a turntable, 36 pictures for a full turn.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D turns : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
// What the flamethrower does to it (jet.gd): foot x and z, how hot, how sooty; then where on its front it was hit, from -0.5 to 0.5.
uniform vec4 sear[6];
uniform int sears;
varying flat vec3 burnt;
varying flat float east;
const float TILT = 0.2443461;
varying flat float kind; // 0 to 3 machines, 4 to 8 gem tiers, 9 to 11 locked cages, 12 to 14 open ones, 15 the fallen lid
vec2 gem_at(float n, vec2 at) {
 n = mod(n, SHOTS);
 return (vec2(mod(n, 9.0), floor(n / 9.0)) * GEM + clamp(at, vec2(0.006), vec2(0.994)) * GEM) / SIZE;
}
varying flat vec4 film; // row, width, pictures in a row, reach; no width: not filmed
varying flat float shot;
vec2 shot_at(float n, vec2 at) {
 n = mod(n, SHOTS);
 vec2 inside = clamp(at, vec2(0.012), vec2(0.988));
 return (vec2(mod(n, film.z), floor(n / film.z)) * vec2(film.y, 256.0) + vec2(0.0, film.x) + inside * vec2(film.y, 256.0)) / WHOLE;
}
// Between two pictures the round body goes on turning: each one is rolled a
// little toward the moment in between before they are blended.
vec4 turning(vec2 at) {
 float n = floor(shot), part = shot - n;
 float reach_out = abs(film.w), way = sign(film.w) * 6.2831853 / SHOTS;
 float x = clamp((at.x - 0.5) / reach_out, -1.0, 1.0), angle = asin(x);
 // Of the bomb, the heart and the orb only the foot is one round body.
 float roll = kind > 0.5 && kind < 3.5 ? smoothstep(0.70, 0.78, at.y) : 1.0;
 float half_turn = 1.5707963;
 float ahead = (sin(clamp(angle - way * part, -half_turn, half_turn)) - x) * reach_out * roll;
 float behind = (sin(clamp(angle + way * (1.0 - part), -half_turn, half_turn)) - x) * reach_out * roll;
 vec4 a = texture(turns, shot_at(n, at + vec2(ahead, 0.0)));
 vec4 b = texture(turns, shot_at(n + 1.0, at + vec2(behind, 0.0)));
 float t = smoothstep(0.46, 0.54, part); // a quick change, so no edge shows twice
 float full = mix(a.a, b.a, t);
 return vec4(mix(a.rgb * a.a, b.rgb * b.a, t) / max(full, 0.001), full);
}
varying flat vec4 state; // kind, struck, damage, phase
varying flat vec3 tint;
varying flat float reach; // falls once it can no longer be shot
varying vec2 local;
varying vec2 ground; // where on the belt, in sizes, from the front of its foot
const float FOOT_DEEP = 0.16; // from the front of the foot to its middle
varying float shade;
bool gem_like() { return kind > 3.5 && kind < 8.5; }
void vertex() {
 state = INSTANCE_CUSTOM;
 kind = floor(state.x + 0.5);
 burnt = vec3(0.0);
 for (int i = 0; i < sears; i++) if (distance(MODEL_MATRIX[3].xz, sear[i * 2].xy) < 0.35) burnt = vec3(sear[i * 2].zw, sear[i * 2 + 1].x);
 tint = COLOR.rgb;
 reach = COLOR.a;
 east = step(0.0, MODEL_MATRIX[3].x);
 local = UV;
 film = vec4(0.0);
 shot = 0.0;
 if (kind < 3.5 || (kind > 8.5 && kind < 11.5)) {
  film = FILMS[kind < 3.5 ? int(kind) : 4 + int(east + 0.5)];
  shot = fract(clock * TURNS_A_SECOND + state.w) * SHOTS;
  VERTEX.x *= film.y / 256.0;
 } else if (kind > 8.5) {
  vec4 cell = CAGES[kind > 14.5 ? 4 : (kind > 11.5 ? 2 : 0) + int(east + 0.5)];
  VERTEX.x *= cell.z / cell.w;
  UV = (cell.xy + UV * cell.zw) / SIZE;
 } else {
  shot = fract(clock * GEM_TURNS + state.w) * SHOTS;
  VERTEX.x *= GEM.x / GEM.y;
 }
 shade = UV2.x;
 if (shade > 0.5) {
  // The shadow's sheet is larger than the picture: all around the foot.
  local = vec2(UV.x * 1.6 - 0.3, UV.y * 1.4);
  VERTEX.xy = vec2(VERTEX.x * 1.6, 1.0 - local.y);
  if (kind > 11.5) {
   vec4 cell = CAGES[kind > 14.5 ? 4 : 2 + int(east + 0.5)];
   UV = (cell.xy + local * cell.zw) / SIZE;
  }
 }
 float h = VERTEX.y;
 // In front of the belt for the eye, but on its spot: only ever moved straight
 // toward the lens, or it would slide outward and hover.
 vec3 to_eye = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
 if (shade > 0.5) {
  VERTEX = vec3(VERTEX.x + SUN.x * h * 0.8, 0.004, SUN.y * h * 0.8 - 0.09 - FOOT_DEEP) + to_eye * 0.8 / length(MODEL_MATRIX[1].xyz);
  ground = VERTEX.xz - to_eye.xz * 0.8 / length(MODEL_MATRIX[1].xyz);
 } else VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT)) + to_eye * 0.35;
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
float star(vec2 p, vec2 at, float size, float blink) {
 vec2 d = abs(p - at) / size;
 float rays = max(0.0, 1.0 - d.x * 14.0) * max(0.0, 1.0 - d.y) + max(0.0, 1.0 - d.y * 14.0) * max(0.0, 1.0 - d.x);
 return (rays + max(0.0, 1.0 - length(d) * 4.0)) * blink;
}
vec3 rainbow(float t) { return 0.5 + 0.5 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67))); }
void fragment() {
 if (shade > 0.5) {
  float soft = film.y > 0.5 ? textureLod(turns, shot_at(floor(shot), local), 2.0).a : textureLod(sheet, gem_like() ? gem_at(floor(shot), local) : UV, 2.6).a;
  if (local.x < 0.0 || local.x > 1.0 || local.y > 1.0) soft = 0.0;
  // Dark right under the foot, so it stands on the belt.
  float broad = film.y > 0.5 ? film.y / 256.0 : gem_like() ? 0.70 : 0.55;
  float under = 1.0 - smoothstep(0.55, 1.15, length((ground - vec2(0.03, -FOOT_DEEP + 0.02)) / vec2(broad * 0.46, 0.21)));
  ALBEDO = vec3(0.02, 0.03, 0.08);
  ALPHA = max(soft * mix(0.58, 0.88, smoothstep(0.55, 1.0, local.y)), under * 0.82) * reach;
 } else {
 vec4 c;
 if (film.y > 0.5) c = turning(local);
 else if (gem_like()) {
  vec4 a = texture(sheet, gem_at(floor(shot), local));
  vec4 b = texture(sheet, gem_at(floor(shot) + 1.0, local));
  float t = smoothstep(0.25, 0.75, fract(shot));
  float full = mix(a.a, b.a, t);
  c = vec4(mix(a.rgb * a.a, b.rgb * b.a, t) / max(full, 0.001), full);
 } else c = texture(sheet, UV);
 // The one in her sights has a bright line all around it.
 float line = 0.0;
 if (fract(state.x + 0.1) > 0.25) {
  float body = c.a;
  for (int k = 0; k < 10; k++) {
   vec2 way = vec2(cos(float(k) * 0.6283), sin(float(k) * 0.6283));
   float near = film.y > 0.5 ? texture(turns, shot_at(floor(shot + 0.5), local + way * 0.0195 * vec2(256.0 / film.y, 1.0))).a : texture(sheet, gem_like() ? gem_at(floor(shot + 0.5), local + way * 5.0 / GEM) : UV + way * 5.5 / SIZE).a;
   line = max(line, near);
  }
  line = smoothstep(0.25, 0.75, line) * (1.0 - smoothstep(0.35, 0.9, body));
 }
 float beat = 0.5 + 0.5 * sin(clock * 5.0 + state.w * 6.283);
 if (state.y < -0.5) c.rgb = vec3(dot(c.rgb, vec3(0.3, 0.5, 0.2))) * vec3(1.02, 1.05, 1.12) + 0.04;
 if (kind > 8.5) {
  // The light inside breathes, and gutters as the shell gives way.
  float lit = smoothstep(0.45, 0.90, max(c.b, c.r)) * (1.0 - smoothstep(0.0, 0.10, abs(local.x - 0.5) - 0.30));
  float gutter = step(0.5, fract(sin(floor(clock * 22.0) * 7.3 + state.w * 40.0) * 91.7)) * state.z;
  if (tint.b > tint.g * 1.8) {
   // The doubling vault: its gold becomes purple, the soldiers inside stay.
   float gold = smoothstep(0.02, 0.22, c.r - c.b);
   float shine = dot(c.rgb, vec3(0.45, 0.45, 0.10));
   c.rgb = mix(c.rgb, tint * shine * 1.55 + vec3(0.55) * smoothstep(0.62, 0.95, shine), gold);
  } else c.rgb *= mix(vec3(1.0), tint, 0.55);
  c.rgb *= 1.03 + (0.16 * beat - 0.30 * gutter) * lit * step(kind, 11.5);
  float sheen = smoothstep(0.05, 0.0, abs(fract(local.x * 0.5 + local.y * 0.30 - clock * 0.24 + state.w) - 0.5) - 0.010);
  c.rgb += sheen * 0.20 * c.a * step(kind, 11.5);
 } else if (kind > 3.5) {
  // Everything blue is the stone and takes the colour of its worth. The foot stays steel.
  float body = smoothstep(0.05, 0.16, c.b - c.r);
  float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
  vec3 cut = tint * mix(0.16, 1.18, smoothstep(0.10, 0.66, lum)) + vec3(1.0) * smoothstep(0.60, 0.92, lum) * 0.75;
  if (kind > 7.5) {
   // Platinum throws colour from every facet.
   vec3 fire = rainbow(lum * 2.2 + local.x * 1.4 - clock * 0.5);
   cut = vec3(0.12 + 1.10 * lum) + fire * 0.34 * smoothstep(0.35, 0.9, lum);
  }
  c.rgb = mix(c.rgb, cut, body);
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
 // Burnt: soot in flat, ragged patches around the place where the jet strikes, thickest there, and in it the metal glows, yellow in the
 // middle and orange round it. Drawn in steps like everything else, never a soft fog.
 if (burnt.x + burnt.y > 0.01 && kind < 11.5) {
  vec2 from = (local - vec2(0.5 + burnt.z * 0.8, 0.60)) * vec2(1.15, 1.0);
  float rag = 0.055 * sin(local.x * 23.0 + local.y * 9.0) + 0.045 * sin(local.y * 37.0 - local.x * 17.0) + 0.03 * sin(local.x * 71.0 + 2.0);
  float far = length(from) + rag;
  // Steps as everywhere in this world, and the drawing stays under them: soot darkens its colours, heat makes its own lights and lines glow. A flat spot of
  // orange lay on it like spilled paint (a reviewer, January 1).
  float dark = (1.0 - smoothstep(0.0, 0.016, far - 0.20 * burnt.y - 0.02)) * 0.30 + (1.0 - smoothstep(0.0, 0.016, far - 0.34 * burnt.y)) * 0.26;
  c.rgb = mix(c.rgb, c.rgb * vec3(0.30, 0.25, 0.27), dark * smoothstep(0.0, 0.15, burnt.y) * 1.5);
  float flick = 0.90 + 0.10 * sin(clock * 23.0), drawn = smoothstep(0.04, 0.72, dot(c.rgb, vec3(0.3, 0.59, 0.11)));
  float warm = burnt.x * flick;
  c.rgb = mix(c.rgb, vec3(0.52, 0.06, 0.02) + vec3(0.48, 0.16, 0.03) * drawn, 0.62 * (1.0 - smoothstep(0.0, 0.016, far - 0.25 * warm)) * step(0.05, warm));
  c.rgb = mix(c.rgb, vec3(0.74, 0.20, 0.03) + vec3(0.26, 0.36, 0.08) * drawn, 0.80 * (1.0 - smoothstep(0.0, 0.014, far - 0.17 * warm)) * step(0.05, warm));
  c.rgb = mix(c.rgb, vec3(0.96, 0.55, 0.14) + vec3(0.04, 0.38, 0.34) * drawn, 0.85 * (1.0 - smoothstep(0.0, 0.012, far - 0.085 * warm)) * step(0.05, warm));
 }
 // Damage shows as heat, a hit as a white flash.
 vec3 heat = kind > 8.5 ? mix(vec3(0.45, 0.85, 1.0), tint.b > tint.g * 1.8 ? vec3(0.75, 0.45, 1.0) : vec3(1.0, 0.62, 0.15), east) : vec3(0.9, 0.22, 0.05);
 if (kind < 11.5) c.rgb += heat * state.z * (0.10 + 0.22 * beat);
 c.rgb = mix(c.rgb, vec3(1.0), max(state.y, 0.0) * 0.8 * (1.0 - 0.75 * burnt.x)); // in the fire the flash of each bullet would bleach glow and soot
 c.rgb = mix(vec3(dot(c.rgb, vec3(.3, .59, .11))) * vec3(.75, .85, 1.0), c.rgb, smoothstep(.1, 1.0, reach));
 vec2 n = clamp(vec2(local.x * 2.0 - 1.0, 0.6 - 1.2 * local.y) * vec2(1.3, 0.8), -1.0, 1.0);
 // Less than the rest: gold stays gold, and nothing to pick up turns red.
 ALBEDO = lamplit(sunlit(c.rgb, n), lamp * 0.42, hue, n);
 if (line > 0.0) {
  vec3 hot = mix(vec3(1.0, 0.86, 0.30), vec3(1.0), 0.35 + 0.35 * beat);
  ALBEDO = mix(ALBEDO, hot, line / max(line + c.a * (1.0 - line), 0.001));
 }
 ALPHA = max(c.a, line) * reach;
 }
}

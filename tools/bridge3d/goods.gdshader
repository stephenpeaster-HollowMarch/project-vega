shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
varying vec3 lamp;
varying vec3 hue;
// Every pickup is one quad that faces the lens. The first sheet has twelve turns
// of a cut diamond and the broken capsule and vault. The second one has the six
// machines filmed on a turntable, 36 pictures for a full turn.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D turns : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
varying flat float east;
const float TILT = 0.2443461;
const vec2 SIZE = vec2(2048.0, 1768.0);
const vec4 CAGES[5] = { vec4(8.0, 1264.0, 223.0, 496.0), vec4(247.0, 1237.0, 349.0, 523.0), vec4(612.0, 1487.0, 375.0, 273.0), vec4(1003.0, 1229.0, 405.0, 531.0), vec4(1424.0, 1526.0, 187.0, 234.0) };
varying flat float kind; // 0 to 3 machines, 4 to 8 gem tiers, 9 to 11 locked cages, 12 to 14 open ones, 15 the fallen lid
const vec2 WHOLE = vec2(4096.0, 3840.0);
// First row, width of one picture, pictures in a row, and how far its round
// body reaches from the middle. Negative: it turns the other way.
const vec4 FILMS[6] = { vec4(0.0, 231.0, 17.0, 0.315), vec4(768.0, 278.0, 14.0, -0.361), vec4(1536.0, 223.0, 18.0, -0.370), vec4(2048.0, 232.0, 17.0, -0.329), vec4(2816.0, 127.0, 32.0, -0.325), vec4(3328.0, 192.0, 21.0, 0.353) };
const float SHOTS = 36.0;
const float TURNS_A_SECOND = 0.22;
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
varying float shade;
void vertex() {
 state = INSTANCE_CUSTOM;
 kind = floor(state.x + 0.5);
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
  float turn = floor(fract(clock * 0.42 + state.w) * 12.0);
  UV = (vec2(mod(turn, 6.0), floor(turn / 6.0)) * 341.0 + vec2(0.0, 512.0) + UV * 341.0) / SIZE;
 }
 float h = VERTEX.y;
 shade = UV2.x;
 if (shade > 0.5) VERTEX = vec3(VERTEX.x + SUN.x * h * 0.8, 0.004, SUN.y * h * 0.8 - 0.09) + vec3(0.0, sin(TILT), cos(TILT)) * 0.8 / length(MODEL_MATRIX[1].xyz);
 else VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.35;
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
  float soft = film.y > 0.5 ? textureLod(turns, shot_at(floor(shot), local), 2.0).a : textureLod(sheet, UV, 3.0).a;
  ALBEDO = vec3(0.02, 0.03, 0.08);
  ALPHA = soft * mix(0.58, 0.88, smoothstep(0.55, 1.0, local.y)) * reach;
 } else {
 vec4 c = film.y > 0.5 ? turning(local) : texture(sheet, UV);
 // The one in her sights has a bright line all around it.
 float line = 0.0;
 if (fract(state.x + 0.1) > 0.25) {
  float body = c.a;
  for (int k = 0; k < 10; k++) {
   vec2 way = vec2(cos(float(k) * 0.6283), sin(float(k) * 0.6283));
   float near = film.y > 0.5 ? texture(turns, shot_at(floor(shot + 0.5), local + way * 0.0195 * vec2(256.0 / film.y, 1.0))).a : texture(sheet, UV + way * 5.5 / SIZE).a;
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
 c.rgb = mix(c.rgb, vec3(1.0), max(state.y, 0.0) * 0.8);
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

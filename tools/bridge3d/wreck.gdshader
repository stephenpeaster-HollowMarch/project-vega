shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// A raider coming apart: it flashes, burns away as it is thrown back, and its
// armor flies off in shards. One instance is one death, and everything moves
// here on the graphics chip, so a hundred deaths cost the game nothing.
#include "light.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float swarm;
const float TILT = 0.2443461;
const float LIFE = 0.78;
varying float age;
varying flat float part;
varying flat float seed;
varying vec2 local;
float rnd(float n) { return fract(sin(n * 12.9898) * 43758.547); }
void vertex() {
 age = (clock - INSTANCE_CUSTOM.x) / LIFE;
 seed = INSTANCE_CUSTOM.y;
 part = floor(UV2.x + 0.5);
 local = UV;
 float t = clamp(age, 0.0, 1.0);
 vec3 at;
 if (part < 0.5) {
  // The body is knocked off its feet and slides back.
  float h = VERTEX.y - 0.094;
  float turn = (rnd(seed * 91.0) - 0.5) * 1.6 * t;
  vec2 p = vec2(VERTEX.x * cos(turn) - (h - 0.4) * sin(turn), (h - 0.4) * cos(turn) + VERTEX.x * sin(turn) + 0.4) * 4.9;
  UV = vec2((UV.x + floor(seed * 8.0)) / 8.0, UV.y);
  at = vec3(p.x, p.y + 2.4 * t - 3.2 * t * t, -3.4 * t);
  at = vec3(at.x, at.y * cos(TILT), at.z - at.y * sin(TILT));
 } else {
  float k = part + seed * 37.0;
  float way = rnd(k) * 6.2832;
  float force = 4.0 + 8.0 * rnd(k + 3.1);
  float fly = age * LIFE;
  vec3 path = vec3(cos(way) * force * fly, 1.4 + 2.0 * rnd(k + 7.0) + (5.0 + 7.0 * rnd(k + 5.0)) * fly - 22.0 * fly * fly, sin(way) * force * 0.7 * fly - 2.0 * fly);
  path.y = max(path.y, 0.12);
  float spin = way + fly * (8.0 + 16.0 * rnd(k + 9.0));
  // They break out of the body one after the other, small and glowing first.
  float out_of = smoothstep(0.02 + 0.05 * rnd(k + 13.0), 0.13 + 0.05 * rnd(k + 13.0), age);
  float size = (0.24 + 0.42 * rnd(k + 11.0)) * (1.0 - t * t) * out_of;
  vec2 q = (UV - 0.5) * vec2(1.0, 0.55 + 0.7 * rnd(k + 2.0)) * size;
  q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * q;
  at = path + vec3(q.x, q.y * cos(TILT), -q.y * sin(TILT));
 }
 VERTEX = (age < 0.0 || age >= 1.0) ? vec3(0.0) : at + vec3(0.0, sin(TILT), cos(TILT)) * 0.2;
}
void fragment() {
 vec3 armor = swarm < 0.5 ? vec3(0.90, 0.12, 0.13) : swarm < 1.5 ? vec3(0.52, 0.20, 0.85) : vec3(0.98, 0.64, 0.08);
 vec3 ember = swarm > 0.5 && swarm < 1.5 ? vec3(0.65, 1.0, 0.25) : vec3(1.0, 0.66, 0.18);
 if (part < 0.5) {
  vec4 c = texture(sheet, UV);
  // Soft tongues of fire eat the armor from the edges inward.
  vec2 q = local * vec2(9.0, 12.0) + seed * 31.0;
  float grain = 0.5 + 0.22 * sin(q.x + 1.7 * sin(q.y * 0.9)) + 0.18 * sin(q.y * 1.3 + 2.1 * sin(q.x * 0.7)) + 0.10 * sin(q.x * 2.3 + q.y * 1.9);
  float burn = smoothstep(0.03, 0.50, age) * 1.1;
  float left = smoothstep(burn - 0.02, burn + 0.03, grain);
  float edge = left * (1.0 - smoothstep(burn + 0.06, burn + 0.20, grain));
  float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
  // The painted armor stays what it is. Fire lights it from within: first the
  // bright plates, then every gap glows, then it chars.
  vec2 n = clamp(vec2(local.x * 2.0 - 1.0, 0.9 - 1.8 * local.y) * vec2(2.3, 0.8), -1.0, 1.0);
  vec3 body = mix(sunlit(c.rgb, n), c.rgb * vec3(0.30, 0.22, 0.24), smoothstep(0.08, 0.45, age) * 0.85);
  float heart = exp(-dot(vec2(local.x - 0.5, local.y - 0.42) * vec2(3.4, 3.0), vec2(local.x - 0.5, local.y - 0.42) * vec2(3.4, 3.0)));
  float flash = smoothstep(0.16, 0.0, age);
  body += ember * flash * heart * (0.25 + 1.5 * lum);
  body += ember * smoothstep(0.02, 0.14, age) * smoothstep(0.55, 0.20, age) * (0.10 + 0.75 * smoothstep(0.20, 0.0, lum)) * (0.4 + 0.6 * heart);
  ALBEDO = mix(body, mix(ember, vec3(1.0, 0.95, 0.75), 0.35) * 1.15, edge * smoothstep(0.03, 0.08, age));
  ALPHA = c.a * left;
 } else {
  float hot = step(0.76, rnd(part * 3.7 + seed * 11.0));
  vec2 p = abs(local - 0.5) * 2.0;
  float cut = step(p.x + p.y * 0.6, 1.0);
  vec3 c = mix(mix(armor, vec3(0.16, 0.15, 0.20), step(0.7, rnd(part + seed * 5.0))) * (0.7 + 0.6 * step(local.y, 0.45)), ember * 1.3, hot);
  // A lit side, a dark side and a bright rim: a chunk of armor, not a chip of paper.
  c *= mix(0.55, 1.25, smoothstep(0.9, 0.1, local.y + 0.35 * (local.x - 0.5)));
  c += vec3(0.30, 0.22, 0.16) * smoothstep(0.72, 0.98, p.x + p.y * 0.6);
  ALBEDO = c + ember * smoothstep(0.34, 0.04, age) * (0.45 + 0.55 * step(p.x + p.y * 0.6, 0.55));
  ALPHA = cut * (1.0 - smoothstep(0.75, 1.0, age));
 }
}

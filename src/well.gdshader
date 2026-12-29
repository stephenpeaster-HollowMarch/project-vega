shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(270.0, 300.0);
uniform float radius;
uniform float open;       // how far the world has turned violet
uniform float blast = -1.0; // seconds since it went off, negative before
uniform float clock;
varying vec2 at;
void vertex() { at = VERTEX - vec2(80.0, 500.0); }
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
 vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
 return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
 vec2 v = at - center;
 float d = max(length(v), 0.001);
 vec2 dir = v / d;
 vec2 from = at;
 // Light bends around the hole and turns with it.
 float r = radius;
 float turn = 1.5 * open * exp(-d / 95.0);
 vec2 spun = vec2(v.x * cos(turn) - v.y * sin(turn), v.x * sin(turn) + v.y * cos(turn));
 from = center + spun - dir * min(r * r / d, d) * 0.85;
 float ring = 0.0;
 if (blast >= 0.0) {
  // The shock ring pushes the picture outward as it passes.
  float reach = 1500.0 * (1.0 - pow(1.0 - clamp(blast / 0.85, 0.0, 1.0), 2.2));
  ring = smoothstep(95.0, 0.0, abs(d - reach)) * (1.0 - blast / 0.85);
  from = at - dir * ring * 46.0;
 }
 vec2 scale = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
 vec3 c = textureLod(screen, SCREEN_UV + (from - at) * scale, 0.0).rgb;
 float lum = dot(c, vec3(0.30, 0.59, 0.11));
 // The world sinks into violet. Fire and visors burn through.
 vec3 deep = vec3(0.035, 0.010, 0.085) + lum * vec3(0.42, 0.20, 0.78) + lum * lum * vec3(0.30, 0.22, 0.32);
 float lit = smoothstep(0.82, 1.0, max(c.r, max(c.g, c.b))) * 0.5;
 float hold = blast >= 0.0 ? 1.0 - smoothstep(0.0, 0.85, blast) : open;
 float near_her = 1.0 - smoothstep(110.0, 210.0, length((at - vec2(270.0, 620.0)) * vec2(1.0, 0.75)));
 c = mix(c, mix(deep, c * vec3(1.05, 0.9, 1.25), lit), hold * (0.86 - 0.45 * near_her));
 if (blast < 0.0 && r > 1.0) {
  // The disc of light that spirals in, seen almost edge on.
  vec2 e = vec2(v.x, v.y * 2.6);
  float ed = length(e);
  float a = atan(e.y, e.x);
  float band = smoothstep(r * 2.7, r * 1.25, ed) * smoothstep(r * 0.78, r * 1.12, ed);
  float streak = noise(vec2(a * 2.4 + clock * 7.0 - ed * 0.035, ed * 0.05)) * 0.65 + noise(vec2(a * 6.0 + clock * 11.0, ed * 0.12)) * 0.35;
  vec3 hot = mix(vec3(0.62, 0.20, 1.0), vec3(1.0, 0.86, 1.0), smoothstep(0.45, 0.9, streak));
  float front = v.y > 0.0 ? 1.0 : 0.55;
  // The hole itself: nothing comes back out.
  float hole = smoothstep(r * 0.80, r * 0.74, d);
  c = mix(c, vec3(0.0), hole);
  c += hot * band * streak * 1.5 * front * mix(1.0, 0.0, hole * step(v.y, 0.0));
  c += vec3(0.86, 0.66, 1.0) * smoothstep(r * 0.10, 0.0, abs(d - r * 0.84)) * 1.15;
  c += vec3(0.42, 0.12, 0.85) * exp(-max(d - r, 0.0) / (r * 0.9)) * 0.42;
 }
 if (blast >= 0.0) {
  c += vec3(0.80, 0.55, 1.0) * ring * 0.75;
  // One soft flash, once.
  c = mix(c, vec3(0.90, 0.80, 1.0), 0.55 * exp(-blast * 13.0));
  c += vec3(0.65, 0.30, 1.0) * exp(-d / 210.0) * exp(-blast * 5.0) * 0.8;
 }
 COLOR = vec4(c, 1.0);
}

shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(270.0, 300.0);
uniform float radius;
uniform float open;       // how far the world has turned violet
uniform float blast = -1.0; // seconds since it went off, negative before
uniform float clock;
uniform float spread = 5000.0; // the ring that brings the violet, in layout pixels
uniform float beat;
uniform vec2 her = vec2(270.0, 600.0);
// Pickups and the green and red on the floor keep their daylight.
#include "res://src/goods_mask.gdshaderinc"
uniform float marks_from = 2000.0;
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
 float most = max(c.r, max(c.g, c.b));
 float sat = (most - min(c.r, min(c.g, c.b))) / max(most, 0.001);
 float plain = goods_shape(at);
 // What the hole already bends belongs to the hole.
 plain *= smoothstep(r * 1.5 + 20.0, r * 2.3 + 40.0, d);
 plain = max(plain, smoothstep(marks_from - 6.0, marks_from + 6.0, at.y) * max(clamp((c.g - max(c.r, c.b)) * 9.0 - 0.15, 0.0, 1.0), clamp((c.r - max(c.g, c.b)) * 7.0 - 0.45, 0.0, 1.0)));
 // The world sinks into violet. Fire and visors burn through.
 vec3 deep = vec3(0.022, 0.006, 0.060) + lum * vec3(0.30, 0.11, 0.62) + lum * lum * vec3(0.26, 0.16, 0.34);
 // Raiders glow magenta, her squad turns to cold neon.
 deep += clamp((c.r - max(c.g, c.b)) * 2.4, 0.0, 1.0) * vec3(0.42, 0.02, 0.30) * (0.35 + lum);
 float armor = clamp((c.b - max(c.r, c.g)) * 2.6, 0.0, 1.0) * smoothstep(470.0, 560.0, at.y);
 deep = mix(deep, c * vec3(0.75, 0.85, 1.45) + vec3(0.10, 0.02, 0.22) * lum, armor * 0.8);
 // The hole throws a violet light on the road in front of it.
 deep += vec3(0.55, 0.20, 1.0) * lum * exp(-pow(d / (r * 2.6 + 60.0), 2.0)) * (0.55 + 0.35 * beat);
 vec2 rim = (at - vec2(270.0, 500.0)) / vec2(330.0, 560.0);
 deep *= 1.0 - 0.75 * smoothstep(0.55, 1.2, length(rim));
 deep += vec3(0.50, 0.14, 0.95) * smoothstep(0.80, 1.35, length(rim)) * (0.06 + 0.13 * beat);
 float lit = smoothstep(0.82, 1.0, max(c.r, max(c.g, c.b))) * 0.5;
 float inside = 1.0 - smoothstep(spread - 30.0, spread, d);
 float hold = blast >= 0.0 ? 1.0 - smoothstep(0.0, 0.85, blast) : min(1.0, open * 3.0) * inside;
 float near_her = 1.0 - smoothstep(34.0, 78.0, length((at - her) * vec2(1.0, 0.60)));
 c = mix(c, mix(deep, c * vec3(1.05, 0.9, 1.25), lit), hold * (0.96 - 0.90 * near_her) * (1.0 - plain));
 if (blast < 0.0) c += vec3(0.72, 0.45, 1.0) * smoothstep(52.0, 0.0, abs(d - spread)) * step(spread, 1500.0) * step(0.001, open);
 if (blast < 0.0 && r > 1.0) {
  // The disc of light that spirals in, seen almost edge on.
  vec2 e = vec2(v.x, v.y * 2.6);
  float ed = length(e);
  float a = atan(e.y, e.x);
  float band = smoothstep(r * 2.7, r * 1.25, ed) * smoothstep(r * 0.78, r * 1.12, ed);
  // The streaks run round on a circle, so they have no beginning and no end. (The
  // plain angle jumped at the left, a line across the screen: Stephen, December 30.)
  float t1 = a + clock * 2.917 - ed * 0.0146; float t2 = a + clock * 1.833;
  float streak = noise(vec2(cos(t1), sin(t1)) * 2.4 + vec2(20.0, 20.0 + ed * 0.05)) * 0.65 + noise(vec2(cos(t2), sin(t2)) * 6.0 + vec2(40.0 + ed * 0.12, 40.0)) * 0.35;
  vec3 hot = mix(vec3(0.62, 0.20, 1.0), vec3(1.0, 0.86, 1.0), smoothstep(0.45, 0.9, streak));
  // Nearer is brighter, but it grows, it does not switch at the middle.
  float front = mix(0.55, 1.0, smoothstep(-0.7 * r, 0.7 * r, v.y));
  // The hole itself: nothing comes back out.
  float hole = smoothstep(r * 0.80, r * 0.74, d);
  c = mix(c, vec3(0.0), hole);
  c += hot * band * streak * 1.5 * front * (1.0 - hole * smoothstep(0.10 * r, -0.02 * r, v.y));
  c += vec3(0.86, 0.66, 1.0) * smoothstep(r * 0.10, 0.0, abs(d - r * 0.84)) * 1.15;
  c += vec3(0.42, 0.12, 0.85) * exp(-max(d - r, 0.0) / (r * 0.9)) * 0.42 * (1.0 - hole * 0.86);
 }
 if (blast >= 0.0) {
  c += vec3(0.80, 0.55, 1.0) * ring * 0.75;
  // One soft flash, once.
  c = mix(c, vec3(0.90, 0.80, 1.0), 0.55 * exp(-blast * 13.0));
  c += vec3(0.65, 0.30, 1.0) * exp(-d / 210.0) * exp(-blast * 5.0) * 0.8;
 }
 COLOR = vec4(c, 1.0);
}

shader_type canvas_item;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;
uniform float since;
uniform float fade;
uniform float beat;
uniform vec2 feet = vec2(270.0, 700.0);
varying flat vec4 tint;
varying flat float shape; // 0 glow, 1 ring, 2 bolt, 3 streak
varying flat float seed;
varying vec2 at;
const vec3 GOLD = vec3(1.0, 0.78, 0.23);
const vec3 ICE = vec3(0.50, 0.91, 1.0);
float rnd(float a, float b) { return fract(sin(a * 12.9898 + b * 78.233) * 43758.5453); }
void vertex() {
 float id = floor(VERTEX.x + 0.5);
 vec2 q = UV * 2.0 - 1.0;
 at = q;
 vec2 spot = feet;
 vec2 axis = vec2(1.0, 0.0);
 vec2 box = vec2(0.0);
 float alpha = 0.0;
 vec3 c = GOLD;
 seed = 0.0;
 shape = 0.0;
 if (id < 0.5) { spot = feet - vec2(0.0, 120.0); box = vec2(125.0 + 20.0 * beat, 190.0 + 25.0 * beat); alpha = 0.34; }
 else if (id < 1.5) { box = vec2(165.0, 60.0); alpha = 0.45 + 0.35 * beat; }
 else if (id < 3.5) {
  float f = fract(since * 2.5 + (id - 2.0) * 0.5);
  shape = 1.0; box = vec2(1.0, 0.34) * (52.0 + 170.0 * f); alpha = (1.0 - f) * 0.9;
 } else if (id < 10.5) {
  // Bolts crawl around her and jump to the road, sixteen times a second.
  float k = id - 4.0;
  float tick = floor(since * 16.0);
  if (rnd(tick, k + 40.0) > 0.35) {
   float side = mod(k, 2.0) > 0.5 ? -1.0 : 1.0;
   vec2 a = feet + vec2(side * (16.0 + 22.0 * rnd(tick, k)), -20.0 - 190.0 * rnd(tick, k + 9.0));
   vec2 b = a + vec2(side * (26.0 + 66.0 * rnd(tick, k + 3.0)), -60.0 + 150.0 * rnd(tick, k + 5.0));
   if (k > 4.5) b = feet + vec2(side * (80.0 + 90.0 * rnd(tick, k)), 14.0 * rnd(tick, k + 1.0));
   spot = (a + b) * 0.5; axis = normalize(b - a); box = vec2(length(b - a) * 0.5, 19.0);
   shape = 2.0; alpha = 1.0; seed = tick * 3.7 + k * 11.0;
   c = mod(k, 3.0) > 0.5 ? ICE : GOLD;
  }
 } else {
  float k = id - 11.0;
  float f = fract(since * 2.1 + k * 0.413);
  float side = mod(k, 2.0) > 0.5 ? -1.0 : 1.0;
  float x = 270.0 + side * (170.0 + 130.0 * rnd(k, 2.0) + f * 90.0);
  float y = 130.0 + f * f * 860.0;
  vec2 run = vec2(side * (8.0 + 34.0 * f), 40.0 + 190.0 * f);
  spot = vec2(x, y) + run * 0.5; axis = normalize(run); box = vec2(length(run) * 0.5, 1.6 + 3.0 * f);
  shape = 3.0; alpha = sin(3.14159 * f) * 0.6; c = mod(k, 3.0) > 0.5 ? GOLD : ICE;
 }
 if (alpha <= 0.0) box = vec2(0.0);
 tint = vec4(c, alpha * fade);
 VERTEX = spot + axis * q.x * box.x + vec2(-axis.y, axis.x) * q.y * box.y;
}
void fragment() {
 float a;
 vec3 c = tint.rgb;
 if (shape < 0.5) { float g = max(0.0, 1.0 - length(at)); a = g * g * (0.55 + 0.45 * g); }
 else if (shape < 1.5) a = smoothstep(0.11, 0.03, abs(length(at) - 0.87));
 else if (shape < 2.5) {
  // A jagged line: straight between random corners, thin and white inside.
  float x = (at.x * 0.5 + 0.5) * 6.0;
  float k = floor(x);
  float lift = mix(rnd(seed, k), rnd(seed, k + 1.0), fract(x)) * 1.5 - 0.75;
  lift *= smoothstep(0.0, 0.8, x) * smoothstep(6.0, 5.2, x);
  float d = abs(at.y - lift);
  a = smoothstep(0.42, 0.0, d) * 0.45 + smoothstep(0.17, 0.08, d);
  c = mix(c, vec3(1.0), smoothstep(0.13, 0.04, d));
 } else a = smoothstep(1.0, 0.5, abs(at.y)) * smoothstep(1.0, 0.5, abs(at.x));
 a = min(a, 1.0) * tint.a;
 COLOR = vec4(c * a, a * 0.35);
}

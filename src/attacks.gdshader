shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Every boss attack is built from a few moving shapes, one quad each.
uniform float clock;
varying flat vec4 tint;
varying flat vec3 info; // shape, progress, seed
varying vec2 at;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
 vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
 return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}
float billow(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.30 + noise(p * 4.3 + 9.1) * 0.15; }
// From white hot through the tint to a dark red.
vec3 burn(float h, vec3 c) { return mix(mix(c * vec3(0.55, 0.16, 0.16), c, smoothstep(0.12, 0.45, h)), vec3(1.0, 0.93, 0.62), smoothstep(0.52, 1.0, h)); }
void vertex() { tint = COLOR; info = INSTANCE_CUSTOM.xyz; at = VERTEX; }
void fragment() {
 int shape = int(info.x + 0.5);
 float t = info.y;
 float s = info.z;
 vec3 c = tint.rgb;
 float a = 0.0;
 float add = 0.0;
 float d = length(at);
 if (shape == 0) { float g = max(0.0, 1.0 - d); a = g * g; c = mix(c, vec3(1.0), smoothstep(0.62, 1.0, g)); add = 0.8; }
 else if (shape == 1) {
  // Missile: red nose, white body, fins and a flame behind.
  float x = at.x; float v = abs(at.y);
  float body = step(-0.30, x) * step(x, 0.62) * step(v, 0.30);
  float nose = step(0.62, x) * step(v, 0.30 * sqrt(max(0.0, 1.0 - (x - 0.62) / 0.36)));
  float fins = step(-0.38, x) * step(x, -0.04) * step(v, 0.30 + 0.62 * (-0.04 - x) / 0.34);
  float flame = smoothstep(-1.0, -0.35, x) * step(x, -0.28) * smoothstep(0.42 * (1.0 + x) + 0.05, 0.0, v);
  float solid = max(max(body, nose), fins);
  c = mix(vec3(0.90, 0.91, 0.95) * (1.0 - 0.45 * smoothstep(0.0, 0.3, at.y)), vec3(0.88, 0.12, 0.12), max(nose, max(fins * (1.0 - body), step(0.10, x) * step(x, 0.22) * body)));
  c = mix(vec3(0.05, 0.07, 0.12), c, smoothstep(0.30, 0.22, v * body + (1.0 - body) * 0.0));
  c = mix(c, mix(vec3(1.0, 0.45, 0.08), vec3(1.0, 0.95, 0.7), smoothstep(0.25, 0.0, v)), flame * (1.0 - solid));
  a = max(solid, flame); add = flame * (1.0 - solid) * 0.7;
 } else if (shape == 2) {
  float v = abs(at.y);
  float hum = 0.85 + 0.15 * sin(clock * 60.0 + at.x * 25.0);
  float core = smoothstep(0.30, 0.12, v * (1.0 + 0.12 * sin(at.x * 40.0 - clock * 50.0)));
  a = max(pow(1.0 - v, 2.0) * 0.75, core) * hum * smoothstep(1.0, 0.985, abs(at.x));
  c = mix(c, vec3(1.0, 0.93, 0.90), core); add = 0.75;
 } else if (shape == 3) {
  // A steel saw with glowing teeth, spinning too fast to count.
  float turn = atan(at.y, at.x) - clock * 17.0;
  float tooth = 0.86 + 0.13 * fract(turn * 14.0 / 6.2831853);
  a = smoothstep(tooth, tooth - 0.02, d);
  float ringed = 0.5 + 0.5 * sin(d * 46.0);
  c = mix(vec3(0.27, 0.29, 0.35), vec3(0.60, 0.63, 0.70), 0.35 * ringed + 0.45 * pow(abs(sin(turn * 1.0)), 6.0));
  c = mix(c, tint.rgb * 1.1, smoothstep(0.74, 0.88, d));
  c = mix(c, vec3(0.09, 0.10, 0.15), smoothstep(0.30, 0.28, d));
  c = mix(c, vec3(1.0, 0.35, 0.12), smoothstep(0.13, 0.10, d));
  c = mix(c, vec3(0.05, 0.05, 0.09), smoothstep(0.03, 0.0, abs(d - 0.70)) * 0.8);
 } else if (shape == 4) {
  // A blade of light that runs along an arc.
  float x = at.x * 0.5 + 0.5;
  float arc = 0.72 - 1.35 * (at.x * at.x);
  float v = (at.y - arc * 0.62) ;
  float lead = t * 1.35;
  float along = smoothstep(lead, lead - 0.03, x) * smoothstep(lead - 0.75, lead - 0.05, x);
  float thick = 0.30 * along * smoothstep(1.0, 0.6, abs(at.x));
  float edge = smoothstep(thick, 0.0, abs(v)) * step(0.001, thick);
  float strands = 0.7 + 0.3 * sin(v * 60.0 + at.x * 9.0);
  a = edge * strands * smoothstep(1.35, 0.9, t); c = mix(c, vec3(1.0, 1.0, 0.88), smoothstep(0.55, 1.0, edge)); add = 0.65;
 } else if (shape == 5) {
  // A wall of fire: tongues that rise from the bottom edge.
  float up = 0.5 - at.y * 0.5;
  float tongue = billow(vec2(at.x * 5.0 + s * 9.0, up * 1.6 - clock * 3.4));
  float reach = (0.35 + 0.95 * tongue) * smoothstep(1.0, 0.86, abs(at.x));
  float h = smoothstep(reach, reach * 0.12, up);
  float lick = billow(vec2(at.x * 11.0 + s * 5.0, up * 4.0 - clock * 5.0));
  a = smoothstep(0.04, 0.30, h) * smoothstep(0.0, 0.10, up);
  c = burn(h * (0.22 + 0.80 * lick), tint.rgb); add = 0.25;
 } else if (shape == 6) {
  // Fire from a nozzle: narrow at the start, broad and torn at the end.
  float x = at.x * 0.5 + 0.5;
  float wide = mix(0.06, 1.0, pow(x, 0.85));
  float n = billow(vec2(x * 5.0 - clock * 5.5, at.y / wide * 1.7 + s * 5.0));
  float v = abs(at.y) / wide;
  float h = smoothstep(1.0, 0.15, v + (n - 0.5) * 1.1) * smoothstep(1.0, 0.86, x + (n - 0.5) * 0.25);
  a = smoothstep(0.03, 0.30, h); c = burn(h * (0.60 + 0.7 * n) * mix(1.25, 0.85, x), tint.rgb); add = 0.40;
 } else if (shape == 7) {
  // Bubbling slime with a dark rim.
  float turn = atan(at.y, at.x);
  float rim = 0.86 + 0.09 * sin(turn * 5.0 + s * 20.0) + 0.05 * sin(turn * 9.0 - clock * 1.6 + s * 7.0);
  a = smoothstep(rim, rim - 0.05, d);
  float n = billow(at * 2.6 + vec2(clock * 0.35, s * 9.0));
  c = mix(vec3(0.10, 0.34, 0.03), tint.rgb, smoothstep(0.30, 0.62, n));
  c = mix(vec3(0.05, 0.16, 0.02), c, smoothstep(rim, rim - 0.16, d));
  for (int k = 0; k < 5; k++) {
   float f = float(k); float life = fract(clock * 0.8 + f * 0.37 + s);
   vec2 p = vec2(rnd(vec2(f, s + floor(clock * 0.8 + f * 0.37 + s))), rnd(vec2(f + 4.0, s))) * 1.1 - 0.55;
   float b = abs(length(at - p) - 0.16 * life);
   c = mix(c, vec3(0.95, 1.0, 0.65), smoothstep(0.03, 0.0, b) * (1.0 - life));
  }
 } else if (shape == 8) {
  // A small wasp: beating wings, violet shell, green eyes and stinger.
  float beat = 0.55 + 0.45 * abs(sin(clock * 38.0 + s * 7.0));
  vec2 p = at; p.x = abs(p.x);
  vec2 w = p - vec2(0.48, -0.36 * beat); w = vec2(w.x * 0.94 - w.y * 0.34, w.y * 0.94 + w.x * 0.34);
  float wing = smoothstep(1.0, 0.90, length(w / vec2(0.46, 0.17)));
  float head = smoothstep(1.0, 0.92, length((p - vec2(0.0, -0.32)) / vec2(0.22, 0.20)));
  float chest = smoothstep(1.0, 0.93, length((p - vec2(0.0, -0.02)) / vec2(0.27, 0.25)));
  float tail = smoothstep(1.0, 0.92, length((p - vec2(0.0, 0.40)) / vec2(0.21 * (1.25 - at.y * 0.7), 0.42)));
  float sting = step(0.76, at.y) * step(p.x, 0.07 * (1.0 - at.y) / 0.24);
  float solid = max(max(head, chest), tail);
  a = max(max(solid, wing * 0.75), sting);
  c = mix(vec3(0.45, 1.0, 0.40), vec3(0.85, 1.0, 0.75), smoothstep(0.5, 0.0, length(w / vec2(0.46, 0.17))));
  vec3 shell = mix(vec3(0.20, 0.09, 0.36), vec3(0.58, 0.34, 0.90), smoothstep(0.35, -0.5, at.y + p.x));
  shell = mix(shell, vec3(0.55, 1.0, 0.25), step(0.72, sin(at.y * 34.0)) * tail * 0.8);
  c = mix(c, shell, solid);
  c = mix(c, vec3(0.65, 1.0, 0.25), max(sting, smoothstep(1.0, 0.7, length((p - vec2(0.11, -0.35)) / vec2(0.075, 0.09)))));
 } else if (shape == 9) { a = smoothstep(0.10, 0.02, abs(d - 0.88)) + 0.20 * smoothstep(0.35, 0.0, abs(d - 0.80)); a *= 0.7 + 0.3 * sin(atan(at.y, at.x) * 14.0 + clock * 9.0); add = 0.7; }
 else if (shape == 10) {
  // An explosion that opens, tears and darkens.
  float grow = 0.35 + 0.65 * sqrt(t);
  float n = billow(at * 3.2 + s * 11.0 + vec2(0.0, clock * 1.2));
  float h = smoothstep(grow, grow * 0.25, d + (n - 0.5) * 0.55);
  float torn = smoothstep(t * 1.15 - 0.25, t * 1.15 + 0.05, n + 0.15);
  a = smoothstep(0.04, 0.32, h) * torn; c = burn(h * (1.25 - t * 0.9) * (0.65 + 0.6 * n), tint.rgb); add = 0.45;
  float ring = smoothstep(0.07, 0.0, abs(d - 0.97 * sqrt(t))) * (1.0 - t); c = mix(c, vec3(1.0, 0.95, 0.85), ring); a = max(a, ring);
 } else if (shape == 11) {
  float n = billow(at * vec2(2.4, 1.6) + s * 13.0 - vec2(clock * 0.8, 0.0));
  a = smoothstep(1.0, 0.25, d + (n - 0.5) * 0.8) * 0.9; c *= 0.75 + 0.45 * n;
 } else {
  float x = (at.x * 0.5 + 0.5) * 7.0; float k = floor(x);
  float lift = (mix(rnd(vec2(k, t + s)), rnd(vec2(k + 1.0, t + s)), fract(x)) * 1.5 - 0.75) * smoothstep(0.0, 1.0, x) * smoothstep(7.0, 6.0, x);
  float v = abs(at.y - lift); a = smoothstep(0.42, 0.0, v) * 0.40 + smoothstep(0.13, 0.05, v); c = mix(c, vec3(1.0), smoothstep(0.10, 0.03, v)); add = 0.65;
 }
 a = clamp(a, 0.0, 1.0) * tint.a;
 COLOR = vec4(c * a, a * (1.0 - add));
}

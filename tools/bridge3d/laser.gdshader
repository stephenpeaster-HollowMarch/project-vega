shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float gap = 27.0; // from one gate to the next, as built
uniform vec4 spots[4]; // of each gate: its line on the road, size, floor of the tunnel, how far unfolded
uniform vec4 states[4]; // lasers on, out in the daylight, how much still stands above the road
uniform bool train; // the train brings its own place, only its shadow is drawn here
varying vec4 kind;
varying float on;
varying float lit;
void vertex() {
 kind = COLOR;
 on = 1.0;
 lit = 1.0;
 if (!train) {
  int gate = clamp(int(round(-VERTEX.z / gap)), 0, 3);
  vec4 spot = spots[gate];
  VERTEX = vec3((mix(UV2.y, UV2.x, spot.w) + VERTEX.x - UV2.x) * spot.y, VERTEX.y * spot.y * states[gate].z + spot.z, spot.x + VERTEX.z + gap * float(gate));
  on = states[gate].x;
  lit = states[gate].y;
 }
}
void fragment() {
 float v = abs(UV.y - 0.5) * 2.0;
 if (kind.a < 0.9 && kind.r < 0.5) {
  // A pylon's shadow.
  float edge = smoothstep(1.0, 0.5, abs(UV.x - 0.5) * 2.0) * (1.0 - UV.y);
  // The train's is one long solid block.
  if (kind.b > 0.2) edge = 1.35 * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.45, UV.x) * smoothstep(1.0, 0.80, UV.y);
  ALBEDO = vec3(0.02, 0.03, 0.06) * edge * 0.6 * lit;
  ALPHA = 0.6 * edge * lit;
 } else if (kind.a < 0.9) {
  float a = pow(1.0 - v, 1.6) * 0.5 * on;
  ALBEDO = vec3(1.0, 0.12, 0.12) * a;
  ALPHA = a * 0.4;
 } else {
  float hum = 0.85 + 0.15 * sin(clock * 47.0 + UV.x * 30.0);
  float core = smoothstep(0.22, 0.05, v);
  float glow = pow(1.0 - v, 2.2);
  ALBEDO = (vec3(1.0, 0.10, 0.12) * glow * 1.1 + vec3(1.0, 0.85, 0.80) * core) * hum * on;
  ALPHA = core * on * 0.5;
 }
}

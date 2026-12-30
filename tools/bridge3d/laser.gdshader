shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float here = 1000.0; // her place: behind it everything sinks away
uniform float rise;
varying vec4 kind;
void vertex() {
 kind = COLOR;
 VERTEX.y *= rise * (1.0 - smoothstep(here + 0.6, here + 4.0, (MODEL_MATRIX * vec4(VERTEX, 1.0)).z));
}
void fragment() {
 float v = abs(UV.y - 0.5) * 2.0;
 float on = smoothstep(0.6, 1.0, rise);
 if (kind.a < 0.9 && kind.r < 0.5) {
  // A pylon's shadow.
  float edge = smoothstep(1.0, 0.5, abs(UV.x - 0.5) * 2.0) * (1.0 - UV.y);
  // The train's is one long solid block.
  if (kind.b > 0.2) edge = 1.35 * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.45, UV.x) * smoothstep(1.0, 0.80, UV.y);
  ALBEDO = vec3(0.02, 0.03, 0.06) * edge * 0.6;
  ALPHA = 0.6 * edge * on;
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

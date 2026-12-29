shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The floor of a target lock: a laser grid on the road. Round for shells and
// cannon fire, a strip for dives and drums.
uniform float clock;
uniform float ready;   // 0 when it appears, 1 as it lands
uniform float strip;   // 1 for a strip
uniform vec2 span = vec2(1.0); // metres across and along
uniform vec3 hot : source_color = vec3(1.0, 0.10, 0.16);
uniform float safe;    // 1 paints a calm lane instead
varying vec2 at;
void vertex() { at = UV * 2.0 - 1.0; }
float ring(float r, float at_r, float w) { return smoothstep(w, 0.0, abs(r - at_r)); }
void fragment() {
 vec2 metres = at * span;
 float r = length(at);
 float edge = strip > 0.5 ? max(abs(at.x), 0.0) : r;
 float inside = strip > 0.5 ? smoothstep(1.0, 0.97, abs(at.x)) : smoothstep(1.0, 0.985, r);
 float pulse = 0.5 + 0.5 * cos(clock * 14.0); // a little over twice a second
 vec3 c = vec3(0.0); float a = 0.0;
 if (safe > 0.5) {
  float flow = fract(metres.y * 0.22 + abs(at.x) * 0.5 - clock * 1.1);
  float arrow = smoothstep(0.10, 0.0, abs(flow - 0.5) - 0.07) * smoothstep(0.92, 0.6, abs(at.x));
  c = vec3(0.30, 1.0, 0.62) * (0.65 + arrow); a = inside * (0.20 + 0.45 * arrow) + inside * smoothstep(0.84, 0.97, abs(at.x)) * 0.8;
 } else {
  // A laser grid laid over the road, brighter as the blow comes closer.
  vec2 g = abs(fract(metres * 0.62) - 0.5);
  float grid = smoothstep(0.455, 0.49, max(g.x, g.y));
  float node = smoothstep(0.13, 0.05, length(0.5 - g));
  c = hot; a = inside * mix(0.24, 0.44, ready) * (0.85 + 0.15 * pulse);
  c = mix(c, vec3(1.0, 0.45, 0.42), grid); a = max(a, inside * grid * mix(0.42, 0.75, ready));
  c = mix(c, vec3(1.0, 0.9, 0.85), node * inside); a = max(a, inside * node * 0.85);
  if (strip > 0.5) {
   float rail = smoothstep(0.93, 0.96, abs(at.x)) * inside;
   float run = fract(metres.y * 0.16 + abs(at.x) * 0.55 - clock * 1.5);
   float chevron = smoothstep(0.03, 0.0, abs(run - 0.5) - 0.09) * step(abs(at.x), 0.80);
   c = mix(c, vec3(1.0, 0.72, 0.66), chevron); a = max(a, chevron * 0.72 * inside);
   c = mix(c, vec3(1.0, 0.86, 0.80), rail); a = max(a, rail);
  } else {
   float turn = atan(at.y, at.x) / 6.2832;
   for (int k = 0; k < 3; k++) {
    float f = float(k);
    float arcs = step(0.20 + 0.1 * f, fract(turn * (3.0 + f) + clock * (mod(f, 2.0) < 0.5 ? 0.28 : -0.40)));
    float hoop = ring(r, 0.42 + 0.20 * f, 0.016) * arcs;
    c = mix(c, vec3(1.0, 0.72, 0.68), hoop); a = max(a, hoop * 0.9);
   }
   // Cross hairs close in on the middle.
   float hair = max(smoothstep(0.02, 0.0, abs(at.x)), smoothstep(0.02, 0.0, abs(at.y))) * step(mix(0.62, 0.10, ready), r) * step(r, mix(0.88, 0.34, ready));
   c = mix(c, vec3(1.0, 0.95, 0.90), hair); a = max(a, hair);
   // The rim fills clockwise from the top.
   float from = fract(turn + 0.25);
   float rim = smoothstep(0.925, 0.94, r) * smoothstep(1.0, 0.985, r);
   c = mix(c, from < ready ? vec3(1.0, 0.95, 0.80) : hot * 1.15, rim); a = max(a, rim);
  }
 }
 ALBEDO = c;
 ALPHA = clamp(a, 0.0, 1.0) * (safe > 0.5 ? 1.0 : mix(0.52, 1.0, pulse));
}

shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A danger zone burned into the road. Round for shells and cannon fire, a
// strip for dives and drums. It cracks open and fills with light as the
// blow comes closer.
uniform float clock;
uniform float ready;   // 0 when it appears, 1 as it lands
uniform float strip;   // 1 for a strip
uniform vec2 span = vec2(1.0); // metres across and along
uniform vec3 hot : source_color = vec3(1.0, 0.24, 0.10);
uniform float safe;    // 1 paints a calm lane instead
varying vec2 at;
void vertex() { at = UV * 2.0 - 1.0; }
vec2 hash(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// Distance to the nearest crack between plates.
float cracks(vec2 p) {
 vec2 cell = floor(p); vec2 f = fract(p); float a = 8.0; float b = 8.0;
 for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
  vec2 g = vec2(float(x), float(y)); vec2 d = g + hash(cell + g) - f; float r = dot(d, d);
  if (r < a) { b = a; a = r; } else if (r < b) b = r;
 }
 return sqrt(b) - sqrt(a);
}
float ring(float r, float at_r, float w) { return smoothstep(w, 0.0, abs(r - at_r)); }
void fragment() {
 vec2 metres = at * span;
 float r = length(at);
 float edge = strip > 0.5 ? max(abs(at.x), 0.0) : r;
 float inside = strip > 0.5 ? smoothstep(1.0, 0.97, abs(at.x)) : smoothstep(1.0, 0.985, r);
 float pulse = 0.5 + 0.5 * sin(clock * mix(7.0, 20.0, ready));
 vec3 c = vec3(0.0); float a = 0.0;
 if (safe > 0.5) {
  float flow = fract(metres.y * 0.22 + abs(at.x) * 0.5 - clock * 1.1);
  float arrow = smoothstep(0.10, 0.0, abs(flow - 0.5) - 0.07) * smoothstep(0.92, 0.6, abs(at.x));
  c = vec3(0.30, 1.0, 0.62) * (0.65 + arrow); a = inside * (0.20 + 0.45 * arrow) + inside * smoothstep(0.84, 0.97, abs(at.x)) * 0.8;
 } else {
  // Scorched road, then molten seams that widen with time.
  float seam = cracks(metres * 0.62 + 3.0);
  float open = mix(0.03, 0.17, ready);
  float melt = smoothstep(open, 0.0, seam);
  float core = smoothstep(open * 0.45, 0.0, seam);
  float heat = strip > 0.5 ? 1.0 : smoothstep(1.05, 0.0, r);
  c = mix(vec3(0.10, 0.02, 0.02), hot, 0.30 + 0.25 * pulse * ready);
  a = inside * mix(0.42, 0.66, ready);
  c = mix(c, hot * 1.35, melt * (0.55 + 0.45 * heat));
  c = mix(c, vec3(1.0, 0.86, 0.45), core * (0.35 + 0.65 * ready));
  a = max(a, inside * melt * 0.95);
  if (strip > 0.5) {
   // Rails along both sides and chevrons that race toward her.
   float rail = smoothstep(0.90, 0.95, abs(at.x)) * inside;
   float run = fract(metres.y * 0.16 + abs(at.x) * 0.55 - clock * 1.5);
   float chevron = smoothstep(0.03, 0.0, abs(run - 0.5) - 0.10) * step(abs(at.x), 0.78);
   c = mix(c, vec3(1.0, 0.55, 0.30), chevron * 0.55); a = max(a, chevron * 0.62 * inside);
   c = mix(c, vec3(1.0, 0.72, 0.45), rail); a = max(a, rail);
  } else {
   float turn = atan(at.y, at.x);
   // Outer band of hazard chevrons, turning.
   float band = smoothstep(0.80, 0.815, r) * smoothstep(0.955, 0.94, r);
   float tick = fract(turn / 6.2832 * 20.0 + (r - 0.88) * 3.2 + clock * 0.35);
   float chevron = smoothstep(0.06, 0.0, abs(tick - 0.5) - 0.16);
   c = mix(c, vec3(1.0, 0.42, 0.22), band * chevron * 0.95); a = max(a, band * (0.45 + 0.5 * chevron));
   // Inner reticle turns the other way and closes in.
   float reach = mix(0.72, 0.16, ready);
   float arcs = ring(r, reach, 0.022) * step(0.22, fract(turn / 6.2832 * 4.0 - clock * 0.30));
   c = mix(c, vec3(1.0, 0.93, 0.80), arcs); a = max(a, arcs);
   // The countdown fills the rim clockwise from the top.
   float from = fract(turn / 6.2832 + 0.25);
   float rim = smoothstep(0.945, 0.955, r) * smoothstep(1.0, 0.99, r);
   vec3 paint = from < ready ? vec3(1.0, 0.90, 0.45) : hot;
   c = mix(c, paint * 1.1, rim); a = max(a, rim * (from < ready ? 1.0 : 0.75));
  }
 }
 ALBEDO = c;
 ALPHA = clamp(a, 0.0, 1.0);
}

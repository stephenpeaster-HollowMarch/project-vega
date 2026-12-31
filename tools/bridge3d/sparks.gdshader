shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// One spark of a firework (stage/sparks.gd), inked like everything else: dark rim,
// flat colour, white hot core. It shoots out, is held by the air, sinks, twinkles
// and burns out. Its whole way follows from the clock.
uniform float clock;
varying vec4 hue;
varying flat vec3 state; // how old (0 to 1), what it is, a random number
varying flat float slim;
void vertex() {
 vec3 way = MODEL_MATRIX[0].xyz, when = MODEL_MATRIX[1].xyz, at = MODEL_MATRIX[3].xyz;
 float s = clock - when.x;
 float u = s / when.y;
 float seed = MODEL_MATRIX[2].x;
 vec2 p = vec2(0.0), v = vec2(0.0, 1.0);
 float size = way.z, longer = 1.0;
 if (when.z < 0.5) { // the rocket itself
  float e = 1.0 - pow(1.0 - clamp(u, 0.0, 1.0), 1.9);
  p = way.xy * e + vec2(sin(s * 26.0) * size * 0.35, 0.0);
  v = way.xy;
  longer = 2.6;
 } else if (when.z < 1.5) {
  float held = 1.0 - exp(-3.4 * s);
  float reach = length(way.xy);
  p = way.xy * held + vec2(0.0, -0.34 * reach * s * s);
  v = way.xy * 3.4 * exp(-3.4 * s) + vec2(0.0, -0.68 * reach * s);
  longer = 1.0 + 3.4 * exp(-3.0 * s);
  size *= (1.0 - 0.55 * smoothstep(0.35, 1.0, u)) * (u > 0.55 ? 0.72 + 0.28 * sin(s * 38.0 + seed * 40.0) : 1.0);
 } else {
  size *= 0.55 + 0.45 * sqrt(clamp(u, 0.0, 1.0));
 }
 if (u < 0.0 || u >= 1.0) size = 0.0;
 vec2 along = normalize(v + vec2(0.0001));
 vec2 local = VERTEX.x * vec2(along.y, -along.x) * size + VERTEX.y * along * size * longer;
 vec2 q = p + local;
 vec3 world = at + vec3(1.0, 0.0, 0.0) * q.x + vec3(0.0, 0.9703, -0.2419) * q.y;
 VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
 hue = COLOR;
 state = vec3(u, when.z, seed);
 slim = longer;
}
void fragment() {
 vec2 p = (UV - 0.5) * 2.0;
 vec3 ink = vec3(0.045, 0.02, 0.11);
 vec3 c = ink;
 float a;
 if (state.y > 1.5) { // the pop: a drawn star that opens and is hollow at once
  float r = length(p), w = atan(p.y, p.x) + state.z * 6.0;
  float rim = mix(0.30, 1.0, pow(1.0 - abs(fract(w * 1.4324) * 2.0 - 1.0), 1.6)); // nine sharp points
  float hollow = smoothstep(0.35, 1.0, state.x) * 1.0;
  a = step(r, rim) * step(hollow * rim, r);
  c = r > rim * 0.94 ? ink : r > rim * 0.72 ? hue.rgb : vec3(1.0, 0.98, 0.90);
 } else {
  // A drop: round in front, drawn out behind. Slow ones become little stars.
  float star = state.y > 0.5 ? smoothstep(2.0, 1.25, slim) : 0.0;
  float back = clamp(0.5 - p.y * 0.5, 0.0, 1.0);
  float half_wide = mix(0.92, 0.18, back * back);
  float drop = max(abs(p.x) / half_wide, abs(p.y));
  drop = max(drop, length(vec2(p.x, max(0.0, (p.y - 0.35) * 1.4))) / 0.92);
  float four = pow(pow(abs(p.x), 0.62) + pow(abs(p.y), 0.62), 1.0 / 0.62) * 0.80;
  float d = mix(drop, four, step(0.5, star));
  a = step(d, 1.0);
  c = d > 0.86 ? mix(ink, hue.rgb, 0.25) : d > 0.42 ? hue.rgb * 1.12 : mix(hue.rgb, vec3(1.0, 0.99, 0.93), 0.90);
 }
 if (a < 0.5) discard;
 ALBEDO = c;
 ALPHA = 1.0;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The Dreadnought's artillery: painted missiles, smoke, blasts and craters,
// and the shadows and rings that show where a shell is about to land.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
varying flat vec4 cut;  // where the picture sits in the sheet, or -1, shape, progress, seed
varying flat vec4 tint;
varying float foot;  // height over the road, or high for anything lying on it
void vertex() {
 cut = INSTANCE_CUSTOM;
 tint = COLOR;
 foot = abs(normalize(MODEL_MATRIX[2].xyz).y) > 0.9 ? 9.0 : (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
 if (cut.x < 0.0) {
  vec2 p = UV * 2.0 - 1.0;
  float d = length(p);
  if (cut.y < 0.5) {
   // The missile's shadow: wide and faint while it is high, small and dark as it lands.
   float size = mix(0.95, 0.50, cut.z);
   ALBEDO = vec3(0.03, 0.02, 0.05);
   ALPHA = smoothstep(size, size * 0.35, d) * mix(0.25, 0.78, cut.z) * tint.a;
  } else if (cut.y < 1.5) {
   // One ring marks the blast. A second one closes in on it as a countdown.
   float w = fwidth(d) * 1.2;
   float ring = smoothstep(0.075 + w, 0.075, abs(d - 0.90));
   float dark = smoothstep(0.125 + w, 0.125, abs(d - 0.90)) * 0.55;
   // The rim is a cog of light that turns, faster as the shell comes down.
   float cog = fract(atan(p.y, p.x) / 6.2832 * 12.0 + clock * 2.4);
   ring *= mix(0.35, 1.0, smoothstep(0.02, 0.10, cog) * smoothstep(0.72, 0.64, cog));
   float inner = mix(0.10, 0.84, cut.z);
   float fill = smoothstep(inner + w, inner - w, d);
   float a = max(max(ring, dark), fill * mix(0.10, 0.34, cut.z));
   ALBEDO = mix(vec3(0.16, 0.0, 0.02), mix(tint.rgb, vec3(1.0, 0.92, 0.85), ring * smoothstep(0.80, 1.0, cut.z) * 0.6), max(ring, fill));
   // A white hairline keeps it readable without any colour.
   float hair = smoothstep(0.024 + w, 0.024, abs(d - 0.800));
   ALBEDO = mix(ALBEDO, vec3(1.0), hair);
   ALPHA = max(a, hair * 0.92) * tint.a;
   // Light runs in towards the point of impact.
   float wave = smoothstep(0.72, 0.98, fract(d * 1.7 + clock * 1.6)) * step(d, 0.79);
   ALBEDO = mix(ALBEDO, vec3(1.0, 0.55, 0.45), wave * 0.8);
   ALPHA = max(ALPHA, wave * 0.60 * tint.a);
   // Flash: the whole disc lights up and falls back.
   float lit = cut.w * step(d, 0.975);
   ALBEDO = mix(ALBEDO, mix(vec3(1.0, 0.20, 0.14), ALBEDO, 0.45 * max(ring, hair)), lit);
   ALPHA = max(ALPHA * mix(0.60, 1.0, cut.w), lit * mix(0.34, 0.58, cut.z) * tint.a);
  } else if (cut.y < 2.5) {
   // The rocket flame, wide at the nozzle.
   float along = UV.y;
   float flick = 0.85 + 0.15 * sin(cut.z * 90.0 + cut.w * 20.0);
   float half_w = mix(0.12, 0.62, pow(along, 0.7)) * flick;
   float body = smoothstep(half_w, half_w * 0.55, abs(p.x)) * smoothstep(0.0, 0.25, along);
   float core = smoothstep(half_w * 0.62, half_w * 0.25, abs(p.x)) * smoothstep(0.35, 0.75, along);
   ALBEDO = mix(vec3(1.0, 0.36, 0.05), vec3(1.0, 0.93, 0.62), core);
   ALPHA = body * tint.a;
  } else if (cut.y < 3.5) {
   // Warm light on the road and on his armour.
   ALBEDO = tint.rgb;
   ALPHA = pow(max(0.0, 1.0 - d), 1.7) * tint.a;
  } else if (cut.y < 4.5) {
   // The visor beam: a white core in a red sheath, shivering.
   float shiver = 0.92 + 0.08 * sin(UV.y * 60.0 - cut.z * 70.0);
   float x = abs(p.x) / shiver;
   float core = smoothstep(0.30, 0.16, x);
   float sheath = smoothstep(0.62, 0.34, x);
   ALBEDO = mix(tint.rgb, vec3(1.0, 0.96, 0.90), core);
   ALPHA = max(sheath, pow(max(0.0, 1.0 - x), 2.0) * 0.7) * tint.a;
  } else {
   // The band the beam will cut: thin edges, arrows running with the sweep
   // and a fill that follows them as the countdown.
   float edge = smoothstep(0.86, 0.90, abs(p.y));
   float lane = fract(UV.x * 7.0 - cut.w * 1.6 + abs(p.y) * 0.32);
   float arrow = smoothstep(0.0, 0.03, lane) * smoothstep(0.22, 0.19, lane) * step(abs(p.y), 0.72);
   float fill = smoothstep(cut.z + 0.02, cut.z - 0.02, UV.x);
   float hair = smoothstep(0.022, 0.012, abs(abs(p.y) - 0.845));
   ALBEDO = mix(mix(tint.rgb, vec3(1.0, 0.80, 0.74), arrow * 0.5), vec3(1.0), hair);
   ALPHA = max(max(edge * 0.95, hair * 0.92), max(arrow * 0.62, 0.10 + 0.26 * fill)) * tint.a;
  }
 } else {
  vec4 c = texture(sheet, cut.xy + UV * cut.zw);
  ALBEDO = c.rgb * tint.rgb;
  // Nothing ends in a straight line where it meets the road.
  ALPHA = c.a * tint.a * smoothstep(0.02, 0.9, foot);
 }
}

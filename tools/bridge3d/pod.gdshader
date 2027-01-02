shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
// A weapon canister on the road. Part 0 is the canister, part 1 the light
// around it with rising sparks, part 2 its ring, glow and shadow on the ground.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform int part;
uniform float kind;
uniform float turn;
uniform float shown = 1.0;
uniform float land;
uniform float clock;
uniform float blob = 1.0; // the round dark spot under it, before it had a shadow of its own
uniform vec3 tint : source_color;
void fragment() {
 vec2 p = (UV - 0.5) * 2.0;
 if (part == 0) {
  vec2 cell = vec2(floor(mod(turn, 1.0) * 16.0), kind);
  vec4 c = texture(sheet, (cell + clamp(UV, vec2(0.01), vec2(0.99))) / vec2(16.0, 4.0));
  ALBEDO = c.rgb;
  ALPHA = c.a * shown;
 } else if (part == 1) {
  // Two flat steps of light, no soft fog.
  float far = length(p * vec2(1.0, 0.92));
  float light = 0.20 * smoothstep(0.62, 0.57, far) + 0.22 * smoothstep(0.44, 0.40, far);
  float spark = 0.0;
  for (int i = 0; i < 6; i++) {
   float t = fract(clock * 0.7 + float(i) * 0.37);
   vec2 at = vec2(sin(float(i) * 2.4 + clock) * 0.50, 0.62 - 1.30 * t);
   float size = 0.040 * (1.0 - t);
   spark = max(spark, smoothstep(size + 0.012, size, length(p - at)) * (1.0 - t));
  }
  ALBEDO = mix(tint, mix(tint, vec3(1.0), 0.5), spark);
  ALPHA = max(light, spark) * shown;
 } else if (part == 3) {
  // Its shadow: the same drawing, dark as the soldiers' shadows, soft at the rim.
  vec2 cell = vec2(floor(mod(turn, 1.0) * 16.0), kind);
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = textureLod(sheet, (cell + clamp(UV, vec2(0.02), vec2(0.98))) / vec2(16.0, 4.0), 2.3).a * 0.50 * shown;
 } else {
  float far = length(p);
  float at = 0.52 + 0.030 * sin(clock * 4.0) + 0.40 * land;
  float line = smoothstep(0.050, 0.030, abs(far - at));
  float halo = 0.30 * smoothstep(0.13, 0.10, abs(far - at));
  float pool = (0.30 + 0.08 * sin(clock * 5.0)) * smoothstep(0.86, 0.80, far);
  float dark = 0.42 * blob * smoothstep(0.34, 0.27, far);
  float light = max(max(line, halo), pool);
  ALPHA = clamp(light + dark, 0.0, 1.0) * shown;
  ALBEDO = mix(tint, vec3(0.03, 0.03, 0.09), dark / max(light + dark, 0.001));
 }
}

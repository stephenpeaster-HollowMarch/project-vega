shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Freed soldiers on their way back to the squad, one baked frame per quad.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
const float TILT = 0.2443461;
varying float shown;
varying float hot;
varying float shade;
const vec2 SUN = vec2(0.42, 0.53);
void vertex() {
 // custom: 1 to mirror, stride, opacity, glow of the broken bars
 float u = INSTANCE_CUSTOM.x > 0.5 ? 1.0 - UV.x : UV.x;
 UV = vec2((u + floor(fract(INSTANCE_CUSTOM.y) * 8.0)) / 8.0, UV.y);
 float h = VERTEX.y - 0.094;
 VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.2;
 shade = UV2.x;
 if (shade > 0.5) {
  float up = max(h, 0.0);
  float squeeze = length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.0001);
  VERTEX = vec3(UV2.y + SUN.x * up * squeeze, 0.006, SUN.y * up) + vec3(0.0, sin(TILT), cos(TILT)) * 0.2;
 }
 shown = INSTANCE_CUSTOM.z;
 hot = INSTANCE_CUSTOM.w;
}
void fragment() {
 if (shade > 0.5) {
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = textureLod(sheet, UV, 3.0).a * 0.45 * shown;
 } else {
  vec4 c = texture(sheet, UV);
  ALBEDO = mix(c.rgb * 1.06, vec3(0.75, 0.95, 1.0), hot * 0.75);
  ALPHA = c.a * shown;
 }
}

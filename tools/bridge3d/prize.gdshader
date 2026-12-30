shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// The special soldier who drops out of the gold after a boss: one picture of the
// squad's sheet. His shadow stays on the road while he is in the air.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 cell;
uniform float lift;
uniform float hot;
const float TILT = 0.2443461;
const vec2 SUN = vec2(0.42, 0.53);
varying float shade;
void vertex() {
 UV = (UV + cell) / vec2(8.0, 6.0);
 float h = VERTEX.y - 0.094;
 shade = UV2.x;
 if (shade > 0.5) {
  float size = length(MODEL_MATRIX[1].xyz);
  float up = max(h, 0.0);
  float squeeze = size / max(length(MODEL_MATRIX[0].xyz), 0.0001);
  VERTEX = vec3(UV2.y + (SUN.x * up + SUN.x * lift / size) * squeeze, 0.006 - lift / size, SUN.y * up + SUN.y * lift / size);
 } else VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT));
}
void fragment() {
 if (shade > 0.5) {
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = textureLod(sheet, UV, 3.0).a * mix(0.45, 0.20, clamp(lift * 0.12, 0.0, 1.0));
 } else {
  vec4 c = texture(sheet, UV);
  ALBEDO = mix(c.rgb * 1.06, vec3(1.0, 0.86, 0.45), hot * 0.6);
  ALPHA = c.a;
 }
}

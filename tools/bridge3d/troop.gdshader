shader_type spatial;
// It fills the depth buffer, so nobody behind it shows through its body.
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
// The big and the fast ones of the later armies: filmed, one card each, with
// its shadow laid along the road. COLOR: glow and its strength. Custom: cell,
// how high it flies, whether it is the shadow, how hard it was just hit.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
const float TILT = 0.2443461;
const float FOOT = 0.05;
varying flat vec4 cut;
varying flat vec4 glow;
varying vec3 lamp;
varying vec3 hue;
varying float haze;
varying float rise;
varying vec2 across;
void vertex() {
 cut = INSTANCE_CUSTOM;
 glow = COLOR;
 across = vec2(UV.x * 2.0 - 1.0, 0.9 - 1.8 * UV.y);
 float h = VERTEX.y + 0.5 - FOOT;
 rise = h;
 float squeeze = length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.0001);
 if (cut.z > 0.5) {
  float up = max(h, 0.0) + cut.y;
  VERTEX = vec3(VERTEX.x + SUN.x * up * squeeze, 0.02, SUN.y * up);
 } else VERTEX = vec3(VERTEX.x, (h + cut.y) * cos(TILT), -(h + cut.y) * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.03;
 haze = 0.34 * smoothstep(20.0, 130.0, -MODEL_MATRIX[3].z);
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
void fragment() {
 float cell = floor(cut.x + 0.5);
 vec2 at = (vec2(mod(cell, 8.0), floor(cell / 8.0)) + clamp(UV, vec2(0.008), vec2(0.992))) / vec2(8.0, 4.0);
 if (cut.z > 0.5) {
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = textureLod(sheet, at, 2.4 + cut.y * 4.0).a * mix(0.66, 0.40, clamp(rise, 0.0, 1.0)) * (1.0 - haze * 2.0) * (1.0 - 0.45 * min(cut.y * 3.0, 1.0));
 } else {
  vec4 c = texture(sheet, at);
  vec2 n = clamp(across * vec2(1.8, 0.8), -1.0, 1.0);
  c.rgb = lamplit(sunlit(c.rgb, n), lamp, hue, n);
  c.rgb += glow.rgb * glow.a * (0.10 + 1.9 * c.rgb);
  // Struck: the light plates burn, its drawing stays.
  c.rgb += vec3(1.0, 0.78, 0.45) * cut.w * (0.10 + 1.1 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
  ALBEDO = mix(c.rgb, vec3(0.42, 0.63, 0.86), haze);
  ALPHA = c.a;
 }
}

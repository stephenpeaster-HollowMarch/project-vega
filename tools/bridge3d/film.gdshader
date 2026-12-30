shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
// One frame of the commander, cut from video, on a quad that faces the lens.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect; // where the frame sits in the sheet, 0 to 1
uniform vec4 box;  // left, bottom, width and height on the ground, in metres
uniform float glow;
uniform float fine = 2.0; // larger drawings need softer steps
uniform vec2 sway = vec2(0.0, 1.0); // between two drawings: how far she leans on, how tall she is
uniform float burn; // white-hot at the moment of a direct hit
uniform vec3 heat : source_color;
uniform vec4 surge : source_color;
varying vec3 lamp;
varying vec3 hue;
const float TILT = 0.2443461;
varying float shade;
varying float rise;
void vertex() {
 vec2 p = box.xy + vec2(UV.x, 1.0 - UV.y) * box.zw;
 p = vec2(p.x + sway.x * p.y, p.y * sway.y);
 UV = rect.xy + UV * rect.zw;
 shade = UV2.x;
 rise = p.y;
 if (shade > 0.5) {
  float up = max(p.y + 0.12, 0.0);
  VERTEX = vec3(p.x + SUN.x * up, 0.02, SUN.y * up) + vec3(0.0, sin(TILT), cos(TILT)) * 0.05;
 } else
 VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
void fragment() {
 if (shade > 0.5) {
  float soft = textureLod(sheet, UV, 2.0 + 0.5 * clamp(rise, 0.0, 4.0)).a;
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = soft * mix(0.74, 0.40, smoothstep(0.0, 1.6, rise));
 } else {
 vec4 c = texture(sheet, UV);
 // Muzzle light warms the side that faces it.
 ALBEDO = c.rgb + heat * glow * c.rgb * 0.8;
 ALBEDO = mix(ALBEDO, vec3(1.0, .86, .82), burn);
 ALBEDO += surge.rgb * surge.a * (0.25 + 0.7 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
 // Her outline, softly, tells which way each part of her faces.
 vec2 n = vec2(0.0);
 for (int k = 1; k <= 4; k++) {
  vec2 off = rect.zw * vec2(0.022 * box.w / box.z, 0.022) * float(k);
  n += vec2(textureLod(sheet, UV - vec2(off.x, 0.0), fine).a - textureLod(sheet, UV + vec2(off.x, 0.0), fine).a, textureLod(sheet, UV + vec2(0.0, off.y), fine).a - textureLod(sheet, UV - vec2(0.0, off.y), fine).a);
 }
 // Where the outline says nothing, she is as round as a column.
 n = clamp(n * 0.36 + vec2(((UV.x - rect.x) / rect.z * 2.0 - 1.0) * 0.5, 0.0), -1.0, 1.0);
 // Her own colours stay hers: half of what the armour around her takes.
 ALBEDO = lamplit(sunlit(ALBEDO, n), lamp * 0.45, hue, n);
 ALPHA = c.a;
 }
}

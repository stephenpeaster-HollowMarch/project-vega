shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
// The Dreadnought's second round, straight from film: the picture on top, his
// outline below it at half size.
uniform sampler2D film : source_color, filter_linear, repeat_disable;
uniform sampler2D plain : filter_linear, repeat_disable; // the same film, for the outline
uniform vec4 box; // left, bottom, width and height, in metres from his feet
uniform float dust; // 1 when dust lies at his feet: it thins out toward the floor, which would cut it off
uniform float burn; // white-hot when he is hit hard
uniform vec4 surge : source_color;
varying vec3 lamp;
varying vec3 hue;
varying float shade;
varying float rise;
const float TILT = 0.2443461;
float outline(vec2 at) {
 at = clamp(at, vec2(0.002), vec2(0.998));
 return texture(plain, vec2(at.x * 0.5, 0.66667 + at.y * 0.33333)).r;
}
void vertex() {
 vec2 p = box.xy + vec2(UV.x, 1.0 - UV.y) * box.zw;
 shade = UV2.x;
 rise = p.y;
 if (shade > 0.5) {
  float up = max(p.y + 0.12, 0.0);
  VERTEX = vec3(p.x + SUN.x * up, 0.02, SUN.y * up) + vec3(0.0, sin(TILT), cos(TILT)) * 0.05;
 } else VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
void fragment() {
 if (shade > 0.5) {
  vec2 w = vec2(0.008);
  float soft = (outline(UV) * 2.0 + outline(UV + w) + outline(UV - w) + outline(UV + vec2(w.x, -w.y)) + outline(UV - vec2(w.x, -w.y))) / 6.0;
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = soft * 0.40 * mix(1.0, smoothstep(0.2, 3.2, rise), dust);
 } else {
  vec2 at = clamp(UV, vec2(0.002), vec2(0.998));
  vec3 c = texture(film, vec2(at.x, at.y * 0.66667)).rgb;
  vec2 n = vec2((UV.x - 0.5) * 1.2, 0.0);
  c = lamplit(c, lamp * 0.35, hue, clamp(n, -1.0, 1.0));
  c = mix(c, vec3(1.0, 0.90, 0.84), burn);
  c += surge.rgb * surge.a * (0.25 + 0.7 * dot(c, vec3(0.3, 0.59, 0.11)));
  ALBEDO = c;
  ALPHA = smoothstep(0.10, 0.90, outline(UV)) * mix(1.0, smoothstep(0.0, 1.3, rise), dust);
 }
}

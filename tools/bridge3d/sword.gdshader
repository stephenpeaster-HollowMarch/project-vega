shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "light.gdshaderinc"
// The Dreadnought's second round, straight from film: the picture on top, his
// outline below it at half size.
uniform sampler2D film : source_color, filter_linear, repeat_disable;
uniform sampler2D plain : filter_linear, repeat_disable; // the same film, for the outline
uniform vec4 box; // left, bottom, width and height, in metres from his feet
uniform float hop; // how high he is in the air, his shadow stays on the road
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
 shade = UV2.x;
 float foot = box.y + hop * (1.0 - shade);
 // The middle row of corners lies exactly at the road.
 if (UV2.y > 0.5) UV.y = clamp(1.0 + foot / box.w, 0.0, 1.0);
 vec2 p = vec2(box.x + UV.x * box.z, foot + (1.0 - UV.y) * box.w);
 rise = p.y;
 if (shade > 0.5) {
  float up = max(p.y + 0.12, 0.0);
  VERTEX = vec3(p.x + SUN.x * up, 0.02, SUN.y * up) + vec3(0.0, sin(TILT), cos(TILT)) * 0.05;
 } else {
  VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
  // What is drawn lower than his soles stands nearer to us: it lies on the road there, seen at the same
  // place. Before, the road cut it off like a ruler: the tip of the shield, the point of the sword.
  if (p.y < -0.0001) {
   vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, eye = CAMERA_POSITION_WORLD;
   float road = MODEL_MATRIX[3].y + 0.10 * sin(TILT);
   VERTEX = eye + (at - eye) * ((eye.y - road) / (eye.y - at.y)) - MODEL_MATRIX[3].xyz;
  }
 }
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
  // Where the shield has nothing of him behind it, the film is plain deep blue. It is glass: the road shows through, tinted.
  float glass = smoothstep(0.14, 0.32, c.b - 1.6 * max(c.r, c.g));
  c = mix(c, vec3(0.20, 0.50, 0.95), glass);
  vec2 n = vec2((UV.x - 0.5) * 1.2, 0.0);
  c = lamplit(c, lamp * 0.35, hue, clamp(n, -1.0, 1.0));
  c = mix(c, vec3(1.0, 0.90, 0.84), burn);
  c += surge.rgb * surge.a * (0.25 + 0.7 * dot(c, vec3(0.3, 0.59, 0.11)));
  ALBEDO = c;
  ALPHA = smoothstep(0.10, 0.90, outline(UV)) * mix(1.0, smoothstep(0.0, 1.3, rise), dust) * (1.0 - 0.60 * glass);
 }
}

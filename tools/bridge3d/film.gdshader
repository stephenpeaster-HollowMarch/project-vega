shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
// One frame of the commander, cut from video, on a quad that faces the lens.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect; // where the frame sits in the sheet, 0 to 1
uniform vec4 box;  // left, bottom, width and height on the ground, in metres
uniform float glow;
uniform float burn; // white-hot at the moment of a direct hit
uniform vec3 heat : source_color;
uniform vec4 surge : source_color;
uniform vec4 fires[8]; // what burns nearby: x, z, reach, strength
float firelight(vec3 at) {
 float sum = 0.0;
 for (int i = 0; i < 8; i++) {
  vec2 way = (at.xz - fires[i].xy) / fires[i].z;
  sum += fires[i].w * exp(-dot(way, way));
 }
 return min(sum, 1.7) * mix(1.0, 0.55, clamp(at.y / 5.5, 0.0, 1.0));
}
varying float warm;
const float TILT = 0.2443461;
const vec2 SUN = vec2(0.42, 0.53);
varying float shade;
varying float rise;
void vertex() {
 vec2 p = box.xy + vec2(UV.x, 1.0 - UV.y) * box.zw;
 UV = rect.xy + UV * rect.zw;
 shade = UV2.x;
 rise = p.y;
 if (shade > 0.5) {
  float up = max(p.y + 0.12, 0.0);
  VERTEX = vec3(p.x + SUN.x * up, 0.02, SUN.y * up) + vec3(0.0, sin(TILT), cos(TILT)) * 0.05;
 } else
 VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
 warm = firelight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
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
 float lum = dot(ALBEDO, vec3(0.3, 0.59, 0.11));
 ALBEDO = mix(ALBEDO, ALBEDO * vec3(1.35, 0.92, 0.66), min(warm * 0.5, 0.6)) + vec3(1.0, 0.44, 0.12) * warm * (0.06 + 0.50 * lum);
 ALPHA = c.a;
 }
}

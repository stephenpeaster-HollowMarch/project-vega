shader_type spatial;
render_mode unshaded, cull_back;
// The plasma sword as on his sheet: one broad straight blade with one point, white hot inside, orange and red
// toward the rim, in flat steps. The steps breathe and run toward the point. UV.x is across in half widths,
// UV.y along from the arm (0) to the point (1).
#include "res://stage/body_behind.gdshaderinc"
uniform float tip = 0.80;
void vertex() { POSITION = behind_her(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y, 0.0, above(UV.y)); }
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float mist(vec2 p) {
 vec2 i = floor(p), f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
 float half_w = UV.y < tip ? 1.0 : (1.0 - UV.y) / (1.0 - tip);
 float in_it = half_w - abs(UV.x);
 in_it += (mist(vec2(UV.y * 9.0 - TIME * 5.5, UV.x * 1.5 + 3.0)) - 0.5) * 0.17;
 float w = max(fwidth(in_it), 0.004);
 vec3 c = vec3(0.86, 0.13, 0.03);
 c = mix(c, vec3(1.0, 0.42, 0.08), smoothstep(0.13 - w, 0.13 + w, in_it));
 c = mix(c, vec3(1.0, 0.72, 0.28), smoothstep(0.29 - w, 0.29 + w, in_it));
 c = mix(c, vec3(1.0, 0.965, 0.86), smoothstep(0.43 - w, 0.43 + w, in_it));
 // pale streaks in the core
 float vein = mist(vec2(UV.x * 3.2 + 7.0, UV.y * 4.5 - TIME * 3.4));
 c = mix(c, vec3(1.0, 0.89, 0.62), smoothstep(0.66, 0.69, vein) * smoothstep(0.50, 0.54, in_it));
 // Inside the torn cuff it glows orange, in the same flat steps as its rim: white there looked like a hole through the arm.
 float deep_in = UV.y + (mist(vec2(UV.x * 2.5, UV.y * 9.0 - TIME * 5.5)) - 0.5) * 0.035;
 float wd = max(fwidth(deep_in), 0.003);
 c = mix(vec3(1.0, 0.72, 0.28), c, smoothstep(0.262 - wd, 0.262 + wd, deep_in));
 c = mix(vec3(1.0, 0.42, 0.08), c, smoothstep(0.232 - wd, 0.232 + wd, deep_in));
 ALBEDO = c;
}

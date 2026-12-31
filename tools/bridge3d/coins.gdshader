shader_type spatial;
render_mode unshaded, cull_back, skip_vertex_transform, depth_draw_always; // drawn after the night, so it stays bright
#include "gold.gdshaderinc"
// The coin flood. Every coin is a solid struck coin. It breaks out of a digit,
// falls, bounces off the road, comes to rest on the pile, and in the end flies
// to her. The whole way follows from the clock, nothing is moved from outside.
// The instance carries its way: column 0 where it starts, column 1 when it is
// born, how long it falls and when it leaves, column 2 its size, a random
// number and how deep it lies in the pile, column 3 where it comes to rest.
uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
uniform float clock; // seconds since the digits began to crumble
uniform vec3 her; // her chest
uniform float fly = 0.55;
varying vec3 at;
varying vec3 face_x;
varying vec3 face_y;
varying vec3 face_z;
varying vec3 lamp;
varying vec3 hue;
varying float deep;
varying float high;
varying vec3 local_n;
float rnd(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
mat3 around(vec3 a, float t) {
 float c = cos(t), s = sin(t), k = 1.0 - c;
 return mat3(vec3(a.x * a.x * k + c, a.x * a.y * k + a.z * s, a.x * a.z * k - a.y * s), vec3(a.x * a.y * k - a.z * s, a.y * a.y * k + c, a.y * a.z * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, a.z * a.z * k + c));
}
float hop(float s, float start, float time) { float u = clamp((s - start) / time, 0.0, 1.0); return 4.0 * u * (1.0 - u); }
void vertex() {
 vec3 start = MODEL_MATRIX[0].xyz, when = MODEL_MATRIX[1].xyz, rest = MODEL_MATRIX[3].xyz;
 float size = MODEL_MATRIX[2].x, seed = MODEL_MATRIX[2].y;
 deep = MODEL_MATRIX[2].z;
 float s = clock - when.x;
 float settle = 0.62;
 // Under the digit first, then outward over the road.
 vec3 hit = vec3(mix(start.x, rest.x, 0.42), rest.y, mix(start.z, rest.z, 0.62));
 vec3 p;
 if (s < when.y) {
  float u = clamp(s / when.y, 0.0, 1.0);
  p = mix(start, hit, u);
  p.y += 0.5 * 25.0 * when.y * when.y * u * (1.0 - u);
 } else {
  float b = s - when.y;
  p = mix(hit, rest, 1.0 - exp(-b * 5.5));
  float up = (0.35 + 1.15 * rnd(seed + 0.3)) * (1.0 - 0.6 * deep);
  p.y = mix(p.y, rest.y, 1.0) + up * hop(b, 0.0, 0.30) + up * 0.28 * hop(b, 0.30, 0.18) + up * 0.08 * hop(b, 0.48, 0.10);
 }
 // It spins until it lies: turned by what is left of its way.
 float todo = max(0.0, when.y + settle - s);
 float angle = todo * (7.0 + 9.0 * rnd(seed + 1.7));
 vec3 axis = normalize(vec3(rnd(seed + 2.1) - 0.5, rnd(seed + 3.3) - 0.5, rnd(seed + 4.9) - 0.5) + vec3(0.02));
 float tip = (rnd(seed + 5.5) - 0.5) * mix(0.25, 1.15, deep);
 float turn = rnd(seed + 6.1) * 6.2831853;
 // Lying down, the struck face looks at the sky.
 mat3 lie = around(vec3(0.0, 1.0, 0.0), turn) * around(vec3(1.0, 0.0, 0.0), -1.5707963 + tip);
 float u = clamp((clock - when.z) / fly, 0.0, 1.0);
 if (u > 0.0) {
  float e = u * u * (3.0 - 2.0 * u);
  float curl = seed * 6.2831853 + u * 6.0;
  float wide = 1.3 * sin(3.14159 * u);
  p = mix(p, her, e) + vec3(cos(curl) * wide, 2.3 * sin(3.14159 * u) + sin(curl) * wide * 0.4, 0.0);
  angle += u * u * 11.0;
  size *= 1.0 - 0.45 * u * u;
 }
 if (s < 0.0 || u >= 1.0) size = 0.0;
 mat3 spin = around(axis, angle) * lie;
 high = p.y - rest.y;
 vec3 v = spin * (VERTEX * size);
 local_n = NORMAL;
 face_x = spin[0];
 face_y = spin[1];
 face_z = spin[2];
 at = p + v;
 VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
 vec3 cast;
 lamp = lamplight(at, cast);
 hue = cast;
}
void fragment() {
 vec3 n;
 float worn = 1.0;
 if (UV.x < 1.5) {
  vec4 struck = texture(relief, UV);
  vec3 q = struck.rgb * 2.0 - 1.0;
  float side = sign(local_n.z);
  n = normalize(face_x * q.x * side + face_y * q.y + face_z * q.z * side);
  worn = mix(0.55, 1.0, smoothstep(0.42, 0.68, struck.a));
 } else {
  // The milled edge.
  vec3 q = normalize(local_n + vec3(-local_n.y, local_n.x, 0.0) * 0.55 * sin(UV.x * 6.2831853 * 60.0));
  n = normalize(face_x * q.x + face_y * q.y + face_z * q.z);
 }
 ALBEDO = gold(n, normalize(CAMERA_POSITION_WORLD - at), 2.2, lamp, hue) * worn * mix(1.0, 0.55, deep);
 ALPHA = 1.0;
}

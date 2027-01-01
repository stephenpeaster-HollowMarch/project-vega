shader_type spatial;
render_mode unshaded, cull_front;
// The ink line around him: the same body a little larger, only its far side, always the same width on the screen.
// TANGENT carries the smoothed normal, so the line has no gaps at hard edges.
#include "res://stage/body_behind.gdshaderinc"
uniform float wide = 2.3;
uniform float arm = 0.0;
uniform float blade = 0.0; // 1 for the line round the blade
uniform vec3 ink : source_color = vec3(0.255, 0.19, 0.245);
void vertex() {
 vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
 vec3 n = normalize(mat3(MODELVIEW_MATRIX) * TANGENT);
 float px = -p.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
 p.xyz += n * px * wide * VIEWPORT_SIZE.y / 960.0;
 // a hair deeper than the body itself, so that it never shows through
 vec4 deep = behind_her(PROJECTION_MATRIX, p.xyz, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y, 0.07, blade * above(UV.y) + arm * ABOVE * toward * whole_arm);
 POSITION = PROJECTION_MATRIX * p;
 POSITION.z = deep.z / deep.w * POSITION.w;
}
void fragment() { ALBEDO = ink; }

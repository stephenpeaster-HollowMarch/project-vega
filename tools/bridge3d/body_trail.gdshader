shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The path of the blade: a drawn crescent in flat steps, the colours come with the points. Behind the heroine like he is.
#include "res://stage/body_behind.gdshaderinc"
uniform float back = 0.10; // how far behind the blade it lies
void vertex() { POSITION = behind_her(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y, back, 0.0); }
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ALPHA = COLOR.a; }

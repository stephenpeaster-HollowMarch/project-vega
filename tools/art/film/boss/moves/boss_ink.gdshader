shader_type spatial;
render_mode unshaded, cull_front;
// The ink line around him: the same body a little larger, only its far side, always the same width on the screen.
// TANGENT carries the smoothed normal, so the line has no gaps at hard edges.
uniform float wide = 2.3;
void vertex() {
 vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
 vec3 n = normalize(mat3(MODELVIEW_MATRIX) * TANGENT);
 float px = -p.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
 p.xyz += n * px * wide * VIEWPORT_SIZE.y / 960.0;
 POSITION = PROJECTION_MATRIX * p;
}
void fragment() { ALBEDO = vec3(0.055, 0.03, 0.05); }

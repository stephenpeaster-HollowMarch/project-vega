shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, shadows_disabled;
// Heat round the plasma: the blade once more, wider, in one flat see-through step with a restless edge.
#include "res://stage/body_behind.gdshaderinc"
uniform float wide = 9.0;
uniform vec4 tone : source_color = vec4(1.0, 0.45, 0.12, 0.34);
void vertex() {
 vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
 vec3 n = normalize(mat3(MODELVIEW_MATRIX) * TANGENT);
 float px = -p.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
 float lick = 1.0 + 0.30 * sin(UV.y * 34.0 - TIME * 17.0 + UV.x * 2.0) + 0.16 * sin(UV.y * 71.0 - TIME * 29.0);
 p.xyz += n * px * wide * lick * VIEWPORT_SIZE.y / 960.0;
 vec4 deep = behind_her(PROJECTION_MATRIX, p.xyz, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y, 0.12 - above(UV.y));
 POSITION = PROJECTION_MATRIX * p;
 POSITION.z = deep.z / deep.w * POSITION.w;
}
void fragment() { ALBEDO = tone.rgb; ALPHA = tone.a; }

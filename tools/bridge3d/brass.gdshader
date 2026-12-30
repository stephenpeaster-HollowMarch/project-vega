shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "brass_way.gdshaderinc"
varying vec3 at;
varying vec3 facing;
varying vec3 lamp;
varying vec3 hue;
void vertex() {
 vec3 p; mat3 spin;
 float size = way_of(MODEL_MATRIX, p, spin);
 at = p + spin * (VERTEX * vec3(1.0, 1.0, 1.0) * size);
 facing = spin * NORMAL;
 VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
 vec3 cast;
 lamp = lamplight(at, cast);
 hue = cast;
}
void fragment() {
 vec3 view = normalize(CAMERA_POSITION_WORLD - at);
 vec3 n = normalize(facing);
 vec3 c = gold(n, view, 2.0, lamp, hue) * vec3(1.06, 0.98, 0.86);
 // Black with powder inside the mouth, and a little on the neck.
 c *= mix(1.0, 0.10, UV.x) * mix(1.0, 0.72, smoothstep(0.80, 1.0, UV.y));
 ALBEDO = c;
}

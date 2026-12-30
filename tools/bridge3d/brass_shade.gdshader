shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, depth_draw_never, shadows_disabled;
#include "brass_way.gdshaderinc"
// Its shadow on the road, smaller and fainter the higher it is.
varying float faint;
void vertex() {
 vec3 p; mat3 spin;
 float size = way_of(MODEL_MATRIX, p, spin);
 vec3 v = p + spin * (VERTEX * size);
 vec3 on = vec3(v.x + SUN.x * v.y, 0.012, v.z + SUN.y * v.y);
 faint = 1.0 - smoothstep(0.0, 4.5, p.y);
 VERTEX = (VIEW_MATRIX * vec4(on, 1.0)).xyz;
}
void fragment() {
 ALBEDO = vec3(0.055, 0.076, 0.16);
 ALPHA = 0.16 + 0.30 * faint;
}

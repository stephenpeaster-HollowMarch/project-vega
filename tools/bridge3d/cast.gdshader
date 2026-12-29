shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;
// Lays a skinned body flat on the road along the sun, the same sun that casts
// the shadows of the squad. The stencil lets every point darken only once.
stencil_mode read, write, compare_not_equal, 7;
const vec2 SUN = vec2(0.42, 0.53);
varying float rise;
void vertex() {
 rise = max(VERTEX.y, 0.0);
 VERTEX = vec3(VERTEX.x + SUN.x * rise, 0.045, VERTEX.z + SUN.y * rise);
}
void fragment() {
 ALBEDO = vec3(0.055, 0.076, 0.16);
 ALPHA = mix(0.66, 0.40, smoothstep(0.0, 9.0, rise));
}

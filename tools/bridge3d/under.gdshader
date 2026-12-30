shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The shadow of a long roller, darkest where the iron touches the road.
void fragment() {
 float along = UV.y; // 0 behind it, 1 where the shadow ends
 ALBEDO = vec3(0.03, 0.035, 0.07);
 ALPHA = 0.78 * smoothstep(0.0, 0.30, along) * pow(1.0 - smoothstep(0.34, 1.0, along), 1.4);
}

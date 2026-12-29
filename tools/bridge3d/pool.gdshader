shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A soft shadow under something large.
void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float far = smoothstep(1.0, 0.25, length(p));
 float near = smoothstep(0.62, 0.10, length((p + vec2(0.22, 0.34)) / vec2(1.0, 0.72)));
 ALBEDO = vec3(0.055, 0.076, 0.16);
 ALPHA = clamp(far * 0.42 + near * 0.38, 0.0, 0.74);
}

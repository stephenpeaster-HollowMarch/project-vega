shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The drawn lightning of the game (surge.png) in the pale blue of his sheet: it jumps from his torn arm to the collar.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cut;
void vertex() { cut = INSTANCE_CUSTOM; }
void fragment() {
 vec4 c = texture(sheet, cut.xy + UV * cut.zw);
 float light = dot(c.rgb, vec3(0.3, 0.59, 0.11));
 ALBEDO = mix(vec3(0.10, 0.52, 0.95), vec3(0.90, 1.0, 1.0), smoothstep(0.45, 0.80, light));
 ALPHA = c.a;
}

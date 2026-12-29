shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The Queen's filmed effects: acid, drones, and the shadow she throws.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cut;
varying flat vec4 tint;
void vertex() { cut = INSTANCE_CUSTOM; tint = COLOR; }
void fragment() {
 vec4 c = texture(sheet, cut.xy + UV * cut.zw);
 ALBEDO = c.rgb * tint.rgb;
 ALPHA = c.a * tint.a;
}

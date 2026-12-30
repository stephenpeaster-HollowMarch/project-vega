shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Her great power, drawn: arcs, the aura, the marks they burn. Custom: where the
// picture lies in the sheet. A negative width mirrors it.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cut;
varying flat vec4 tint;
void vertex() { cut = INSTANCE_CUSTOM; tint = COLOR; }
void fragment() {
 vec4 c = texture(sheet, cut.xy + UV * cut.zw);
 ALBEDO = c.rgb * tint.rgb;
 ALPHA = c.a * tint.a;
}

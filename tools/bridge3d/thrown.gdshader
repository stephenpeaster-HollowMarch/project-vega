shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A soldier in the air, one drawing of the sheet. Custom: where the drawing sits (x, y), how wide it is, and how
// white-hot he is at the moment of the blow. The sheet is twice as wide as it is high.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cut;
varying flat vec4 tint;
void vertex() { cut = INSTANCE_CUSTOM; tint = COLOR; }
void fragment() {
 vec2 shape = vec2(textureSize(sheet, 0));
 vec2 q = clamp(UV, 0.004, 0.996);
 vec4 c = texture(sheet, cut.xy + q * vec2(cut.z, cut.z * shape.x / shape.y));
 ALBEDO = c.rgb * tint.rgb * (1.0 + 6.0 * cut.w);
 ALPHA = c.a * tint.a;
}

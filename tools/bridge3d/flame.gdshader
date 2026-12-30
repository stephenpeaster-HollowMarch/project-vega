shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The flamethrower as one hand drawn flame (tools/art/toon_fire.py): sixteen
// pictures in a loop, shown one after the other, never melted together.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float shot;
uniform float dry; // 0 at full power, 1 when it has run out
void fragment() {
 vec2 at = clamp(UV, vec2(0.006, 0.003), vec2(0.994, 0.997));
 vec4 c = texture(sheet, (vec2(mod(shot, 4.0), floor(shot * 0.25)) + at) * 0.25);
 ALBEDO = c.rgb;
 ALPHA = c.a * step(dry * 0.9, 1.0 - UV.y + 0.25);
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The Queen's shadow on the road, blurred while she is high.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float dark = 0.5;
uniform float blur = 0.01;
float shape(vec2 at) {
 vec2 q = clamp(at, 0.0, 1.0);
 return texture(sheet, vec2(2.0 / 2048.0, 802.0 / 1024.0) + q * vec2(216.0 / 2048.0, 216.0 / 1024.0)).a;
}
void fragment() {
 float a = 0.0;
 for (int i = 0; i < 8; i++) { float t = float(i) * 0.785; a += shape(UV + vec2(cos(t), sin(t)) * blur * (0.5 + 0.5 * float(i % 2))); }
 ALBEDO = vec3(0.05, 0.02, 0.10);
 ALPHA = a * 0.125 * dark;
}

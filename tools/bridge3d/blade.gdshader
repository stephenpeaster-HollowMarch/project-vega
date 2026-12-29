shader_type spatial;
render_mode unshaded, cull_disabled;
// One sheet of a saw blade. The outer two are painted, the inner ones are its
// edge. The light stays where it is while the disc turns.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cut;
void vertex() { cut = INSTANCE_CUSTOM; }
void fragment() {
 vec4 c = texture(sheet, vec2(1626.0 / 2048.0, 370.0 / 1024.0) + UV * vec2(420.0 / 2048.0, 420.0 / 1024.0));
 vec2 p = UV * 2.0 - 1.0;
 float a = atan(p.y, p.x) - cut.y;
 float gleam = pow(max(0.0, cos(2.0 * a + 0.7)), 6.0) * smoothstep(0.32, 0.5, length(p));
 float hot = smoothstep(0.90, 1.0, length(p));
 ALBEDO = c.rgb * mix(0.35, 1.15, cut.x) + vec3(0.42, 0.44, 0.50) * gleam * cut.x + vec3(0.9, 0.36, 0.08) * hot * 0.5;
 ALPHA = c.a;
 ALPHA_SCISSOR_THRESHOLD = 0.5;
}

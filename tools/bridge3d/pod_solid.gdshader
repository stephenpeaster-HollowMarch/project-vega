shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_always;
// The weapon canister as a solid thing among the soldiers: painted before them, and it leaves its depth behind. Whoever
// stands behind it is hidden by it, whoever stands in front of it is painted over it (pod.gd, `among`).
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float kind;
uniform float turn;
uniform float shown = 1.0;
void fragment() {
 vec2 cell = vec2(floor(mod(turn, 1.0) * 16.0), kind);
 vec4 c = texture(sheet, (cell + clamp(UV, vec2(0.01), vec2(0.99))) / vec2(16.0, 4.0));
 if (c.a * shown < 0.5) discard;
 ALBEDO = c.rgb;
 ALPHA = c.a;
}

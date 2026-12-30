shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// The weak spots: a golden frame, the ring that closes, the crack, the hit.
// Custom: which drawing, how cold (1: the same drawing in the blue of his
// shield), how red (too late).
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 how;
varying flat vec4 tint;
void vertex() { how = INSTANCE_CUSTOM; tint = COLOR; }
void fragment() {
 vec2 cell = vec2(mod(how.x, 2.0), floor(how.x / 2.0));
 vec4 c = texture(sheet, (cell + clamp(UV, 0.004, 0.996)) * 0.5);
 float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
 vec3 blue = l > 0.80 ? vec3(0.92, 1.0, 1.0) : l > 0.52 ? vec3(0.38, 0.86, 1.0) : l > 0.22 ? vec3(0.08, 0.42, 0.92) : vec3(0.02, 0.09, 0.30);
 vec3 red = l > 0.80 ? vec3(1.0, 0.86, 0.80) : l > 0.40 ? vec3(0.98, 0.20, 0.13) : vec3(0.30, 0.02, 0.03);
 ALBEDO = mix(mix(c.rgb, blue, how.y), red, how.z) * tint.rgb;
 ALPHA = c.a * tint.a;
}

shader_type spatial;
// Coloured glass: it takes light away instead of laying fog over her (Stephen, December 31, 169:
// "the natural light of the color of gate they are behind would apply a filter to how we see the characters").
render_mode unshaded, cull_disabled, blend_mul, depth_draw_never;
uniform vec4 tint : source_color;
uniform float deep = 0.0;

void fragment() {
 vec3 pure = tint.rgb / max(max(tint.r, tint.g), max(tint.b, 0.05));
 // A little lighter at the top, as if the light fell in from there.
 // No hard edge where the light ends, above and on the ground.
 float soft = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.86, UV.y);
 ALBEDO = mix(vec3(1.0), pure * mix(0.98, 0.84, UV.y), deep * soft);
}

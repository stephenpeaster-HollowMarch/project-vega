shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Filmed flames that fly: each quad is one rolling ball of fire. Custom: how
// far it has burned (0 white hot, 1 smoke), how it is turned, how much it
// glows, how solid it is.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
const float SHOTS = 15.0;
varying flat vec4 state;
void vertex() { state = INSTANCE_CUSTOM; }
vec4 shot(float n, vec2 at) {
 vec4 c = textureLod(sheet, (vec2(mod(n, 4.0), floor(n / 4.0)) + clamp(at, vec2(0.012), vec2(0.988))) / 4.0, 0.0);
 c.rgb *= c.a;
 return c;
}
void fragment() {
 float a = state.y, burned = clamp(state.x, 0.0, 1.0) * SHOTS;
 vec2 p = UV - 0.5;
 p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) + 0.5;
 // One picture melts into the next, so the fire never jumps.
 vec4 c = mix(shot(floor(burned), p), shot(min(floor(burned) + 1.0, SHOTS), p), fract(burned));
 float soft = smoothstep(0.5, 0.40, length(UV - 0.5));
 c *= soft * state.w;
 // Hot fire adds its light to what is behind it, smoke covers it.
 ALBEDO = c.rgb * (1.0 + state.z);
 ALPHA = c.a * mix(0.80, 1.0, smoothstep(0.20, 0.60, state.x));
}

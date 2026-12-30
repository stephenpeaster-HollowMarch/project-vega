shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A pickup's health bar: ink around it, its own colour as far as it is still whole.
const vec3 INK = vec3(0.063, 0.110, 0.176);
varying flat vec4 state; // left, struck, rim beside, rim above
varying flat vec4 tint;
// The bar hangs below the pickup's foot, so it would lie under the belt. It is
// moved straight toward the lens until it is clear: its place in the picture stays.
const float CLEAR = 3.6;
void vertex() {
 state = INSTANCE_CUSTOM;
 tint = COLOR;
 vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 vec3 way = CAMERA_POSITION_WORLD - at;
 at += normalize(way) * CLEAR;
 POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}
void fragment() {
 vec2 at = (UV - state.zw) / (1.0 - 2.0 * state.zw);
 vec2 soft = max(fwidth(at) * 0.5, vec2(0.0005));
 float full = smoothstep(-soft.x, soft.x, at.x) * (1.0 - smoothstep(state.x - soft.x, state.x + soft.x, at.x));
 full *= smoothstep(-soft.y, soft.y, at.y) * (1.0 - smoothstep(1.0 - soft.y, 1.0 + soft.y, at.y));
 ALBEDO = mix(INK, mix(tint.rgb, vec3(1.0), 0.6 * state.y), full);
 ALPHA = tint.a * mix(0.92, 1.0, full);
}

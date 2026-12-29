shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The lane a runner is about to use lights up: chevrons race down it toward
// the squad. It lies on the road, so everybody stands on top of it.
varying vec2 at;
varying flat vec4 state; // strength, clock, length in metres, hurry
void vertex() {
 at = UV;
 state = INSTANCE_CUSTOM;
}
void fragment() {
 float side = abs(at.x * 2.0 - 1.0);
 float along = at.y * state.z; // metres from the runner
 float arrow = fract((along + side * 2.6) / 7.0 - state.y * 1.9);
 float run = smoothstep(0.0, 0.55, arrow) * smoothstep(1.0, 0.80, arrow);
 float rim = smoothstep(0.78, 0.92, side) * smoothstep(1.0, 0.96, side);
 float body = 1.0 - smoothstep(0.86, 1.0, side);
 float ends = smoothstep(0.0, 0.03, at.y) * smoothstep(1.0, 0.72, at.y);
 // Painted over the light road, not added to it, or the red would wash out.
 vec3 tint = mix(vec3(1.0, 0.30, 0.06), vec3(1.0, 0.07, 0.05), state.w);
 ALBEDO = mix(tint, vec3(1.0, 0.80, 0.42), clamp(run * run * 0.55 + rim * 0.45, 0.0, 0.85));
 ALPHA = clamp((0.30 + 0.55 * run) * body + rim * 0.9, 0.0, 0.92) * ends * state.x;
}

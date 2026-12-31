shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// The night over the whole picture while the treasure is there: sea, island, bridge
// and squad sink into it, only the ground round the chest stays in its light.
uniform vec3 tint : source_color;
uniform float night; // 0 to 1
uniform float lit; // how strongly the open chest lights the ground around it
uniform vec2 spot; // the foot of the chest on the glass, 0 to 1
uniform vec2 shape = vec2(1.0, 1.0); // the glass in widths of the chest
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
 vec2 p = (SCREEN_UV - spot) * shape;
 // A lying pool of light on the road, in two drawn steps.
 float d = length(p * vec2(1.0, 2.3));
 float pool = 0.6 * smoothstep(1.02, 0.94, d) + 0.4 * smoothstep(1.62, 1.50, d);
 vec3 dark = vec3(0.022, 0.018, 0.085);
 ALBEDO = mix(dark, tint * 0.55, pool * lit * 0.35);
 // The squad and she stand a little nearer to the light than sea and island.
 float deep = mix(0.84, 0.62, smoothstep(-0.10, 0.12, SCREEN_UV.y - spot.y));
 ALPHA = night * mix(deep, 0.30, pool * (0.45 + 0.55 * lit));
}

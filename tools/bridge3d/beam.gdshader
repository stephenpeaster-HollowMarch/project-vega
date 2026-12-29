shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Light that shines up from a cage's roof onto its number.
uniform float clock;
const float TILT = 0.2443461;
varying vec4 tint;
void vertex() {
 tint = COLOR;
 float h = VERTEX.y;
 VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.45;
}
void fragment() {
 float up = 1.0 - UV.y;
 float wide = mix(0.16, 0.95, up);
 float side = abs(UV.x - 0.5) * 2.0;
 float cone = smoothstep(wide, wide * 0.25, side);
 float dust = 0.82 + 0.18 * sin(up * 16.0 - clock * 5.0 + UV.x * 7.0);
 float a = cone * pow(1.0 - up, 1.15) * dust + exp(-up * 14.0) * smoothstep(0.42, 0.0, side) * 0.9;
 float core = cone * smoothstep(0.5, 0.0, side) * (1.0 - up);
 ALBEDO = mix(tint.rgb, vec3(1.0), 0.45 * core);
 ALPHA = clamp(a * tint.a * 0.95, 0.0, 1.0);
}

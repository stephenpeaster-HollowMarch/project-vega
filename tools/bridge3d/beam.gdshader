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
 // Narrow at the lid, wide where the number floats, gone just above it.
 float up = 1.0 - UV.y;
 float wide = mix(0.20, 0.92, smoothstep(0.0, 0.75, up));
 float side = abs(UV.x - 0.5) * 2.0;
 float cone = smoothstep(wide, wide * 0.45, side);
 float edge = smoothstep(0.12, 0.0, abs(side - wide * 0.78)) * 0.35;
 float lines = 0.86 + 0.14 * sin(up * 70.0 - clock * 9.0);
 float a = (cone * 0.88 + edge) * smoothstep(1.0, 0.66, up) * mix(1.1, 0.62, up) * lines;
 // The lamp in the lid.
 a += exp(-up * 18.0) * smoothstep(0.34, 0.0, side);
 float core = cone * smoothstep(0.45, 0.0, side) * (1.0 - up);
 ALBEDO = mix(tint.rgb, vec3(1.0), 0.42 + 0.5 * core);
 ALPHA = clamp(a * tint.a, 0.0, 0.92);
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A drawn beam of light out of the chest (art/payout/beam.jpg), coloured in steps.
uniform sampler2D strip : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color;
uniform vec3 rim : source_color;
uniform float clock;
uniform float grown = 1.0; // how much of it is out
uniform float solid = 1.0;
uniform float repeats = 2.0;
void fragment() {
 float up = 1.0 - UV.y;
 // Narrow in the mouth of the chest, wide above.
 float wide = mix(0.52, 1.0, smoothstep(0.0, 0.30, up));
 float x = (UV.x - 0.5) / wide + 0.5;
 if (x < 0.0 || x > 1.0 || up > grown) discard;
 float g = texture(strip, vec2(x, UV.y * repeats + clock * 1.9)).r;
 vec3 dark = rim, mid = tint, light = mix(tint, vec3(1.0), 0.55);
 vec3 c = mix(dark, mid, smoothstep(0.46, 0.52, g));
 c = mix(c, light, smoothstep(0.68, 0.74, g));
 c = mix(c, vec3(1.0, 0.99, 0.93), smoothstep(0.90, 0.95, g));
 float a = mix(0.80, 0.97, smoothstep(0.50, 0.85, g));
 float tip = smoothstep(grown, grown - 0.05, up);
 ALBEDO = c;
 ALPHA = a * solid * tip;
}

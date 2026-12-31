shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Light streaks side by side out of the whole mouth of the chest, so that nothing
// of its inside is empty. The same drawn strip as the great beams.
uniform sampler2D strip : filter_linear_mipmap, repeat_enable;
uniform vec3 one : source_color;
uniform vec3 two : source_color;
uniform vec3 rim_one : source_color;
uniform vec3 rim_two : source_color;
uniform float clock;
uniform float solid = 1.0;
uniform float grown = 1.0;
void fragment() {
 float up = 1.0 - UV.y;
 float lane = UV.x * 11.0;
 float n = floor(lane);
 float odd = mod(n, 2.0);
 float own = fract(sin(n * 12.9898) * 43758.5453);
 vec3 tint = mix(one, two, odd), rim = mix(rim_one, rim_two, odd);
 float g = texture(strip, vec2(fract(lane), UV.y * 1.6 + own + clock * (1.6 + 0.7 * own))).r;
 vec3 c = mix(rim, tint, smoothstep(0.40, 0.46, g));
 c = mix(c, mix(tint, vec3(1.0), 0.55), smoothstep(0.62, 0.68, g));
 c = mix(c, vec3(1.0, 0.99, 0.93), smoothstep(0.86, 0.92, g));
 // Down in the mouth it is one hot light.
 c = mix(c, vec3(1.0, 0.97, 0.82), smoothstep(0.26, 0.05, up) * 0.75);
 // Every streak has its own length and breathes.
 float reach = (0.60 + 0.38 * own + 0.05 * sin(clock * 7.0 + own * 20.0)) * grown;
 float tip = smoothstep(reach, reach - 0.42, up);
 ALBEDO = c;
 ALPHA = clamp(tip, 0.0, 0.97) * solid;
}

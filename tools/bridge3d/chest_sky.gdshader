shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// What stands behind the chest: first the world grows dark, then broad drawn rays
// turn around it and the light rises until everything is bright.
uniform vec3 tint : source_color;
uniform vec3 rim : source_color;
uniform float night; // 0 to 1
uniform float rays; // 0 to 1
uniform float day; // 0 to 1, how far the light has risen
uniform float clock;
uniform vec2 size = vec2(80.0, 60.0);
uniform float foot = 4.0; // metres from its middle down to the road
void fragment() {
 vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * size;
 float a = atan(p.y, p.x) / 6.2831853;
 float d = length(p);
 float w = abs(fract(a * 14.0 + clock * 0.10) - 0.5) * 2.0;
 float ray = smoothstep(0.46, 0.50, w);
 float w2 = abs(fract(a * 7.0 - clock * 0.06) - 0.5) * 2.0;
 ray = max(ray, 0.55 * smoothstep(0.70, 0.74, w2));
 vec3 dark = vec3(0.045, 0.035, 0.145);
 // Night, then rays in her colour, then glowing colour, then nearly white: it
 // never passes through grey.
 vec3 c = mix(dark, mix(rim, tint, 0.45 * ray + 0.35 * day), rays * mix(0.10, 0.62, ray) + (1.0 - rays * mix(0.10, 0.62, ray)) * smoothstep(0.0, 0.42, day));
 c = mix(c, vec3(1.0, 0.97, 0.84), smoothstep(0.30, 1.0, day) * (0.72 + 0.28 * ray));
 float ring = 1.0 - 0.25 * step(9.0 + 1.2 * sin(clock * 13.6), d) * day;
 float al = max(night * 0.84, max(rays * ray * 0.80, smoothstep(0.0, 0.35, day) * 0.95 * ring));
 // It ends softly on the road, so the bridge under the chest stays.
 al *= smoothstep(-foot, -foot + 5.5, p.y) * smoothstep(0.5, 0.40, abs(UV.x - 0.5));
 ALBEDO = c;
 ALPHA = clamp(al, 0.0, 0.95);
}

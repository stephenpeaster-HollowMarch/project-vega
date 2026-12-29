shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec4 tint : source_color;
uniform float clock;
uniform float strength = 1.0;
uniform float cells = 0.0;

void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float edge = pow(max(abs(p.x), abs(p.y)), 7.0);
 float scan = 0.5 + 0.5 * sin(UV.y * 60.0 + clock * 7.0);
 float sweep = pow(0.5 + 0.5 * sin(UV.y * 5.0 - clock * 3.2), 10.0);
 vec2 h = vec2(UV.x * cells, UV.y * cells * 0.32);
 float mesh = cells > 0.0 ? smoothstep(0.86, 0.98, max(abs(sin(h.x * 3.1416 + floor(h.y) * 1.57)), abs(sin(h.y * 3.1416)))) * 0.5 : 0.0;
 float light = 0.13 + 0.06 * scan + 0.25 * sweep + 0.95 * edge + mesh;
 ALBEDO = mix(tint.rgb * 0.62, mix(tint.rgb, vec3(1.0), 0.45), clamp(edge + mesh + sweep * 0.5, 0.0, 1.0));
 ALPHA = clamp((0.26 + light * 0.75) * strength, 0.0, 0.94);
}

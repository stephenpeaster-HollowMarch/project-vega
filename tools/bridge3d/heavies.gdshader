shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Beam, flare, hit and shell of the special soldiers. Custom: which drawing
// (0 the beam, 1 flare, 2 hit, 3 shell), how often the beam repeats, how far it
// has run, how much of its width swells.
uniform sampler2D bolts : source_color, filter_linear_mipmap, repeat_disable; // three drawings of one bolt, below each other
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_enable;
varying flat vec4 how;
varying flat vec4 tint;
void vertex() { how = INSTANCE_CUSTOM; tint = COLOR; }
void fragment() {
 vec4 c;
 if (how.x < 0.5) {
  float swell = 1.0 + how.w * sin(UV.x * how.y * 9.0 - how.z * 6.2831853);
  float v = clamp((UV.y - 0.5) * swell + 0.5, 0.01, 0.99);
  c = texture(sheet, vec2(UV.x * how.y - how.z, v * 0.46875));
  c.a *= smoothstep(0.0, 0.012, UV.x) * smoothstep(1.0, 0.985, UV.x);
 } else if (how.x > 3.5) {
  // A bolt that is still sliding out of the barrel shows its front part only.
  c = texture(bolts, vec2(1.0 - (1.0 - UV.x) * how.w, (floor(how.x - 3.5) + clamp(UV.y, 0.01, 0.99)) / 3.0));
 } else {
  vec2 cell = clamp(UV, 0.01, 0.99);
  c = texture(sheet, vec2((how.x - 1.0 + cell.x) * 0.25, 0.5 + cell.y * 0.5));
 }
 ALBEDO = c.rgb * tint.rgb;
 ALPHA = c.a * tint.a;
}

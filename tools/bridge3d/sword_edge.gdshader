shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix;
// Only the blade of his film, laid over the troops it goes through. He himself
// stays behind them.
uniform sampler2D film : source_color, filter_linear, repeat_disable;
uniform sampler2D plain : filter_linear, repeat_disable;
uniform vec4 box;
uniform float dust; // 1 when his film also throws up white dust, which stays behind the troops
uniform float over; // 0 hidden, 1 while the blow lasts
const float TILT = 0.2443461;
void vertex() {
 vec2 p = box.xy + vec2(UV.x, 1.0 - UV.y) * box.zw;
 VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
}
vec3 at_film(vec2 at) { at = clamp(at, vec2(0.002), vec2(0.998)); return texture(film, vec2(at.x, at.y * 0.66667)).rgb; }
float cream(vec3 c) { return smoothstep(0.42, 0.62, c.b) * smoothstep(0.55, 0.75, c.g) * smoothstep(mix(0.75, 0.93, dust), mix(0.92, 0.97, dust), c.r); }
void fragment() {
 vec3 c = at_film(UV);
 ALBEDO = c * 1.08;
 ALPHA = 0.0;
 // Below the rim threshold the final opacity is zero for every neighbour.
 if (c.r > 0.62) {
  // The orange rim belongs to the blade as far as the white core is near.
  float core = cream(c);
  for (int k = 0; k < 8; k++) {
   vec2 way = vec2(cos(float(k) * 0.7854), sin(float(k) * 0.7854));
   core = max(core, cream(at_film(UV + way * 0.016)));
  }
  float rim = core * smoothstep(0.62, 0.85, c.r);
  float body = texture(plain, vec2(clamp(UV.x, 0.002, 0.998) * 0.5, 0.66667 + clamp(UV.y, 0.002, 0.998) * 0.33333)).r;
  ALPHA = rim * smoothstep(0.10, 0.90, body) * over * mix(1.0, 1.0 - smoothstep(0.93, 1.0, UV.y), dust);
 }
}

shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always; // drawn after the night, so it stays bright
#include "light.gdshaderinc"
// The treasure chest: painted armour in the sun, light strips and a gem that
// burn in the colour of her rank, and gold light inside.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(0.2, 0.8, 1.0);
uniform float power; // how hard the strips burn, 0 to about 2
uniform float inside; // the light within
uniform float clock;
uniform float flash;
varying vec3 at;
varying vec3 out_of;
varying vec3 lamp;
varying vec3 hue;
void vertex() {
 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 vec3 cast;
 lamp = lamplight(at, cast);
 hue = cast;
}
void fragment() {
 vec3 c = texture(skin, UV).rgb;
 vec3 n = normalize(out_of);
 vec3 sun = normalize(vec3(-0.52, 0.74, 0.42));
 float key = dot(n, sun);
 // Flat steps, like everything drawn here.
 float step_light = 0.74 + 0.22 * smoothstep(-0.12, -0.02, key) + 0.20 * smoothstep(0.38, 0.48, key);
 vec3 body = c * step_light * mix(vec3(0.88, 0.94, 1.10), vec3(1.06, 1.02, 0.94), smoothstep(-0.2, 0.5, key));
 float warm = smoothstep(0.12, 0.34, c.r - c.b);
 vec3 seen = normalize(vec3(0.0, 0.2419, 0.9703));
 body += vec3(1.0, 0.90, 0.62) * warm * 0.55 * smoothstep(0.93, 0.965, dot(n, normalize(sun + seen)));
 body = lamplit(body, lamp * 0.55, hue, n.xy);
 float strip = smoothstep(0.10, 0.24, min(c.g, c.b) - c.r) * smoothstep(0.50, 0.66, c.g);
 // Coloured glass with a hot heart, brighter with every jolt.
 float heart = smoothstep(0.62, 0.86, c.g);
 vec3 burn = mix(tint, vec3(1.0), clamp(0.10 + 0.22 * power + 0.35 * heart * power, 0.0, 0.75)) * (0.62 + 0.48 * power);
 body = mix(body, burn, strip * clamp(0.35 + power, 0.0, 1.0));
 if (COLOR.r > 0.75) {
  // Down in the box it is pure light, in three flat steps.
  float deep = COLOR.g;
  vec3 glow = mix(tint, vec3(1.0, 0.95, 0.70), 0.35 + 0.65 * step(0.45, deep)) * (0.75 + 0.35 * step(0.45, deep) + 0.25 * step(0.8, deep));
  body = mix(c * 0.35, glow, clamp(inside * 1.6, 0.0, 1.0)) * mix(0.6, 1.25, clamp(inside, 0.0, 1.0));
 } else if (COLOR.r > 0.25) {
  float up = COLOR.g;
  vec3 cloth = vec3(0.13, 0.08, 0.34) * (0.75 + 0.25 * step(0.5, fract(at.x * 0.0 + UV.x)));
  body = cloth + mix(tint, vec3(1.0, 0.92, 0.62), 0.35) * inside * (0.62 * step(up, 0.42) + 0.26 * step(up, 0.74) + 0.12 * step(up, 0.93) + 0.05);
 }
 ALBEDO = mix(body, vec3(1.0, 0.98, 0.90), flash);
 ALPHA = 1.0;
}

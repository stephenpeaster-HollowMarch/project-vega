shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always; // drawn after the night, so it stays bright
#include "gold.gdshaderinc"
// One solid golden digit or rank letter. When it crumbles, it goes from below
// in lumps as big as the coins that fall out of it, and its broken edge glows.
uniform float line = -1.0; // how far it is gone, 0 the foot, 1 the head
uniform float heat; // it strains before it breaks
uniform float clock;
varying vec3 spot;
varying vec3 out_of;
varying vec3 at;
varying vec3 lamp;
varying vec3 hue;
void vertex() {
 spot = VERTEX;
 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 vec3 cast;
 lamp = lamplight(at, cast);
 hue = cast;
}
float rnd(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void fragment() {
 // Lumps: the nearest of the scattered points decides.
 vec3 q = spot * vec3(9.0, 9.0, 6.0);
 vec3 cell = floor(q);
 float best = 9.0, second = 9.0, own = 0.0;
 for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
  vec3 c = cell + vec3(float(i), float(j), 0.0);
  vec2 p = c.xy + 0.15 + 0.7 * vec2(rnd(c), rnd(c + 4.7)) - q.xy;
  float d = dot(p, p);
  if (d < best) { second = best; best = d; own = rnd(c + 9.1) * 0.13 + (c.y + 0.5) / 9.0 + 0.5; }
  else second = min(second, d);
 }
 float left = own - line;
 if (line > -0.5 && left < 0.0) discard;
 vec3 n = normalize(out_of) * (FRONT_FACING ? 1.0 : -1.0);
 vec3 view = normalize(CAMERA_POSITION_WORLD - at);
 // Hammered ever so slightly, so the mirror lives on the flat front.
 vec3 waves = vec3(sin(spot.x * 9.0 + spot.y * 5.0 + 0.6), sin(spot.y * 8.0 - spot.x * 4.0 + 2.1), 0.0) * 0.045;
 vec3 c = gold(normalize(n + waves), view, 1.2, lamp, hue);
 // A gleam walks across.
 float walk = fract(clock * 0.42) * 3.4 - 1.2;
 c += vec3(1.0, 0.92, 0.70) * smoothstep(0.10, 0.0, abs(spot.x * 0.8 + spot.y * 0.55 - walk)) * 0.55;
 float crack = smoothstep(0.16, 0.0, sqrt(second) - sqrt(best));
 vec3 ember = vec3(1.7, 0.80, 0.20);
 c = mix(c, ember, crack * heat * (0.75 + 0.25 * sin(clock * 37.0 + own * 60.0)));
 if (line > -0.5) c += ember * smoothstep(0.16, 0.0, left) * 0.9;
 if (!FRONT_FACING) c = ember * (0.45 + 0.35 * heat);
 ALBEDO = c;
 ALPHA = 1.0;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
#include "light.gdshaderinc"
// Every soldier is one quad showing a baked frame of the rigged model.
// Instances are written far to near, so blending needs no sorting.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float newest;
uniform bool friendly;
// A boss is down: half of them pump a fist, the others clap.
uniform sampler2D party : source_color, filter_linear_mipmap, repeat_disable;
uniform float glee = -1.0;
uniform float glee_end;
varying flat float joy;
uniform float recoil;
// The second wave marches in the Queen's colors.
// A new power runs through the ranks as light.
uniform vec4 surge : source_color;
// Nyx's black hole: where it floats, and how hard it holds them.
uniform vec4 well;
// Whatever it leaves behind takes more damage and glows for it.
uniform float weak;
varying vec3 lamp;
varying vec3 hue;
varying float held;
const float TILT = 0.2443461;
varying float haze;
varying float shade; // 1 for the silhouette that lies on the road
varying float rise;
varying float light;
varying float shown;
varying vec2 across; // where on the body, from its middle

void vertex() {
 across = vec2(UV.x * 2.0 - 1.0, 0.9 - 1.8 * UV.y);
 float unit = friendly ? INSTANCE_CUSTOM.z : newest - float(INSTANCE_ID);
 float seed = fract(sin(unit * 12.9898) * 43758.547);
 float phase = friendly ? INSTANCE_CUSTOM.y : fract(seed + clock * 1.25);
 float frame = floor(fract(phase) * 8.0);
 float row = friendly ? INSTANCE_CUSTOM.x : 0.0;
 joy = 0.0;
 if (friendly && glee >= 0.0 && INSTANCE_CUSTOM.x < 0.5) joy = step(seed * 0.35, glee) * step(glee, glee_end - seed * 0.7);
 if (joy > 0.5) {
  row = step(0.5, fract(seed * 7.3));
  frame = floor(fract(clock * mix(1.75, 2.1, row) + seed * 5.0) * 8.0);
 }
 UV = vec2((UV.x + frame) / 8.0, friendly ? (UV.y + row) * 0.5 : UV.y);
 // Face the camera's fixed pitch. The sheets keep 9.4% below the soles.
 float h = VERTEX.y - 0.094;
 shade = UV2.x;
 rise = h;
 if (friendly) h -= recoil * 0.012 * (1.0 - row) * (1.0 - joy);
 VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT));
 if (shade > 0.5) {
  // The same frame laid along the ground. Far ranks need none.
  float up = max(h, 0.0) * step(-95.0, MODEL_MATRIX[3].z);
  float squeeze = length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.0001);
  VERTEX = vec3(step(-95.0, MODEL_MATRIX[3].z) * (UV2.y + SUN.x * up * squeeze), 0.006, SUN.y * up);
 }
 held = 0.0;
 if (!friendly && well.w > 0.001) {
  vec3 foot = MODEL_MATRIX[3].xyz;
  held = well.w * smoothstep(34.0, 6.0, abs(foot.z - well.z));
  // Off the road, round and round, into the ball.
  float spin = seed * 6.2831853 + clock * (3.5 + 3.0 * seed);
  float far = 1.4 + 3.4 * fract(seed * 7.31);
  vec3 orbit = vec3(well.x + cos(spin) * far * 1.5, well.y + sin(spin) * far, well.z);
  float tip = held * (spin + 1.0);
  vec2 body = VERTEX.xy - vec2(0.0, 0.5);
  if (shade < 0.5) VERTEX.xy = vec2(body.x * cos(tip) - body.y * sin(tip), body.x * sin(tip) + body.y * cos(tip)) * (1.0 - 0.35 * held) + vec2(0.0, 0.5);
  vec3 go = (orbit - foot) * held;
  VERTEX += vec3(go.x / max(length(MODEL_MATRIX[0].xyz), 0.0001), shade > 0.5 ? 0.0 : go.y / max(length(MODEL_MATRIX[1].xyz), 0.0001), go.z / max(length(MODEL_MATRIX[2].xyz), 0.0001));
 }
 // Lift toward the lens so the road never cuts through a stride.
 VERTEX += vec3(0.0, sin(TILT), cos(TILT)) * 0.12;
 haze = friendly ? 0.0 : 0.34 * smoothstep(20.0, 130.0, -MODEL_MATRIX[3].z);
 light = (friendly ? 0.86 : 1.06) + 0.2 * seed;
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
 shown = friendly ? INSTANCE_CUSTOM.w : 1.0;
}

void fragment() {
 if (shade > 0.5) {
  float blur = 2.2 + 1.6 * clamp(rise, 0.0, 1.0);
  float soft = joy > 0.5 ? textureLod(party, UV, blur).a : textureLod(sheet, UV, blur).a;
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = soft * mix(0.74, 0.44, smoothstep(0.0, 0.5, rise)) * shown * (1.0 - haze * 2.4) * (1.0 - held);
 } else {
 vec4 c;
 if (joy > 0.5) c = texture(party, UV);
 else c = texture(sheet, UV);
 if (friendly) c.rgb += surge.rgb * surge.a * (0.35 + 0.9 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
 if (!friendly) c.rgb += vec3(0.46, 0.14, 0.85) * (weak * (0.22 + 0.16 * sin(clock * 9.0)) + held * 0.30) * (0.35 + dot(c.rgb, vec3(0.4)));
 vec2 n = clamp(across * vec2(2.3, 0.8), -1.0, 1.0);
 c.rgb = lamplit(sunlit(c.rgb, n), lamp, hue, n);
 ALBEDO = mix(c.rgb * light, vec3(0.42, 0.63, 0.86), haze);
 ALPHA = c.a * shown;
 }
}

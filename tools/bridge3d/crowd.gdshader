shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Every soldier is one quad showing a baked frame of the rigged model.
// Instances are written far to near, so blending needs no sorting.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float newest;
uniform bool friendly;
uniform float recoil;
// The second wave marches in the Queen's colors.
uniform float swarm;
// A new power runs through the ranks as light.
uniform vec4 surge : source_color;
// Nyx's black hole: where it floats, and how hard it holds them.
uniform vec4 well;
// Whatever it leaves behind takes more damage and glows for it.
uniform float weak;
uniform vec4 fires[8]; // what burns nearby: x, z, reach, strength
float firelight(vec3 at) {
 float sum = 0.0;
 for (int i = 0; i < 8; i++) {
  vec2 way = (at.xz - fires[i].xy) / fires[i].z;
  sum += fires[i].w * exp(-dot(way, way));
 }
 return min(sum, 1.7) * mix(1.0, 0.55, clamp(at.y / 5.5, 0.0, 1.0));
}
varying float warm;
varying float held;
const float TILT = 0.2443461;
const vec2 SUN = vec2(0.42, 0.53);
varying float haze;
varying float shade; // 1 for the silhouette that lies on the road
varying float rise;
varying float light;
varying float shown;

void vertex() {
 float unit = friendly ? INSTANCE_CUSTOM.z : newest - float(INSTANCE_ID);
 float seed = fract(sin(unit * 12.9898) * 43758.547);
 float phase = friendly ? INSTANCE_CUSTOM.y : fract(seed + clock * 1.25);
 float frame = floor(fract(phase) * 8.0);
 float row = friendly ? INSTANCE_CUSTOM.x : 0.0;
 UV = vec2((UV.x + frame) / 8.0, friendly ? (UV.y + row) * 0.5 : UV.y);
 // Face the camera's fixed pitch. The sheets keep 9.4% below the soles.
 float h = VERTEX.y - 0.094;
 shade = UV2.x;
 rise = h;
 if (friendly) h -= recoil * 0.012 * (1.0 - row);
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
 warm = firelight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
 shown = friendly ? INSTANCE_CUSTOM.w : 1.0;
}

void fragment() {
 if (shade > 0.5) {
  float soft = textureLod(sheet, UV, 2.2 + 1.6 * clamp(rise, 0.0, 1.0)).a;
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = soft * mix(0.74, 0.44, smoothstep(0.0, 0.5, rise)) * shown * (1.0 - haze * 2.4) * (1.0 - held);
 } else {
 vec4 c = texture(sheet, UV);
 if (swarm > 0.5) {
  float red = clamp((c.r - max(c.g, c.b)) * 2.6, 0.0, 1.0);
  vec3 violet = vec3(c.r * 0.46 + c.g * 0.7, c.g * 0.9 + c.r * 0.06, c.r * 0.80 + c.g * 0.6);
  // Amber visors turn acid green.
  float visor = clamp((c.g - 0.42) * 4.0, 0.0, 1.0) * clamp((c.r - c.b) * 2.2, 0.0, 1.0);
  vec3 plated = mix(violet, vec3(1.02, 0.66, 0.05) * (c.r * 1.05 + c.g * 0.4), step(1.5, swarm));
  vec3 eyes = swarm > 1.5 ? vec3(1.0, 0.22, 0.10) : vec3(0.62, 1.0, 0.24);
  c.rgb = mix(mix(c.rgb, plated, red), eyes, visor);
 }
 if (friendly) c.rgb += surge.rgb * surge.a * (0.35 + 0.9 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
 if (!friendly) c.rgb += vec3(0.46, 0.14, 0.85) * (weak * (0.22 + 0.16 * sin(clock * 9.0)) + held * 0.30) * (0.35 + dot(c.rgb, vec3(0.4)));
 // Firelight: the armour nearest the blast glows and its highlights catch it.
 float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
 c.rgb = mix(c.rgb, c.rgb * vec3(1.5, 0.85, 0.55), min(warm * 0.6, 0.75)) + vec3(1.0, 0.44, 0.12) * warm * (0.10 + 0.85 * lum);
 ALBEDO = mix(c.rgb * light, vec3(0.42, 0.63, 0.86), haze);
 ALPHA = c.a * shown;
 }
}

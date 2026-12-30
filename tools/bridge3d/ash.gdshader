shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;
// Burned by the fire upgrade: he catches fire, chars, crumbles to ash. Twenty
// drawn pictures for each wave (tools/art/ash_sheet.py). One instance, one death.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float swarm;
const float TILT = 0.2443461;
const float TALL = 3.95;
varying flat float shot;
varying flat float seen;
void vertex() {
 float age = clock - INSTANCE_CUSTOM.x;
 // Fire quickly, a held breath as a black statue, then he comes down.
 shot = age < 0.40 ? age * 20.0 : age < 0.66 ? 8.0 + (age - 0.40) * 15.4 : min(12.0 + (age - 0.66) * 14.0, 19.0);
 shot = floor(shot);
 seen = 1.0 - smoothstep(1.45, 1.90, age);
 float h = VERTEX.y - 0.055; // his feet; what lies in front of them is lifted over the road
 float side = INSTANCE_CUSTOM.y > 0.5 ? 1.0 : -1.0; // every other one mirrored
 vec3 at = vec3(VERTEX.x * side, h * cos(TILT), -h * sin(TILT)) * TALL * INSTANCE_CUSTOM.z;
 at += vec3(MODEL_MATRIX[3].xyz) + vec3(0.0, sin(TILT), cos(TILT)) * 0.25;
 // Along the line of sight, so he stays the same size in the same place.
 at += normalize(CAMERA_POSITION_WORLD - at) * 1.6;
 VERTEX = (age < 0.0 || age > 1.90) ? vec3(0.0) : at - MODEL_MATRIX[3].xyz;
}
void fragment() {
 float k = shot + 20.0 * swarm;
 vec4 c = texture(sheet, (vec2(mod(k, 8.0), floor(k / 8.0)) + clamp(UV, vec2(0.006), vec2(0.994))) / 8.0);
 ALBEDO = c.rgb;
 ALPHA = c.a * seen;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// The flamethrower as one hand drawn flame (tools/art/toon_fire.py): sixteen
// pictures in a loop, shown one after the other, never melted together. The strip
// runs in the world (jet.gd, pour), the crowd in front of it hides it.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 muzzle;
uniform vec3 tip;
uniform float wide;
uniform float tall;
uniform float out_now;
uniform float shot;
uniform float dry; // 0 at full power, 1 when it has run out
uniform float cloud = 1.0; // 0: it strikes something solid and ends there, without the cloud at its end
const float HEART = 0.64;
const vec3 LENS = vec3(0.0, 0.2419, 0.9703);
const vec3 UP = vec3(0.0, 0.9703, -0.2419);
varying vec3 at; // times the depth, so the drawing is laid on straight
void vertex() {
 float s = (1.0 - UV.y) * out_now;
 vec3 eye = CAMERA_POSITION_WORLD;
 float near = dot(eye - muzzle, LENS), deep = dot(eye - tip, LENS);
 // Even steps on the screen are uneven steps down the road.
 float k = min(s / HEART, 1.0);
 float t = k * near / max(deep - k * (deep - near), 0.01);
 vec3 p = mix(muzzle, tip, t);
 // Down in between their ranks.
 p.y = mix(muzzle.y, tip.y, pow(t, 1.3));
 float scale = dot(eye - p, LENS) / near;
 vec3 there = eye + (tip - eye) * near / deep;
 vec3 along = normalize(there - muzzle);
 // The cloud climbs from the place where it lands.
 vec3 climb = mix(along, UP, 0.6);
 if (s > HEART) p += normalize(climb) * (s - HEART) * tall * scale * 0.86;
 vec3 side = normalize(cross(along, LENS));
 p += side * (UV.x - 0.5) * wide * scale * mix(0.55, 1.0, out_now) * (1.0 - 0.8 * dry);
 // A jet is round: its middle is nearer than its edges, and its licks reach
 // unevenly far. Moved along the line of sight, so the drawing stays as it is,
 // and where it plunges in among them its end is ragged, never a straight cut.
 float x = UV.x * 2.0 - 1.0;
 float jag = 0.55 * sin(UV.x * 23.0 + shot * 1.9) + 0.45 * sin(UV.x * 41.0 - shot * 2.7);
 if (s <= HEART) p += normalize(eye - p) * min(1.0, k * 3.0) * (3.6 * (1.0 - x * x * 5.0) + 1.7 * jag);
 VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
 at = vec3(UV, 1.0) * -VERTEX.z;
}
void fragment() {
 vec2 flat_at = at.xy / at.z;
 vec2 q = clamp(flat_at, vec2(0.006, 0.003), vec2(0.994, 0.997));
 vec4 c = texture(sheet, (vec2(mod(shot, 4.0), floor(shot * 0.25)) + q) * 0.25);
 ALBEDO = c.rgb;
 ALPHA = c.a * step(dry * 0.9, 1.0 - flat_at.y + 0.25);
 // It breaks on what it strikes: a ragged end, never a straight cut.
 float gone_by = (1.0 - flat_at.y) - HEART * (1.02 + 0.05 * sin(flat_at.x * 31.0 + shot * 2.1) + 0.04 * sin(flat_at.x * 67.0 - shot * 1.3));
 ALPHA *= max(cloud, step(gone_by, 0.0));
}

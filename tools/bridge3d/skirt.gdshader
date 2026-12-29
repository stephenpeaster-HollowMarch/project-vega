shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix;
// A sheer ring of cloth. UV.y runs from waistband to hem, UV.x around it.
// Thighs are capsules that push the cloth out, so it drapes and never clips.
uniform vec3 swing;
uniform float lift;
uniform float clock;
uniform vec3 hip_a;
uniform vec3 knee_a;
uniform vec3 hip_b;
uniform vec3 knee_b;
uniform float leg = 0.43;
uniform vec4 cloth : source_color = vec4(0.10, 0.06, 0.18, 0.26);
uniform vec4 glow : source_color = vec4(0.70, 0.36, 1.0, 1.0);
varying float fold;

vec3 clear_of(vec3 p, vec3 a, vec3 b, float r) {
 vec3 axis = b - a;
 vec3 near = a + axis * clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0);
 vec3 away = p - near;
 float d = length(away);
 return d < r ? near + away / max(d, 0.001) * r : p;
}

void vertex() {
 float t = UV.y;
 float turn = UV.x * 6.2831853;
 vec3 out_dir = normalize(vec3(VERTEX.x, 0.0, VERTEX.z));
 fold = sin(turn * 13.0 + 0.6 * sin(turn * 3.0));
 float flutter = sin(turn * 4.0 + clock * 3.1) * 0.5 + sin(turn * 7.0 - clock * 4.3) * 0.3;
 vec3 p = VERTEX;
 p += out_dir * t * (fold * 0.035 + flutter * (0.02 + 0.10 * lift));
 p += swing * t * t;
 p.y += t * t * lift * 0.26 * (0.7 + 0.3 * flutter);
 float r = leg * smoothstep(0.02, 0.4, t);
 p = clear_of(p, hip_a, knee_a, r);
 p = clear_of(p, hip_b, knee_b, r);
 VERTEX = p;
}

void fragment() {
 float band = 1.0 - smoothstep(0.07, 0.09, UV.y);
 float hem = smoothstep(0.945, 0.96, UV.y);
 float line = smoothstep(0.03, 0.04, UV.y) * (1.0 - smoothstep(0.055, 0.065, UV.y));
 float shade = 0.5 + 0.5 * fold;
 // Cloth seen edge-on gathers more threads and reads darker.
 float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
 ALBEDO = mix(cloth.rgb * (0.7 + 0.7 * shade), glow.rgb, max(hem, line));
 EMISSION = glow.rgb * max(hem, line) * 0.9;
 ALPHA = clamp(cloth.a * (0.72 + 0.4 * shade) + edge * 0.22 + band + hem, 0.0, 1.0);
 ROUGHNESS = 0.7;
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A drawn firework (art/payout/firework.jpg) that shoots out of its middle, hangs
// for a moment, sinks and burns away from the inside.
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform float age = -1.0; // 0 to 1
uniform float still; // 1: the finished picture, turning (behind her rank)
uniform float shift;
vec3 turned(vec3 c, float k) { // other colours for the next one
 return k < 0.5 ? c : k < 1.5 ? mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.75, 1.15, 1.35), 0.70) : mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.25, 1.05, 0.55), 0.75);
}
void fragment() {
 vec2 p = (UV - 0.5) * 2.0;
 float open = still > 0.5 ? 1.0 : 1.0 - pow(1.0 - clamp(age / 0.55, 0.0, 1.0), 3.0);
 float k = mix(0.12, 1.0, open);
 p /= k;
 p.y -= (still > 0.5 ? 0.0 : 0.16 * age * age) * length(p);
 float r = length(p);
 if (r > 1.0) discard;
 vec4 c = texture(art, p * 0.5 + 0.5);
 float gone = still > 0.5 ? -1.0 : smoothstep(0.45, 1.0, age) * 1.25;
 float edge = 0.05 * sin(atan(p.y, p.x) * 23.0);
 if (r + edge < gone) discard;
 ALBEDO = turned(c.rgb, shift) * (still > 0.5 ? 1.0 : 1.05);
 ALPHA = c.a * (still > 0.5 ? still : 1.0);
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
// One frame of the commander, cut from video, on a quad that faces the lens.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect; // where the frame sits in the sheet, 0 to 1
uniform vec4 box;  // left, bottom, width and height on the ground, in metres
uniform float glow;
uniform float burn; // white-hot at the moment of a direct hit
uniform vec3 heat : source_color;
uniform vec4 surge : source_color;
const float TILT = 0.2443461;
void vertex() {
 vec2 p = box.xy + vec2(UV.x, 1.0 - UV.y) * box.zw;
 UV = rect.xy + UV * rect.zw;
 VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
}
void fragment() {
 vec4 c = texture(sheet, UV);
 // Muzzle light warms the side that faces it.
 ALBEDO = c.rgb + heat * glow * c.rgb * 0.8;
 ALBEDO = mix(ALBEDO, vec3(1.0, .86, .82), burn);
 ALBEDO += surge.rgb * surge.a * (0.25 + 0.7 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
 ALPHA = c.a;
}

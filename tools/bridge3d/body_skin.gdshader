shader_type spatial;
render_mode unshaded, cull_back;
// Boss 1 as a solid body with his painted surface. The painting brings its own lines and steps of colour;
// here the sun adds one flat step of shade, and the blade throws warm light on whatever faces it.
#include "res://stage/body_behind.gdshaderinc"
#include "res://stage/light.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float arm = 0.0; // 1 for what he wears on his sword arm
uniform vec3 tone = vec3(1.0); // a part may be of darker metal than it was painted
uniform vec3 sun = vec3(-0.46, 0.74, 0.49);
uniform vec3 blade_from = vec3(0.0, -50.0, 0.0);
uniform vec3 blade_to = vec3(0.0, -50.0, 0.1);
uniform float blade_light = 0.0;
uniform float burn = 0.0; // white-hot when he is hit hard
uniform vec4 surge : source_color = vec4(0.0);
varying vec3 at;
varying vec3 way;
varying vec3 lamp;
varying vec3 hue;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = mat3(MODEL_MATRIX) * NORMAL; vec3 tint; lamp = lamplight(at, tint); hue = tint; POSITION = behind_her(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, at.y, 0.0, ABOVE * toward * whole_arm * arm); }
void fragment() {
 vec3 c = texture(paint, UV).rgb * tone;
 vec3 n = normalize(way);
 float lit = dot(n, normalize(sun));
 float w = max(fwidth(lit), 0.01);
 float step_one = smoothstep(-0.12 - w, -0.12 + w, lit);
 float step_two = smoothstep(0.62 - w, 0.62 + w, lit);
 float shines = smoothstep(0.86, 0.96, c.r) * smoothstep(0.38, 0.50, c.g) * smoothstep(0.50, 0.30, c.b);
 vec3 own = min(c * 1.22 + vec3(0.06, 0.03, 0.0), vec3(1.0));
 c *= mix(vec3(0.60, 0.56, 0.74), vec3(1.0), step_one);
 c = mix(c * 0.95, min(c * 1.05, vec3(1.0)), step_two);
 vec3 along = blade_to - blade_from;
 vec3 near = blade_from + along * clamp(dot(at - blade_from, along) / max(dot(along, along), 0.0001), 0.0, 1.0) - at;
 float far = length(near);
 float warm = max(dot(n, near / max(far, 0.001)), 0.0) * smoothstep(2.6, 0.2, far) * blade_light;
 c += vec3(1.0, 0.46, 0.14) * (smoothstep(0.16, 0.20, warm) * 0.16 + smoothstep(0.42, 0.47, warm) * 0.22) * (0.35 + c);
 c = mix(c, own, shines);
 // Blasts, beams and muzzle fire, the same lamps as for everybody else.
 c = lamplit(c, lamp, hue, n.xy);
 c = mix(c, vec3(1.0, 0.90, 0.84), burn);
 c += surge.rgb * surge.a * (0.25 + 0.7 * dot(c, vec3(0.3, 0.59, 0.11)));
 ALBEDO = c;
}

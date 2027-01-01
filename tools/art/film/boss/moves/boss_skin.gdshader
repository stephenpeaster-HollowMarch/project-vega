shader_type spatial;
render_mode unshaded, cull_back;
// Boss 1 as a solid body with his painted surface. The painting brings its own lines and steps of colour;
// here the sun adds one flat step of shade, and the blade throws warm light on whatever faces it.
#include "res://stage/boss_behind.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sun = vec3(-0.46, 0.74, 0.49);
uniform vec3 blade_from = vec3(0.0, -50.0, 0.0);
uniform vec3 blade_to = vec3(0.0, -50.0, 0.1);
uniform float blade_light = 0.0;
uniform float flash = 0.0;
varying vec3 at;
varying vec3 way;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = mat3(MODEL_MATRIX) * NORMAL; POSITION = behind_her(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, at.y, 0.0); }
void fragment() {
 vec3 c = texture(paint, UV).rgb;
 vec3 n = normalize(way);
 float lit = dot(n, normalize(sun));
 float w = max(fwidth(lit), 0.01);
 float step_one = smoothstep(-0.12 - w, -0.12 + w, lit);
 float step_two = smoothstep(0.62 - w, 0.62 + w, lit);
 c *= mix(vec3(0.60, 0.56, 0.74), vec3(1.0), step_one);
 c = mix(c, min(c * 1.16 + 0.015, vec3(1.0)), step_two);
 vec3 along = blade_to - blade_from;
 vec3 near = blade_from + along * clamp(dot(at - blade_from, along) / max(dot(along, along), 0.0001), 0.0, 1.0) - at;
 float far = length(near);
 float warm = max(dot(n, near / max(far, 0.001)), 0.0) * smoothstep(2.6, 0.2, far) * blade_light;
 c += vec3(1.0, 0.46, 0.14) * (smoothstep(0.16, 0.20, warm) * 0.16 + smoothstep(0.42, 0.47, warm) * 0.22) * (0.35 + c);
 ALBEDO = mix(c, vec3(1.0, 0.95, 0.88), flash);
}

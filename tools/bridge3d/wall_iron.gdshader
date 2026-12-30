shader_type spatial;
render_mode cull_back, unshaded;
#include "iron.gdshaderinc"
// The barricade's metal: machined, worn, in the light of this world. Its
// cylinders burn in the colour of the wall and light the iron around them.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(0.36, 0.80, 1.0, 1.0);
uniform float glow = 1.0;
varying vec3 lamp;
varying vec3 hue;
varying vec3 out_of;
varying float high;
void vertex() {
 vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 vec3 cast;
 lamp = lamplight(at, cast);
 hue = cast;
 high = at.y;
}
void fragment() {
 vec3 c = texture(skin, UV).rgb;
 float energy = smoothstep(0.10, 0.28, c.b - c.r) * smoothstep(0.45, 0.75, c.b);
 float fire;
 vec3 n = normalize(out_of);
 vec3 body = iron(c * vec3(0.86, 0.90, 1.0), n, lamp, hue, UV, 0.0, fire);
 // The light of the cores and panes on the metal beside them.
 body += c * tint.rgb * glow * 0.62 * (0.35 + 0.65 * abs(n.x));
 float lum = dot(c, vec3(0.3, 0.59, 0.11));
 vec3 hot = mix(tint.rgb * 0.30, mix(tint.rgb * 1.25, vec3(1.25), smoothstep(0.70, 0.98, lum)), 0.12 + 0.88 * glow);
 ALBEDO = mix(body, hot, energy);
 if (high < 0.0) discard;
}

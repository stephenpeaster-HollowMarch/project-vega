shader_type spatial;
render_mode cull_back, unshaded;
#include "iron.gdshaderinc"
// The furnace roller. Four painted columns of plates run around it, the round
// ends are painted on their own. COLOR.r: 1 on an end. Custom: which column.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cap : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float clock;
varying vec3 lamp;
varying vec3 hue;
varying vec3 out_of;
varying flat float ending;
void vertex() {
 ending = COLOR.r;
 if (ending < 0.5) UV.x = (UV.x + INSTANCE_CUSTOM.x) * 0.25;
 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
void fragment() {
 vec3 c = ending > 0.5 ? texture(cap, UV).rgb : texture(skin, UV).rgb;
 float fire;
 ALBEDO = iron(c, normalize(out_of), lamp, hue, UV, clock, fire);
}

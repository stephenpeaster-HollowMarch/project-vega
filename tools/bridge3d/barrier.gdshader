shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "light.gdshaderinc"
varying vec3 lamp_here;
varying vec3 hue;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float here = 1000.0; // her place: behind it everything sinks away
uniform float rise; // it comes up out of the road
varying float high;
void vertex() { high = VERTEX.y; VERTEX.y *= rise * (1.0 - smoothstep(here + 0.6, here + 4.0, (MODEL_MATRIX * vec4(VERTEX, 1.0)).z));
 vec3 cast;
 lamp_here = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
void fragment() {
 vec4 c = texture(sheet, UV);
 float lamp = clamp((c.r - max(c.g, c.b)) * 2.0, 0.0, 1.0) * smoothstep(0.7, 1.0, c.r);
 ALBEDO = c.rgb * COLOR.rgb + vec3(1.0, 0.25, 0.2) * lamp * (0.15 + 0.35 * (0.5 + 0.5 * sin(clock * 9.0)));
 ALBEDO = lamplit(ALBEDO, lamp_here * 0.5, hue, vec2(0.0));
 ALPHA = c.a;
 ALPHA_SCISSOR_THRESHOLD = 0.5;
}

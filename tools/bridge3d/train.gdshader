shader_type spatial;
render_mode cull_back, unshaded;
#include "iron.gdshaderinc"
// The war train: a solid model in the light of this world. The furnace and its
// slits burn, the wheels turn, everything on it trembles with the engine.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float shown = 1.0; // it comes out of the dark of the tunnel
varying vec3 lamp;
varying vec3 hue;
varying vec3 out_of;
varying float far;
void vertex() {
 vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 vec3 cast;
 lamp = lamplight(at, cast);
 hue = cast;
 far = smoothstep(26.0, 110.0, -at.z);
}
void fragment() {
 vec3 c = texture(skin, UV).rgb;
 float fire;
 vec3 body = iron(c, normalize(out_of), lamp, hue, UV, clock, fire);
 // In the tunnel only its edges catch the red lamps, and the fire is all there is to see.
 vec3 hidden = vec3(0.045, 0.018, 0.024) + body * vec3(0.20, 0.10, 0.09) + vec3(1.0, 0.48, 0.12) * fire * (1.5 + 0.3 * sin(clock * 23.0));
 ALBEDO = mix(mix(hidden, body, shown), vec3(0.42, 0.63, 0.86), 0.22 * far * shown);
}

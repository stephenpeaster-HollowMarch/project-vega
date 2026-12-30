shader_type spatial;
render_mode cull_back, unshaded;
#include "light.gdshaderinc"
// The war train: a solid model in the light of this world. The furnace and its
// slits burn, the wheels turn, everything on it trembles with the engine.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float shown = 1.0; // it comes out of the dark of the tunnel
uniform float wheels; // how far they have rolled, for the parts that turn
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
 // Fire is what is far more orange than any rust on it.
 float fire = smoothstep(0.42, 0.72, c.r - c.b) * smoothstep(0.62, 0.92, c.r);
 vec3 n = normalize(out_of);
 vec3 sun = normalize(vec3(-0.52, 0.74, 0.42));
 float key = dot(n, sun);
 vec3 body = c * mix(vec3(0.50, 0.56, 0.78), vec3(1.42, 1.28, 1.08), smoothstep(-0.25, 0.85, key));
 // Sky on everything that faces up, and a hard shine on worn metal.
 body += vec3(0.10, 0.17, 0.26) * max(n.y, 0.0) * 0.55;
 vec3 seen = normalize(vec3(0.0, 0.2419, 0.9703));
 float shine = pow(max(dot(n, normalize(sun + seen)), 0.0), 26.0);
 body += vec3(1.0, 0.93, 0.80) * shine * 0.55 * smoothstep(0.10, 0.55, dot(c, vec3(0.33)));
 // Its own fire lights it only a little, or black iron would turn to copper.
 body = lamplit(body, lamp * 0.20, hue, vec2(n.x, n.y));
 // Grooves and undersides sink into the dark.
 body *= mix(0.62, 1.0, smoothstep(0.04, 0.34, dot(c, vec3(0.33)))) * mix(0.60, 1.0, smoothstep(-0.7, 0.1, n.y));
 float flicker = 0.82 + 0.14 * sin(clock * 31.0 + UV.x * 40.0) + 0.10 * sin(clock * 17.0 + UV.y * 23.0);
 body = mix(body, c * vec3(1.55, 1.25, 1.05) * flicker + vec3(0.30, 0.10, 0.0), fire);
 ALBEDO = mix(mix(vec3(0.02, 0.02, 0.05), body, max(shown, fire * 0.9)), vec3(0.42, 0.63, 0.86), 0.22 * far * shown);
}

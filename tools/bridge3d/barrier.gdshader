shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "light.gdshaderinc"
varying vec3 lamp_here;
varying vec3 hue;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float gap = 27.0; // from one gate to the next, as built
uniform vec4 spots[4]; // of each gate: its line on the road, size, floor of the tunnel, how far unfolded
uniform vec4 states[4]; // lasers on, out in the daylight, how much still stands above the road
varying float lit;
void vertex() {
 // UV2 is where its post stands: on the road, and folded together in the tunnel.
 int gate = clamp(int(round(-VERTEX.z / gap)), 0, 3);
 vec4 spot = spots[gate];
 float post = mix(UV2.y, UV2.x, spot.w);
 VERTEX = vec3((post + VERTEX.x - UV2.x) * spot.y, VERTEX.y * spot.y * states[gate].z + spot.z, spot.x + VERTEX.z + gap * float(gate));
 lit = states[gate].y;
 vec3 cast;
 lamp_here = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
}
void fragment() {
 vec4 c = texture(sheet, UV);
 float lamp = clamp((c.r - max(c.g, c.b)) * 2.0, 0.0, 1.0) * smoothstep(0.7, 1.0, c.r);
 ALBEDO = c.rgb * COLOR.rgb + vec3(1.0, 0.25, 0.2) * lamp * (0.15 + 0.35 * (0.5 + 0.5 * sin(clock * 9.0)));
 ALBEDO = lamplit(ALBEDO, lamp_here * 0.5, hue, vec2(0.0));
 // In the tunnel only its red lamps are seen.
 ALBEDO = mix(c.rgb * vec3(0.24, 0.10, 0.10) + vec3(1.0, 0.22, 0.14) * lamp * 1.2, ALBEDO, lit);
 ALPHA = c.a;
 ALPHA_SCISSOR_THRESHOLD = 0.5;
}

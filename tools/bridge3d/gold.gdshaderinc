// Polished gold in this world: it mirrors the sky, the dark line of sea and rock
// and the bright road (tools/art/gold), and glows in the light of what burns.
#include "light.gdshaderinc"
uniform sampler2D mirror : filter_linear_mipmap, repeat_enable;
uniform vec3 metal = vec3(1.0, 0.68, 0.24);
vec3 gold(vec3 n, vec3 view, float rough, vec3 lamp, vec3 hue) {
 vec3 r = reflect(-view, n);
 vec2 at = vec2(atan(r.x, r.z) / 6.2831853 + 0.5, acos(clamp(r.y, -1.0, 1.0)) / 3.14159265);
 vec3 seen = textureLod(mirror, at, rough).rgb;
 seen = seen * seen * 2.0;
 float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
 vec3 c = seen * mix(metal, vec3(1.0, 0.93, 0.78), edge * 0.6) * 1.30;
 // A little of its own colour everywhere, so the dark parts stay warm gold.
 c += metal * metal * vec3(0.20, 0.155, 0.12) * (0.65 + 0.35 * n.y);
 float much = min(lamp.x, 2.0);
 c += metal * hue * much * 0.16 * clamp(0.6 + 0.6 * dot(n.xy, lamp.yz / max(lamp.x, 0.001)), 0.0, 1.3);
 return c;
}

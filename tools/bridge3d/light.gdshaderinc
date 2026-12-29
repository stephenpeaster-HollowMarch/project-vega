// One light for everybody. The sun stands up on the left, the sky fills the
// other side with cool blue, and whatever burns or beams adds its own glow.
const vec2 SUN = vec2(0.42, 0.53); // how far a shadow runs per metre of height
const vec2 SUN_SIDE = vec2(-0.72, 0.69); // towards the sun, across the picture
uniform vec4 lamps[16]; // eight lines of light: end and reach, end and strength
uniform int lamp_count;
uniform vec3 lamp_tints[8]; // every light has its own colour
// x: how much light arrives. yz: from which side, across the picture.
// hue: the colours of all of it, mixed by how much each one gives.
vec3 lamplight(vec3 at, out vec3 hue) {
 vec3 sum = vec3(0.0);
 hue = vec3(0.0);
 for (int i = 0; i < lamp_count; i++) {
  vec3 a = lamps[i * 2].xyz;
  vec3 along = lamps[i * 2 + 1].xyz - a;
  float t = clamp(dot(at - a, along) / max(dot(along, along), 0.001), 0.0, 1.0);
  vec3 way = a + along * t - at;
  float far = dot(way, way) / (lamps[i * 2].w * lamps[i * 2].w);
  float w = lamps[i * 2 + 1].w / (1.0 + 1.3 * far + 1.4 * far * far);
  sum += vec3(w, way.xy * (w / max(length(way), 0.4)));
  hue += lamp_tints[i] * w;
 }
 hue /= max(sum.x, 0.0001);
 return sum;
}
// The sun on a flat picture: n points out of the body, across the picture.
vec3 sunlit(vec3 c, vec2 n) {
 float key = dot(n, SUN_SIDE);
 return c * mix(vec3(0.70, 0.78, 0.98), vec3(1.20, 1.10, 0.95), smoothstep(-0.70, 0.75, key));
}
// Fire and beams: the side that faces them catches most, highlights first.
vec3 lamplit(vec3 c, vec3 lamp, vec3 hue, vec2 n) {
 float much = min(lamp.x, 2.2);
 float facing = clamp(0.5 + 0.8 * dot(n, lamp.yz / max(lamp.x, 0.001)), 0.0, 1.0);
 float lum = dot(c, vec3(0.3, 0.59, 0.11));
 float near_side = facing * facing;
 float catch_it = much * mix(0.18, 1.5, near_side);
 vec3 warm = mix(c, c * (0.36 + 1.18 * hue), min(catch_it * 0.6, 0.85));
 // A hot edge along the outline that faces the light.
 float edge = smoothstep(0.55, 1.0, near_side) * min(much, 1.6);
 vec3 lit = warm + hue * catch_it * (0.13 + 0.62 * lum) + min(hue + 0.12, vec3(1.0)) * edge * 0.16;
 // Bright, but never bleached into another colour.
 return lit / max(1.0, max(lit.r, max(lit.g, lit.b)) * 0.92);
}

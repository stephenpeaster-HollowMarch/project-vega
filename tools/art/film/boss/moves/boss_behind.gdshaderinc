// The heroine is always seen in front of him, whatever he swings (Stephen wants to see her at every moment).
// What would be nearer than she is keeps its place on the screen and its order, only its depth moves behind hers,
// and never so far that the road would cover it.
uniform float hers = 1000.0; // how deep she stands, 1000 is off
vec4 behind_her(mat4 projection, vec3 view, float height) {
 vec4 p = projection * vec4(view, 1.0);
 float from = -hers - 1.6;
 if (hers > 999.0 || view.z < from) return p;
 float z = from + 1.45 * (1.0 - exp(-(view.z - from) / 1.45));
 z = max(z, view.z - 0.8 * max(height, 0.0));
 vec4 q = projection * vec4(view.xy, z, 1.0);
 p.z = q.z / q.w * p.w;
 return p;
}

// The heroine is always seen in front of him, whatever he swings (Stephen wants to see her at every moment).
// What would be nearer than she is keeps its place on the screen and its order, only its depth moves behind hers,
// and never so far that the road would cover it.
uniform float hers = 1000.0; // how deep she stands, 1000 is off
// How far a point may go back at its height above the road. The same for everything he is and wears, or the arm would
// show through the sleeve. Little near the road: his soles stand on it.
float may_give(float height) { return 0.45 * clamp(height, 0.0, 0.4) + 1.7 * max(height - 0.4, 0.0); }
// The blade swings above the troops: from a little outside the sleeve on it lies before those who are drawn see-through.
const float ABOVE = 2.6;
float above(float along) { return ABOVE * smoothstep(0.10, 0.32, along); }
// further: how much deeper than its own place, for the ink line and the trail.
vec4 behind_her(mat4 projection, vec3 view, float height, float further, float lift) {
 vec4 p = projection * vec4(view, 1.0);
 float from = -hers - 0.6;
 float z = view.z;
 if (hers < 999.0 && z > from) z = max(from + 0.5 * (1.0 - exp(-(z - from) / 0.5)), z - may_give(height));
 z += lift - further;
 if (hers < 999.0) z = min(z, -hers - 0.08 - further); // but never before her
 vec4 q = projection * vec4(view.xy, z, 1.0);
 p.z = q.z / q.w * p.w;
 return p;
}

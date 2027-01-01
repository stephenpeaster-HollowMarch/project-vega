// The heroine is always seen in front of him, whatever he swings (Stephen wants to see her at every moment).
// What would be nearer than she is keeps its place on the screen and its order, only its depth moves behind hers,
// and never so far that the road would cover it.
uniform float hers = 1000.0; // how deep she stands, 1000 is off
// How far a point may go back at its height above the road. The same for everything he is and wears, or the arm would
// show through the sleeve. Little near the road: his soles stand on it.
float may_give(float height) { return 0.45 * clamp(height, 0.0, 0.4) + 1.7 * max(height - 0.4, 0.0); }
// The blade swings above the troops: from a little outside the sleeve on it lies before those who are drawn see-through.
// Only while it points at us: a blade that points away comes out of the sleeve and lies behind its rim.
const float ABOVE = 6.0;
uniform float toward = 0.0;
uniform float her_side = 0.0; // where she stands, left or right of the middle of the picture, in metres
uniform float whole_arm = 0.0; // 1: sleeve, ring and hinge are lifted as well, so the blade needs no gap at its root
float above(float along) { return ABOVE * toward * mix(smoothstep(0.16, 0.42, along), 1.0, whole_arm); }
// further: how much deeper than its own place, for the ink line and the trail.
vec4 behind_her(mat4 projection, vec3 view, float height, float further, float lift) {
 vec4 p = projection * vec4(view, 1.0);
 further *= 1.0 + 0.8 * lift; // lifted, line and glow keep well apart from the blade, or they cut it into pieces
 float from = -hers - 0.6;
 float z = view.z;
 if (hers < 999.0 && z > from) z = max(from + 0.5 * (1.0 - exp(-(z - from) / 0.5)), z - may_give(height));
 // His feet stand before the light walls and lines at the edge of a zone: they never shine through his shins.
 if (hers < 999.0) z += 2.4 * (1.0 - smoothstep(1.8, 4.2, height));
 z += lift - further;
 // But never before her. Well beside her it may come nearer.
 // His feet too: held behind her they sank under the red light of the floor, although they stood beside her.
 float beside = abs(view.x - her_side);
 if (hers < 999.0) z = min(z, -hers - 0.08 - further + 7.0 * max(smoothstep(2.2, 3.6, beside) * smoothstep(0.0, 1.0, lift), smoothstep(1.3, 2.3, beside) * (1.0 - smoothstep(1.8, 4.2, height))));
 vec4 q = projection * vec4(view.xy, z, 1.0);
 p.z = q.z / q.w * p.w;
 return p;
}

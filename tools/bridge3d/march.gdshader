shader_type spatial;
uniform float clock;
uniform float newest;
uniform bool friendly;
uniform float recoil;
uniform float stride_weight;

void vertex() {
 // Spawn order is reversed for enemies. Keep phase attached to the
 // individual as recruits arrive and the front ranks disappear.
 float unit = friendly ? float(INSTANCE_ID) : newest - float(INSTANCE_ID);
 float phase = unit * 2.39996 + clock * (friendly ? 4.0 : 12.0);
 float stride = sin(phase);
 float lift = stride * stride;
 if (VERTEX.y > 0.027 || UV2.x != 0.0) {
  float weight = smoothstep(0.035, 0.39, VERTEX.y);
  VERTEX.x += weight * stride * (friendly ? 0.01 : 0.031);
  VERTEX.y += weight * lift * (friendly ? 0.014 : 0.042);
  if (friendly) {
   VERTEX.z -= weight * recoil * 0.069;
   if (UV2.x != 0.0) {
    float step_phase = sin(unit * 2.4 + clock * 23.0) * UV2.x * stride_weight;
    VERTEX.x += step_phase * 0.055;
    VERTEX.y += max(0.0, step_phase) * 0.085;
   }
  } else if (UV2.x != 0.0) {
   float step_phase = stride * UV2.x;
   VERTEX.z += step_phase * 0.078;
   VERTEX.y += max(0.0,step_phase) * 0.06;
  }
 }
}
void fragment() {
 ALBEDO = COLOR.rgb;
}

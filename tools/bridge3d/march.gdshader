shader_type spatial;
uniform float clock;
uniform float newest;
uniform bool friendly;
uniform float recoil;
varying float haze;


void vertex() {
 // Subtle coastal haze on distant enemies, shared across each silhouette.
 haze = friendly ? 0.0 : .29 * smoothstep(8.,130.,-MODEL_MATRIX[3].z);
 // Spawn order is reversed for enemies. Keep phase attached to the
 // individual as recruits arrive and the front ranks disappear.
 float unit = friendly ? float(INSTANCE_ID) : newest - float(INSTANCE_ID);
 float phase = unit * 2.39996 + clock * (friendly ? 4.0 : 12.0);
 float stride = sin(phase);
 float lift = stride * stride;
 if (VERTEX.y > 0.027 || UV2.x != 0.0) {
  float ankle = 1.0 - smoothstep(.054,.196,VERTEX.y);
  float weight = smoothstep(0.035, 0.39, VERTEX.y);
  VERTEX.x += weight * stride * (friendly ? 0.01 : 0.031);
  VERTEX.y += weight * lift * (friendly ? 0.014 : 0.042);
  if (friendly) {
   float walk = sin(INSTANCE_CUSTOM.x * 6.2831853);
   float pace = INSTANCE_CUSTOM.y;
   float lateral = INSTANCE_CUSTOM.z * 2.0 - 1.0;
   VERTEX.x -= weight * (lateral * 0.052 + walk * pace * 0.025);
   VERTEX.y += weight * abs(walk) * pace * 0.053;
   VERTEX.z -= weight * recoil * 0.069;
   if (UV2.x != 0.0) {
    // Keep the upper leg at the hip while the boot swings.
    float foot = walk * UV2.x * ankle;
    VERTEX.x -= foot * lateral * 0.105;
    VERTEX.z += foot * pace * 0.074;
    VERTEX.y += max(0.0,cos(INSTANCE_CUSTOM.x * 6.2831853)*UV2.x) * pace * ankle * 0.092;
   }
  } else if (UV2.x != 0.0) {
   float step_phase = stride * UV2.x * (1.0-smoothstep(.03,.295,VERTEX.y));
   VERTEX.z += step_phase * 0.078;
   VERTEX.y += max(0.0,cos(phase)*UV2.x) * (1.0-weight) * 0.068;
  } else if (UV2.y != 0.0) {
   // Swing each gauntlet against the forward leg.
   float swing = -stride * UV2.y;
   VERTEX.z += swing * 0.112;
   VERTEX.y += max(0.0,swing) * 0.052;
  }
 }
}
void fragment() {
 ALBEDO = mix(COLOR.rgb,vec3(.60,.77,.94),haze);
}

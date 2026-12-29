shader_type spatial;
render_mode unshaded;
// Belt plates slide as one body, so each keeps its own shading. They dip out
// of sight at the far roller instead of popping.
uniform float far_edge;
varying float depth_along;
void vertex() {
 vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 depth_along=at.z-far_edge;
}
void fragment() {
 if(depth_along<0.) discard;
 ALBEDO=COLOR.rgb*mix(.55,1.,smoothstep(0.,7.,depth_along));
}

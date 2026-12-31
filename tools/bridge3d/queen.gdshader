shader_type spatial;
render_mode cull_disabled;
// One mesh, bent in the vertex shader so nothing can split: UV2.x marks the
// wings (above 1 is the lower pair), UV2.y the scythe arms (below 0, the tail).
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform float clock;
uniform float raise;
uniform float sting;
uniform float unit = 3.0;
uniform float dark; // 1 deep in the tunnel: only what glows is seen

vec2 spin(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }

void vertex() {
 float side = sign(VERTEX.x);
 bool low = UV2.x > 1.0;
 float wing = low ? UV2.x - 1.0 : UV2.x;
 if (wing > 0.0) {
  vec2 hinge = vec2(side * 0.14, low ? 0.15 : 0.24) * unit;
  float beat = sin(clock * 27.0 - (low ? 0.9 : 0.0)) * (low ? 0.26 : 0.36);
  // Tips trail the root, so the membrane flexes instead of hinging.
  beat += sin(clock * 27.0 - 1.4) * 0.16 * wing;
  VERTEX.xy = hinge + spin(VERTEX.xy - hinge, side * beat * wing);
 }
 if (UV2.y > 0.0) {
  vec2 shoulder = vec2(0.17, 0.10) * unit;
  float swing = raise * UV2.y + sin(clock * 2.1 + side) * 0.05 * UV2.y;
  VERTEX.yz = shoulder + spin(VERTEX.yz - shoulder, swing);
  VERTEX.x += side * abs(raise) * UV2.y * 0.10 * unit;
 } else if (UV2.y < 0.0) {
  vec2 waist = vec2(-0.02, 0.0) * unit;
  VERTEX.yz = waist + spin(VERTEX.yz - waist, (sin(clock * 2.6) * 0.10 - sting * 0.55) * UV2.y);
 }
}

void fragment() {
 vec3 c = texture(skin, UV).rgb;
 float glow = clamp((c.g - max(c.r, c.b)) * 2.6, 0.0, 1.0);
 ALBEDO = c * (1.0 - 0.93 * dark);
 ROUGHNESS = 0.48;
 METALLIC = 0.2;
 RIM = 0.5 * (1.0 - dark);
 RIM_TINT = 0.5;
 EMISSION = c * glow * (0.75 + 0.25 * sin(clock * 5.0));
}

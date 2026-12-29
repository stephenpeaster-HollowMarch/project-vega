shader_type spatial;
render_mode cull_back;
// UV2.x marks hair by distance from its tie, UV2.y marks soft areas. Both are
// painted once from the rest pose. Springs in sway.gd supply the offsets.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
uniform vec3 hair;
uniform vec3 soft;
uniform float clock;
uniform float gloss = 0.6;
// Rest-pose place in COLOR: height, distance from the middle, depth.
uniform bool suit;
varying vec3 rest;

void vertex() {
 rest = COLOR.rgb;
 float strand = UV2.x;
 VERTEX += hair * strand * strand;
 VERTEX += normalize(hair + vec3(0.0001)) * length(hair) * 0.22 * strand * sin(clock * 6.0 - strand * 4.0);
 VERTEX += soft * UV2.y;
}

void fragment() {
 vec3 c = texture(skin, UV).rgb;
 if (suit) {
  // A full-cut leg line, sitting low on the seat and rising over the hip.
  float side = rest.y / 5.0;
  float back = smoothstep(0.51, 0.485, rest.z);
  float line = mix(0.520, 0.497, back) + mix(0.090, 0.072, back) * smoothstep(0.030, 0.095, side);
  float in_suit = smoothstep(line - 0.0015, line + 0.0015, rest.x) * (1.0 - smoothstep(0.618, 0.622, rest.x)) * (1.0 - smoothstep(0.108, 0.112, side));
  float trim = in_suit * (1.0 - smoothstep(line + 0.004, line + 0.007, rest.x));
  vec3 black = vec3(0.022, 0.019, 0.034);
  c = mix(c, mix(black, vec3(0.52, 0.24, 0.95), trim), in_suit);
  EMISSION = vec3(0.35, 0.13, 0.75) * trim;
 }
 ALBEDO = c;
 NORMAL_MAP = texture(bumps, UV).rgb;
 NORMAL_MAP_DEPTH = 0.8;
 ROUGHNESS = gloss;
 METALLIC = 0.08;
 RIM = 0.4;
 RIM_TINT = 0.4;
}

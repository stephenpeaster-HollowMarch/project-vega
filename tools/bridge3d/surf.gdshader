shader_type spatial;
render_mode unshaded;

uniform sampler2D coast_map : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;

void fragment() {
 // Keep the island and breaking shore registered to their original pixels.
 float depth = smoothstep(.194, .62, UV.y);
 float swell = 0.0;
 float chop = 0.0;
 if (depth > 0.0) {
  swell = sin(dot(UV,vec2(22.,86.))-clock*1.65);
  chop = sin(dot(UV,vec2(-57.,171.))-clock*2.35);
 }
 vec2 drift = vec2(.0038*chop,.0031*swell+.0014*chop);
 vec3 sea = texture(coast_map, UV+depth*drift).rgb;
 // Only already bright foam catches extra sunlight.
 float foam = smoothstep(.57,.96,sea.g);
 ALBEDO = sea + vec3(.14,.095,.05)*foam*depth*max(0.,swell*chop);
}

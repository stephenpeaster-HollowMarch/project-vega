shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "light.gdshaderinc"
// A weapon turning over the road: 64 drawings of the real 3D model.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float frame;
uniform float burn;
uniform float shown = 1.0;
void fragment() {
 float k = floor(mod(frame, 64.0));
 vec2 cell = vec2(mod(k, 8.0), floor(k / 8.0));
 vec4 c = texture(sheet, (cell + clamp(UV, vec2(0.006), vec2(0.994))) / 8.0);
 ALBEDO = mix(c.rgb * 1.12, vec3(1.0, 0.97, 0.9), burn);
 ALPHA = c.a * shown;
}

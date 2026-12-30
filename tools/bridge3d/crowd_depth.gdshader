shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, blend_mix, shadows_disabled;
// The crowd once more, only as depth (interlock in bridge.gd).
#define ONLY_DEPTH
#include "crowd_body.gdshaderinc"

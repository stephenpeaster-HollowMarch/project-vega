shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, blend_mix, shadows_disabled;
// Her once more, only as depth (stand_apart in bridge.gd).
#define ONLY_DEPTH
#include "film_body.gdshaderinc"

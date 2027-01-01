shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#define ONLY_SHADE
// Her shadow alone, painted before the squad: whoever stands on it stands in front of it.
#include "film_body.gdshaderinc"

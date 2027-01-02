shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// The see-through soldiers, near to far: every spot of the screen is given once, to the nearest. Three of them one behind the other were a blue mush in which
// nobody had a head (a reviewer, January 1); now the front one is clear and the road with every shadow on it is seen through him (bridge.gd, one_layer).
stencil_mode read, write, compare_not_equal, 9;
#define ONE_LAYER
#include "crowd_body.gdshaderinc"

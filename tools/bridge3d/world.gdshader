shader_type spatial;
render_mode unshaded;
// The world around the gate is alive (Stephen, 178). One quad, painted layers, from far to near:
// sky, far clouds, near clouds, wind turbines, hills, mist in the valleys behind the front ridge, and the sea that rolls in.
// Every layer is a finished drawing. Here they are only put in their place and moved.
// All places are in points of the old painting, 941 wide, 1672 high.
uniform sampler2D coast_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sky_map : source_color, filter_linear, repeat_disable;
uniform sampler2D cloud_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D land_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ridge_map : filter_linear, repeat_disable;
uniform sampler2D mist_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mill_map : source_color, filter_linear_mipmap, repeat_disable;
// The sea: two halves, each on two sheets of twenty drawings.
uniform sampler2D left_0 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D left_1 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D right_0 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D right_1 : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 drift;      // how far the far and the near clouds have gone round, 0 to 1
uniform vec3 mills;      // which of the 24 drawings each turbine shows
uniform vec4 banks;      // the four banks of mist: how far each is on its way, 0 to 1
uniform vec3 haze;       // drawing of the mist, the next one, how much of the next
uniform vec3 wave_left;  // drawing of the sea left of the bridge, the next one, how much of the next
uniform vec3 wave_right; // and right of it, half a round apart, so the whole sea never swells in one beat
const vec2 PAINT = vec2(941., 1672.);
const float LAND = 403.;
const vec4 SEA = vec4(232., 408., 400., 541.); // first line of the sea films in the painting, their height, their width, and where the right one begins

vec4 cloud(vec2 p, float row, float gone, vec2 gx, vec2 gy) {
 vec2 uv = vec2(p.x / 1180. - gone, (clamp(p.y / 190., .004, .996) + row) * .5);
 return textureGrad(cloud_map, uv, gx, gy);
}
vec4 mill(vec2 p, vec2 foot, float high, float n, vec2 gx, vec2 gy) {
 vec2 q = (p - foot) / high + vec2(.5, .945);
 if (q.x < .01 || q.x > .99 || q.y < .01 || q.y > .99) return vec4(0.);
 vec2 cell = vec2(mod(n, 6.), floor(n / 6.));
 return textureGrad(mill_map, (cell + q) / vec2(6., 4.), gx / high, gy / high);
}
vec3 mist(vec2 p, vec2 from, float way, float wide, float run, vec2 gx, vec2 gy) {
 vec2 q = (p - from - vec2(way * run, -4. * run)) / vec2(wide, wide * .25) + vec2(.5, .78);
 if (q.x < .02 || q.x > .98 || q.y < .02 || q.y > .98) return vec3(0.);
 vec2 s = vec2(1. / (wide * 4.), 1. / (wide * .25 * 5.));
 vec3 a = textureGrad(mist_map, (vec2(mod(haze.x, 4.), floor(haze.x / 4.)) + q) / vec2(4., 5.), gx * s, gy * s).rgb;
 vec3 b = textureGrad(mist_map, (vec2(mod(haze.y, 4.), floor(haze.y / 4.)) + q) / vec2(4., 5.), gx * s, gy * s).rgb;
 // Toward the ground it thins out, no straight lower edge.
 return mix(a, b, haze.z) * smoothstep(0., .22, run) * (1. - smoothstep(.7, 1., run)) * (1. - smoothstep(.58, .80, q.y + .05 * sin(q.x * 23.) + .03 * sin(q.x * 51. + 2.)));
}
vec3 drawing(bool left, float n, vec2 q, vec2 gx, vec2 gy) {
 float k = mod(n, 20.);
 vec2 uv = (vec2(mod(k, 5.), floor(k / 5.)) + q) / vec2(5., 4.);
 if (left) return n < 20. ? textureGrad(left_0, uv, gx, gy).rgb : textureGrad(left_1, uv, gx, gy).rgb;
 return n < 20. ? textureGrad(right_0, uv, gx, gy).rgb : textureGrad(right_1, uv, gx, gy).rgb;
}
vec2 in_sea(vec2 p) { return clamp(vec2((p.x < 470. ? p.x : p.x - SEA.w) / SEA.z, (p.y - SEA.x) / SEA.y), vec2(.003), vec2(.997)); }
vec3 water(vec2 p, vec2 gx, vec2 gy) {
 bool left = p.x < 470.;
 vec2 q = in_sea(p), s = vec2(1. / (SEA.z * 5.), 1. / (SEA.y * 4.));
 vec3 wave = left ? wave_left : wave_right;
 return mix(drawing(left, wave.x, q, gx * s, gy * s), drawing(left, wave.y, q, gx * s, gy * s), wave.z);
}
void fragment() {
 vec2 p = UV * PAINT;
 vec2 gx = dFdx(p), gy = dFdy(p);
 vec3 colour;
 if (p.y > 318.) {
  // Open water. Below the film the bridge and the squad cover the sea, there the old painting goes on.
  float below = smoothstep(.93, .99, (p.y - SEA.x) / SEA.y);
  colour = water(p, gx, gy);
  if (below > 0.) colour = mix(colour, textureGrad(coast_map, UV, gx / PAINT, gy / PAINT).rgb, below);
 } else {
  vec4 land = textureGrad(land_map, vec2(UV.x, p.y / LAND), gx / vec2(PAINT.x, LAND), gy / vec2(PAINT.x, LAND));
  colour = vec3(0.);
  vec2 cx = gx / vec2(1180., 380.), cy = gy / vec2(1180., 380.);
  if (land.a < .99) {
   colour = textureLod(sky_map, vec2(UV.x, p.y / 300.), 0.).rgb;
   vec4 far = cloud(p, 0., drift.x, cx, cy);
   colour = mix(colour, mix(far.rgb, colour, .16), far.a);
   vec4 near = cloud(p, 1., drift.y, cx, cy);
   colour = mix(colour, near.rgb, near.a);
   vec4 m = mill(p, vec2(159., 166.), 78., mills.x, gx / vec2(6., 4.), gy / vec2(6., 4.));
   if (p.x > 400.) m = p.x < 740. ? mill(p, vec2(647., 155.), 96., mills.y, gx / vec2(6., 4.), gy / vec2(6., 4.)) : mill(p, vec2(818., 188.), 94., mills.z, gx / vec2(6., 4.), gy / vec2(6., 4.));
   colour = mix(colour, m.rgb, m.a);
  }
  // The shadows of the near clouds wander over the hills.
  // A hill lies at a slant, so the shadow of a cloud is long and low on it: its own shape, pressed flat.
  float shade = textureLod(cloud_map, vec2((p.x + p.y * .35) / 1180. - drift.y + .13, .52 + .46 * clamp((p.y - 70.) / 230., 0., 1.)), 4.6).a;
  land.rgb *= 1. - vec3(.30, .24, .15) * smoothstep(.10, .85, shade);
  colour = mix(colour, land.rgb, land.a);
  // Mist comes up behind the front ridge, moves through the valley and is gone.
  float behind = 1. - textureLod(ridge_map, vec2(UV.x, p.y / LAND), 0.).r;
  if (behind > .01 && p.y > 130.) {
   vec3 m = p.x < 470. ? max(mist(p, vec2(120., 226.), 150., 200., banks.x, gx, gy), mist(p, vec2(120., 222.), 150., 170., banks.y, gx, gy)) : max(mist(p, vec2(690., 222.), 130., 210., banks.z, gx, gy), mist(p, vec2(690., 216.), 130., 170., banks.w, gx, gy));
   float a = clamp(max(m.r, max(m.g, m.b)), 0., 1.) * behind * .85;
   colour = colour * (1. - a) + m * behind * .85;
  }
  // The surf: the sharp painting stays, only what moves in the sea film is added to it. Right at the water the film takes over.
  if (p.y > 250.) {
   vec3 now = water(p, gx, gy);
   vec2 s = vec2(1. / (SEA.z * 5.), 1. / (SEA.y * 4.));
   vec3 still = drawing(p.x < 470., 0., in_sea(p), gx * s, gy * s);
   colour = clamp(colour + (now - still) * smoothstep(250., 262., p.y), 0., 1.);
   colour = mix(colour, now, smoothstep(304., 316., p.y));
  }
 }
 ALBEDO = colour;
}

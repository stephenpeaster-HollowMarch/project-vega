// The exact shape of every pickup in the finished picture: 1 on it, 0 beside it.
#include "res://src/goods_sheet.gdshaderinc"
uniform sampler2D goods_sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D goods_turns : filter_linear_mipmap, repeat_disable;
uniform vec4 goods_what[20];  // kind, phase, how solid, 1 on the right belt
uniform vec4 goods_turn[20];  // from the screen into its picture
uniform vec4 goods_from[20];  // its upper left corner, and how much of it is above the belt
uniform int goods_count;
uniform float goods_clock;
uniform vec4 goods_west;
uniform vec4 goods_east;
bool outside_belt(vec2 at, vec4 bounds) {
 return at.x < bounds.x || at.y < bounds.y || at.x > bounds.z || at.y > bounds.w;
}
float goods_shape(vec2 at) {
 if (outside_belt(at, goods_west) && outside_belt(at, goods_east)) return 0.0;
 float found = 0.0;
 for (int i = 0; i < goods_count; i++) {
  vec2 d = at - goods_from[i].xy;
  vec2 uv = vec2(dot(goods_turn[i].xy, d), dot(goods_turn[i].zw, d));
  if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > goods_from[i].z) continue;
  vec4 what = goods_what[i];
  float a;
  if (what.x < 3.5 || (what.x > 8.5 && what.x < 11.5)) {
   vec4 film = FILMS[what.x < 3.5 ? int(what.x + 0.5) : 4 + int(what.w + 0.5)];
   float n = mod(floor(fract(goods_clock * TURNS_A_SECOND + what.y) * SHOTS + 0.5), SHOTS);
   vec2 inside = clamp(uv, vec2(0.012), vec2(0.988));
   a = textureLod(goods_turns, (vec2(mod(n, film.z), floor(n / film.z)) * vec2(film.y, 256.0) + vec2(0.0, film.x) + inside * vec2(film.y, 256.0)) / WHOLE, 0.6).a;
  } else if (what.x > 8.5) {
   vec4 cell = CAGES[what.x > 14.5 ? 4 : (what.x > 11.5 ? 2 : 0) + int(what.w + 0.5)];
   a = textureLod(goods_sheet, (cell.xy + uv * cell.zw) / SIZE, 0.6).a;
  } else {
   float n = mod(floor(fract(goods_clock * GEM_TURNS + what.y) * SHOTS + 0.5), SHOTS);
   a = textureLod(goods_sheet, (vec2(mod(n, 9.0), floor(n / 9.0)) + clamp(uv, vec2(0.006), vec2(0.994))) * GEM / SIZE, 0.6).a;
  }
  found = max(found, smoothstep(0.25, 0.75, a) * what.z);
 }
 return found;
}

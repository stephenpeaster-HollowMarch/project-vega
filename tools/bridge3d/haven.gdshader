shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// During a boss attack every place she can stand is green, except where the
// blow will land. One sheet of light over her whole reach, with a hole for
// each danger mark.
uniform float clock;
uniform float strength;
uniform vec4 room;      // the reach: left, far, right, near, in metres
uniform vec4 holes[12]; // middle x and z, half width and depth; a negative width is a strip
uniform int count;
uniform vec4 paths[4];  // the road under a slanting beam: from x and z, to x and z
uniform int ways;
uniform float path_half;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float box(vec2 p, vec2 h) { vec2 d = abs(p) - h; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
void fragment() {
 vec2 p = at.xz;
 vec2 mid = (room.xy + room.zw) * 0.5;
 float room_edge = -box(p - mid, (room.zw - room.xy) * 0.5 - 0.5) + 0.5; // metres in from the rim
 float gap = 99.0;                                                       // metres to the nearest danger
 for (int i = 0; i < count; i++) {
  vec2 q = p - holes[i].xy;
  vec2 h = abs(holes[i].zw);
  gap = min(gap, holes[i].z < 0.0 ? box(q, h) : (length(q / h) - 1.0) * min(h.x, h.y));
 }
 for (int i = 0; i < ways; i++) {
  vec2 along = paths[i].zw - paths[i].xy;
  vec2 q = p - paths[i].xy;
  float t = clamp(dot(q, along) / max(dot(along, along), 0.001), 0.0, 1.0);
  gap = min(gap, length(q - along * t) - path_half);
 }
 float d = min(room_edge, gap - 0.12);
 float px = max(fwidth(d), 0.001);
 float inside = smoothstep(0.0, px, d);
 float rim = 1.0 - smoothstep(0.16, 0.16 + px, d);
 // Broad soft bands drift sideways over it, calm next to the racing red.
 float band = smoothstep(0.30, 0.42, abs(fract((p.x + p.y * 0.6) * 0.16 - clock * 0.22) - 0.5));
 // A brighter glow lines the border with danger.
 float shore = exp(-max(gap, 0.0) * 1.6) * 0.30;
 ALBEDO = mix(vec3(0.10, 0.95, 0.38), vec3(0.85, 1.0, 0.90), rim * 0.65);
 ALPHA = inside * max(0.36 + 0.13 * band + shore, rim * 0.95) * strength;
}

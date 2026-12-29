shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The standing walls of a target lock: a curtain of light with rings that
// turn, a scrolling band of warnings and a scan that drops as the blow nears.
uniform float clock;
uniform float ready;
uniform float strip;
uniform vec2 span = vec2(1.0);
uniform vec3 hot : source_color = vec3(1.0, 0.10, 0.16);
varying vec3 spot;
varying float back;
void vertex() { spot = VERTEX; back = step(VERTEX.z, 0.0); }
float line(float v, float w) { return smoothstep(w, 0.0, abs(v)); }
void fragment() {
 float up = UV.y > 1.0 ? 0.0 : 1.0 - UV.y;
 float round_about = strip > 0.5 ? (abs(NORMAL.x) > 0.5 ? spot.z * span.y : spot.x * span.x) / 5.0 : UV.x * 6.0;
 float beat = 0.5 + 0.5 * sin(clock * mix(6.0, 22.0, ready));
 float a = 0.26 * pow(1.0 - up, 1.4) + 0.05;
 vec3 c = hot;
 // The whole drum turns. On a strip its walls run at her.
 float spin = clock * (strip > 0.5 ? -1.1 : 0.85);
 // Slanted stripes climb round it like a barber's pole.
 float pole = smoothstep(0.42, 0.50, abs(fract(round_about * 0.5 + up * 1.3 + spin * 0.5) - 0.5) + 0.16);
 a += pole * 0.20 * (1.0 - up);
 // Fine vertical grid.
 a += line(fract(round_about * 4.0 + spin * 4.0) - 0.5, 0.035) * 0.20 * (1.0 - up);
 // Rings at three heights, each broken into arcs and turning its own way.
 for (int k = 0; k < 3; k++) {
  float f = float(k);
  float high = 0.10 + 0.27 * f + 0.02 * sin(clock * 2.0 + f);
  float arcs = step(0.18, fract(round_about * (1.0 + f * 0.5) / 2.0 + spin * (mod(f, 2.0) < 0.5 ? 1.0 : -1.3)));
  float r = line(up - high, 0.016) * arcs;
  c = mix(c, vec3(1.0, 0.80, 0.78), r); a = max(a, r * (0.95 - 0.22 * f));
 }
 // Warning triangles ride between the lower rings.
 vec2 cell = vec2(fract(round_about + spin * 0.8) - 0.5, (up - 0.225) * 7.0);
 float tri = step(abs(cell.x) * 1.9, 0.42 - cell.y * 0.9) * step(-0.42, cell.y) * step(cell.y, 0.46);
 float hole = step(abs(cell.x) * 1.9, 0.24 - cell.y * 0.9) * step(-0.28, cell.y) * step(cell.y, 0.24);
 float mark = max(tri - hole, step(abs(cell.x), 0.035) * step(-0.16, cell.y) * step(cell.y, 0.14));
 c = mix(c, vec3(1.0, 0.62, 0.55), mark); a = max(a, mark * 0.75);
 // The scan falls to the road exactly as the blow lands.
 float scan = line(up - (1.0 - ready), 0.03);
 c = mix(c, vec3(1.0, 0.95, 0.85), scan); a = max(a, scan);
 float foot = smoothstep(0.045, 0.0, up);
 c = mix(c, vec3(1.0, 0.85, 0.80), foot * 0.8); a = max(a, foot);
 a *= smoothstep(1.0, 0.72, up) * smoothstep(0.0, 0.08, ready) * (0.80 + 0.20 * beat);
 // The far wall is fainter, which gives it depth.
 ALBEDO = c;
 ALPHA = clamp(a * mix(1.0, 0.55, back), 0.0, 1.0);
}

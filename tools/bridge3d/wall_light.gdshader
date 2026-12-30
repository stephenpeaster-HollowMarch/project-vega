shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never;
// A pane of light, painted: art/models/README.md. The picture flows, thins out
// as the wall gets weaker, and flares where raiders push against it.
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.36, 0.80, 1.0, 1.0);
uniform float glow = 1.0;
uniform float rise = 1.0;
uniform float clock;
uniform float weak;
uniform vec4 hits[6];
uniform int hit_count;
varying vec3 at;
float noise(vec2 p) {
 vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
 vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5);
 return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
 float up = 1.0 - UV.y;
 float push = 0.0;
 float ring = 0.0;
 for (int i = 0; i < hit_count; i++) {
  float d = length((at.xy - hits[i].xy) * vec2(1.0, 0.8));
  push += exp(-d * d * 0.9) * hits[i].z;
  float r = hits[i].w * 2.6;
  ring += exp(-pow((d - r) * 3.2, 2.0)) * hits[i].z * (1.0 - hits[i].w);
 }
 // The pane gives way where it is pushed.
 vec2 uv = UV + 0.012 * vec2(sin(UV.y * 9.0 + clock * 2.1), cos(UV.x * 8.0 - clock * 1.7)) * (0.4 + push);
 float line = dot(texture(paint, uv).rgb, vec3(0.2, 0.5, 0.3));
 float flow = noise(vec2(at.x * 1.1 + clock * 0.35, at.y * 1.3 - clock * 0.9));
 float holes = smoothstep(weak * 0.95 - 0.42, weak * 0.95 + 0.05, noise(at.xy * 1.6 + clock * 0.6) + 0.12);
 float edge = smoothstep(0.045, 0.0, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
 float light = (0.10 + pow(line, 1.5) * 1.15 * (0.55 + 0.75 * flow)) * mix(1.0, holes, 0.75) + edge * 0.75 + push * (0.20 + 0.8 * line) + ring * (0.12 + 0.75 * line);
 // It runs up from the road when it switches on.
 float shown = smoothstep(rise * 1.15, rise * 1.15 - 0.12, up);
 light += smoothstep(0.10, 0.0, abs(up - rise * 1.10)) * step(rise, 0.98);
 light *= glow * shown;
 vec3 c = mix(tint.rgb, vec3(1.0), smoothstep(0.55, 1.5, light));
 ALBEDO = c * light;
 ALPHA = clamp(light * 0.62, 0.0, 0.86);
}

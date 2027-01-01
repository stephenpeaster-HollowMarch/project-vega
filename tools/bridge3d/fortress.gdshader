shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// The war fortress at the end of the bridge. The painting is still, its lights,
// the glow in the tunnel and the steam are not.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float alarm; // 0 to 1: something worse than raiders is on its way
uniform vec2 furnace; // where in the tunnel the war train stands (-1 to 1), how bright its fire
varying vec3 lamp;
varying vec3 hue;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cloud(vec2 p) {
 vec2 i = floor(p), f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
 POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
 // Its feet stand a little in front of the threshold: judged by depth as if the
 // whole wall were three metres nearer, so the deck does not cut them off.
 vec4 near = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 3.0, 0.0));
 POSITION.z = near.z / near.w * POSITION.w;
}
// Where the water stands at the rocks: white foam and blue sea, never the brown stone.
float foam_at(vec2 uv) {
 vec4 c = textureLod(paint, uv, 1.0);
 float dim = 0.16 * smoothstep(0.60, 0.70, uv.x); // the cliff at the right lies in the shade
 return smoothstep(0.62 - dim, 0.86 - dim, min(c.r, min(c.g, c.b))) * smoothstep(-0.02, 0.05, c.b - c.r + 0.02) * c.a;
}
void fragment() {
 // The fortress itself takes up the middle of the painting, the cliffs the rest.
 vec2 fort = (UV - vec2(0.178548, 0.140504)) / vec2(0.642906, 0.692606);
 vec4 c = texture(paint, UV);
 // The sea is never still: it lifts and falls at the rocks, the foam runs up the stone and back.
 float shore = smoothstep(0.78, 0.86, fort.y) * smoothstep(0.30, 0.36, abs(fort.x - 0.5));
 if (shore > 0.001) {
  float swell = sin(UV.x * 61.0 - clock * 1.5), chop = sin(UV.x * 173.0 + UV.y * 90.0 + clock * 2.6);
  float wet = smoothstep(0.22, 0.34, c.b - c.r) + foam_at(UV);
  vec2 drift = vec2(0.0016 * chop, 0.0042 * swell + 0.0016 * chop) * shore;
  vec4 sea = texture(paint, UV + drift);
  float sea_wet = smoothstep(0.22, 0.34, sea.b - sea.r) + smoothstep(0.62, 0.86, min(sea.r, min(sea.g, sea.b)));
  c = mix(c, sea, clamp(min(wet, sea_wet), 0.0, 1.0) * shore);
  // Every few seconds a wave strikes: the spray shoots up the stone, hangs and falls back.
  float beat = UV.x * 9.0 + sin(UV.x * 23.0) * 1.3 - clock * 0.42;
  float hit = fract(beat), high = smoothstep(0.0, 0.16, hit) * pow(1.0 - hit, 1.6);
  float reach = 0.006 + 0.040 * high;
  float grain = cloud(vec2(UV.x * 300.0 + floor(beat) * 7.0, UV.y * 240.0 + reach * 900.0));
  float climb = max(foam_at(UV + vec2(0.001 * chop, reach)) * smoothstep(0.35, 0.75, grain), foam_at(UV + vec2(-0.002, reach * 0.5)) * smoothstep(0.15, 0.6, grain));
  float white = climb * shore * (0.20 + 0.80 * high);
  c.rgb = mix(c.rgb, vec3(0.90, 0.97, 1.0), white * 0.9);
  c.a = max(c.a, white * 0.85);
  c.rgb += vec3(0.10, 0.10, 0.07) * foam_at(UV) * max(0.0, swell * chop) * shore;
 }
 vec2 mouth = vec2((fort.x - 0.5) / 0.121, (fort.y - 0.80) / 0.20);
 float inside = smoothstep(1.02, 0.94, abs(mouth.x)) * smoothstep(-0.95, -0.85, mouth.y) * smoothstep(0.75, 0.70, mouth.y);
 float red = smoothstep(0.18, 0.45, c.r - max(c.g, c.b));
 // The lamps light up one after the other, out of the depth toward us.
 float deep = clamp(abs(mouth.x), 0.0, 1.0);
 float run = pow(0.5 + 0.5 * sin(clock * (3.2 + 5.0 * alarm) - deep * 9.0), 3.0);
 c.rgb += vec3(1.0, 0.26, 0.14) * red * inside * (run * 0.9 - 0.15);
 c.rgb += vec3(0.85, 0.10, 0.05) * inside * (0.05 + 0.03 * sin(clock * 2.1) + alarm * (0.22 + 0.16 * sin(clock * 11.0))) * (1.0 - 0.5 * deep);
 // The war train under steam: its furnace lights the walls around it.
 vec2 off = vec2(mouth.x - furnace.x, (mouth.y + 0.30) * 0.85);
 float blaze = furnace.y * inside * exp(-dot(off, off) * 3.2) * (0.84 + 0.16 * sin(clock * 23.0));
 c.rgb += (c.rgb * vec3(2.6, 1.5, 0.7) + vec3(0.42, 0.15, 0.02)) * blaze;
 // Beacons on the masts blink.
 float mast = red * (1.0 - inside) * step(fort.y, 0.30);
 c.rgb += vec3(1.0, 0.25, 0.15) * mast * step(0.5, fract(clock * 0.8));
 // Steam rolls out over the threshold.
 vec2 p = vec2(mouth.x * 1.7, mouth.y * 2.2 + clock * 0.55);
 float puff = cloud(p * 1.8 + vec2(clock * 0.18, 0.0)) * 0.62 + cloud(p * 4.1 - vec2(clock * 0.25, 0.0)) * 0.38;
 float low = smoothstep(0.05, 0.62, mouth.y) * smoothstep(1.02, 0.72, mouth.y) * smoothstep(1.5, 0.7, abs(mouth.x));
 float steam = smoothstep(0.44, 0.86, puff) * low * 0.55;
 c.rgb = mix(c.rgb, mix(vec3(0.86, 0.80, 0.82), vec3(1.0, 0.45, 0.36), 0.25 + 0.4 * alarm), steam);
 c.a = max(c.a, steam * 0.8);
 // A breath of the sea air that lies over the island.
 ALBEDO = mix(c.rgb, vec3(0.50, 0.68, 0.88), 0.10);
 ALPHA = c.a;
}

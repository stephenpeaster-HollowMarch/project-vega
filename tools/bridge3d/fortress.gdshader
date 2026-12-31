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
void fragment() {
 vec4 c = texture(paint, UV);
 vec2 mouth = vec2((UV.x - 0.5) / 0.121, (UV.y - 0.80) / 0.20);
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
 float mast = red * (1.0 - inside) * step(UV.y, 0.30);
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

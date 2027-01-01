shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// The Dreadnought's artillery: painted missiles, smoke, blasts and craters,
// and the shadows and rings that show where a shell is about to land.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D low : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
// Beams and gathered power in ink and flat steps of colour instead of glow.
uniform float cel = 0.0;
uniform float plasma = 0.0; // his laser from the same plasma as his sword: flat steps of colour and an ink edge (133)
uniform sampler2D power : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cut;  // where the picture sits in the sheet, or -1, shape, progress, seed
varying flat vec4 tint;
varying float foot;  // height over the road, or high for anything lying on it
void vertex() {
 cut = INSTANCE_CUSTOM;
 tint = COLOR;
 foot = abs(normalize(MODEL_MATRIX[2].xyz).y) > 0.9 ? 9.0 : (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
 if (plasma > 0.5 && cut.x < 0.0 && (cut.y > 8.5 && cut.y < 9.5 || cut.y > 6.5 && cut.y < 7.5 || cut.y > 7.5 && cut.y < 8.5 && cut.z > 0.5)) {
  // Plasma faces the lens: a little nearer on the same line of sight, so the road never saws a straight piece off it.
  vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
  POSITION = PROJECTION_MATRIX * vec4(seen.xyz * 0.93, 1.0);
  foot = 9.0;
 } else POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
}
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float mist(vec2 p) {
 vec2 i = floor(p), f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
 if (cut.x < 0.0) {
  vec2 p = UV * 2.0 - 1.0;
  float d = length(p);
  if (cut.y < 0.5) {
   // The missile's shadow: wide and faint while it is high, small and dark as it lands.
   float size = mix(0.95, 0.50, cut.z);
   ALBEDO = vec3(0.03, 0.02, 0.05);
   ALPHA = smoothstep(size, size * 0.35, d) * mix(0.25, 0.78, cut.z) * tint.a;
  } else if (cut.y < 1.5) {
   // One ring marks the blast. A second one closes in on it as a countdown.
   float w = max(fwidth(d) * 1.2, 0.0005);
   float ring = smoothstep(0.075 + w, 0.075, abs(d - 0.90));
   float dark = smoothstep(0.125 + w, 0.125, abs(d - 0.90)) * 0.55;
   // The rim is a cog of light that turns, faster as the shell comes down.
   float cog = fract(atan(p.y, p.x) / 6.2832 * 12.0 + clock * 2.4);
   ring *= mix(0.35, 1.0, smoothstep(0.02, 0.10, cog) * smoothstep(0.72, 0.64, cog));
   float inner = mix(0.10, 0.84, cut.z);
   float fill = smoothstep(inner + w, inner - w, d);
   float a = max(max(ring, dark), fill * mix(0.10, 0.34, cut.z));
   ALBEDO = mix(vec3(0.16, 0.0, 0.02), mix(tint.rgb, vec3(1.0, 0.92, 0.85), ring * smoothstep(0.80, 1.0, cut.z) * 0.6), max(ring, fill));
   // A white hairline keeps it readable without any colour.
   float hair = smoothstep(0.024 + w, 0.024, abs(d - 0.800));
   ALBEDO = mix(ALBEDO, vec3(1.0), hair);
   ALPHA = max(a, hair * 0.92) * tint.a;
   // Light runs in towards the point of impact.
   float wave = smoothstep(0.72, 0.98, fract(d * 1.7 + clock * 1.6)) * step(d, 0.79);
   ALBEDO = mix(ALBEDO, vec3(1.0, 0.55, 0.45), wave * 0.8);
   ALPHA = max(ALPHA, wave * 0.60 * tint.a);
   // Flash: the whole disc lights up and falls back.
   float lit = cut.w * step(d, 0.975);
   ALBEDO = mix(ALBEDO, mix(vec3(1.0, 0.20, 0.14), ALBEDO, 0.45 * max(ring, hair)), lit);
   ALPHA = max(ALPHA * mix(0.60, 1.0, cut.w), lit * mix(0.34, 0.58, cut.z) * tint.a);
  } else if (cut.y < 2.5) {
   // The rocket flame, wide at the nozzle.
   float along = UV.y;
   float flick = 0.85 + 0.15 * sin(cut.z * 90.0 + cut.w * 20.0);
   float half_w = mix(0.12, 0.62, pow(along, 0.7)) * flick;
   float body = smoothstep(half_w, half_w * 0.55, abs(p.x)) * smoothstep(0.0, 0.25, along);
   float core = smoothstep(half_w * 0.62, half_w * 0.25, abs(p.x)) * smoothstep(0.35, 0.75, along);
   ALBEDO = mix(vec3(1.0, 0.36, 0.05), vec3(1.0, 0.93, 0.62), core);
   ALPHA = body * tint.a;
  } else if (cut.y < 3.5) {
   // Warm light on the road and on his armour.
   ALBEDO = tint.rgb;
   ALPHA = pow(max(0.0, 1.0 - d), 1.7) * tint.a;
  } else if (cut.y < 4.5) {
   // The visor beam: a white core in a red sheath, shivering.
   float shiver = 0.92 + 0.08 * sin(UV.y * 60.0 - cut.z * 70.0);
   float x = abs(p.x) / shiver;
   float core = smoothstep(0.30, 0.16, x);
   float sheath = smoothstep(0.62, 0.34, x);
   ALBEDO = mix(tint.rgb, vec3(1.0, 0.96, 0.90), core);
   ALPHA = max(sheath, pow(max(0.0, 1.0 - x), 2.0) * 0.7) * tint.a;
  } else if (cut.y > 14.5) {
   // A piece of broken road: a rough many-sided stone, light on top.
   float a = atan(p.y, p.x);
   float side = 0.66 + 0.16 * sin(a * 3.0 + cut.z * 2.1) + 0.10 * sin(a * 5.0 + cut.z);
   float in_it = smoothstep(side, side - 0.10, d);
   float face = step(0.05, p.y + p.x * 0.4 + 0.2 * sin(cut.z * 3.0));
   ALBEDO = mix(vec3(0.10, 0.09, 0.11), mix(vec3(0.36, 0.33, 0.33), vec3(0.74, 0.69, 0.64), face), smoothstep(side - 0.04, side - 0.20, d));
   ALPHA = in_it * tint.a;
  } else if (cut.y > 13.5) {
   // A shock wave along the road: a sharp front with a soft tail inside it.
   float front = smoothstep(0.99, 0.94, d) * smoothstep(0.62, 0.95, d);
   float torn = 0.65 + 0.35 * mist(vec2(atan(p.y, p.x) * 6.0, cut.z * 5.0));
   ALBEDO = mix(tint.rgb, vec3(0.93, 1.0, 0.80), smoothstep(0.86, 0.95, d));
   ALPHA = front * torn * tint.a;
  } else if (cut.y > 11.5) {
   // Light beside a beam, spilling over the road and fading with distance.
   float x = abs(p.x);
   float ends = smoothstep(0.0, cut.z * 0.5, min(UV.y, 1.0 - UV.y));
   float fall = pow(max(0.0, 1.0 - x), 2.2) * ends;
   ALBEDO = mix(tint.rgb, vec3(1.0, 0.72, 0.42), fall * fall);
   ALPHA = fall * tint.a;
  } else if (cut.y > 10.5) {
   // The road under a beam: red, with arrows running down towards the bite.
   float edge = smoothstep(0.80, 0.86, abs(p.x));
   float lane = fract(UV.y * cut.z * 0.55 - abs(p.x) * 0.35 - clock * 1.8);
   float arrow = smoothstep(0.0, 0.04, lane) * smoothstep(0.42, 0.38, lane) * step(abs(p.x), 0.74);
   ALBEDO = mix(tint.rgb, vec3(1.0, 0.84, 0.78), max(arrow * 0.55, edge * 0.35));
   ALPHA = max(edge * 0.95, 0.34 + arrow * 0.42 + cut.w * 0.18) * tint.a * smoothstep(0.0, 0.18, UV.y);
  } else if (cut.y > 9.5) {
   // One step of a burnt trail: charred, with cracks that glow and cool.
   vec2 q = p * 1.7 + cut.w * 31.0;
   float n = mist(q * 1.6) * 0.6 + mist(q * 3.7) * 0.4;
   float burnt = smoothstep(0.95, 0.50, d + (n - 0.5) * 0.8);
   float vein = 1.0 - smoothstep(0.0, 0.12, abs(mist(q * 1.2 + 9.0) - 0.5));
   float heat = exp(-cut.z * 1.5);
   float glow = clamp(vein * (0.2 + 1.2 * heat) * smoothstep(2.6, 1.0, cut.z) + exp(-cut.z * 5.0) * (1.0 - d), 0.0, 1.0);
   ALBEDO = mix(vec3(0.060, 0.045, 0.045), mix(vec3(0.85, 0.12, 0.02), vec3(1.0, 0.86, 0.45), heat), glow);
   ALPHA = burnt * mix(0.72, 1.0, glow) * (1.0 - smoothstep(1.9, 2.8, cut.z)) * tint.a;
  } else if (plasma > 0.5 && cut.y > 8.5 && cut.y < 9.5) {
   // The great beam: one stream, narrow at the visor and broad where it bites, tongues of fire run down both sides.
   // cut.z: length in widths / 2.4. cut.w: how far one side reaches the road before the other.
   float along = UV.y * cut.z;
   float down = (1.0 - UV.y) * cut.z * 4.8 - abs(cut.w) - 0.2 + p.x * cut.w; // to the road, in half widths
   down -= (mist(vec2(p.x * 2.6 + 31.0, clock * 6.0)) * 0.6 + mist(vec2(p.x * 6.0, clock * 10.0)) * 0.4) * 0.55; // the edge on the road is never a ruler's line
   float neck = 1.0 - smoothstep(0.3, 2.4, along * 4.8);
   float flare = 1.0 - smoothstep(0.0, 1.3, down);
   p.x /= mix(0.40, 1.0, pow(UV.y, 0.8)) * (1.0 + 0.21 * flare * flare);
   float side = p.x < 0.0 ? 3.0 : 11.0;
   float lick = mist(vec2(side, along * 4.2 - clock * 13.0)) - 0.5;
   float fine = mist(vec2(side + 5.0, along * 11.0 - clock * 21.0)) - 0.5;
   float in_it = 0.80 - abs(p.x) - lick * 0.34 - fine * 0.12;
   float inner = 0.80 - abs(p.x) - (mist(vec2(p.x * 2.2 + 7.0, along * 5.0 - clock * 17.0)) - 0.5) * 0.30;
   float w = max(fwidth(in_it), 0.006), v = max(fwidth(inner), 0.006);
   float deep = in_it + neck * 0.5; // it leaves him white-hot, without an edge inside his star
   inner += neck * 0.5;
   vec3 c = vec3(0.22, 0.02, 0.05);
   c = mix(c, vec3(0.90, 0.10, 0.04), smoothstep(0.055 - w, 0.055 + w, deep));
   c = mix(c, vec3(1.0, 0.42, 0.08), smoothstep(0.19 - w, 0.19 + w, deep));
   c = mix(c, vec3(1.0, 0.74, 0.28), smoothstep(0.33 - v, 0.33 + v, inner) * smoothstep(0.19, 0.22, deep));
   c = mix(c, vec3(1.0, 0.97, 0.87), smoothstep(0.47 - v, 0.47 + v, inner + flare * 0.1) * smoothstep(0.19, 0.22, deep));
   float r = max(fwidth(down), 0.01);
   // A thin beam closes on the road with the same steps once more. A broad one runs into the bright heart of its splash.
   if (tint.r > 0.5) {
     c = mix(vec3(1.0, 0.74, 0.28), c, smoothstep(0.34 - r, 0.34 + r, down + (1.0 - smoothstep(0.33, 0.36, inner))));
     c = mix(vec3(1.0, 0.42, 0.08), c, smoothstep(0.20 - r, 0.20 + r, down));
     c = mix(vec3(0.90, 0.10, 0.04), c, smoothstep(0.07 - r, 0.07 + r, down));
   }
   ALBEDO = c;
   // At its foot the rims of the broad one run out into the splash, one after the other: no rim stops in a cut.
   float out_to = (1.0 - step(0.5, tint.r)) * 0.33 * (1.0 - smoothstep(0.15, 1.0, down));
   ALPHA = smoothstep(out_to - w, out_to + w, in_it) * smoothstep(-r, r, down) * tint.a;
  } else if (plasma > 0.5 && cut.y > 6.5 && cut.y < 7.5) {
   // Gathered power, and the splash where it bites: a star of plasma, another picture fourteen times a second. cut.z: how wild.
   // cut.w: 1 lies on the road, a crown that opens upward.
   float beat = cut.w > 0.5 ? 0.0 : floor(clock * 11.0);
   vec2 flow = cut.w > 0.5 ? vec2(clock * 2.6, clock * 1.7) : vec2(beat * 3.7, beat * 1.9); // on the road it flows, in his visor it flickers
   if (cut.w > 0.5 && p.y > 0.0) p.y *= 2.4;
   d = length(p);
   vec2 way = d > 0.0001 ? p / d : vec2(0.0, 1.0);
   float spike = mist(way * 3.1 + flow) * 0.55 + mist(way * 7.0 - flow.yx * 1.6) * 0.45;
   float edge = mix(0.50, 0.34 + 0.62 * spike * spike * 1.9, mix(0.55, 1.0, cut.z));
   edge /= pow(1.0 + pow(edge / 0.94, 5.0), 0.2); // long points get shorter, they are never cut blunt
   float r = d / max(edge, 0.05);
   float w = max(fwidth(r), 0.01);
   vec3 c = vec3(0.22, 0.02, 0.05);
   float line = cut.w > 0.5 ? 0.94 : 0.90;
   c = mix(c, vec3(0.90, 0.10, 0.04), 1.0 - smoothstep(line - w, line + w, r));
   c = mix(c, vec3(1.0, 0.42, 0.08), 1.0 - smoothstep(0.76 - w, 0.76 + w, r));
   c = mix(c, vec3(1.0, 0.74, 0.28), 1.0 - smoothstep(0.60 - w, 0.60 + w, r));
   c = mix(c, vec3(1.0, 0.97, 0.87), 1.0 - smoothstep(0.44 - w, 0.44 + w, r));
   ALBEDO = c;
   ALPHA = (1.0 - smoothstep(1.0 - w, 1.0 + w, r)) * tint.a;
  } else if (plasma > 0.5 && cut.y > 7.5 && cut.y < 8.5 && cut.z > 0.5) {
   // A drop of plasma, its head leading, with the same steps.
   float body = 0.92 * pow(1.0 - UV.y, 0.9) * smoothstep(0.0, 0.16, UV.y) * smoothstep(0.0, 0.7, tint.a) - abs(p.x); // it grows and shrinks, it never fades
   float w = max(fwidth(body), 0.01);
   float ink = 0.11 * smoothstep(0.09, 0.03, w); // too thin for an ink edge: it would only look brown
   vec3 c = mix(vec3(0.92, 0.14, 0.04), vec3(0.22, 0.02, 0.05), step(0.001, ink));
   c = mix(c, vec3(0.92, 0.14, 0.04), smoothstep(ink - w, ink + w, body));
   c = mix(c, vec3(1.0, 0.42, 0.08), smoothstep(ink + 0.10 - w, ink + 0.10 + w, body));
   c = mix(c, vec3(1.0, 0.90, 0.60), smoothstep(ink + 0.28 - w, ink + 0.28 + w, body));
   ALBEDO = c;
   ALPHA = smoothstep(-w, w, body);
  } else if (cel > 0.5 && cut.y > 8.5 && cut.y < 9.5) {
   // The great beam, drawn by hand (tools/art/power_sheet.py): eight pictures.
   p.x /= mix(mix(0.42, 1.0, cut.w), 1.0, UV.y);
   float k = mod(floor(clock * 14.0), 8.0);
   vec2 q = vec2(clamp(p.x * 0.5 + 0.5, 0.01, 0.99), fract(UV.y * cut.z));
   vec4 c = textureGrad(power, vec2((k + q.x) / 8.0, clamp(q.y, 0.002, 0.998) * 0.4), dFdx(UV) * vec2(0.125, 0.4 * cut.z), dFdy(UV) * vec2(0.125, 0.4 * cut.z));
   ALBEDO = c.rgb;
   ALPHA = c.a * tint.a * step(abs(p.x), 1.0);
  } else if (cel > 0.5 && cut.y > 6.5 && cut.y < 7.5) {
   // Gathered power, drawn by hand, another picture fourteen times a second.
   float k = mod(floor(clock * 14.0), 8.0);
   vec4 c = texture(power, vec2((mod(k, 4.0) + clamp(UV.x, 0.004, 0.996)) * 0.25, 0.4 + (floor(k * 0.25) + clamp(UV.y, 0.004, 0.996)) * 0.3));
   ALBEDO = c.rgb;
   ALPHA = c.a * tint.a;
  } else if (cel > 0.5 && cut.y > 5.5 && cut.y < 6.5) {
   // Where it ran: charred road with a torn edge and glowing cracks, all in flat steps.
   vec2 q = vec2(UV.x * 26.0, p.y * 2.6);
   float since = (cut.z - UV.x) * 1.3 + cut.w;
   float n = mist(q * 1.3) * 0.6 + mist(q * 3.1) * 0.4;
   float reach = abs(p.y) + (n - 0.5) * 0.75 + smoothstep(0.93, 1.0, UV.x) * 0.8; // torn where it stopped, too
   float w = max(fwidth(p.y) * 1.6, 0.0005);
   float char_ = (1.0 - smoothstep(0.80 - w, 0.80 + w, reach)) * step(UV.x, cut.z);
   float soot = (1.0 - smoothstep(0.62 - w, 0.62 + w, reach));
   float crack = abs(mist(q * 0.9 + 7.0) - 0.5);
   float cw = max(fwidth(crack) * 1.3, 0.0005);
   float heat = exp(-since * 0.7);
   float open = 0.075 * heat + 0.012;
   vec3 c = mix(vec3(0.28, 0.21, 0.20), vec3(0.13, 0.09, 0.11), soot);
   c = mix(c, vec3(0.86, 0.20, 0.05), (1.0 - smoothstep(open - cw, open + cw, crack)) * soot);
   c = mix(c, vec3(1.0, 0.74, 0.22), (1.0 - smoothstep(open * 0.45 - cw, open * 0.45 + cw, crack)) * soot * step(0.12, heat));
   ALBEDO = c;
   ALPHA = char_ * (1.0 - smoothstep(3.1, 4.2, cut.w)) * 0.94 * tint.a;
  } else if (cut.y > 8.5) {
   // The great beam: plasma racing down a column, white inside, ragged red outside.
   float run = clock * 9.0;
   float wave = mist(vec2(p.x * 2.5 + 3.0, UV.y * 9.0 + run)) - 0.5;
   float fine = mist(vec2(p.x * 6.0, UV.y * 26.0 + run * 2.4)) - 0.5;
   // Narrow at the visor, broad where it bites.
   p.x /= mix(0.42, 1.0, UV.y);
   float x = abs(p.x + wave * 0.16) + fine * 0.10;
   float body = smoothstep(0.74, 0.62, x);
   float hot = smoothstep(0.56, 0.40, x);
   float core = smoothstep(0.34, 0.22, x);
   float coil = smoothstep(0.10, 0.0, abs(p.x - 0.52 * sin(UV.y * 16.0 + clock * 26.0)));
   coil = max(coil, smoothstep(0.10, 0.0, abs(p.x + 0.52 * sin(UV.y * 16.0 + clock * 26.0))));
   ALBEDO = mix(mix(mix(vec3(0.90, 0.03, 0.03), vec3(1.0, 0.45, 0.08), hot), vec3(1.0, 0.97, 0.88), core), vec3(1.0, 0.80, 0.55), coil * (1.0 - core) * 0.9);
   ALPHA = max(max(body, coil * 0.9), pow(max(0.0, 1.0 - abs(p.x)), 1.8) * 0.45) * tint.a * smoothstep(1.0, 0.94, UV.y + p.x * p.x * 0.05);
  } else if (cut.y > 7.5) {
   // A needle of light, thick at the head.
   float w = 0.9 * pow(1.0 - UV.y, 0.8) * smoothstep(0.0, 0.10, UV.y);
   float x = abs(p.x);
   ALBEDO = mix(tint.rgb, vec3(1.0, 0.96, 0.88), smoothstep(w * 0.6, w * 0.25, x));
   ALPHA = smoothstep(w, w * 0.65, x) * tint.a;
  } else if (cut.y > 6.5) {
   // A ball of gathered power: white heart, crackling skin, turning filaments.
   float a = atan(p.y, p.x);
   float skin = mist(vec2(a * 3.2 + clock * 3.0, d * 5.0 - clock * 6.0)) - 0.5;
   float rays = pow(mist(vec2(a * 5.0 - clock * 4.0, clock * 2.0)), 3.0);
   float heart = smoothstep(0.34, 0.20, d + skin * 0.10);
   float ball = smoothstep(0.52, 0.44, d + skin * 0.16);
   float hair = smoothstep(0.07, 0.0, abs(d - 0.50 - skin * 0.42)) * step(0.3, mist(vec2(a * 2.0, clock * 5.0)));
   float beam_out = rays * smoothstep(1.0, 0.45, d) * 1.4;
   ALBEDO = mix(mix(vec3(1.0, 0.10, 0.05), vec3(1.0, 0.50, 0.16), ball), vec3(1.0, 0.97, 0.90), max(heart, hair));
   ALPHA = clamp(max(max(ball, hair), beam_out + pow(max(0.0, 1.0 - d), 2.5) * 0.45), 0.0, 1.0) * tint.a;
  } else if (cut.y > 5.5) {
   // Where the beam ran: charred road with glowing cracks that cool slowly.
   float since = (cut.z - UV.x) * 1.3 + cut.w;
   vec2 q = vec2(UV.x * 26.0, p.y * 2.6);
   float n = mist(q * 1.3) * 0.6 + mist(q * 3.1) * 0.4;
   float reach = abs(p.y) + (n - 0.5) * 0.75;
   float burnt = smoothstep(0.92, 0.55, reach) * step(UV.x, cut.z);
   float vein = 1.0 - smoothstep(0.0, 0.085, abs(mist(q * 0.9 + 7.0) - 0.5));
   vein = max(vein, 1.0 - smoothstep(0.0, 0.16, abs(p.y + (mist(vec2(UV.x * 18.0, 2.0)) - 0.5) * 0.5)));
   float heat = exp(-since * 0.85) * (0.75 + 0.25 * sin(clock * 7.0 + UV.x * 30.0));
   float glow = clamp(vein * (0.25 + 1.2 * heat) * smoothstep(3.6, 1.6, cut.w) + exp(-since * 3.2) * (1.0 - reach), 0.0, 1.0);
   vec3 molten = mix(vec3(0.85, 0.12, 0.02), vec3(1.0, 0.86, 0.45), clamp(heat * vein * 1.3, 0.0, 1.0));
   ALBEDO = mix(vec3(0.060, 0.045, 0.045), molten, glow);
   ALPHA = burnt * mix(0.80, 1.0, glow) * (1.0 - smoothstep(3.1, 4.2, cut.w)) * tint.a;
  } else {
   // The band the beam will cut: thin edges, arrows running with the sweep
   // and a fill that follows them as the countdown.
   float edge = smoothstep(0.86, 0.90, abs(p.y));
   float lane = fract(UV.x * 7.0 - cut.w * 1.6 + abs(p.y) * 0.32);
   float arrow = smoothstep(0.0, 0.03, lane) * smoothstep(0.22, 0.19, lane) * step(abs(p.y), 0.72);
   float fill = smoothstep(cut.z + 0.02, cut.z - 0.02, UV.x);
   float hair = smoothstep(0.022, 0.012, abs(abs(p.y) - 0.845));
   ALBEDO = mix(mix(tint.rgb, vec3(1.0, 0.80, 0.74), arrow * 0.5), vec3(1.0), hair);
   ALPHA = max(max(edge * 0.95, hair * 0.92), max(arrow * 0.62, 0.10 + 0.26 * fill)) * tint.a;
  }
 } else {
  // The ground blasts lie on a sheet of their own.
  vec4 c = cut.w < 0.0 ? texture(low, cut.xy + UV * vec2(cut.z, -cut.w)) : texture(sheet, cut.xy + UV * cut.zw);
  ALBEDO = c.rgb * tint.rgb;
  // Nothing ends in a straight line where it meets the road.
  ALPHA = c.a * tint.a * smoothstep(0.02, 0.9, foot);
 }
}

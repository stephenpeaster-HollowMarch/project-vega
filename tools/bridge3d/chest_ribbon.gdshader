shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Two ribbons of light that wind up around the beam, swing out in a wide bow and
// come back. The whole way follows from the clock. UV.y: along the ribbon.
uniform float clock;
uniform float side = 1.0;
uniform float wide = 4.0; // the chest, in metres
uniform float tall = 20.0;
uniform float solid = 1.0;
uniform vec3 tint : source_color;
varying float along;
varying float seam;
vec2 way(float q) {
 float turn = floor(q), u = fract(q);
 if (mod(turn, 2.0) < 0.5) return vec2(side * sin(u * 6.2831853 * 1.25) * wide * (0.22 + 0.34 * u), u * tall * 0.86);
 float a = u * 6.2831853;
 // A heart: up over both shoulders, down to the lid, and back.
 return vec2(side * sin(a) * wide * 1.30 * (1.0 + 0.20 * cos(a)), tall * (0.86 - 0.62 * (1.0 - cos(a)) * 0.5 + 0.16 * abs(sin(a)) * step(a, 3.1416 * 2.0)));
}
void vertex() {
 along = UV.y;
 float q = clock * 0.92 - along * 0.46;
 vec2 p = way(q), d = way(q + 0.004) - p;
 vec2 n = normalize(vec2(-d.y, d.x) + vec2(0.0001));
 float w = wide * 0.040 * sin(3.14159 * clamp(along * 0.96 + 0.03, 0.0, 1.0)) * 1.25;
 p += n * (UV.x - 0.5) * 2.0 * w;
 seam = max(step(0.94, fract(q)) * step(0.5, mod(floor(q), 2.0)), step(fract(q), 0.03) * step(mod(floor(q), 2.0), 0.5));
 // In the picture plane of the camera.
 VERTEX = vec3(p.x, p.y * 0.9703, -p.y * 0.2419);
}
void fragment() {
 float x = abs(UV.x - 0.5) * 2.0;
 vec3 c = mix(mix(tint, vec3(1.0), 0.30), vec3(1.0, 1.0, 0.95), smoothstep(0.72, 0.62, x));
 ALBEDO = c;
 ALPHA = solid * (1.0 - seam) * smoothstep(1.0, 0.90, x);
}

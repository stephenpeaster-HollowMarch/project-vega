shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float here = 1000.0; // her place: behind it everything sinks away
uniform float rise;
void vertex() { VERTEX.y *= rise * (1.0 - smoothstep(here + 0.6, here + 4.0, (MODEL_MATRIX * vec4(VERTEX, 1.0)).z)); }
void fragment() {
 float v = abs(UV.y - 0.5) * 2.0;
 float hum = 0.85 + 0.15 * sin(clock * 47.0 + UV.x * 30.0);
 float core = smoothstep(0.22, 0.05, v);
 float glow = pow(1.0 - v, 2.2);
 ALBEDO = (vec3(1.0, 0.10, 0.12) * glow * 1.1 + vec3(1.0, 0.85, 0.80) * core) * hum * smoothstep(0.6, 1.0, rise);
}

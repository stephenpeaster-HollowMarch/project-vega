shader_type canvas_item;
// She breathes: a small field of motion, measured on film, bends the painting.
uniform sampler2D motion : filter_linear, repeat_disable;
uniform float phase; // 0 to 25, two breaths
const vec2 GRID = vec2(5.0, 5.0);
const vec2 CELL = vec2(100.0, 84.0);
const float REACH = 40.0;
vec2 shift(float k, vec2 uv) {
 k = mod(k, 25.0);
 vec2 cell = vec2(mod(k, 5.0), floor(k / 5.0));
 vec2 at = (cell * CELL + clamp(uv * CELL, vec2(0.5), CELL - 0.5)) / (GRID * CELL);
 return (texture(motion, at).rg * 2.0 - 1.0) * REACH;
}
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
 float k = floor(phase);
 vec2 off = mix(shift(k, UV), shift(k + 1.0, UV), fract(phase));
 COLOR = tint * texture(TEXTURE, UV + off * TEXTURE_PIXEL_SIZE);
}

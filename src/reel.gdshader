shader_type canvas_item;
// A filmed heroine: the picture on top, her outline below it at half size.
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
 vec2 at = clamp(UV, vec2(0.002), vec2(0.998));
 vec3 c = texture(TEXTURE, vec2(at.x, at.y * 0.66667)).rgb;
 float a = texture(TEXTURE, vec2(at.x * 0.5, 0.66667 + at.y * 0.33333)).r;
 COLOR = vec4(c, smoothstep(0.10, 0.90, a)) * tint;
}

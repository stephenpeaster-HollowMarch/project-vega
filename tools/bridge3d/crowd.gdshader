shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Every soldier is one quad showing a baked frame of the rigged model.
// Instances are written far to near, so blending needs no sorting.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float newest;
uniform bool friendly;
uniform float recoil;
uniform vec2 spans[24];
uniform float rows = 1.0;
const float TILT = 0.2443461;
varying float haze;
varying float light;
varying float shown;

void vertex() {
 float unit = friendly ? INSTANCE_CUSTOM.z : newest - float(INSTANCE_ID);
 float seed = fract(sin(unit * 12.9898) * 43758.547);
 float phase = friendly ? INSTANCE_CUSTOM.y : fract(seed + clock * 1.25);
 float frame = floor(fract(phase) * 8.0);
 float row = friendly ? INSTANCE_CUSTOM.x : mod(unit, rows);
 vec2 span = spans[int(row * 8.0 + frame)];
 UV.x = mix(span.x, span.y, UV.x);
 VERTEX.x = UV.x - 0.5;
 UV = vec2((UV.x + frame) / 8.0, (UV.y + row) / rows);
 // Face the camera's fixed pitch. The sheets keep 9.4% below the soles.
 float h = VERTEX.y - 0.094;
 if (friendly) h -= recoil * 0.012 * (1.0 - row);
 VERTEX = vec3(VERTEX.x, h * cos(TILT), -h * sin(TILT));
 // Lift toward the lens so the road never cuts through a stride.
 VERTEX += vec3(0.0, sin(TILT), cos(TILT)) * 0.12;
 haze = friendly ? 0.0 : 0.34 * smoothstep(20.0, 130.0, -MODEL_MATRIX[3].z);
 light = (friendly ? 0.86 : 1.06) + 0.2 * seed;
 shown = friendly ? INSTANCE_CUSTOM.w : 1.0;
}

void fragment() {
 vec4 c = texture(sheet, UV);
 ALBEDO = mix(c.rgb * light, vec3(0.42, 0.63, 0.86), haze);
 ALPHA = c.a * shown;
}

shader_type canvas_item;
// Frozen time: most of the colour leaves the world, except where the lesson
// points.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 frame;
uniform vec2 focus;
uniform float power;
uniform float clock;
void fragment() {
 vec2 local = (SCREEN_UV - frame.xy) / frame.zw;
 vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
 float grey = dot(c, vec3(.30, .59, .11));
 float away = length((local - focus) * vec2(1.0, 1.78));
 float near = 1.0 - smoothstep(.085, .16, away);
 vec3 cold = mix(vec3(grey), c, .24) * vec3(.62, .68, .80);
 vec3 warm = c * 1.12 + vec3(.05, .03, .01);
 c = mix(c, mix(cold, warm, near), power);
 // Frost creeps in from the edges.
 float rim = smoothstep(.62, 1.15, length((local - .5) * vec2(1.35, 1.6)));
 float grain = fract(sin(dot(floor(local * vec2(180.0, 320.0)), vec2(12.98, 78.23))) * 43758.5);
 c += vec3(.55, .75, .95) * rim * (.22 + .16 * grain) * power;
 COLOR = vec4(c, 1.0);
}

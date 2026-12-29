shader_type canvas_item;
// The world loses its colour and closes in on her. She keeps hers.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 focus = vec2(.5, .68);
uniform float drain;
uniform float zoom = 1.0;
uniform float pulse;
uniform vec4 frame; // the game's place in the window, 0 to 1
void fragment() {
 vec2 local = (SCREEN_UV - frame.xy) / frame.zw;
 vec2 at = focus + (local - focus) / zoom;
 at = clamp(at, vec2(.001), vec2(.999));
 vec3 c = textureLod(screen, frame.xy + at * frame.zw, 0.0).rgb;
 float grey = dot(c, vec3(.30, .59, .11));
 // Skin, hair and the orange jacket near the focus stay warm.
 vec2 off = (at - focus - vec2(.01, -.035)) * vec2(1.0, 1.78);
 float near = 1.0 - smoothstep(.17, .27, length(off));
 float warm = smoothstep(.03, .16, c.r - c.b);
 float keep = near * max(warm, .55);
 vec3 dull = vec3(grey) * mix(1.0, .42, drain);
 c = mix(c, mix(dull, c, keep), drain);
 float rim = smoothstep(.42, 1.05, length((local - .5) * vec2(1.25, 1.55)));
 c = mix(c, vec3(.50, .0, .04), rim * pulse * drain);
 COLOR = vec4(c, 1.0);
}

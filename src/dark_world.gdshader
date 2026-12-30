shader_type canvas_item;
// Overdrive: the world loses its light. Only she, her squad, fire and
// everything that glows stay lit. It spreads from her in a ring and beats
// with the music.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 hero = vec2(270.0, 600.0);
uniform float power;  // 0 to 1, how dark the world is
uniform float reach;  // radius of the ring that brings it, in layout pixels
uniform float beat;   // 1 on the beat, falling to 0
uniform float drawn = 0.0; // 1: her power is drawn into the world, so no pale patch around her
// What she has to read at a glance keeps its daylight: everything on the belts,
// and the green and red on the floor.
#include "res://src/goods_mask.gdshaderinc"
uniform float marks_from = 2000.0; // how far up the picture the floor marks reach
varying vec2 at;
void vertex() { at = VERTEX - vec2(80.0, 500.0); }
void fragment() {
 vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
 float away = length(at - hero);
 float inside = 1.0 - smoothstep(reach - 26.0, reach, away);
 float edge = smoothstep(46.0, 0.0, abs(away - reach)) * step(reach, 1500.0);
 float lum = dot(c, vec3(0.30, 0.59, 0.11));
 float most = max(c.r, max(c.g, c.b));
 float sat = (most - min(c.r, min(c.g, c.b))) / max(most, 0.001);
 float red = clamp((c.r - max(c.g, c.b)) * 2.4, 0.0, 1.0);
 float gold = clamp((min(c.r, c.g) - c.b) * 2.0, 0.0, 1.0) * smoothstep(0.55, 0.9, c.r);
 // Night, with a trace of the shapes left in it.
 vec3 night = vec3(0.010, 0.016, 0.040) + lum * vec3(0.085, 0.120, 0.215) + lum * lum * vec3(0.03, 0.05, 0.10);
 night += red * vec3(0.20, 0.012, 0.022) * (0.4 + lum);
 // Fire, visors, cage bars and lamps burn through the dark.
 float deck = smoothstep(205.0, 235.0, at.y);
 float lit = smoothstep(0.80, 0.97, most) * smoothstep(0.22, 0.55, sat) * deck;
 night = mix(night, c * vec3(1.18, 1.08, 1.0), clamp(lit + gold * deck * 0.8, 0.0, 1.0));
 // What flashes white burns warm. Nothing turns to a flat grey.
 float white = smoothstep(0.62, 0.95, min(c.r, min(c.g, c.b))) * deck;
 night = mix(night, c * vec3(1.05, 0.72, 0.36), white * 0.85);
 // The squad turns to neon.
 float armor = clamp((c.b - max(c.r, c.g)) * 2.6, 0.0, 1.0) * smoothstep(470.0, 560.0, at.y);
 night = mix(night, c * vec3(0.55, 1.12, 1.25) + vec3(0.0, 0.10, 0.16) * lum, armor);
 // She keeps every colour, a touch brighter.
 float her = 1.0 - smoothstep(0.42, 1.12, length((at - hero + vec2(0.0, 12.0)) / vec2(66.0, 128.0)));
 float skin = mix(smoothstep(0.12, 0.3, sat + lum * 0.35), max(smoothstep(0.20, 0.34, sat), smoothstep(0.76, 0.86, lum)), drawn);
 night = mix(night, c * 1.16 + vec3(0.05, 0.035, 0.0), her * skin);
 // The cream heart of drawn lightning keeps its light.
 float cream = smoothstep(0.90, 0.97, c.r) * smoothstep(0.80, 0.90, c.g) * smoothstep(0.15, 0.24, c.r - c.b) * deck;
 night = mix(night, c * vec3(1.06, 1.03, 0.98), cream * drawn);
 // Her light falls on the road around her and up the lane she fires along.
 float pool = exp(-pow(away / 170.0, 2.0)) + 0.55 * exp(-pow((at.x - hero.x) / 95.0, 2.0)) * smoothstep(260.0, 520.0, at.y) * (1.0 - smoothstep(620.0, 760.0, at.y));
 night += vec3(1.0, 0.68, 0.22) * lum * pool * (0.24 + 0.16 * beat);
 // Soldiers who stand in front of a pickup stay soldiers of the night.
 float plain = goods_shape(at) * (1.0 - armor * smoothstep(0.02, 0.10, c.g - c.r));
 float onfloor = smoothstep(marks_from - 6.0, marks_from + 6.0, at.y);
 float green = clamp((c.g - max(c.r, c.b)) * 9.0 - 0.15, 0.0, 1.0);
 float scarlet = clamp((c.r - max(c.g, c.b)) * 7.0 - 0.45, 0.0, 1.0);
 plain = max(plain, onfloor * max(green, scarlet));
 vec2 rim = (at - vec2(270.0, 500.0)) / vec2(330.0, 560.0);
 float vignette = smoothstep(0.55, 1.15, length(rim));
 night *= 1.0 - 0.85 * vignette;
 night += vec3(0.95, 0.55, 0.12) * smoothstep(0.80, 1.35, length(rim)) * (0.05 + 0.11 * beat);
 c = mix(c, night, inside * power * (1.0 - plain));
 c += vec3(1.0, 0.80, 0.38) * edge * power;
 COLOR = vec4(c, 1.0);
}

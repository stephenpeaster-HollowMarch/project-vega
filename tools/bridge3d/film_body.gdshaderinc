#include "light.gdshaderinc"
// One frame of the commander, cut from video, on a quad that faces the lens.
uniform float nearer = 0.0;
uniform float lain = 0.0; // metres her shadow begins behind the line of her feet: what lies on the road further back touches its shadow too
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect; // where the frame sits in the sheet, 0 to 1
uniform vec4 box;  // left, bottom, width and height on the ground, in metres
uniform float glow;
uniform float fine = 2.0; // larger drawings need softer steps
uniform float pure = 0.0;
uniform float ward = 0.0; // blue light along her outline
uniform vec2 sway = vec2(0.0, 1.0); // between two drawings: how far she leans on, how tall she is
uniform vec4 plait; // her braid, its own drawing in the sheet, none when empty
uniform vec4 plait_at; // where it hangs, in parts of her picture
uniform vec2 bend; // how far its root and its tip swing
uniform float burn; // white-hot at the moment of a direct hit
uniform vec3 heat : source_color;
uniform vec4 surge : source_color;
varying vec3 lamp;
varying vec3 hue;
const float TILT = 0.2443461;
varying float shade;
varying float rise;
void vertex() {
 vec2 p = box.xy + vec2(UV.x, 1.0 - UV.y) * box.zw;
 p = vec2(p.x + sway.x * p.y, p.y * sway.y);
 UV = rect.xy + UV * rect.zw;
 shade = UV2.x;
 rise = p.y;
 if (shade > 0.5) {
  float up = max(p.y + mix(0.02, 0.12, clamp(lain * 4.0, 0.0, 1.0)), 0.0); // standing, it begins right at her heels (a reviewer, January 1); lying, a part of her is below the line of her feet
  VERTEX = vec3(p.x + SUN.x * up, 0.02, SUN.y * up - lain) + vec3(0.0, sin(TILT), cos(TILT)) * 0.05;
 } else
 VERTEX = vec3(p.x, p.y * cos(TILT), -p.y * sin(TILT)) + vec3(0.0, sin(TILT), cos(TILT)) * 0.10;
 // Lying down, her picture reaches below the line of her feet. There it lies on the road and not under it.
 float below = max(0.0, -box.y * sway.y);
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
#ifdef ONLY_SHADE
 if (shade < 0.5) VERTEX = vec3(0.0);
#else
 if (shade > 0.5) VERTEX = vec3(0.0);
#endif
#ifdef ONLY_DEPTH
 // As deep as an upright wall through the feet, seen along the same line of sight: the
 // glass of a gate is such a wall too, so it is before the whole body or behind it.
 vec3 body_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, eye = CAMERA_POSITION_WORLD;
 vec3 wall_at = eye + (body_at - eye) * ((MODEL_MATRIX[3].z + 0.06 + below / sin(TILT) - eye.z) / (body_at.z - eye.z));
 vec4 deep_at = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wall_at, 1.0);
 POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(body_at, 1.0);
 POSITION.z = deep_at.z / deep_at.w * POSITION.w;
#else
 // Before the fire and before whatever the boss swings: the same place in the picture, only nearer in depth.
 vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
 POSITION = PROJECTION_MATRIX * seen;
 vec4 close_up = PROJECTION_MATRIX * vec4(seen.xy, seen.z + (shade > 0.5 ? 0.0 : nearer + below / tan(TILT)), 1.0);
 POSITION.z = close_up.z / close_up.w * POSITION.w;
#endif
}
vec4 braid(vec2 p, vec2 gx, vec2 gy) {
 float s = clamp((p.y - plait_at.y) / plait_at.w, 0.0, 1.0);
 float off = mix(bend.x, bend.y, s) * pow(s, 1.25);
 float down = s * (1.0 + 0.30 * abs(mix(bend.x, bend.y, s)) * s);
 vec2 q = vec2((p.x - off - plait_at.x) / plait_at.z, down);
 if (p.y < plait_at.y || q.x < 0.0 || q.x > 1.0 || q.y > 1.0) return vec4(0.0);
 return textureGrad(sheet, plait.xy + q * plait.zw, gx, gy);
}
#ifdef ONLY_DEPTH
void fragment() {
 float a = texture(sheet, UV).a;
 if (plait.z > 0.0) a = max(a, braid((UV - rect.xy) / rect.zw, dFdx(UV), dFdy(UV)).a);
 if (a < 0.5) discard;
 ALBEDO = vec3(0.0);
 ALPHA = 0.0;
}
#else
void fragment() {
 if (shade > 0.5) {
  float soft = textureLod(sheet, UV, mix(0.8, 2.0, smoothstep(0.0, 0.5, rise)) + 0.5 * clamp(rise, 0.0, 4.0)).a; // sharp at her feet, softer further up
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = soft * mix(0.74, 0.40, smoothstep(0.0, 1.6, rise));
 } else {
 vec4 c = texture(sheet, UV);
 float solid = c.a;
 if (plait.z > 0.0) {
  vec2 p = (UV - rect.xy) / rect.zw;
  c.rgb *= 1.0 - 0.30 * braid(p + vec2(0.030, -0.006), dFdx(UV), dFdy(UV)).a;
  vec4 over = braid(p, dFdx(UV), dFdy(UV));
  c = vec4(mix(c.rgb, over.rgb, over.a), max(c.a, over.a));
 }
 // Muzzle light warms the side that faces it.
 ALBEDO = c.rgb + heat * glow * c.rgb * 0.8;
 ALBEDO = mix(ALBEDO, vec3(1.0, .86, .82), burn);
 ALBEDO += surge.rgb * surge.a * (0.25 + 0.7 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
 // Her outline, softly, tells which way each part of her faces.
 vec2 n = vec2(0.0);
 for (int k = 1; k <= 4; k++) {
  vec2 off = rect.zw * vec2(0.022 * box.w / box.z, 0.022) * float(k);
  n += vec2(textureLod(sheet, UV - vec2(off.x, 0.0), fine).a - textureLod(sheet, UV + vec2(off.x, 0.0), fine).a, textureLod(sheet, UV + vec2(0.0, off.y), fine).a - textureLod(sheet, UV - vec2(0.0, off.y), fine).a);
 }
 // Where the outline says nothing, she is as round as a column.
 n = clamp(n * 0.36 + vec2(((UV.x - rect.x) / rect.z * 2.0 - 1.0) * 0.5, 0.0), -1.0, 1.0);
 // Her own colours stay hers: half of what the armour around her takes.
 ALBEDO = lamplit(sunlit(ALBEDO, n), lamp * 0.45, hue, n);
 // While she gets up her braid swings out into the shade: white hair stays white there, grey, not blue.
 float pale = pure * smoothstep(0.50, 0.72, min(min(c.r, c.g), c.b));
 float most = max(ALBEDO.r, ALBEDO.g);
 ALBEDO = mix(ALBEDO, vec3(max(ALBEDO.r, most * 0.985), ALBEDO.g, min(ALBEDO.b, most * 1.02)), pale);
 if (ward > 0.0) {
  // One drawn line of blue light just inside her outline.
  vec2 o = rect.zw * vec2(0.008 * box.w / box.z, 0.008);
  float inside = min(min(textureLod(sheet, UV + vec2(o.x, 0.0), 1.5).a, textureLod(sheet, UV - vec2(o.x, 0.0), 1.5).a), min(textureLod(sheet, UV + vec2(0.0, o.y), 1.5).a, textureLod(sheet, UV - vec2(0.0, o.y), 1.5).a));
  ALBEDO = mix(ALBEDO, vec3(0.36, 0.80, 1.0), (1.0 - smoothstep(0.35, 0.80, inside)) * smoothstep(0.3, 0.9, solid) * ward * 0.8); // never her swinging hair, which is laid over her;
 }
 ALPHA = c.a;
 }
}
#endif

#include "light.gdshaderinc"
// Every soldier is one quad showing a baked frame of the rigged model.
// Instances are written far to near, so blending needs no sorting.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform vec4 clear_at = vec4(0.0); // what the player has to see through the soldiers in front of it: its middle in the world, and how far they have turned see-through, 0 to 1
varying vec3 stands_in;
// See-through soldiers do not add up (bridge.gd, one_layer): 0 everybody, 1 only the solid ones, 2 only the see-through ones, near to far, each spot once.
uniform float layer;
// How much of a soldier is painted with the solid ones. He who is nearly solid again shows through those before him like every solid one; with a hard step between
// the two the nearest see-through man rubbed out his comrade's arm for an eighth of a second (a reviewer, January 2).
float with_solid(float how) { return smoothstep(0.46, 0.92, how); }
uniform float newest;
uniform bool friendly;
// A boss is down: half of them pump a fist, the others clap.
uniform sampler2D party : source_color, filter_linear_mipmap, repeat_disable;
const float LIFT = 0.10, PUMPS = 1.32, TAKES = 0.34, MELTS = 0.12; // seconds
uniform float glee = -1.0;
uniform float glee_end;
uniform vec2 lead; // where she stands, and how far her cannon reaches to her right
varying flat float joy;
// From the inked drawing into his softer drawing for the battle, both in the same pose: one flows into the other.
varying flat float melt;
// His drawing for the run is soft, the one for the cheer is inked: on his last steps the ink comes, so nothing flips when he stops (a reviewer, January 1).
varying flat float inked;
varying flat vec2 then_cell;
varying vec2 then_at;
uniform float recoil;
// The second wave marches in the Queen's colors.
// A new power runs through the ranks as light.
uniform vec4 surge : source_color;
// Nyx's black hole: where it floats, and how hard it holds them.
uniform vec4 well;
// The big ones who hold their ground: the crowd parts and runs around them.
uniform vec4 bulks[4]; // x, z, half as wide, how far along the road
uniform int bulk_count;
uniform float lane = 6.1; // half the road they march on
// Whatever it leaves behind takes more damage and glows for it.
uniform float weak;
varying vec3 lamp;
varying vec3 hue;
varying float held;
#ifdef ONLY_DEPTH
uniform float upright; // 1: his whole body stands as deep as his feet, so a pane of glass is before him or behind him, never through him
#endif
const float TILT = 0.2443461;
varying float haze;
varying float shade; // 1 for the silhouette that lies on the road
varying float rise;
varying float light;
varying float shown;
varying vec2 across; // where on the body, from its middle

void vertex() {
 across = vec2(UV.x * 2.0 - 1.0, 0.9 - 1.8 * UV.y);
 // The squad's sheet: rifleman, laser soldier, mortar soldier, two rows each.
 float sort_of = friendly ? floor(INSTANCE_CUSTOM.z / 64.0) : 0.0;
 float unit = friendly ? INSTANCE_CUSTOM.z - 64.0 * sort_of : newest - float(INSTANCE_ID);
 float seed = fract(sin(unit * 12.9898) * 43758.547);
 float phase = friendly ? INSTANCE_CUSTOM.y : fract(seed + clock * 1.25);
 float frame = floor(fract(phase) * 8.0);
 // Running or firing, nothing in between: with half a value the picture slid through its frame and cut him in two.
 float row = friendly ? step(0.5, INSTANCE_CUSTOM.x) : 0.0;
 joy = 0.0;
 melt = 0.0;
 inked = friendly && sort_of < 0.5 ? clamp(INSTANCE_CUSTOM.x - 1.0, 0.0, 1.0) : 0.0;
 then_cell = vec2(frame, 2.0 * sort_of);
 float big = 1.0;
 if (friendly && sort_of < 0.5 && glee >= 0.0 && INSTANCE_CUSTOM.x < 0.5) {
  if (glee_end < 3.0) {
   // She is back on her feet (Stephen, January 1, 191): out of the run and his last step into one movement of 22 drawings. He stands, pumps his
   // rifle and his fist three times with his whole body and takes it from up there to his shoulder, five drawings more.
   float since = max(glee - seed * 0.07, 0.0);
   joy = step(since, PUMPS + TAKES + MELTS);
   melt = joy * smoothstep(PUMPS + TAKES, PUMPS + TAKES + MELTS, since);
   if (joy > 0.5) {
    float drawing = min(floor(since / PUMPS * 22.0), 21.0);
    // Close to the right of Nyx the high fist would go behind her cannon: he repeats the first pump, his fist stays beside his helmet.
    float beside = MODEL_MATRIX[3].x - lead.x;
    if (beside > 0.0 && beside < lead.y) drawing = drawing < 7.0 || drawing > 20.0 ? drawing : 1.0 + mod(drawing - 1.0, 6.0);
    bool armed = since > PUMPS;
    row = armed ? 2.0 : 3.0 + floor(drawing / 8.0);
    frame = armed ? 3.0 + min(floor((since - PUMPS) / TAKES * 5.0), 4.0) : mod(drawing, 8.0);
    big = 1.0 / 0.82; // drawn smaller in its cell, so the raised rifle has room
   }
  } else {
   // He starts with his arms down and stops with his arms down, after whole rounds, each at his own pace.
   float way = step(0.5, fract(seed * 7.3));
   float beat = mix(1.75, 2.1, way) * (0.86 + 0.28 * fract(seed * 3.1));
   float since = glee - seed * 0.07;
   // A moment for the arms to come up, whole rounds of cheering, a moment for them to come down.
   float rounds = max(1.0, floor((glee_end - seed * 0.07 - 2.0 * LIFT) * beat)) / beat;
   joy = step(0.0, since) * step(since, rounds + 2.0 * LIFT);
   if (joy > 0.5) {
    bool halfway = since < LIFT || since > rounds + LIFT;
    row = halfway ? 2.0 : way;
    frame = halfway ? way : floor(fract((since - LIFT) * beat) * 8.0);
   }
  }
 }
 if (friendly && sort_of < 0.5 && INSTANCE_CUSTOM.x < -0.5) { // he has just arrived: his last step, one foot still in the air (bridge.gd, LANDS)
  joy = 1.0;
  big = 1.0;
  row = 2.0;
  frame = 2.0;
 }
 then_at = vec2((UV.x - 0.5) * big + 0.5, 0.906 - (0.906 - UV.y) * big);
 if (friendly && joy < 0.5) UV = vec2((UV.x + frame) / 8.0, (UV.y + row + 2.0 * sort_of) / 6.0);
 else UV = vec2((UV.x + frame) / 8.0, friendly ? (UV.y + row) / 6.0 : UV.y);
 // Face the camera's fixed pitch. The sheets keep 9.4% below the soles.
 float h = (VERTEX.y - 0.094) * big;
 shade = UV2.x;
 rise = h;
 if (friendly) h -= recoil * 0.012 * (1.0 - row) * (1.0 - joy);
 VERTEX = vec3(VERTEX.x * big, h * cos(TILT), -h * sin(TILT));
 if (shade > 0.5) {
  // The same frame laid along the ground. Far ranks need none.
  // Straight from his soles: held at zero here, the one quad stretched it from the lower edge of the picture, and it began a hand's width beside his boots.
  float up = h * step(-95.0, MODEL_MATRIX[3].z);
  float squeeze = length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.0001);
  VERTEX = vec3(step(-95.0, MODEL_MATRIX[3].z) * (UV2.y * big + SUN.x * up * squeeze), 0.006, SUN.y * up);
 }
 if (!friendly) {
  vec3 at = MODEL_MATRIX[3].xyz;
  // What is left of the road beside them. Everyone keeps his place in the row.
  float left_edge = -lane, right_edge = lane;
  for (int i = 0; i < bulk_count; i++) {
   float near = smoothstep(bulks[i].w, bulks[i].w * 0.2, abs(at.z - bulks[i].y));
   if (bulks[i].x < 0.0) left_edge = max(left_edge, mix(-lane, bulks[i].x + bulks[i].z, near));
   else right_edge = min(right_edge, mix(lane, bulks[i].x - bulks[i].z, near));
  }
  float middle = (left_edge + right_edge) * 0.5, half_free = max((right_edge - left_edge) * 0.5, 1.0);
  float aside = bulk_count == 0 ? at.x : middle + at.x / lane * half_free;
  VERTEX.x += (aside - at.x) / max(length(MODEL_MATRIX[0].xyz), 0.0001);
 }
 held = 0.0;
 if (!friendly && well.w > 0.001) {
  vec3 foot = MODEL_MATRIX[3].xyz;
  held = well.w * smoothstep(34.0, 6.0, abs(foot.z - well.z));
  // Off the road, round and round, into the ball.
  float spin = seed * 6.2831853 + clock * (3.5 + 3.0 * seed);
  float far = 1.4 + 3.4 * fract(seed * 7.31);
  vec3 orbit = vec3(well.x + cos(spin) * far * 1.5, well.y + sin(spin) * far, well.z);
  float tip = held * (spin + 1.0);
  vec2 body = VERTEX.xy - vec2(0.0, 0.5);
  if (shade < 0.5) VERTEX.xy = vec2(body.x * cos(tip) - body.y * sin(tip), body.x * sin(tip) + body.y * cos(tip)) * (1.0 - 0.35 * held) + vec2(0.0, 0.5);
  vec3 go = (orbit - foot) * held;
  VERTEX += vec3(go.x / max(length(MODEL_MATRIX[0].xyz), 0.0001), shade > 0.5 ? 0.0 : go.y / max(length(MODEL_MATRIX[1].xyz), 0.0001), go.z / max(length(MODEL_MATRIX[2].xyz), 0.0001));
 }
 // Lift toward the lens so the road never cuts through a stride.
 VERTEX += vec3(0.0, sin(TILT), cos(TILT)) * 0.12;
#ifdef ONLY_DEPTH
 if (shade > 0.5) VERTEX = vec3(0.0);
 // As deep as an upright wall through the feet, seen along the same line of sight: the
 // glass of a gate is such a wall too, so it is before the whole body or behind it.
 vec3 body_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, eye = CAMERA_POSITION_WORLD;
 vec3 wall_at = eye + (body_at - eye) * ((MODEL_MATRIX[3].z + 0.06 - eye.z) / (body_at.z - eye.z));
 vec4 deep_at = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wall_at, 1.0);
 POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(body_at, 1.0);
 POSITION.z = mix(POSITION.z, deep_at.z / deep_at.w * POSITION.w, upright);
#endif
 haze = friendly ? 0.0 : 0.34 * smoothstep(20.0, 130.0, -MODEL_MATRIX[3].z);
 light = (friendly ? 0.86 : 1.06) + 0.2 * seed;
 vec3 cast;
 lamp = lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, cast);
 hue = cast;
 shown = friendly ? INSTANCE_CUSTOM.w : 1.0;
 stands_in = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 if (friendly && layer > 0.5 && (layer > 1.5 ? shade > 0.5 : shade < 0.5 && with_solid(shown) < 0.01)) VERTEX = vec3(0.0); // the shadows all lie on the road, with the first
}

// 1 as he is, 0 where the line of sight through this spot of him meets the thing behind him: there he lets a little more through than the rest of him.
float beside(vec3 eye, vec2 wide) {
 if (!friendly || clear_at.w < 0.01 || stands_in.z < clear_at.z + 0.05) return 9.0;
 vec3 there = eye + (stands_in - eye) * ((clear_at.z - eye.z) / (stands_in.z - eye.z));
 return length((there.xy - clear_at.xy) / wide);
}
float unveiled(vec3 eye) { return mix(1.0, smoothstep(0.80, 1.12, beside(eye, vec2(0.62, 0.84))), clear_at.w); }
#ifdef ONLY_DEPTH
void fragment() {
 // How deep he stands, and nothing to see: fire and smoke then pass behind him.
 if (texture(sheet, UV).a * shown * unveiled(CAMERA_POSITION_WORLD) < 0.5) discard;
 ALBEDO = vec3(0.0);
 ALPHA = 0.0;
}
#else
vec4 battle(float blur) {
 if (then_at.x < 0.0 || then_at.x > 1.0 || then_at.y < 0.0 || then_at.y > 1.0) return vec4(0.0);
 return textureLod(sheet, (then_at + then_cell) / vec2(8.0, 6.0), blur);
}
void fragment() {
 if (shade > 0.5) {
  // Sharp where he stands, softer the further up: blurred all the way it began a hand's width below his boots and he hovered (a reviewer, January 1).
  float blur = mix(0.4, 2.2, smoothstep(0.02, 0.22, rise)) + 1.6 * clamp(rise, 0.0, 1.0);
  float soft = joy > 0.5 ? textureLod(party, UV, blur).a : textureLod(sheet, UV, blur).a;
  if (melt > 0.0) soft = mix(soft, battle(blur).a, melt);
  ALBEDO = vec3(0.055, 0.076, 0.16);
  ALPHA = soft * mix(0.74, 0.44, smoothstep(0.0, 0.5, rise)) * shown * (1.0 - haze * 2.4) * (1.0 - held);
 } else {
 vec4 c;
 if (joy > 0.5) {
  c = texture(party, UV);
  if (melt > 0.0) {
   vec4 to = battle(0.0);
   float a = mix(c.a, to.a, melt);
   c = vec4(mix(c.rgb * c.a, to.rgb * to.a, melt) / max(a, 0.001), a);
  }
 }
 else c = texture(sheet, UV);
 float glass = mix(0.55, 1.0, unveiled(CAMERA_POSITION_WORLD));
 if (inked > 0.0) {
  vec2 o = vec2(2.2) / vec2(textureSize(sheet, 0));
  float inside = min(min(texture(sheet, UV + vec2(o.x, 0.0)).a, texture(sheet, UV - vec2(o.x, 0.0)).a), min(texture(sheet, UV + vec2(0.0, o.y)).a, texture(sheet, UV - vec2(0.0, o.y)).a));
  vec3 firm = clamp((c.rgb - vec3(0.10, 0.10, 0.12)) * vec3(1.35, 1.32, 1.10) + vec3(0.04, 0.03, 0.09), 0.0, 1.0); // measured on both sheets
  c.rgb = mix(c.rgb, firm * mix(0.18, 1.0, smoothstep(0.15, 0.85, inside)), inked);
 }
 if (friendly) c.rgb += surge.rgb * surge.a * (0.35 + 0.9 * dot(c.rgb, vec3(0.3, 0.59, 0.11)));
 if (!friendly) c.rgb += vec3(0.46, 0.14, 0.85) * (weak * (0.22 + 0.16 * sin(clock * 9.0)) + held * 0.30) * (0.35 + dot(c.rgb, vec3(0.4)));
 vec2 n = clamp(across * vec2(2.3, 0.8), -1.0, 1.0);
 c.rgb = lamplit(sunlit(c.rgb, n), lamp, hue, n);
 ALBEDO = mix(c.rgb * light, vec3(0.42, 0.63, 0.86), haze);
 float own = shown * glass;
 if (layer > 0.5) {
  // First his share among the solid ones, then here the rest: both together are exactly as clear as he is.
  float first = own * with_solid(shown);
  own = layer > 1.5 ? (own - first) / max(1.0 - first, 0.001) : first;
#ifdef ONE_LAYER
  // His grey waist had the colour of the road behind it and he was a pair of legs (a reviewer, January 2): what is see-through turns to blue glass,
  // and his outline stays drawn in ink, so the whole man is seen.
  float clear = smoothstep(0.02, 0.35, 1.0 - shown);
  vec2 o = vec2(2.4) / vec2(textureSize(sheet, 0));
  float inside = min(min(texture(sheet, UV + vec2(o.x, 0.0)).a, texture(sheet, UV - vec2(o.x, 0.0)).a), min(texture(sheet, UV + vec2(0.0, o.y)).a, texture(sheet, UV - vec2(0.0, o.y)).a));
  float line = (1.0 - smoothstep(0.2, 0.8, inside)) * clear;
  // No line of his over the thing and right above it: it looked like a crack in it with a tuft of hair on top (a reviewer, January 2).
  line *= mix(1.0, smoothstep(0.95, 1.30, beside(CAMERA_POSITION_WORLD, vec2(0.72, 1.16))), clear_at.w);
  float bright = dot(ALBEDO, vec3(0.30, 0.59, 0.11));
  ALBEDO = mix(ALBEDO, vec3(0.13, 0.30, 0.86) * (0.10 + bright * 2.3), clear * 0.72);
  ALBEDO = mix(ALBEDO, vec3(0.03, 0.07, 0.30), line);
  own = mix(own, max(own, 0.80), line);
#endif
 }
 ALPHA = c.a * own;
#ifdef ONE_LAYER
 // Whoever is nearer has this spot for himself. A solid one only keeps it free, he is painted already.
 if (c.a < 0.5) discard;
 if (shown > 0.97) ALPHA = 0.0;
#endif
 }
}
#endif

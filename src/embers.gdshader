shader_type canvas_item;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;
// One instance is one round from muzzle to impact. Its transform carries the
// muzzle, the way to the target, the size at the target and the style.
uniform float clock;
// Painted trails, flashes and hits (tools/art/gunfire_sheet.py). 0: the drawn ones.
uniform float painted = 0.0;
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 cell; // where in the sheet, in parts of it
varying flat vec4 tint;
varying flat float shape; // 0 glow, 1 streak, 2 star, 3 ring, 4 dot, 5 brass
varying flat float hot;   // how white the middle is
varying flat float add;   // 1 adds light, 0 covers
varying vec2 at;
const float TAU2 = 6.2831853;
const float FLASH = 0.055;
const float SMOKE = 0.55;
const float CASING = 0.62;
const float SPLASH = 0.15;
float rnd(float a, float b) { return fract(sin(a * 91.7 + b * 78.233) * 43758.5453); }
void vertex() {
 vec2 from = MODEL_MATRIX[3].xy;
 vec2 way = MODEL_MATRIX[0].xy;
 float size = MODEL_MATRIX[1].x;
 float style = floor(MODEL_MATRIX[1].y + 0.5);
 float part = floor(VERTEX.x + 0.5);
 float born = INSTANCE_CUSTOM.x;
 float flight = INSTANCE_CUSTOM.y;
 float seed = INSTANCE_CUSTOM.z;
 float age = clock - born;
 bool lead = style == 1.0 || style == 3.0;
 bool plasma = style == 2.0 || style == 3.0;
 bool hit = style == 4.0;
 vec2 q = UV * 2.0 - 1.0;
 at = q;
 tint = COLOR;
 hot = 0.0;
 cell = vec4(0.0);
 bool art_on = painted > 0.5;
 add = 0.6;
 shape = 0.0;
 vec2 spot = from;      // middle of this quad
 vec2 axis = vec2(1.0, 0.0);
 vec2 box = vec2(0.0);  // half length and half width
 float alpha = 0.0;
 vec2 to = from + way;
 float far = length(way);
 vec2 dir = way / max(far, 0.001);
 if (age >= 0.0) {
  if (part < 2.0) {
   // Muzzle flash.
   if (age < FLASH && !hit) {
    float fade = 1.0 - age / FLASH;
    float s = (lead ? 1.0 : 0.42) * (0.7 + 0.5 * rnd(seed, 5.0));
    if (part < 0.5) { box = vec2(61.0 * s * (0.5 + 0.5 * fade)); alpha = 0.95 * fade; }
    else {
     shape = 2.0; box = vec2(34.0 * s * (0.55 + 0.45 * fade)); float a = seed * TAU2; axis = vec2(cos(a), sin(a)); alpha = fade; hot = 1.0;
     if (art_on) {
      float k = floor(rnd(seed, 3.0) * 3.999);
      shape = 6.0; cell = vec4((512.0 + 256.0 * mod(k, 2.0)) / 1024.0, 256.0 * floor(k * 0.5) / 688.0, 0.25, 256.0 / 688.0);
      box = vec2(44.0 * s * (0.75 + 0.25 * fade)); alpha = min(1.0, fade * 1.7);
     }
    }
   }
  } else if (part < 4.0) {
   // The round in flight. The lens shrinks it toward the gate.
   float f = age / flight;
   if (f < 1.0 && !hit) {
    float s = mix(1.0, 0.42, f);
    vec2 tip = mix(from, to, f);
    if (part < 2.5) {
     float tail = plasma ? (lead ? 102.0 : 63.0) * s : min(far * f, (lead ? 150.0 : 96.0) * s);
     box = vec2(tail * 0.5 + 2.0, (plasma ? (lead ? 11.5 : 7.0) : (lead ? 6.0 : 4.4)) * s);
     spot = tip - dir * tail * 0.5;
     axis = dir; shape = 1.0; hot = 1.0; alpha = 1.0;
     if (art_on) {
      // The whole painted trail follows its slug; what is still in the barrel is not seen.
      float whole = (lead ? 168.0 : 104.0) * s;
      float out_now = clamp((far * f + 8.0 * s) / whole, 0.05, 1.0);
      float k = floor(rnd(seed, 9.0) * 3.999);
      shape = 6.0; cell = vec4(0.5 * (1.0 - out_now), 96.0 * k / 688.0, 0.5 * out_now, 96.0 / 688.0);
      box = vec2(whole * out_now * 0.5, whole * 96.0 / 512.0 * 0.5 * (lead ? 1.25 : 1.15));
      spot = tip - dir * (whole * out_now * 0.5 - 6.0 * s);
     }
    } else if (plasma) { spot = tip - dir * 10.0 * s; box = vec2((lead ? 50.0 : 31.0) * s); alpha = 0.75; }
   }
  } else if (part < 6.0 && lead && !hit) {
   if (part < 4.5) {
    // Every other round leaves smoke.
    float t = age / SMOKE;
    if (t < 1.0 && INSTANCE_CUSTOM.w < 0.5) {
     spot = from + vec2(8.0 * sin(seed * 40.0) * t, -46.0 * t);
     box = vec2(8.0 + 26.0 * t);
     tint = plasma ? vec4(0.73, 0.64, 0.90, 1.0) : vec4(0.85, 0.83, 0.80, 1.0);
     alpha = 0.26 * (1.0 - t); add = 0.0;
    }
   } else if (!plasma && !art_on) {
    float t = age / CASING;
    if (t < 1.0) {
     vec2 leap = vec2(66.0 + 34.0 * rnd(seed, 7.0), -78.0 - 46.0 * rnd(seed, 8.0));
     spot = from + vec2(4.0, 34.0) + leap * t + vec2(0.0, 250.0) * t * t;
     float a = seed * 40.0 + age * 22.0;
     axis = vec2(cos(a), sin(a)); box = vec2(6.4, 2.6);
     shape = 5.0; alpha = 1.0 - t * t; add = 0.0;
    }
   }
  } else {
   // Impact: a flare, a core or ring, and sparks that fall.
   float t = (age - flight) / (hit ? 0.26 : art_on ? 0.25 : plasma ? 0.21 : SPLASH);
   if (t >= 0.0 && t < 1.0 && part > 5.5) {
    float fade = 1.0 - t;
    float s = (lead ? 1.25 : hit ? 1.15 : 0.66) * size;
    spot = to;
    if (part < 6.5) { box = vec2((plasma ? 32.0 : hit ? 34.0 : 23.0) * s); alpha = 0.9 * fade * (hit ? fade : 1.0); }
    else if (part < 7.5) {
     if (art_on && !hit) {
      // The way the front row dies stays as it is: that flare is not painted over.
      float k = min(floor(t * 5.6), 5.0);
      shape = 6.0; cell = vec4(170.0 * k / 1024.0, 516.0 / 688.0, 170.0 / 1024.0, 170.0 / 688.0);
      float a = seed * TAU2; axis = vec2(cos(a), sin(a));
      box = vec2((lead ? 25.0 : 23.0) * s * (0.85 + 0.35 * t)); alpha = 1.0 - smoothstep(0.75, 1.0, t);
     } else if (plasma) { shape = 3.0; box = vec2((7.0 + 23.0 * sqrt(t)) * s); alpha = fade; }
     else { shape = 4.0; box = vec2(7.5 * s * max(0.0, 1.0 - t * 2.2)); alpha = 1.0; hot = 1.0; }
    } else {
     float k = part - 8.0;
     float many = hit ? 5.0 : lead ? 6.0 : 3.0;
     if (k < many && (hit || !art_on)) {
      float a = k * (hit ? 1.2566 : 2.4) + seed * 53.0;
      vec2 ray = vec2(cos(a), sin(a));
      float out_to = hit ? (6.0 + 25.0 * (1.0 - fade * fade)) * (1.0 - 0.14 * mod(k, 3.0)) : 6.0 + 30.0 * sqrt(t);
      float len = (hit ? 3.0 + 9.0 * fade : 9.0 * fade) * s;
      vec2 tip = to + ray * out_to * s + vec2(0.0, 30.0 * t * t - (hit ? 14.0 * t : 0.0)) * s;
      spot = tip - ray * len * 0.5;
      axis = ray; box = vec2(len * 0.5 + 1.5, (hit ? 2.6 : 1.9) * s);
      shape = 1.0; hot = 0.55; alpha = fade;
     }
    }
   }
  }
 }
 if (alpha <= 0.0) box = vec2(0.0);
 tint.a = alpha;
 vec2 side = vec2(-axis.y, axis.x);
 VERTEX = spot + axis * q.x * box.x + side * q.y * box.y;
}
void fragment() {
 float d = length(at);
 float a = 0.0;
 vec3 c = tint.rgb;
 if (shape < 0.5) {
  float g = max(0.0, 1.0 - d);
  a = g * g * (0.55 + 0.45 * g);
 } else if (shape < 1.5) {
  // Bright head, thinning tail, white heart.
  float v = abs(at.y);
  float body = smoothstep(1.0, 0.55, v) * 0.45 + smoothstep(0.62, 0.30, v) * 0.55;
  a = body * smoothstep(1.0, 0.94, abs(at.x)) * mix(0.25, 1.0, 0.5 + 0.5 * at.x);
  c = mix(c, vec3(1.0, 0.98, 0.94), hot * smoothstep(0.50, 0.12, v) * smoothstep(-0.6, 0.6, at.x));
 } else if (shape < 2.5) {
  float turn = atan(at.y, at.x);
  float reach = 0.18 + 0.82 * pow(abs(cos(turn * 1.5)), 7.0) * (0.62 + 0.38 * cos(turn));
  a = smoothstep(reach, reach * 0.55, d);
  c = mix(c, vec3(1.0), 0.45 + 0.5 * smoothstep(0.35, 0.0, d));
 } else if (shape < 3.5) a = smoothstep(0.20, 0.06, abs(d - 0.78));
 else if (shape < 4.5) { a = smoothstep(1.0, 0.75, d); c = vec3(1.0); }
 else if (shape < 5.5) { float v = abs(at.y); a = smoothstep(1.0, 0.8, max(v, abs(at.x))); c = mix(vec3(0.45, 0.28, 0.06), vec3(1.0, 0.80, 0.32), smoothstep(0.75, 0.35, v)); }
 else {
  vec4 p = texture(art, cell.xy + clamp(at * 0.5 + 0.5, vec2(0.004), vec2(0.996)) * cell.zw);
  // Gold rather than red for her, her own violet for Nyx.
  float bright = dot(p.rgb, vec3(0.34, 0.48, 0.18));
  vec3 own = tint.b > tint.g ? mix(tint.rgb * 0.75, vec3(1.0), smoothstep(0.45, 0.95, bright)) : min(p.rgb * vec3(1.0, 1.20, 0.95), vec3(1.0));
  c = own; a = p.a;
 }
 a *= tint.a;
 COLOR = vec4(c * a, a * (shape > 5.5 ? 0.70 : 1.0 - add * (shape < 0.5 ? 1.0 : 0.0)));
}

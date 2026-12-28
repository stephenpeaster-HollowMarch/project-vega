shader_type spatial;
render_mode unshaded;
uniform float clock;
uniform bool hologram;
varying vec3 paint;
varying float height;
varying vec3 status;
varying float reward;
varying float frame;

void vertex() {
 height = VERTEX.y;
 frame = float(max(COLOR.r,max(COLOR.g,COLOR.b))<.25);
 status = INSTANCE_CUSTOM.xyz;
 reward = INSTANCE_CUSTOM.w;
 paint = COLOR.rgb;
 // Float only the projection. The metal pedestal stays on the deck.
 if (hologram && frame < .5 && height > .38 && height < 2.90 && abs(VERTEX.x)<.6) {
  VERTEX.y += .075 * sin(clock * 4.0 + INSTANCE_CUSTOM.w * 6.283);
 }
}

void fragment() {
 vec3 n = normalize(NORMAL);
 float edge = 1.0 - abs(dot(n, VIEW));
 float key = max(0.0,dot(n,normalize(vec3(-.55,.75,.5))));
 vec3 light = hologram ? vec3(.08,.86,1.) : vec3(1.,.56,.09);
 vec3 color = paint * (.64 + .46 * smoothstep(.22,.38,key));
 if (height > .02) {
  if (!hologram && reward > .125) {
   light = reward < .375 ? vec3(.55,.32,1.) : reward < .625 ? vec3(.12,1.,.53) : vec3(1.,.32,.85);
   if (reward > .875) light = vec3(.39,.46,.56);
   if (paint.r > paint.b * 1.3) color = light * color.r;
  }
  float shine = pow(max(0.,dot(n,normalize(VIEW+vec3(-.55,.75,.5)))),18.);
  color += light * edge * edge * .46 + vec3(.55,.53,.46) * shine;
  if (!hologram && height>.5 && height<1.54 && paint.r>paint.b*1.3) {
   float wave=.5+.5*sin(height*8.-clock*4.);
   color+=light*(.32+wave*.25)+pow(max(dot(n,VIEW),0.),6.)*vec3(.72,.56,.27);
  }
  if (hologram && frame < .5 && height > .38) {
   float scan = smoothstep(.82,1.,sin(height*10.-clock*5.));
   color += light * .22 + vec3(.38,.65,.74) * scan;
  }
  float pulse = .5 + .5 * sin(clock*6.);
  color += light * status.z * (.08 + .15*pulse);
  color += vec3(1.,.13,.03)*status.y*(.12+.34*pulse);
  color = mix(color,vec3(1.),status.x*.86);
 }
 ALBEDO = color;
}

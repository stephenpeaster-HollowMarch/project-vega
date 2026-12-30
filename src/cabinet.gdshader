shader_type canvas_item;
// The machine, lit by whatever is on its own screen.
uniform sampler2D tube:filter_linear;
uniform vec4 pane; // the glass inside the cabinet picture: corner and size, 0 to 1
uniform float power=1.0;
uniform float clock;
// The coin door again, sharp, for when we stoop to put the coin in.
uniform sampler2D door:filter_linear;
uniform vec4 door_box;
uniform float stoop;
const vec2 SIZE=vec2(1024.0,2412.0);
vec3 shine(vec2 at){ return texture(tube,clamp(at,vec2(.03),vec2(.97))).rgb; }
void fragment(){
 vec4 wood=texture(TEXTURE,UV);
 if(stoop>0.0){
  vec2 at=(UV-door_box.xy)/door_box.zw;
  if(at.x>0.0&&at.x<1.0&&at.y>0.0&&at.y<1.0){ vec4 near_by=textureLod(door,at,0.0); wood.rgb=mix(wood.rgb,near_by.rgb,near_by.a*stoop); }
 }
 vec2 low=pane.xy; vec2 high=pane.xy+pane.zw;
 vec2 near=clamp(UV,low,high);
 float far=length((UV-near)*SIZE);
 vec3 light=vec3(0.0);
 float tube_lit=smoothstep(.34,.55,max(wood.r,max(wood.g,wood.b)));
 // The transparent window, unlit frames and fully emissive pixels
 // contribute no reflected light. Keep partial alpha edges intact.
 if(far<420.0 && wood.a>0.0 && power>0.0 && tube_lit<1.0){
  // Close to the glass a spot sees only the picture beside it. Further away
  // it sees more and more of the whole screen.
  vec2 seen=(near-low)/pane.zw;
  float wide=mix(.07,.34,smoothstep(0.0,150.0,far));
  seen=mix(seen,vec2(.5),wide*.9);
  for(int i=0;i<16;i++){
   float a=float(i)*2.39996; float r=sqrt((float(i)+.5)/16.0)*wide;
   light+=shine(seen+vec2(cos(a),sin(a)*.8)*r);
  }
  light/=16.0;
  // Light is richer than the picture it comes from.
  light=max(vec3(0.0),mix(vec3(dot(light,vec3(.3,.6,.1))),light,1.5))*1.25;
  float fall=exp(-far/30.0)*1.15+exp(-far/120.0)*.42;
  // The control panel lies flat under the screen, the hood hangs over it.
  float down=(UV.y-high.y)*SIZE.y;
  fall+=.85*exp(-abs(down-78.0)/52.0)*smoothstep(26.0,50.0,down)*smoothstep(.36,.05,abs(UV.x-.5));
  float up=(low.y-UV.y)*SIZE.y;
  fall+=.40*exp(-abs(up-70.0)/40.0)*smoothstep(20.0,45.0,up)*smoothstep(.30,.05,abs(UV.x-.5));
  light*=fall*power;
 }
 // The screen is the one light in the room: the neon strips keep shining, but
 // the colour they once threw on the panels is taken out.
 vec3 plain=vec3(dot(wood.rgb,vec3(.3,.6,.1)));
 // Only around the screen. The sign and the painted front keep theirs.
 float around=smoothstep(610.0,720.0,UV.y*SIZE.y)*(1.0-smoothstep(1560.0,1600.0,UV.y*SIZE.y));
 wood.rgb=mix(mix(wood.rgb,mix(plain,wood.rgb,.30)*vec3(.99,.97,1.04),around),wood.rgb,tube_lit);
 // Old neon: the blue word stutters now and then, and all of it hums.
 vec2 spot=UV*SIZE;
 float sign_on=smoothstep(690.0,650.0,spot.y)*smoothstep(300.0,330.0,spot.y)*smoothstep(226.0,240.0,spot.x)*smoothstep(800.0,786.0,spot.x);
 float cool=clamp((wood.b-wood.r)*3.0,0.0,1.0);
 float tick=fract(sin(floor(clock*17.0)*12.9898)*43758.5453);
 float spell=step(.90,fract(clock*.071+.13))*step(.42,tick);
 wood.rgb*=1.0-sign_on*(cool*.72*spell+.035*(.5+.5*sin(clock*41.0)));
 light*=1.0-tube_lit;
 // The screen reaches a little way into the hood, never up to the sign.
 light*=smoothstep(-330.0,-150.0,-(low.y-UV.y)*SIZE.y+ -0.0);
 float grain=dot(wood.rgb,vec3(.35,.45,.2));
 COLOR=vec4(wood.rgb+light*(wood.rgb*6.0+vec3(.06)+grain*.8),wood.a);
}

shader_type canvas_item;
// The machine, lit by whatever is on its own screen.
uniform sampler2D tube:filter_linear;
uniform vec4 pane; // the glass inside the cabinet picture: corner and size, 0 to 1
uniform float power=1.0;
vec3 shine(vec2 at){ return texture(tube,clamp(at,vec2(.03),vec2(.97))).rgb; }
void fragment(){
 vec4 wood=texture(TEXTURE,UV);
 vec2 low=pane.xy; vec2 high=pane.xy+pane.zw;
 vec2 near=clamp(UV,low,high);
 float far=length(UV-near)*1024.0;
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
  float down=(UV.y-high.y)*1024.0;
  fall+=.85*exp(-abs(down-78.0)/52.0)*smoothstep(26.0,50.0,down)*smoothstep(.36,.05,abs(UV.x-.5));
  float up=(low.y-UV.y)*1024.0;
  fall+=.40*exp(-abs(up-70.0)/40.0)*smoothstep(20.0,45.0,up)*smoothstep(.30,.05,abs(UV.x-.5));
  light*=fall*power;
 }
 // The screen is the one light in the room: the neon strips keep shining, but
 // the colour they once threw on the panels is taken out.
 vec3 plain=vec3(dot(wood.rgb,vec3(.3,.6,.1)));
 wood.rgb=mix(mix(plain,wood.rgb,.18)*vec3(.98,.96,1.06),wood.rgb,tube_lit);
 light*=1.0-tube_lit;
 float grain=dot(wood.rgb,vec3(.35,.45,.2));
 COLOR=vec4(wood.rgb+light*(wood.rgb*6.0+vec3(.06)+grain*.8),wood.a);
}

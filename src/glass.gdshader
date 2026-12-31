shader_type canvas_item;
// The picture tube: everything on it bends with the glass.
uniform float bend=.075;
uniform float real=1.0; // 0: only the picture, 1: seen on the tube
uniform float clock;
uniform float room=1.0; // how strongly the arcade behind the player shows in the glass
uniform float eye; // where she stands: the reflections slide the other way
float soft_box(vec2 at,vec2 size,float blur){ vec2 d=smoothstep(size+blur,size-blur,abs(at)); return d.x*d.y; }
// What the glass sees: the machines across the aisle, a neon tube under the ceiling,
// and now and then somebody who walks past between them.
vec3 arcade(vec2 p){
 vec2 at=vec2(p.x*(1.0+.10*p.y*p.y)-eye,p.y*(1.0+.16*p.x*p.x));
 vec3 sum=vec3(0.0);
 for(int i=0;i<6;i++){
  float n=float(i);
  vec2 here=at-vec2(-1.22+.49*n+.05*sin(n*4.7),-.22+.07*sin(n*2.9));
  float beat=.62+.38*sin(clock*(.7+.23*n)+n*2.1);
  beat*=.80+.20*step(.35,fract(sin(floor(clock*(2.0+n*.6))+n*17.0)*437.5));
  vec3 hue=.55+.45*cos(vec3(0.0,2.1,4.2)+n*1.9+.12*clock);
  // Its screen, and the lit sign above it.
  sum+=hue*soft_box(here,vec2(.085,.13),.045)*beat;
  sum+=mix(hue.brg,vec3(1.0),.25)*soft_box(here+vec2(0.0,.30),vec2(.10,.035),.03)*.8;
 }
 // Somebody walks past every now and then and hides them.
 float walk=mod(clock,19.0)/7.0;
 float x=mix(-1.9,1.9,walk)*(mod(floor(clock/19.0),2.0)*2.0-1.0);
 float step_up=.025*abs(sin(walk*22.0));
 vec2 body=(at-vec2(x,.18-step_up));
 float person=max(smoothstep(.17,.11,length(body*vec2(1.0,.9)+vec2(0.0,.50))),smoothstep(.25,.15,length(body*vec2(1.0,.42)))) * step(walk,1.0);
 sum*=1.0-.92*person;
 // The neon tube under the ceiling, bent by the glass.
 float bow=at.y+.80-.13*at.x*at.x;
 sum+=vec3(.75,.88,1.0)*exp(-bow*bow*900.0)*smoothstep(.95,.55,abs(at.x+.12))*(.92+.08*sin(clock*43.0))*.9;
 return sum;
}
varying flat vec4 tone;
void vertex(){ tone=COLOR; }
void fragment(){
 vec2 p=UV*2.0-1.0;
 vec2 q=p*(1.0+bend*p.yx*p.yx);
 vec2 at=q*.5+.5;
 float d=.0012*dot(p,p);
 vec3 c=vec3(texture(TEXTURE,at+vec2(d,0)).r,texture(TEXTURE,at).g,texture(TEXTURE,at-vec2(d,0)).b);
 vec3 flat_one=c;
 // Beam lines, a darker rim and a soft shine from the room.
 c=c*1.16;
 c*=.94+.06*sin(at.y*548.0*PI);
 c*=1.0-.34*smoothstep(.7,1.6,dot(p,p));
 c+=vec3(.55,.60,.75)*.055*smoothstep(.62,.0,length((p-vec2(-.25,-.78))*vec2(.8,2.1)));
 // Glass shows more of the room toward its edge, and where the picture is dark.
 float slant=.42+.58*smoothstep(.15,1.7,dot(p,p));
 float calm=1.0-.65*smoothstep(.10,.75,dot(c,vec3(.3,.6,.1)));
 c+=arcade(p)*.46*room*slant*calm;
 // A broad glare across the shoulder, and the bezel's shadow along the top.
 c+=vec3(.80,.88,1.0)*.085*room*(smoothstep(.30,.24,abs(p.x*.78+p.y*.55-.62+eye*.9))+.6*smoothstep(.07,.04,abs(p.x*.78+p.y*.55-.18+eye*.9)))*smoothstep(1.0,-.2,p.y+.15);
 c*=1.0-.30*room*smoothstep(-.90,-1.02,p.y);
 c=mix(flat_one,c,real);
 vec2 edge=smoothstep(vec2(1.0),vec2(.985),abs(q));
 COLOR=vec4(c*edge.x*edge.y,1.0)*tone;
}

shader_type canvas_item;
// The picture tube: everything on it bends with the glass.
uniform float bend=.075;
uniform float real=1.0; // 0: only the picture, 1: seen on the tube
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
 c=mix(flat_one,c,real);
 vec2 edge=smoothstep(vec2(1.0),vec2(.985),abs(q));
 COLOR=vec4(c*edge.x*edge.y,1.0)*tone;
}

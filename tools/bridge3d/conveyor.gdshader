shader_type spatial;
render_mode unshaded;
uniform float clock;
varying vec2 local;
void vertex() {
 local=VERTEX.xz;
}
void fragment() {
 float across=abs(local.x);
 float t=fract((local.y-clock*2.6)*.75);
 float aa=clamp(fwidth(local.y)*.75,.005,.5);
 float rib=smoothstep(.0,aa+.035,t)*(1.-smoothstep(.95-aa,1.,t));
 vec3 paint=mix(vec3(.26,.28,.33),vec3(.44,.44,.49),rib);
 vec3 lamp=local.x<0.?vec3(.24,.88,1.):vec3(1.,.62,.14);
 float inset=abs(across-10.30);
 float tread=fract((local.y-clock*2.6+inset*.6)*.25);
 float arrow=1.-smoothstep(.024,.038+aa*.24,abs(tread-.5));
 paint+=lamp*arrow*.24*(1.-smoothstep(1.9,2.35,inset));
 if(abs(across-10.32)<.045) paint*=.46;
 if(inset>2.65) paint=lamp*(.55+.38*step(.81,tread));
 ALBEDO=paint;
}

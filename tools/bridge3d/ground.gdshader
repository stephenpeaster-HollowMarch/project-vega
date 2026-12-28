shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec2 left_boot;
uniform vec2 right_boot;
uniform vec2 torso;
uniform vec2 muzzle;
varying vec2 deck;

float capsule(vec2 p, vec2 a, vec2 b, float radius) {
 vec2 axis=b-a;
 float t=clamp(dot(p-a,axis)/max(.0001,dot(axis,axis)),0.,1.);
 return length(p-a-axis*t)-radius;
}

void vertex(){
 deck=VERTEX.xz;
}

void fragment(){
 // One translucent plane keeps the overlapping silhouettes a single shade.
 vec2 hip=torso*.52;
 float d=min(capsule(deck,left_boot,hip,.125),capsule(deck,right_boot,hip,.125));
 d=min(d,capsule(deck,hip,torso,.265));
 d=min(d,length(deck-torso*1.21)-.245);
 d=min(d,capsule(deck,torso,muzzle,.135));
 float contact=min(length(deck-left_boot),length(deck-right_boot));
 ALBEDO=vec3(.055,.076,.16);
 ALPHA=max(.48*(1.-smoothstep(-.04,.10,d)),.81*(1.-smoothstep(.03,.34,contact)));
}

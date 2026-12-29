shader_type canvas_item;
// The screen, boiled down to soft patches of light.
void fragment(){
 vec3 c=vec3(0.0);
 for(int x=0;x<6;x++) for(int y=0;y<6;y++) c+=texture(TEXTURE,UV+(vec2(float(x),float(y))-2.5)*vec2(.021,.016)).rgb;
 COLOR=vec4(c/36.0,1.0);
}

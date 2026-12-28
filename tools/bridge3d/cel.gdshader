shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 tint;
void vertex(){
 float key=dot(normalize(MODEL_NORMAL_MATRIX*NORMAL),normalize(vec3(-0.48,0.7,0.42)));
 vec3 tone=key<0.15?vec3(0.64,0.59,0.72):key<0.56?vec3(0.87,0.83,0.87):vec3(1.08,1.01,0.95);
 tint=COLOR.rgb*tone;
 if(OUTPUT_IS_SRGB) tint=pow(max(tint,vec3(0.0)),vec3(0.454545));
}
void fragment(){ ALBEDO=tint; }

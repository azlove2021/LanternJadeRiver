shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 stain : source_color=vec4(.57,.36,.20,1.);
void fragment(){
 float streak=sin(UV.y*26.+sin(UV.x*5.4)*1.49);
 vec3 col=stain.rgb*(.96+.065*streak);
 float edge=min(min(UV.x,UV.y),min(1.-UV.x,1.-UV.y));
 col=mix(col,vec3(.24,.07,.04),.41*(1.-smoothstep(.01,.055,edge)));
 ALBEDO=mix(col,vec3(.98,.69,.37),.42*(1.-smoothstep(.009,.053,abs(UV.y-.117))));
}

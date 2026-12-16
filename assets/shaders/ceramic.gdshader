shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 dye:source_color;
uniform float gilded=0.;
uniform float dusk=0.;
varying vec3 direction;
varying vec3 pos;
void vertex(){direction=normalize(MODEL_NORMAL_MATRIX*NORMAL);pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 n=normalize(direction);
 vec3 col=dye.rgb;
 float lt=dot(n,normalize(vec3(-.47,.88,-.38)));
 float panel=.74+.105*smoothstep(-.10,.23,lt)+.22*smoothstep(.34,.54,lt)+.06*max(lt,0.);
 float grain=.5+.5*sin((pos.x+pos.z*.67)*4.6+sin((pos.x-pos.z)*6.));
 panel+=.034*grain;
 col*=panel;
 col=mix(col,col*vec3(.68,.89,1.04),dusk*.5);
 float glint=.58+.42*sin(dot(pos,vec3(6.01,4.08,8.4))+sin(pos.x*9.2)*.28);
 col=mix(col,vec3(1.,.93,.705),gilded*max(0.,lt)*pow(glint,6.)*.39);
 ALBEDO=col;
}

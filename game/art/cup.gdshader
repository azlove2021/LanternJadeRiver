shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://art/sealmotif.gdshaderinc"
uniform vec4 tint : source_color=vec4(.88,.19,.16,1.);
uniform vec4 ink : source_color=vec4(.19,.061,.09,1.);
uniform float seal=1.;
uniform float settled=0.;
uniform float phase=0.;
uniform float radius=.48;
varying vec2 face;
void vertex(){
 face=(VIEW_MATRIX*(MODEL_MATRIX*vec4(VERTEX,0.))).xy/max(.001,radius);
}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float r=length(p);
 if(r>1.)discard;
 // Inset ceramic well, pulled thread and an enamel emblem containing a wick.
 float a=atan(p.y,p.x+.00001);
 float shining=.5+.5*sin(TIME*1.75+phase);
 vec3 velvet=mix(vec3(.062,.074,.127),ink.rgb,.68)*(.56+.33*smoothstep(-.49,.83,face.y));
 velvet=mix(velvet,tint.rgb,(1.-smoothstep(.56,.95,r))*(.24+.05*shining));
 vec3 lit=mix(tint.rgb*vec3(.86,.68,.35),vec3(1.,.8,.33),.52+.48*(1.-smoothstep(.10,1.,r)));
 vec3 col=mix(velvet,lit,settled);
 float track=(1.-smoothstep(.014,.062,abs(r-.873)));
 float gleam=.55+.45*cos(a*2.+phase+TIME*.81);
 float rim=(1.-smoothstep(.05,.15,abs(r-.975)));
 col=mix(col,vec3(.984,.755,.347),track*(.54+gleam*.33)+rim*.33);
 vec2 q=face/.50;
 vec3 sigil=mix(vec3(1.,.895,.61)+vec3(.0,.07,.15)*shining,vec3(1.,1.,.945),settled);
 col=true_seal(col,q,seal,mix(ink.rgb*.50,ink.rgb*.69,settled),sigil,.89);
 ALBEDO=col;
}

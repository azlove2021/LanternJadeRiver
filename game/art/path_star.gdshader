shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://art/sealmotif.gdshaderinc"
// Transparent stone inlay. Never a collision surface: the crossing radius
// equals the dotted perimeter. A filled ring means this star is stamped.
uniform vec4 tint : source_color=vec4(.88,.19,.16,1.);
uniform vec4 ink : source_color=vec4(.19,.061,.09,1.);
uniform float seal=1.;
uniform float caught=0.;
uniform float radius=.46;
varying vec2 face;
void vertex() {
 face=(VIEW_MATRIX*(MODEL_MATRIX*vec4(VERTEX,0.))).xy/max(.001,radius);
}
void fragment() {
 vec2 q=2.*(UV-.5);
 float r=length(q);
 if(r>1.)discard;
 float a=atan(q.y,q.x+.000001);
 vec3 gold=vec3(1.,.72,.28);
 vec3 deep=vec3(.026,.072,.094);
 vec3 enamel=mix(ink.rgb,tint.rgb,.57+.16*cos(a));
 vec3 col=mix(deep*.61,enamel,1.-smoothstep(.40,1.,r));
 float mark=(1.-smoothstep(.82,.90,r))*.55;
 float dashed=step(.14,cos(a*12.));
 float rim=(1.-smoothstep(.013,.069,abs(r-.89)))*mix(dashed,1.,caught);
 col=mix(col,mix(tint.rgb+vec3(.19),gold,caught),rim);
 float star=pow(abs(q.x),.54)+pow(abs(q.y),.54);
 float inner=1.-smoothstep(.98,1.08,star);
 float trim=1.-smoothstep(1.07,1.19,star);
 col=mix(col,deep,trim);
 col=mix(col,mix(tint.rgb+vec3(.12,.12,.07),gold,caught),inner);
 vec2 center=face/.29;
 if(seal>.5 && seal<4.5){
  col=true_seal(col,center,seal,deep,vec3(1.,.974,.86),1.2);
 } else {
  float d=length(center);
  col=mix(col,deep,1.-smoothstep(.77,1.,d));
  col=mix(col,seal>4.5?vec3(.99):vec3(.12,.65,1.),1.-smoothstep(.54,.72,d));
 }
 float alpha=clamp(.09+rim+mark+trim,0.,1.);
 ALBEDO=col;
 ALPHA=mix(alpha,alpha*.44,caught);
}


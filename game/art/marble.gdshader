shader_type spatial;
render_mode unshaded,cull_back;
#include "res://art/sealmotif.gdshaderinc"
uniform vec4 tint : source_color=vec4(.05,.50,.84,1.);
uniform vec4 dark : source_color=vec4(.015,.12,.18,1.);
uniform vec4 inclusion : source_color=vec4(.78,.93,.81,1.);
uniform sampler2D surround : source_color, filter_linear_mipmap, repeat_enable;
#include "res://art/riverwear.gdshaderinc"
uniform float skin=0.;
uniform float white_vein=0.;
uniform float warm=.20;
uniform float seal=0.;
uniform float pulse=0.;
varying vec3 pearl;
void vertex(){pearl=normalize(VERTEX);}
float mark(vec2 p,vec2 at,vec2 s){return 1.-smoothstep(.71,1.07,length((p-at)/s));}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec2 face=n.xy;
 float r=length(face);
 vec3 p=normalize(pearl);
 float front=clamp(n.z,0.,1.);
 vec3 base=tint.rgb;
 vec3 ink=dark.rgb;
 vec3 crystal=mix(base,inclusion.rgb,.68);
 float up=smoothstep(-.89,.84,n.y);
 // Cel-glass: thick varnish, coloured internal ribbon and a clean contact edge.
 vec3 body=mix(ink*.74,base*1.095,.11+front*.46+up*.51);
 float wave=p.y+.34*sin(p.x*2.9+p.z*1.72)-p.z*.56;
 float swirl=smoothstep(-.19,-.11,wave)*(1.-smoothstep(.135,.23,wave));
 float stripe=(1.-smoothstep(.019,.077,abs(wave-.31)));
 float depth=smoothstep(.18,.91,front);
 body=mix(body,ink*.73,.28*(1.-smoothstep(-.31,-.21,face.y+face.x*.22)));
 body=mix(body,crystal,depth*(swirl*(.57+white_vein*.23)+stripe*.49));
 // The same skyline is refracted by the marble on every board.
 vec3 reflection=texture(surround,vec2(.5,.42)+vec2(.434,-.31)*face+.037*p.xy).rgb;
 body=mix(body,reflection,(.068+.15*smoothstep(.54,.82,r))*(1.-smoothstep(.86,.95,r)));
 vec2 below=face-vec2(.13,-.115);
 float rim=1.-smoothstep(.033,.128,abs(length(below)-.68));
 float under=rim*(1.-smoothstep(-.66,-.09,n.y));
 float glow=max(0.,dot(n,normalize(vec3(.30,-.76,.57))));
 body=mix(body,crystal,min(1.,pow(glow,7.)*.62+under*.65));
 float edge=clamp(fwidth(face.x)*.57,.003,.115);
 if(skin>.5 && seal<.5){
  body=river_art(face,body,skin,edge);
 }
 vec2 s=vec2((n.x+n.y)*.7071,(n.y-n.x)*.7071);
 float flash=mark(s,vec2(.114,.699),vec2(.228,.12))+mark(s,vec2(-.21,.739),vec2(.065,.067));
 body=mix(body,vec3(.98,1.,.95),clamp(flash+mark(face,vec2(.566,-.511),vec2(.112,.065))*.84,0.,1.));
 float tracer=(1.-smoothstep(.012,.059,abs(r-.826)))*smoothstep(.06,.39,n.y);
 body=mix(body,inclusion.rgb,tracer*.68);
 body=mix(body,ink*.39,smoothstep(.84,.955,r));
 body+=pulse*vec3(.45,.33,.17)*(1.-smoothstep(.04,.157,abs(r-.773)));
 // Inlaid white enamel, outlined on both light and dark boards.
 if(seal>.5 && seal<4.5){
  vec2 q=(face+vec2(0.,.024))/.54;
  body=true_seal(body,q,seal,ink*.45,vec3(1.,.99,.848),1.10);
 }
 ALBEDO=clamp(body,vec3(0.),vec3(1.));
}

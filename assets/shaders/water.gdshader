shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float centre=0.;
uniform float breadth=1.;
uniform float festival=0.;
varying vec2 wet;
void vertex(){wet=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;wet.x=(wet.x-centre)/breadth;}
float foam(vec2 p,vec2 at,float rate) {
 float ph=fract(.32*TIME+rate);
 float dist=length((p-at)*vec2(1.,1.54))-.24*ph;
 return .71*(1.-smoothstep(.003,.022,abs(dist)))*sin(ph*3.14159);
}
void fragment(){
 float flow=sin(wet.y*16.+TIME*1.48+sin(wet.x*7.+TIME*.54)*.47);
 float ripples=flow*.48+sin(wet.y*13.-TIME*1.46+sin(wet.x*17.)*.53)*.52;
 float edge=abs(wet.x);
 float wave=sin(wet.y*6.65+TIME*.46)*.014+.5;
 float bank=smoothstep(wave-.218,wave,edge)*.62;
 float sparkle=smoothstep(.73,.974,ripples);
 float hair=smoothstep(.79,.98,sin(wet.y*32.09+TIME*1.82+sin(wet.x*12.)*.66));
 float thread=hair*smoothstep(.28,.94,ripples);
 float sheen=foam(wet,vec2(-.17,-2.71),.12)+foam(wet,vec2(.04,.72),.54)+foam(wet,vec2(.13,1.52),.07);
 vec3 water=mix(vec3(.061,.287,.401),vec3(.21,.79,.78),clamp(.604+.203*ripples+.091*sin(wet.y*4.33),0.,1.));
 water=mix(water,water*vec3(.741,.716,.949),festival);
 float bank_shine=(1.-smoothstep(.015,.033,abs(edge-wave+.023)))*.23;
 vec3 col=mix(water,vec3(.03,.164,.25),bank);
 vec3 highlight=mix(vec3(.898,.996,.92),vec3(1.,.83,.607),festival);
 ALBEDO=mix(col,highlight,clamp(sparkle*.366+thread*.465+sheen+bank_shine,0.,1.));
}

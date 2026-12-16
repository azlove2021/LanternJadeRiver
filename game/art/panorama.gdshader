shader_type canvas_item;
render_mode unshaded;
uniform float chapter=0.;
uniform float focus=0.;
// Retain the painted edges of the painted panorama on a foldable; use the
// sky and the foreground water rather than cropping either character.
// Foldables alternate between the wide village and a mounted silk scroll.
// The brocade is part of the frame, not a scene crop or camera zoom.
float trim_line(float d, float radius, float aa){
 return 1.-smoothstep(radius-aa,radius+aa,abs(d));
}
vec3 mount(vec2 uv, float hem, float aspect, float px, float attention, float room){
 vec2 p=vec2(uv.x*aspect,uv.y);
 float curve=min(uv.y,1.-uv.y);
 float d=hem-curve;
 vec3 silk=vec3(.043,.264,.277);
 if(room>.5)silk=vec3(.039,.206,.264);
 if(room>1.5)silk=vec3(.353,.107,.155);
 if(room>2.5)silk=vec3(.054,.151,.253);
 vec3 gilt=vec3(1.,.782,.423);
 vec3 dark=vec3(.044,.084,.131);
 vec3 bright=vec3(.974,.884,.669);
 float tangent=(uv.x-.5)*aspect;
 float outer=(.5-abs(uv.x-.5))*aspect;
 float rim=.4+.6*pow(max(0.,1.-abs(tangent)),2.);
 vec3 col=mix(silk*.59,silk*1.19,.53+.23*sin(p.x*7.+p.y*.81)+.24*sin(p.x*14.+p.y*1.74));
 col*=.80+.20*rim;
 vec2 cloth=vec2(tangent,curve)*vec2(12.,14.8);
 float noise=sin(uv.y*1126.)*sin(p.x*696.);
 col+=vec3(.0034,.013,.009)*noise;
 vec2 gram=fract(cloth)-.5;
 vec2 gram2=fract(cloth+.5)-.5;
 float arcs=min(abs(length(gram)-.483),abs(length(gram2)-.483));
 float petals=trim_line(arcs,.010,px*10.);
 float dots=trim_line(min(length(gram),length(gram2))-.054,.018,px*10.);
 col=mix(col,gilt,petals*.058+dots*.073);
 col*=.76+.24*smoothstep(.00,.038,d);
 float band=smoothstep(.012,.014,d)*(1.-smoothstep(.024,.026,d));
 float inner=trim_line(d-.012,.001,px)+trim_line(d-.026,.00065,px);
 float thread=trim_line(d-.002,.0016,px);
 col=mix(col,dark,band*.42);
 col=mix(col,gilt,clamp(.58*inner+.94*thread,.0,1.)*rim);
 float dash=1.-smoothstep(.261,.36,abs(fract(tangent*28.)-.5));
 col=mix(col,bright,dash*trim_line(d-.019,.00075,px)*.57);
 // A woven diamond and two short silk lozenges in the centre of each hem.
 float knot=(abs(tangent)+abs(d-.019))*.707;
 col=mix(col,dark,1.-smoothstep(.011,.0125,knot));
 col=mix(col,gilt,trim_line(knot-.009,.0016,px)*.88);
 col=mix(col,bright,1.-smoothstep(.003,.0045,knot));
 // Corner key pattern on the two woven headers.
 vec2 r=vec2(outer,d);
 float box=max(abs(r.x-.029),abs(r.y-.055));
 float trim_corner=trim_line(box-.015,.00105,px);
 trim_corner+=trim_line(max(abs(r.x-.032),abs(r.y-.052))-.007,.0012,px);
 float line=trim_line(r.y-.040,.00084,px)*(1.-smoothstep(.053,.096,outer))*step(.031,outer);
 line+=trim_line(r.x-.014,.00084,px)*(1.-smoothstep(.051,.096,r.y))*step(.052,r.y);
 col=mix(col,gilt,clamp(trim_corner+line,0.,1.)*.55);
 col*=.78+.22*smoothstep(.0,.046,curve);
 return col*(1.-.18*attention);
}
void fragment(){
 vec2 screen=SCREEN_PIXEL_SIZE;
 float frame_aspect=screen.y/screen.x;
 float art_aspect=TEXTURE_PIXEL_SIZE.y/TEXTURE_PIXEL_SIZE.x;
 float squeeze=clamp(art_aspect/frame_aspect-1.,0.,1.15);
 float k=.001+2.11*squeeze;
 vec2 at=UV;
 float hem=clamp(.155+.135*(1.-frame_aspect),.143,.243);
 float square=1.-step(1.30,frame_aspect);
 float ya=.5+.5*atan((UV.y*2.-1.)*k)/atan(k);
 float edge_curve=clamp((UV.y-hem)/(1.-2.*hem),.0,1.);
 float lens=clamp(.925-.79*(frame_aspect-1.),.53,1.2);
 float inside=.5+.5*atan((edge_curve*2.-1.)*lens)/atan(lens);
 at.y=mix(ya,inside,square);
 // Each vignette's face lives just clear of the raised rail.
 float left=0.;
 float right=0.;
 float tight=1.-smoothstep(1.34,2.12,frame_aspect);
 if(chapter<.5)left=.032*tight;
 else if(chapter<1.5){left=.055*tight;right=.082*tight;}
 else if(chapter<2.5){left=.007*tight;right=.006*tight;}
 else {left=.024*tight;right=.059+.038*tight;}
 at.x+=left*(1.-smoothstep(.19,.36,UV.x))-right*smoothstep(.64,.79,UV.x);
 if(square>.5){
  float optic=clamp(.181-.445*(frame_aspect-1.),.045,.232);
  at.x+=optic*((.12-UV.x)*(1.-smoothstep(.16,.343,UV.x))+(.88-UV.x)*smoothstep(.657,.84,UV.x));
 }
 float t=TIME*.72;
 float water=smoothstep(.68,.73,at.y)*(1.-smoothstep(.77,.935,at.y));
 float phase=at.y*116.+sin(at.x*35.+t)*1.61;
 at.x+=water*(sin(phase+t*1.19)+sin(t*1.61+phase*.69))*.00053;
 at.y+=water*(sin(phase+t*.88+at.x*19.)*.00091);
 vec3 col=texture(TEXTURE,at).rgb;
 float grad=smoothstep(.74,1.,length(vec2(UV.x-.5,UV.y-.5)*1.56));
 float shadow=.34*(1.-smoothstep(.025,.188,UV.y))+.14*smoothstep(.877,.993,UV.y);
 // Keep the painted characters, but move the contrast onto the active board.
 float attention=smoothstep(.0,1.,focus);
 float luma=dot(col,vec3(.25,.65,.1));
 col=mix(col,vec3(luma),.047+.134*attention);
 float glaze=grad*.13+shadow+.071+attention*.17;
 col=mix(col,vec3(.032,.12,.16),glaze);
 float trim=min(UV.y,1.-UV.y);
 if(square>.0 && trim<hem+.008){
  vec3 fabric=mount(UV,hem,frame_aspect,screen.y,attention,chapter);
  col=mix(col,fabric,square*(1.-smoothstep(hem-screen.y,hem+screen.y,trim)));
 }
 COLOR=vec4(col,1.);
}

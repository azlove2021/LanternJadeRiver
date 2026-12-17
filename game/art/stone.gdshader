shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D limestone : source_color,filter_linear_mipmap;
uniform vec3 opening=vec3(0.,0.,-1.);
uniform vec3 opening2=vec3(0.,0.,-1.);
uniform vec3 opening3=vec3(0.,0.,-1.);
uniform vec3 pillar0=vec3(0.,0.,-1.);
uniform vec3 pillar1=vec3(0.,0.,-1.);
uniform vec3 pillar2=vec3(0.,0.,-1.);
uniform vec3 pillar3=vec3(0.,0.,-1.);
uniform vec3 pillar4=vec3(0.,0.,-1.);
uniform float scene_style=0.;
uniform bool encore=false;
uniform bool moon_table=false;
uniform vec3 moon_r=vec3(.5,1.05,1.72);
uniform vec4 dye : source_color = vec4(.87,.90,.86,1.);
varying vec2 ground;
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float shade(vec3 c){
 if(c.z<.01)return 0.;
 vec2 p=ground-c.xy;
 float r=length(p-vec2(.055,.119));
 float s=clamp((r-c.z*.72)*5.+.25,0.,1.);
 float cast=1.-smoothstep(c.z*.56,c.z+.079,length(p-vec2(.094,.177)));
 return (1.-s)*.225+cast*.135;
}
float fine(float x,float w){float aa=clamp(fwidth(x)*.56,.004,.034);return 1.-smoothstep(w-aa,w+aa,abs(x));}
float square(float x){return x*x;}
float shine(vec2 p){return exp(-dot(p,p));}
// Tiny coloured enamels confined to the four corners. Screen-space alpha
// filtering keeps a thin metal engraving crisp without rails across play.
float dash(vec2 p,vec2 a,vec2 b,float ra,float rb){
 vec2 v=b-a;
 float t=clamp(dot(v,p-a)/dot(v,v),.0,1.);
 return length(p-a-v*t)-mix(ra,rb,t);
}
float lane(float d,float aa){return 1.-smoothstep(-aa,aa,d);}
float crest(vec2 v,float aa, float half_board){
 // Lower lanterns move a forearm inwards to leave the blue starting point clear.
 float inset=(scene_style>2.5 && half_board>0.)?1.16:.0;
 vec2 p=vec2(v.x-.868-inset,half_board*(v.y-.652));
 vec2 m=vec2(abs(p.x),p.y);
 float mark=0.;
 if(scene_style<.5){
  // Swallow with a forked tail, flying into spring.
  vec2 bird=vec2(p.x*.965+p.y*.26,p.y*.965-p.x*.26);
  float wing=dash(bird,vec2(-.056,.017),vec2(-.219,.219),.083,.063);
  wing=min(wing,dash(bird,vec2(-.21,.223),vec2(-.426,.30),.067,.005));
  float belly=dash(bird,vec2(-.246,-.038),vec2(.129,.025),.036,.103);
  float bill=dash(bird,vec2(.171,.039),vec2(.35,.022),.072,.007);
  float fork=dash(bird,vec2(-.168,-.022),vec2(-.499,.011),.037,.003);
  fork=min(fork,dash(bird,vec2(-.181,-.031),vec2(-.488,-.176),.036,.007));
  float down=dash(bird,vec2(.02,-.025),vec2(-.113,-.198),.073,.046);
  down=min(down,dash(bird,vec2(-.113,-.197),vec2(-.28,-.261),.043,.006));
  float bird_mask=min(min(wing,min(belly,bill)),min(fork,down));
  mark=lane(bird_mask,aa);
  float sweep=dash(p,vec2(.025,-.325),vec2(.576,-.215),.009,.024);
  sweep=min(sweep,dash(p,vec2(.56,-.22),vec2(.841,-.31),.023,.002));
  mark=max(mark,lane(sweep,aa)*.82);
 }else if(scene_style<1.5){
  // Rain on a lotus pond, a teardrop touching three ripples.
  float drop=min(length(p-vec2(0.,.066))-.105,dash(p,vec2(0.,.074),vec2(.0,.331),.103,.005));
  float water=abs(length((p+vec2(0.,.15))*vec2(.68,2.06))-.174)-.023;
  water=min(water,abs(length((p+vec2(0.,.156))*vec2(.62,1.77))-.288)-.014);
  float dew=dash(p,vec2(.347,.213),vec2(.25,.016),.018,.036);
  dew=min(dew,dash(p,vec2(.595,.132),vec2(.483,-.077),.014,.025));
  mark=max(lane(min(drop,dew),aa),lane(water,aa)*.84);
 }else if(scene_style<2.5){
  // Silver moon behind one low cloud and little stars.
  float moon=abs(length(p-vec2(-.067,.081))-.178)-.028;
  float cloud=dash(p,vec2(-.417,-.128),vec2(.369,-.128),.017,.028);
  cloud=min(cloud,dash(p,vec2(-.22,-.229),vec2(.18,-.229),.033,.014));
  float star=(abs(p.x-.326)+abs(p.y-.154)*.663-.075)*.74;
  star=min(star,(abs(p.x-.563)+abs(p.y-.091)*.696-.048)*.71);
  mark=lane(min(min(moon,cloud),star),aa);
 }else{
  // An amber paper lantern with fine firework sparks and a tassel.
  float lantern=abs(length(vec2(p.x*.824,(p.y-.046)*1.1))-.195)-.025;
  lantern=min(lantern,abs(length(vec2(p.x*2.06,(p.y-.046)*1.08))-.191)-.016);
  float cap=dash(m,vec2(0.,.25),vec2(.129,.25),.026,.026);
  cap=min(cap,dash(m,vec2(0.,-.16),vec2(.129,-.16),.026,.026));
  float tassel=dash(p,vec2(0.,-.17),vec2(.014,-.34),.016,.036);
  float ember=dash(p,vec2(.376,.117),vec2(.519,.202),.027,.005);
  ember=min(ember,dash(p,vec2(.359,.006),vec2(.609,-.027),.023,.009));
  mark=lane(min(min(lantern,cap),min(ember,tassel)),aa);
 }
 return mark;
}
void fragment(){
 vec2 p=ground;
 if(length(p-opening.xy)<opening.z || length(p-opening2.xy)<opening2.z || length(p-opening3.xy)<opening3.z)discard;
 vec2 uv=clamp(p/vec2(9.66,7.23)+.5,0.,1.);
 vec2 corner=vec2(4.75,3.56)-abs(p);
 float edge=min(corner.x,corner.y);
 float line=fine(edge-.147,.013)+fine(edge-.218,.007);
 float cloud=0.;
 if(max(corner.x,corner.y)<1.74){
  // Compact meander with a scalloped fan. Leaves the centre clear for play.
  vec2 k=corner-vec2(.344);
  float key=fine(max(abs(k.x),abs(k.y))-.162,.015);
  key+=fine(max(abs(k.x-.033),abs(k.y-.033))-.065,.023);
  key+=fine(k.x-.158,.015)*step(.16,k.y)*step(k.y,.422);
  key+=fine(k.y-.158,.015)*step(.16,k.x)*step(k.x,.422);
  float z=length(corner-.154);
  float ang=atan(corner.y-.152,corner.x-.152);
  float lobes=.72+.166*pow(abs(sin(5.*ang)),1.5);
  float boundary=smoothstep(.065,.151,min(corner.x,corner.y)-.15);
  float scallops=(fine(z-lobes,.015)*.66+fine(z-lobes-.083,.009)*.51)*boundary;
  float spokes=(1.-smoothstep(.026,.062,abs(sin(5.*ang))))*step(.49,z)*step(z,.706);
  cloud=clamp(key+scallops+spokes*.46*boundary,0.,1.);
 }
 vec3 t=texture(limestone,uv).rgb;
 float light=dot(t,vec3(.33,.52,.15));
 vec3 beige=mix(vec3(.794,.648,.431),vec3(.998,.938,.776),clamp(light+.139,0.,1.));
 vec3 jade=mix(vec3(.206,.471,.517),vec3(.711,.883,.792),clamp(light+.126,0.,1.));
 vec3 dark=mix(vec3(.071,.178,.274),vec3(.28,.47,.57),clamp(light+.11,0.,1.));
 vec3 color=mix(beige,jade,step(.5,scene_style));
 color=mix(color,dark,step(1.5,scene_style));
 vec3 amber=mix(vec3(.21,.099,.229),vec3(.527,.29,.344),clamp(light+.071,0.,1.));
 color=mix(color,amber,step(2.5,scene_style));
 // Polished patch of window light: diffuse, fixed to the board and softly
 // occluded around the edges. No sharp line can be mistaken for a route.
 float centre=shine(p*vec2(.28,.35));
 float shine1=shine(vec2((p.x+p.y*.53+1.8)*.48,(p.y+.41)*.28));
 float shine2=shine(vec2((p.x+p.y*.55-2.2)*.55,(p.y+.36)*.26));
 float beam=.067*shine1+.036*shine2;
 float sheen=.0046*sin(p.x*.98+p.y*.61+TIME*.65);
 color*=.894+centre*.119+beam+sheen+.11*(light-.57);
 color+=vec3(.023,.027,.024)*centre;
 float band=atan(p.y,p.x+.00001);
 float dist=length(p);
 float petal=0.;
 float paint=0.;
 float relief=0.;
 // Four distinct engravings: blossom, rain ripples, moon, octagonal lantern.
 if(scene_style<.5){
  petal=abs(sin(2.5*(band+1.571)));
  float r=.422+petal*.569;
  paint=fine(dist-r,.019)+fine(dist-r+.097,.014)+fine(dist-.173,.019);
  paint+=fine(dist-.305,.014)+fine(dist-1.127,.008)+fine(dist-1.195,.018);
  relief=smoothstep(.26,.87,dist)*(1.-smoothstep(.01,.039,dist-r));
 }else if(scene_style<1.5){
  float rip=sin(p.x*3.31+sin(p.y*1.1))*.098;
  paint=fine(length(p*vec2(.67,1.08))+rip-.734,.015)+fine(length(p*vec2(.67,1.08))+rip-.806,.008);
  paint+=fine(length(p*vec2(.744,1.12))+rip-.462,.023)+fine(length((p-vec2(.03,-.123))*vec2(.88,1.12))-.201,.014);
  relief=shine(p*1.18);
 }else if(scene_style<2.5){
  float arc=max(dist-.978,.894-length(p-vec2(.37,-.264)));
  paint=fine(arc,.016)+fine(dist-1.142,.012)+fine(dist-1.208,.008);
  float star=length(p-vec2(.244,-.295))-.213;
  paint+=fine(star,.019);
  relief=(1.-smoothstep(-.02,.02,arc))*(.8+.18*sin(p.y*12.));
 }else{
  float oct=dist*cos(mod(band+.392699,.785398)-.392699);
  paint=fine(oct-1.13,.012)+fine(oct-1.055,.019)+fine(oct-.916,.013);
  petal=abs(cos(4.*band));
  paint+=fine(dist-.316-petal*.486,.016)+fine(dist-.247,.010);
  relief=petal*smoothstep(.10,.615,dist)*(1.-smoothstep(.893,.915,oct));
 }
 vec2 lattice=vec2(abs(p.x)*.923,abs(p.y)*1.455);
 float nose=length(fract(lattice)-.5);
 float brocade=fine(nose-.42,.011)*smoothstep(1.8,3.48,dist);
 vec3 gold=scene_style>1.5?vec3(.99,.846,.48):vec3(.552,.309,.126);
 float tall=pow(.5+.5*sin(band*12.),8.)*fine(dist-1.351,.021);
 color=mix(color,gold,clamp((paint*.254+brocade*.042+tall*.161+relief*.062)+cloud*(encore?.095:.70)+line*(encore?.40:.67),0.,.89));
 if(encore){
  vec3 trim=vec3(.058,.435,.366);
  vec3 shadow=vec3(.502,.205,.134);
  vec3 thread=vec3(.999,.811,.42);
  if(scene_style>.5){trim=vec3(.071,.342,.449);shadow=vec3(.024,.325,.317);}
  if(scene_style>1.5){trim=vec3(.131,.238,.418);shadow=vec3(.772,.929,1.);thread=vec3(.807,.925,.995);}
  if(scene_style>2.5){trim=vec3(.607,.138,.147);shadow=vec3(1.,.711,.29);thread=vec3(.996,.753,.305);}
  float aa=clamp(fwidth(p.x)*.66,.006,.045);
  float grain=sin((corner.x+corner.y)*57.)*.046;
  float band=1.-smoothstep(.137-aa,.137+aa,edge);
  color=mix(color,trim+grain,.834*band);
  float etch=fine(edge-.15,.018)+fine(edge-.205,.009);
  float stitch=1.-smoothstep(.224,.41,abs(fract((corner.x+corner.y)*2.3)-.5));
  etch+=fine(edge-.075,.012)*stitch;
  color=mix(color,thread,clamp(etch*.93,0.,1.));
  if(corner.x<2.78 && corner.y<1.62){
   float mark=crest(corner,aa,sign(ground.y));
   color=mix(color,shadow,mark*.497);
  }
 }
 if(moon_table){
  // Inlaid floating lotus. Every zone edge below uses the same three world
  // radii as the scorer. The petal engraving never changes the hit area.
  float sd=length(p);
  float angle=atan(p.y,p.x+.00001);
  float aa=clamp(fwidth(sd)*.62,.004,.04);
  vec3 moon_jade=vec3(.051,.301,.324);
  vec3 bluegreen=vec3(.108,.554,.532);
  vec3 core=vec3(.997,.628,.217);
  vec3 brass=vec3(.984,.805,.465);
  float pearl=1.-smoothstep(0.,.56,sd);
  float grain=.967+.033*cos(sd*68.+sin(angle*7.));
  float lotus=cos(angle*8.)*.5+.5;
  float flare=fine(sd-(1.31+lotus*.245),.014);
  float lines=fine(sd-1.607,.009)+fine(sd-.964,.008)+fine(sd-.85+lotus*.204,.014);
  vec3 enamel=mix(moon_jade,bluegreen,(.37+.22*lotus)*smoothstep(1.03,1.72,sd));
  enamel=mix(enamel,bluegreen,1.-smoothstep(moon_r.y-aa,moon_r.y+aa,sd));
  enamel=mix(enamel,core+vec3(.0,.193,.31)*pearl,1.-smoothstep(moon_r.x-aa,moon_r.x+aa,sd));
  enamel*=grain;
  enamel=mix(enamel,brass,(flare+lines)*.33);
  enamel=mix(enamel,vec3(.535,.305,.15),.32*fine(sd-.325-lotus*.101,.013));
  enamel=mix(enamel,vec3(1.,.987,.827),.91*(1.-smoothstep(.158,.18,abs(p.x)+abs(p.y)*.82)));
  float brim=fine(sd-moon_r.z,.026)+fine(sd-moon_r.y,.022)+fine(sd-moon_r.x,.022);
  float outline=fine(sd-1.796,.012);
  float ticks=fine(sd-1.88,.042)*pow(.5+.5*cos(angle*36.),17.);
  color=mix(color,enamel,1.-smoothstep(moon_r.z-aa,moon_r.z+aa,sd));
  color=mix(color,vec3(.088,.227,.224),clamp(outline*.8+ticks*.74,0.,1.));
  color=mix(color,brass,clamp(brim,0.,1.));
 }

 float shade_rails=.333*exp(-max(edge,0.)*6.1);
 float shadow=shade(pillar0)+shade(pillar1)+shade(pillar2)+shade(pillar3)+shade(pillar4)+shade(opening)*.5+shade(opening2)*.5+shade(opening3)*.5;
 color*=1.-min(.48,shadow+shade_rails);
 float glow=shine((abs(p)-vec2(4.416,3.36))*vec2(.83,.96));
 color=mix(color,vec3(1.,.72,.28),glow*(encore?.126:scene_style>1.5?.53:.17));
 ALBEDO=color;
}

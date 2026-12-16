// Five collectible river-jewels, applied below the common glass and specular rim.
// Unlike the cream seals in goal marbles, each design stays within the blue shell.
float soft_fill(float d, float aa){return 1.-smoothstep(-aa,aa,d);}
float thin_path(vec2 p,vec2 a,vec2 b,float ra,float rb){
 vec2 dir=b-a;
 float h=clamp(dot(p-a,dir)/dot(dir,dir),0.,1.);
 return length(p-a-dir*h)-mix(ra,rb,h);
}
float willow(vec2 p,vec2 a,vec2 b,float half_w){
 vec2 v=b-a;
 float s=length(v);
 vec2 y=v/s;
 float h=dot(p-a,y)/s;
 float h2=clamp(h,0.,1.);
 float width=4.*h2*(1.-h2)*half_w;
 return length(p-a-v*h2)-width;
}
vec3 river_art(vec2 p, vec3 base, float skin, float aa){
 float r=length(p);
 vec3 night=vec3(.015,.125,.275);
 vec3 ice=vec3(.772,.986,.96);
 vec3 gold=vec3(1.,.86,.44);
 float disk=soft_fill(r-.804,aa);
 vec3 paint=base;
 if(skin<1.5){
  // Wind over lotus. Three folded leaves on a wind-rippled pool.
  vec2 a=vec2(abs(p.x),p.y);
  paint=mix(base,vec3(.02,.33,.56),.54*disk);
  float back=willow(a,vec2(.02,-.29),vec2(.48,.345),.156);
  float lower=willow(a,vec2(.012,-.30),vec2(.684,-.028),.141);
  float front=willow(p,vec2(0.,-.295),vec2(0.,.558),.201);
  float all_leaf=min(min(back,lower),front);
  paint=mix(paint,night,soft_fill(all_leaf-.032,aa));
  paint=mix(paint,vec3(.086,.807,.68),soft_fill(back,aa));
  paint=mix(paint,night,soft_fill(lower-.022,aa));
  paint=mix(paint,vec3(.497,.995,.819),soft_fill(lower,aa));
  paint=mix(paint,night,soft_fill(front-.025,aa));
  paint=mix(paint,mix(vec3(.348,.921,.701),ice,smoothstep(-.04,.05,p.x)),soft_fill(front,aa));
  float stripe=willow(p,vec2(0.,-.355),vec2(0.,.429),.022);
  float arc=thin_path(a,vec2(.065,-.408),vec2(.43,-.335),.026,.007);
  paint=mix(paint,gold,soft_fill(min(stripe,arc),aa));
  paint=mix(paint,ice,soft_fill(length(p-vec2(.42,.459))-.052,aa));
 }else if(skin<2.5){
  // The full moon with reflected light on a lake, not the green crescent.
  float light=length(p-vec2(.087,.105));
  paint=mix(paint,night,disk*.76);
  paint=mix(paint,vec3(.09,.52,.84),.58*(1.-smoothstep(.25,.70,light)));
  float moon=max(light-.345,-.113-p.y);
  paint=mix(paint,mix(vec3(.607,.858,1.),ice,smoothstep(-.05,.19,p.y)),soft_fill(moon,aa));
  float w=thin_path(p,vec2(-.57,-.16),vec2(.61,-.16),.016,.025);
  w=min(w,thin_path(p,vec2(-.24,-.262),vec2(.426,-.262),.023,.046));
  w=min(w,thin_path(p,vec2(-.319,-.38),vec2(.25,-.38),.011,.031));
  w=min(w,thin_path(p,vec2(.061,-.49),vec2(.324,-.49),.019,.007));
  paint=mix(paint,ice,soft_fill(w,aa));
  float star=length(p-vec2(-.45,.15))-.045;
  star=min(star,length(p-vec2(.325,.512))-.028);
  paint=mix(paint,gold,soft_fill(star,aa));
 }else if(skin<3.5){
  // Dragon ribbon with a wave crest and two fine gold antlers.
  paint=mix(paint,vec3(.06,.161,.441),.53*disk);
  vec2 a=p-vec2(-.04,-.176);
  float angle=atan(a.y,a.x+.00001);
  if(angle<0.)angle+=6.283185;
  float turn=clamp((angle-1.18)/5.08,0.,1.);
  float spine_radius=.365+.052*turn;
  float thick=.116-.103*smoothstep(.46,1.,turn);
  vec2 spine=spine_radius*vec2(cos(turn*5.08+1.18),sin(turn*5.08+1.18));
  float ribbon=length(a-spine)-thick;
  float neck=thin_path(p,vec2(.081,.17),vec2(.373,.26),.095,.131);
  float snout=thin_path(p,vec2(.32,.26),vec2(.56,.16),.15,.074);
  float horns=thin_path(p,vec2(.293,.31),vec2(-.041,.561),.049,.01);
  horns=min(horns,thin_path(p,vec2(.309,.363),vec2(.213,.591),.047,.009));
  float jaw=willow(p,vec2(.35,.11),vec2(.557,.027),.034);
  float tip=willow(p,vec2(.275,-.396),vec2(.597,-.137),.061);
  float mane=willow(p,vec2(.106,.238),vec2(-.25,.39),.063);
  mane=min(mane,willow(p,vec2(.084,.179),vec2(-.431,.24),.072));
  mane=min(mane,willow(p,vec2(-.244,.098),vec2(-.532,.072),.053));
  float dragon=min(min(min(ribbon,neck),snout),min(min(horns,jaw),tip));
  paint=mix(paint,night,soft_fill(mane-.028,aa));
  paint=mix(paint,vec3(.986,.498,.121),soft_fill(mane,aa));
  paint=mix(paint,night,soft_fill(dragon-.032,aa));
  paint=mix(paint,mix(vec3(.972,.566,.129),vec3(1.,.96,.627),smoothstep(-.51,.30,p.y)),soft_fill(dragon,aa));
  float eye=length(p-vec2(.407,.29))-.047;
  paint=mix(paint,night,soft_fill(eye,aa));
  float shine=abs(length(a)-spine_radius)-.014;
  paint=mix(paint,ice,soft_fill(max(shine,max(a.x+.13,-a.y-.26)),aa));
  float pearl=length(p-vec2(-.017,-.139))-.103;
  paint=mix(paint,ice,soft_fill(pearl,aa));
 }else{
  // A koi swims up through two jade ripples. White head, orange back and
  // indigo eye; surface highlights stay outside the silhouette.
  paint=mix(paint,vec3(.019,.314,.597),.58*disk);
  vec2 q=vec2(.808*p.x+.589*p.y,-.589*p.x+.808*p.y);
  float fin=willow(q,vec2(.14,-.085),vec2(-.155,-.393),.086);
  float tail=min(willow(q,vec2(-.27,-.01),vec2(-.651,.303),.079),willow(q,vec2(-.285,-.01),vec2(-.571,-.342),.099));
  float belly=thin_path(q,vec2(-.344,-.02),vec2(.218,.055),.065,.237);
  float head=thin_path(q,vec2(.209,.055),vec2(.437,.012),.22,.146);
  float koi=min(head,belly);
  float fish=min(koi,min(fin,tail));
  vec3 vermilion=vec3(1.,.323,.083);
  paint=mix(paint,night,soft_fill(fish-.027,aa));
  paint=mix(paint,vec3(.991,.746,.283),soft_fill(min(fin,tail),aa));
  paint=mix(paint,vec3(.986,.95,.789),soft_fill(koi,aa));
  float marking=length(q-vec2(.194,.165))-.195;
  marking=min(marking,length(q-vec2(-.121,-.023))-.134);
  marking=min(marking,length(q-vec2(.537,.143))-.147);
  paint=mix(paint,vermilion,soft_fill(max(koi,marking),aa));
  paint=mix(paint,night,soft_fill(length(q-vec2(.427,-.006))-.047,aa));
  float rip=max(abs(length(p)-.602)-.011,max(p.y+.03,-p.x-.08));
  rip=min(rip,max(abs(length(p)-.559)-.018,max(-p.y+.008,p.x+.075)));
  paint=mix(paint,ice,soft_fill(rip,aa)*.88);
  paint=mix(paint,ice,soft_fill(length(p-vec2(.575,.395))-.044,aa));
 }
 // A shared crystal varnish gently rolls light across the enamel.
 float varnish=(1.-smoothstep(.015,.196,abs(p.y-.23+p.x*.31)))*.121;
 paint=mix(paint,vec3(.976,.991,.952),varnish*smoothstep(.13,.84,paint.b+paint.r));
 return paint;
}

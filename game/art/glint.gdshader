shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform vec4 tint : source_color=vec4(1.,.81,.37,1.);
uniform float age=0.;
uniform float style=0.;
uniform float pressure=1.;
void fragment(){
 vec2 p=(UV-.5)*2.;
 float d=length(p);
 float ang=atan(p.y,p.x+.00001);
 float fade=1.-smoothstep(.10,1.,age);
 float radius=.10+.71*(1.-(1.-age)*(1.-age));
 float width=.018+.019*fade;
 float inner=abs(d-radius);
 float l=(1.-smoothstep(.21*width,width+.016,inner))*.72;
 float blossom=.053;
 if(style>1.5){
  float spokes=pow(.50+.5*sin(5.*ang+age*1.42),2.);
  l*=.51;
  l+=.88*(1.-smoothstep(.011,.047,abs(d-radius*(.52+.39*spokes))));
 }else{
  float spokes=pow(.50+.5*sin(6.*ang+age*2.2),5.);
  l+=.68*spokes*(1.-smoothstep(.09,.193,abs(d-radius-.144)));
  l+=.34*(1.-smoothstep(.011,.046,abs(d-radius*.73)));
 }
 float wash=exp(-d*d*7.)*.31;
 ALBEDO=tint.rgb;
 ALPHA=clamp((l+wash)*fade*pressure*(1.-smoothstep(.86,1.,d)),.0,1.);
}

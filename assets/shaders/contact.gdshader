shader_type spatial;
render_mode unshaded,cull_disabled, depth_draw_never, blend_mix;
uniform float opacity=.46;
uniform vec4 ink : source_color=vec4(.045,.108,.08,1.);
void fragment() {
 vec2 p=(UV-.5)*2.;
 float radius=dot(p,p);
 float a=exp(-radius*4.7)*(1.-smoothstep(.39,1.,radius));
 ALBEDO=ink.rgb;
 ALPHA=a*opacity;
}

shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add;
uniform vec4 fire : source_color=vec4(.89,.50,.16,1.);
uniform float brightness=.27;
void fragment(){
 vec2 p=(UV-.5)*2.;
 float r=dot(p,p);
 float l=exp(-r*4.5)*(1.-smoothstep(.44,1.,r));
 ALBEDO=fire.rgb;
 ALPHA=l*brightness;
}

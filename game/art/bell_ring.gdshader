shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 tone : source_color=vec4(1.,.83,.48,1.);
uniform float pulse=.36;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 float gloss=.84+.16*sin(pos.x*14.+pos.y*11.+TIME*.81);
 ALBEDO=tone.rgb*gloss*(.59+pulse*.61);
}

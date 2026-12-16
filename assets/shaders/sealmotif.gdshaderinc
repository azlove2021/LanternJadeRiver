// These are shape IDs, not physical collision silhouettes. In both board and
// marble shaders p is camera-aligned, so the motif doesn't vanish on a roll.
float seal_sdf(vec2 p, float seal) {
 if (seal<1.5) {
  // Five petals of a vermilion plum seal.
  vec2 z=p;
  float flower=length(z-vec2(0.,.52))-.407;
  mat2 spin=mat2(vec2(.309017,.951057),vec2(-.951057,.309017));
  for(int j=0;j<4;j++){
   z=spin*z;
   flower=min(flower,length(z-vec2(0.,.52))-.407);
  }
  return min(length(p)-.43,flower);
 }
 if(seal<2.5) {
  // Tilted moon on the green one. The outer circle and the notch both have
  // solid outlines, unlike a pale line which can be lost in specular glints.
  return max(length(p-vec2(.06,.02))-.878,.77-length(p-vec2(.54,.368)));
 }
 if(seal<3.5)return length(p)-.65;
 return (abs(p.x)+abs(p.y)-1.015)*.707;
}
float seal_inner(vec2 p, float seal) {
 if(seal<1.5)return length(p)-.198;
 if(seal>3.5)return (abs(p.x)+abs(p.y)-.445)*.707;
 return 1.;
}
vec3 true_seal(vec3 surf, vec2 p, float seal, vec3 trim, vec3 paper, float div) {
 float d=seal_sdf(p,seal);
 float inner=seal_inner(p,seal);
 float aa=clamp(fwidth(p.x)+fwidth(p.y),.014,.64)*.29;
 float border=1.-smoothstep(.134*div-aa,.134*div+aa,d);
 float ink=(1.-smoothstep(-aa,aa,d))*smoothstep(-aa,aa,inner);
 return mix(mix(surf,trim,border),paper,ink);
}

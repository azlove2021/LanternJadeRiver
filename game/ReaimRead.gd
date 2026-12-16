extends RefCounted
## An optional, read-only "why did this line miss?" witness. It only describes
## the existing ghost result plus visible pieces. No solution search, target
## steering, extra physics ticks, score changes, or live state edits.
const P=preload("res://RiverPhysics.gd")
static func marker(kind:String,p:Vector2,q:Vector2,i:int,precise:bool) -> Dictionary:
 var copy={
  "water":["球路遇水，换个角度","会落水，横滑调角度"],
  "fast":["过槽太快，少拉一点","过槽太快，下滑减力"],
  "cup_short":["停在灯前，还差一点力","停在灯前，上滑加力"],
  "cup_wide":["从灯边擦过，偏了一点","从灯边擦过，横滑调角度"],
  "contact_short":["差一点碰珠，多拉一点","差一点碰珠，上滑加力"],
  "contact_wide":["会从珠边擦过","会擦过珠边，横滑调角度"],
  "stone":["球路先碰石墩","球路先碰石墩"],
  "plate_short":["停在钮前，多拉一点","停在钮前，上滑加力"],
  "plate_long":["滑过铜钮，少拉一点","滑过铜钮，下滑减力"],
  "plate_wide":["擦过铜钮，换个角度","擦过铜钮，横滑调角度"]
 }
 return {"kind":kind,"at":p,"other":q,"id":i,"text":copy[kind][int(precise)]}
# The gauge rounds to whole percentages. Do not ask for more power when
# the visible gauge is full, or less when the precision floor was reached.
static func advice(witness:Dictionary,power:float,precise:bool) -> String:
 if power>=.995 and witness.kind in ["cup_short","contact_short","plate_short"]:
  return "已满力，横滑调角度" if precise else "已满力，换个角度"
 if power<=.0051 and witness.kind in ["plate_long","fast"]:
  return "已是最轻，横滑调角度" if precise else "已是最轻，换个角度"
 return witness.text
static func describe(g,pred:Dictionary,precise:bool) -> Dictionary:
 if pred.is_empty() or g.in_motion or g.won:return {}
 if pred.get("splash",false):
  var water=pred.get("hazard",Vector2.ZERO)
  return marker("water",water,water,-1,precise)
 if pred.get("switch",false) or not pred.get("sunk",[]).is_empty():return {}
 var paths=pred.get("paths",[])
 if paths.size()!=g.p.size() or paths[0].size()<2:return {}
 # A rim skip indicates a reachable cup but the simulator rejected its speed.
 if pred.get("skip",false):
  var point=pred.get("fast_at",Vector2.ZERO)
  return marker("fast",point,point,int(pred.get("fast_id",-1)),precise)
 # The actual switch checks where a specific kind of bead STOPS, not
 # whether its route touches the disk. Do not prescribe an exact launch.
 if g.board.has("switch_pos") and not g.bridge_open:
  var spot=g.board.switch_pos
  var r=g.board.switch_r
  var kind=g.board.get("switch_kind","player")
  for i in g.p.size():
   if g.kinds[i]!=kind or g.sunk[i] or paths[i].size()!=2:continue
   var from=paths[i][0]
   var to=paths[i][-1]
   var route=to-from
   if route.length()<.36:continue
   var axis=route.normalized()
   var seek=spot-from
   if seek.dot(axis)<.42:continue
   var graze=absf(seek.cross(axis))
   var short=seek.dot(axis)-route.length()
   if short<-.10 and short>=-1.0 and graze<r*.72:
    return marker("plate_long",to,spot,i,precise)
   if short>.08 and short<r+.36 and graze<r*.57 and to.distance_to(spot)>r:
    return marker("plate_short",to,spot,i,precise)
   if short<-.10 and short>=-.75 and graze>r+.03 and graze<r+.25:
    return marker("plate_wide",from+axis*seek.dot(axis),spot,i,precise)
 var best=INF
 var result={}
 for i in range(1,g.p.size()):
  if g.sunk[i] or g.kinds[i]=="relay" or paths[i].size()<2:continue
  var path=paths[i]
  if path[-1].distance_to(path[0])<.09:continue
  for target in g.board.goals:
   if target.kind!=g.kinds[i]:continue
   var min_dist=INF
   var at=Vector2.ZERO
   var closest_leg=-1
   for j in range(1,path.size()):
    var q=Geometry2D.get_closest_point_to_segment(target.at,path[j-1],path[j])
    var d=q.distance_to(target.at)
    if d<min_dist:
     at=q
     min_dist=d
     closest_leg=j
   var cost=min_dist-target.r
   if cost<-.015 or cost>.48 or cost>=best or closest_leg<1:continue
   # Do not blame force if a bead was already moving notably sideways.
   var motion=(path[closest_leg]-path[closest_leg-1]).normalized()
   var toward=(target.at-at).normalized()
   if at.distance_to(path[-1])<.035 and motion.dot(toward)>.89:
    best=cost
    result=marker("cup_short",at,target.at,i,precise)
   elif at.distance_to(path[-1])>.17 and absf(motion.dot(toward))<.42:
    best=cost
    result=marker("cup_wide",at,target.at,i,precise)
 if not result.is_empty():return result
 if pred.get("hit_id",-2)<1:
  var first=pred.get("cue_block",{})
  if first.get("kind","")=="stone":
   return marker("stone",first.at,first.at,int(first.id),precise)
  # A wall bank might be the intended route, not a miss. Do not label it.
  if not first.is_empty():return {}
  var path=paths[0]
  if path.size()!=2:return {} 
  var from=path[0]
  var tip=path[1]
  if from.distance_to(tip)<.20:return {}
  var course=(tip-from).normalized()
  for i in range(1,g.p.size()):
   if g.sunk[i]:continue
   var q=g.p[i]
   var along=(q-from).dot(course)
   if along<.45:continue
   var lateral=absf((q-from).cross(course))
   var nearest=Geometry2D.get_closest_point_to_segment(q,from,tip)
   var gap=nearest.distance_to(q)-P.R*2.
   if gap<.001 or gap>.20 or gap>=best:continue
   if lateral<.12 and q.distance_to(tip)<.62 and course.dot((q-tip).normalized())>.91:
    best=gap
    result=marker("contact_short",tip,q,i,precise)
   elif lateral>P.R*2.+.015 and along+.11<from.distance_to(tip):
    best=gap
    result=marker("contact_wide",nearest,q,i,precise)
 return result

## A little balance mark for a manual re-aim. Use only what a real player could
## see in the existing preview: did a direct hit send the flower to one side of
## its own light? No alternative shots, target line, force or automatic action.
## Ignore cue banks, relays and blocked lanes; they may be a deliberate puzzle.
static func lean(g,pred:Dictionary) -> Dictionary:
 if pred.is_empty() or g.in_motion or g.won:return {}
 if pred.get("switch",false) or pred.get("skip",false):return {}
 if not pred.get("sunk",[]).is_empty():
  return {"balanced":true,"amount":0.} if not pred.get("splash",false) else {}
 var first=pred.get("cue_block",{})
 if first.get("kind","")!="hit":return {}
 var i=first.get("id",-1)
 if i<=0 or i>=g.p.size() or g.sunk[i]:return {}
 var away=0.
 if g.kinds[i]=="relay":
  # A grazing brush can precede the real hit. Only name a side if BOTH
  # avoiding the nick and reducing the observed miss require that side.
  # Suppress intentional relays, clean banks, pass-throughs or side ambiguity.
  var events=pred.get("contacts",[])
  if not pred.get("splash",false) or events.size()!=2 or events[0][0]!="hit" or events[1][0]!="hit":return {}
  var approach=events[0][1]*2.-g.p[i]-g.p[0]
  if approach.length()<P.R*2.:return {}
  var drift=approach.normalized().cross(g.p[i]-g.p[0])
  if absf(drift)<P.R*1.89:return {}
  away=-signf(drift)
  i=events[1][2]
  if i<=0 or i>=g.p.size() or g.sunk[i] or g.kinds[i]=="relay":return {}
 var name={"red":"朱梅","jade":"青月","gold":"金菱"}.get(g.kinds[i],"")
 if name.is_empty():return {}
 var target=g.p[i]
 var path=pred.paths[i]
 if path.size()<2 or path[0].distance_to(target)>.01:return {}
 var observed=path[1]-path[0]
 if observed.length()<.12:return {}
 for lamp in g.board.goals:
  if lamp.kind!=g.kinds[i]:continue
  var run=lamp.at-target
  if run.length()<1.4 or run.normalized().dot((target-g.p[0]).normalized())<.78:return {}
  var tilt=run.angle_to(observed)
  if away!=0. and signf(tilt)!=away:return {}
  if absf(tilt)>deg_to_rad(59.) or absf(tilt)<deg_to_rad(1.9):return {}
  # Only draw for an open lane; ignore banks, indirect cut-ins and blockages.
  for wall in g.reflections:
   if wall.at.distance_to(Geometry2D.get_closest_point_to_segment(wall.at,target,lamp.at))<wall.r+P.R+.02:return {}
  for k in range(1,g.p.size()):
   if i==k or g.sunk[k]:continue
   if g.p[k].distance_to(Geometry2D.get_closest_point_to_segment(g.p[k],target,lamp.at))<P.R*2.+.01:return {}
  for k in range(1,25):
   if g.shore(target.lerp(lamp.at,float(k)/25.)):return {}
  # The game maps horizontal screen deltas to the same signed rotation after
  # a draft starts. A rightward nudge offsets a positive outgoing deflection.
  var move="向右慢滑" if tilt>0. else "向左慢滑"
  var note="会落水" if pred.get("splash",false) else name+"偏了"
  return {"balanced":false,"amount":-tilt,"text":note+"，"+move,"bead":i}
 return {}

extends RefCounted
## Aiming uses the same fixed-step simulator as the shot, but not the same instance.
## Neither the suggestion nor the preview can mutate the live game/undo/awards.
const P=preload("res://RiverPhysics.gd")
# Optional, direction-only assistance for the new lanterns. Compute a tangent
# from current geometry, never adjust speed or move the ball after release.
static func night_axis(g,travel,pull):
 var at=g.p[0]
 var best=Vector2.ZERO
 var angle=deg_to_rad(4.5)
 if g.board.id==17 and g.board.has("bank_edge") and pull.length()>1.27:
  var destination=g.board.goals[0].at
  var bead=g.p[1]
  var point=bead-bead.direction_to(destination)*2.*P.R
  var edge=P.HALF.y-P.R
  var ray=at.direction_to(Vector2(point.x,edge+(edge-point.y)/.77))
  if absf(ray.angle_to(travel))<angle and not g.sunk[1]:return ray
 if (g.board.has("bank_at") or g.board.id==29) and pull.length()>1.08:
  for cup in g.board.goals:
   var i=g.kinds.find(cup.kind)
   if g.sunk[i]:continue
   for edge in [P.R-P.HALF.y,P.HALF.y-P.R]:
    if edge<0. and not g.board.has("bank_at"):continue
    if edge>0. and not g.board.has("bank_edge") and g.board.id!=29:continue
    var dest=Vector2(cup.at.x,edge+(edge-cup.at.y)/.77)
    var axis=g.p[i].direction_to(dest)
    var point=g.p[i]-axis*2.*P.R
    var ray=at.direction_to(point)
    var diff=absf(ray.angle_to(travel))
    if diff>=angle or axis.dot(ray)<.79:continue
    # Only a clear approach may be offered.
    var clear=true
    for st in g.board.bumpers:
     if st.at.distance_to(Geometry2D.get_closest_point_to_segment(st.at,at,point))<st.r+P.R:clear=false
    if clear:
     best=ray
     angle=diff
 if not best.is_zero_approx():return best
 # Relay / white switch. A nudge only if the incoming axis already runs
 # through a white ball and its next target, not for arbitrary cut shots.
 for i in range(1,g.p.size()):
  if g.kinds[i]!="relay":continue
  var bead=g.p[i]
  var dests=[]
  if not g.bridge_open and g.board.get("switch_kind","")=="relay":dests.append(g.board.switch_pos)
  for seal in g.board.get("runes",[]):
   if seal.who=="relay" and not g.has_star(seal.kind):dests.append(seal.at)
  for j in range(1,g.p.size()):
   if g.kinds[j]=="relay" or g.sunk[j]:continue
   for cup in g.board.goals:
    if g.kinds[j]!=cup.kind:continue
    var leg=g.p[j]-bead
    if leg.length()<.43 or absf(leg.normalized().angle_to(cup.at-g.p[j]))>.032:continue
    dests.append(g.p[j])
  for dest in dests:
   var march=bead.direction_to(dest)
   var ray=at.direction_to(bead-march*2.*P.R)
   var delta=absf(ray.angle_to(travel))
   if delta<angle and ray.dot(march)>.97:
    best=ray
    angle=delta
 return best
static func attract(g,pull,assist:bool):
 if not assist or pull.length()<=P.DEAD:return pull
 var travel=-pull.normalized()
 var at=g.p[0]
 var first=g.turn==0
 var target=Vector2.ZERO
 var cone=0.
 var best_diff=100.
 # First lesson is deliberately forgiving; later arcs reward the cut, not a centre hit.
 if g.board.id==0 and first:
  target=(g.p[1]-at).normalized()
  cone=8.
 elif g.board.has("switch_pos") and not g.bridge_open and g.board.get("switch_kind","player")=="player" and at.distance_to(g.board.switch_pos)>.2:
  var ray=(g.board.switch_pos-at).normalized()
  if absf(ray.angle_to(travel))<.099:
   target=ray
   cone=4.5
 if first and g.board.id in [2,5]:
  target=(g.p[1]-at).normalized()
  cone=2.2
 if first and g.board.id==6 and absf(Vector2.UP.angle_to(travel))<.08:
  target=Vector2.UP
  cone=2.9
 # Optional, direction-only bank guidance. Mirror the *contact point* across
 # the playable edge and compensate for the .77 wall-normal restitution in
 # RiverPhysics.banks(). No score, position, launch strength or post-shot nudge.
 var blend=1.
 if first and g.board.id==3 and pull.length()>1.15 and travel.x<0.:
  var bead=g.p[1]
  var contact=bead-(g.board.goals[0].at-bead).normalized()*2.*P.R
  var west=-P.HALF.x+P.R
  var reflected=Vector2(west-(contact.x-west)/.77,contact.y)
  var ray=(reflected-at).normalized()
  if absf(ray.angle_to(travel))<deg_to_rad(4.48):
   target=ray
   cone=2.80
   blend=smoothstep(1.15,1.405,pull.length())
 # In the moon encore the elbow is a *target ball* bank, not a cue bank.
 # Assist only when a clear, physically viable contact arc is already in hand.
 if g.board.id==10:
  if not g.sunk[3] and not g.p[1].is_equal_approx(at):
   var path=g.p[3]-g.p[1]
   var through=(g.p[1]-at).normalized()
   if path.length()>.84 and absf(path.angle_to(through))<.10 and absf(through.angle_to(travel))<.10 and g.p[2].distance_to(Geometry2D.get_closest_point_to_segment(g.p[2],g.p[1],g.p[3]))<.045:
    var contact=g.p[1]-path.normalized()*2.*P.R
    target=(contact-at).normalized()
    cone=3.15
  if not g.sunk[4] and pull.length()>1.04 and at.x < g.p[4].x and at.y>g.p[4].y:
   var north=-P.HALF.y+P.R
   var goal=g.board.goals[1].at
   var reflected=Vector2(goal.x,north-(goal.y-north)/.77)
   var line=(reflected-g.p[4]).normalized()
   var ray=(g.p[4]-line*2.*P.R-at).normalized()
   if absf(ray.angle_to(travel))<deg_to_rad(4.) and line.dot(ray)>.90:
    target=ray
    cone=2.5
    blend=smoothstep(1.04,1.27,pull.length())
 if g.board.id==11 and first:
  var line=(g.board.switch_pos-g.p[1]).normalized()
  var ray=(g.p[1]-line*2.*P.R-at).normalized()
  if absf(ray.angle_to(travel))<deg_to_rad(5.6):
   target=ray
   cone=3.5
 if g.board.id>=12 and not g.board.get("moon",false) and target==Vector2.ZERO:
  var near_line=night_axis(g,travel,pull)
  if not near_line.is_zero_approx():
   target=near_line
   cone=2.95
 if target==Vector2.ZERO:
  for i in range(1,g.p.size()):
   if g.sunk[i] or g.kinds[i]=="relay":continue
   var point=g.p[i]
   for cup in g.board.goals:
    if cup.kind!=g.kinds[i]:continue
    var line=(cup.at-point).normalized()
    var reach=point-line*2.*P.R-at
    if reach.length()<.14 or line.dot(reach.normalized())<.52:continue
    var dir=reach.normalized()
    var delta=absf(dir.angle_to(travel))
    if delta>=best_diff:continue
    var aperture=(2.52 if g.board.id>=12 and point.distance_to(cup.at)>3.2 else 1.8) if g.board.id>2 else 2.8
    # A long crossing magnifies any wobble at the bridge entrance. Ease
    # only a near-straight, powered shot if the whole path stays on land.
    if g.bridge_open and point.distance_to(cup.at)>4. and reach.length()<2.8 and line.dot(dir)>.96:
     var clear=true
     for k in range(1,25):
      if g.shore(point.lerp(cup.at,k/25.)):clear=false
     if clear:aperture=lerpf(aperture,3.26,smoothstep(1.02,1.25,pull.length()))
    if delta>deg_to_rad(aperture*1.6 if g.bridge_open else 3.1):continue
    # Rays through a stone or a second bead should not pull the hand off course.
    var blocked=false
    for stone in g.reflections:
     if Geometry2D.get_closest_point_to_segment(stone.at,at,at+reach).distance_to(stone.at)<stone.r+P.R:blocked=true
     if Geometry2D.get_closest_point_to_segment(stone.at,point,cup.at).distance_to(stone.at)<stone.r+P.R:blocked=true
    for j in range(1,g.p.size()):
     if i==j or g.sunk[j]:continue
     if Geometry2D.get_closest_point_to_segment(g.p[j],at,at+reach).distance_to(g.p[j])<2.*P.R:blocked=true
    if blocked:continue
    best_diff=delta
    target=dir
    cone=aperture
 if cone==0.:return pull
 # Smooth outside the magnetic centre; no discontinuity at its edge.
 var delta=travel.angle_to(target)
 var weight=1.-smoothstep(deg_to_rad(cone),deg_to_rad(cone*1.6),absf(delta))
 return -travel.rotated(delta*weight*blend)*pull.length()
static func preview(g,pull,side=0):
 if g.in_motion or g.won or pull.length()<=P.DEAD:return {}
 var ghost=P.new(g.board)
 ghost.restore(g.snapshot())
 if not ghost.launch(pull):return {}
 if side==1 and g.board.get("moon",false):
  ghost.vel[1]=ghost.vel[0]
  ghost.vel[0]=Vector2.ZERO
  ghost.crossing=ghost.p[1]
 var tracks=[]
 var hits=[]
 var failed=false
 var gone=[]
 var splash=Vector2.ZERO
 var skipped=false
 var fast_at=Vector2.ZERO
 var fast_id=-1
 var cue_block={}
 var first=g.p[0]
 var buttons=false
 var speed=0.
 for i in g.p.size():tracks.append([g.p[i]])
 for t in (1240 if g.board.get("moon",false) else 700):
  ghost.tick()
  if not ghost.pulses.is_empty():
   for e in ghost.pulses:
    match e[0]:
     "hit","bank","stone":
      if hits.size()<5:hits.append([e[0],e[1],e[2]])
      if cue_block.is_empty() and (e[2]==0 or e[0]=="hit"):cue_block={"kind":e[0],"at":e[1],"id":e[2]}
     "wrong_cup":
      if cue_block.is_empty() and e[2]==0:cue_block={"kind":e[0],"at":e[1],"id":e[2]}
     "goal":gone.append(e[2])
     "splash":
      failed=true
      splash=e[1]
      tracks[e[2]].append(splash)
     "bridge":buttons=true
     "skip":
      if fast_id<0:
       fast_at=e[1]
       fast_id=e[2]
      skipped=true
  if failed:break
  if t%6==0 or not ghost.pulses.is_empty() or not ghost.in_motion:
   for i in g.p.size():
    var end=ghost.p[i]
    var pts=tracks[i]
    if pts[-1].distance_to(end)<.003:continue
    if pts.size()>1 and (end-pts[-1]).normalized().dot((pts[-1]-pts[-2]).normalized())>.99992:
     pts[-1]=end
    else:pts.append(end)
  if not ghost.in_motion:break
 if g.board.get("moon",false) and not ghost.in_motion:
  # Path simplification drops sub-3 mm segments. Preserve precise endpoints
  # on this table because the last half-millimetre may cross a score ring.
  for i in tracks.size():
   if tracks[i].size()==1:
    if tracks[i][0]!=ghost.p[i]:tracks[i].append(ghost.p[i])
   else:tracks[i][-1]=ghost.p[i]
 if failed:gone.clear()
 return {"lit_stars":ghost.lit_stars,"locked_kind":ghost.locked_kind,"paths":tracks,"contacts":hits,"splash":failed,"hazard":splash,"switch":buttons,"won":ghost.won,"sunk":gone,"skip":skipped,"fast_at":fast_at,"fast_id":fast_id,"cue_block":cue_block,"hit_id":ghost.first_target,"hit":ghost.crossing,"turn":ghost.turn}

extends SceneTree
## 25 frozen traversals over 20 new chapters. Intent is not a save or a teleport:
## the public physics launch is the only way these probes move a marble.
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const L=preload("res://ShotLens.gd")
const Palm=preload("res://Palm.gd")
const Store=preload("res://Shop.gd")
const CASES=[
 ["13",12,1,[Vector2(-0.819504440,0.655603528)]],
 ["14",13,1,[Vector2(-1.273422599,-0.000000000),Vector2(0.044063598,0.521106720),Vector2(-0.969996035,0.000004336)]],
 ["15",14,1,[Vector2(-0.000000000,1.010644555),Vector2(-0.855827987,-0.018244887)]],
 ["16",15,1,[Vector2(-1.024258375,0.714615941),Vector2(-0.687316120,0.054665517),Vector2(-0.475804746,0.187958166),Vector2(0.601068676,-0.637719691)]],
 ["16b",15,2,[Vector2(-0.984076202,0.421321601),Vector2(-0.771946549,0.317524612),Vector2(0.601075172,-0.637716413),Vector2(0.963997960,0.124082558),Vector2(0.804977894,0.293773413),Vector2(-0.968410671,0.675565839)]],
 ["17",16,1,[Vector2(-1.142394543,0.987438381)]],
 ["18",17,1,[Vector2(-0.862760425,-1.287689567)]],
 ["19",18,1,[Vector2(-1.141526341,0.988442004),Vector2(0.000016310,-0.565805793),Vector2(-1.079201341,0.000004288)]],
 ["20",19,1,[Vector2(-1.273144960,0.811912477),Vector2(0.176514447,-0.294858187),Vector2(-1.126621723,-1.005397320)]],
 ["20b",19,2,[Vector2(-1.307792425,-0.754837155),Vector2(0.343105316,0.209112182),Vector2(-1.159416318,0.967395484)]],
 ["21",20,1,[Vector2(-1.191999912,0.894000232)]],
 ["22",21,1,[Vector2(-0.459619462,0.459619343),Vector2(-0.020282894,0.662852943),Vector2(-1.178994179,-0.000007467)]],
 ["23",22,1,[Vector2(-1.450000048,0.000000000),Vector2(0.032071952,0.648727596),Vector2(-0.853362083,-0.000005828)]],
 ["23b",22,2,[Vector2(-0.139539272,0.643431008),Vector2(-0.853361964,-0.000004451),Vector2(0.381437451,-0.336543113),Vector2(0.002471742,-0.457240313),Vector2(-1.450000048,0.000000000)]],
 ["24",23,1,[Vector2(-0.000000000,0.972792566),Vector2(-1.183550835,-0.013847971),Vector2(-0.260500908,0.524161756),Vector2(-0.907104373,-0.000002591)]],
 ["25",24,1,[Vector2(-0.000000000,0.581835032),Vector2(-1.246568918,-0.000000000),Vector2(0.028460786,-0.715858877)]],
 ["26",25,1,[Vector2(-0.416690230,-0.000000000),Vector2(-1.460000038,0.000000000)]],
 ["27",26,1,[Vector2(-1.010984063,-0.000000000),Vector2(0.000000674,0.689864874),Vector2(1.208622694,-0.000000000)]],
 ["28",27,1,[Vector2(-1.281806588,-0.000000000),Vector2(-0.935884953,-0.030264925),Vector2(0.000003963,0.674371839),Vector2(1.199721456,-0.000000000)]],
 ["28b",27,2,[Vector2(-0.175728917,0.234305263),Vector2(-1.021153569,-0.001525454),Vector2(0.000000806,0.572886527),Vector2(1.199721456,-0.000000000),Vector2(0.968715847,-0.001565332),Vector2(-0.013667614,-0.650188565),Vector2(-1.261260390,-0.000007160)]],
 ["29",28,1,[Vector2(-1.450000048,0.000000000),Vector2(-0.053959306,0.494987428),Vector2(-1.083611965,-0.000001346),Vector2(-0.863686144,0.001661777),Vector2(-0.009337024,-0.700484514),Vector2(1.043018341,-0.000003014)]],
 ["30",29,1,[Vector2(-0.348308593,0.348308593),Vector2(-0.099428616,0.564396679),Vector2(-1.172585607,-0.000014415),Vector2(-0.603290439,0.000001036),Vector2(0.033239067,-0.417297482),Vector2(-0.633780599,-1.123575449)]],
 ["31",30,1,[Vector2(-0.930000007,1.240000010)]],
 ["32",31,1,[Vector2(0.349677920,0.349678159),Vector2(0.101475172,0.688439786),Vector2(1.169376493,-0.000020475),Vector2(0.898526609,0.000000912),Vector2(-0.054436591,-0.400102586),Vector2(-1.245511413,0.000001034),Vector2(-0.935905218,-0.000000039),Vector2(0.064585455,-0.525597334),Vector2(1.091313720,0.000005692)]],
 ["32b",31,2,[Vector2(0.349677920,0.349678159),Vector2(0.168741882,-0.098887324),Vector2(1.091313958,-0.000001355),Vector2(-0.400960624,-0.019144224),Vector2(0.137182444,0.713347971),Vector2(1.169376612,-0.000006534),Vector2(0.916592360,0.000000576),Vector2(-0.099747136,-0.396272182),Vector2(-1.245511413,-0.000001373)]],
]
var boards=[P.FIRST]+T.levels()+T.challenges()
var count=0
var fails=0
var strokes=0
var jitter=0
var steady=0
var won=0
var goal_probes=0
func check(ok,why):
 count+=1
 if not ok:
  fails+=1
  if fails<50:printerr("FAIL ",why)
func test_geometry():
 var used=[]
 for n in range(12,32):
  var b=boards[n]
  var g=P.new(b)
  check(b.id==n and b.name not in used,"names/id "+str(n))
  used.append(b.name)
  check(b.goals.size()==g.get_left() and b.goals.size()>0 and b.goals.size()<=3,"goal count")
  var points=[]
  for i in g.p.size():points.append([g.p[i],P.R,str(g.kinds[i])])
  for cup in b.goals:
   points.append([cup.at,cup.r,"cup"])
   check(cup.kind in g.kinds and cup.color==g.colors[g.kinds.find(cup.kind)],"match")
  for st in b.bumpers:points.append([st.at,st.r,"stone"])
  for star in b.get("runes",[]):
   points.append([star.at,star.r,"star"])
   check(star.kind in g.kinds and star.who in g.kinds and not g.open_cup(star.kind),"star target")
  if b.has("switch_pos"):points.append([b.switch_pos,b.switch_r,"plate"])
  for i in points.size():
   var item=points[i]
   check(not g.shore(item[0]) and absf(item[0].x)+item[1]<=4.7 and absf(item[0].y)+item[1]<=3.50,"bounds "+b.name+" "+str(item))
   for j in i:
    var other=points[j]
    var gap=item[0].distance_to(other[0])-item[1]-other[1]
    check(gap>=-.005,"overlap "+b.name+" "+str(item)+" "+str(other)+" "+str(gap))
  for key in b.get("order",[]):check(key in g.kinds,"order")
  check(not T.advice(g).is_empty(),"first tip")
func rest(world,pull):
 check(world.launch(pull),"rejected")
 while world.in_motion:world.tick()
 check(world.ticks<700,"long-tail")
func jitter25(g,start,finish,pull,final,mark):
 var out=0
 var ratio=.7797933583373243
 var pixels=Vector2(pull.x,pull.y*ratio).normalized()*pull.length()/P.LIMIT*720.*Palm.TRAVEL
 var hand=Palm.new()
 hand.configure(1000./(720.*Palm.TRAVEL),ratio,720.*.018)
 for dx in [-4,-2,0,2,4]:
  for dy in [-4,-2,0,2,4]:
   jitter+=1
   g.restore(start)
   hand.down(1,Vector2.ZERO,true,.0)
   hand.move(1,pixels+Vector2(dx,dy),.3)
   var x=hand.up(1,false,.4)
   var q=L.attract(g,x,true)
   check(absf(q.length()-x.length())<.00001 and L.attract(g,x,false)==x,"magnet changed strength")
   if q.length()<=P.DEAD:continue
   rest(g,q)
   if not g.foul and g.sunk==finish.sunk and g.bridge_open==finish.bridge and g.lit_stars==finish.stars:
    out+=1
    steady+=1
   if final:
    goal_probes+=1
    if g.won and T.earned(g)==mark:won+=1
 g.restore(finish)
 return out
func _initialize():
 var stats=OS.get_environment("NIGHT_SAMPLES")=="1"
 check(boards.size()==32 and T.total_marks()==46 and T.total_marks(0,12)==21,"32/46/21")
 test_geometry()
 var awards=[32,6,33,24,6,32,33,10,3,3,3,3]
 var best=[1,2,1,3,3,1,1,5,5,5,3,9]
 check(T.pending(awards,best).id==12,"first new board")
 check(Store.story_income(boards,best,awards)==465,"legacy gold")
 for i in 20:
  awards.append(0)
  best.append(0)
 for entry in CASES:
  var id=entry[1]
  var g=P.new(boards[id])
  var samples=[]
  var turn=0
  for pull in entry[3]:
   turn+=1
   check(not g.won and T.earned(g,0)==0,"cannot pre-award")
   var before=g.snapshot()
   var ghost=L.preview(g,pull)
   check(g.snapshot()==before,"preview side effect")
   check(L.attract(g,pull,false)==pull,"assist off")
   rest(g,pull)
   strokes+=1
   var after=g.snapshot()
   check(not g.foul and not ghost.splash and ghost.won==g.won,"preview parity")
   for k in g.p.size():check(ghost.paths[k][-1].distance_to(g.p[k])<.007,"preview endpoint")
   T.advice(g);T.coach(g)
   check(g.snapshot()==after,"passive guidance")
   g.restore(before)
   rest(g,pull)
   check(g.snapshot()==after,"restore and replay")
   if stats:samples.append(jitter25(g,before,after,pull,turn==entry[3].size(),entry[2]))
  check(g.won and T.earned(g)==entry[2] and T.earned(g,entry[2])==entry[2],"solve "+entry[0])
  if best[id]==0 or g.turn<best[id]:best[id]=g.turn
  awards[id]=T.earned(g,awards[id])
  print("ROUTE ",entry[0]," strokes=",g.turn," won=",g.won," mark=",T.earned(g)," 25=",samples)
 for i in 32:check(best[i]>0 and best[i]<=boards[i].par,"par "+str(i))
 var income=Store.story_income(boards,best,awards)
 check(T.pending(awards,best).is_empty() and T.count_marks(awards)==46,"all marks")
 check(income==1190 and income+Store.duel_income(7,7)==1265,"coins")
 check(Store.spent(31)==300,"legacy cost")
 print("NIGHT routes=",CASES.size()," shots=",strokes," checks=",count," failures=",fails," story_income=",income," steady=",steady,"/",jitter," ends=",won,"/",goal_probes)
 quit(int(fails>0))


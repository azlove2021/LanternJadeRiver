extends SceneTree
## Run from a development source tree (no user profile; raw simulator, no assist).
## godot --headless --path . --script checks/encore_routes.gd
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const L=preload("res://ShotLens.gd")
const CASES=[
 ["10_east",9,1,[Vector2(0.000000000,1.049999952),Vector2(0.198921397,-0.433386445),Vector2(0.847239852,0.048653129),Vector2(0.025669375,0.637842000),Vector2(-1.309999943,0.000000000)]],
 ["10_west",9,2,[Vector2(0.936370075,0.030256862),Vector2(0.025666686,0.637842298),Vector2(-1.309999943,0.000000000),Vector2(-0.943094313,0.000000000),Vector2(0.004355830,-0.548279524),Vector2(0.303450286,0.000004669),Vector2(-0.000009179,1.049999952)]],
 ["11_relay",10,1,[Vector2(-1.419999957,0.000000000),Vector2(-0.026227428,0.436846226),Vector2(-0.987485468,0.978249550)]],
 ["11_roof",10,2,[Vector2(-0.196029082,0.419012219),Vector2(-0.987484217,0.978250980),Vector2(0.325220615,-0.509587705),Vector2(-1.419999957,0.000012498)]],
 ["12_gold",11,1,[Vector2(-0.251306772,0.520890415),Vector2(-0.086671822,0.365153402),Vector2(-1.299999952,0.000000504),Vector2(-0.864725709,0.084492385),Vector2(0.000003227,0.285712332),Vector2(1.299999952,0.000000131),Vector2(0.872663558,0.087369367),Vector2(-0.000000273,0.282087922),Vector2(-1.299999952,0.000004192)]],
 ["12_red",11,2,[Vector2(-0.251306772,0.520890415),Vector2(-0.055620272,0.705856442),Vector2(-1.299999952,-0.000008581),Vector2(-0.867992580,-0.082680412),Vector2(-0.000002137,-0.287514597),Vector2(1.299999952,0.000004728),Vector2(0.874173403,0.000000241),Vector2(-0.000000905,-0.371021479),Vector2(-1.299999952,0.000010436)]],
 ["9_both",8,2,[Vector2(0.249731019,0.387749970),Vector2(0.674976587,0.682646751),Vector2(-0.385375232,0.161138803),Vector2(-0.277024180,-0.286433965),Vector2(-0.674972773,0.682650566),Vector2(0.337705344,-0.360347241),Vector2(-0.000008165,1.139999986)]],
 ["9_gold",8,1,[Vector2(0.000000000,1.139999986),Vector2(0.313684762,0.152767211),Vector2(0.674975514,0.682647765),Vector2(-0.537359118,-0.094470307),Vector2(-0.674969137,0.682654083)]],
]
var boards=[P.FIRST]+T.levels()+T.challenges()
var count=0
var errors=[]
var strokes=0
func check(ok,msg):
 count+=1
 if not ok:
  errors.append(msg)
  printerr("FAIL ",msg)
func shoot(g,pull):
 check(g.launch(pull),"legal pull")
 while g.in_motion:g.tick()
 check(g.ticks<700 and not g.foul,"normal settle")
 strokes+=1
func _initialize():
 var awards=[32,6,33,24,6,32,33,10]
 var best=[1,2,1,3,3,1,1,5]
 check(T.total_marks(0,12)==21 and T.total_marks(8,12)==8 and T.total_marks()==46,"stamp totals")
 check(T.count_marks(awards)==13,"legacy eight preserved")
 check(T.pending(awards,best,4).id==8,"fresh chapter beats replay")
 check(T.pending([],[],11).id==11,"empty cycle")
 check(boards.size()==32,"append only")
 for i in range(8,12):
  awards.append(0)
  best.append(0)
  var b=boards[i]
  check(b.id==i and b.art in range(8),"stable board")
  var g=P.new(b)
  check(g.get_left()==g.board.goals.size(),"equal targets")
  check(T.marks(i).size()==2 and T.advice(g)!="","intro")
  for m in g.p.size():
   var q=g.p[m]
   check(not g.shore(q),"dry spawn")
   check(absf(q.x)<P.HALF.x-P.R and absf(q.y)<P.HALF.y-P.R,"spawn within rail")
   for other in range(m):check(q.distance_to(g.p[other])>P.R*2.,"spawn separation")
   for stone in b.bumpers:check(q.distance_to(stone.at)>P.R+stone.r,"stone separation")
  for cup in b.goals:
   check(cup.kind in g.kinds and g.colors[g.kinds.find(cup.kind)]==cup.color,"goal hue")
   check(not g.shore(cup.at),"goal dry")
   for stone in b.bumpers:check(cup.at.distance_to(stone.at)>cup.r+stone.r,"clear goal")
 for item in CASES:
  var key=item[0]
  var id=item[1]
  var expected=item[2]
  var g=P.new(boards[id])
  for p in item[3]:
   check(not g.won and T.earned(g,0)==0,"no early stamp")
   var before=g.snapshot()
   var pred=L.preview(g,p)
   check(g.snapshot()==before,"prediction is private")
   check(L.attract(g,p,false)==p,"assist off exact")
   shoot(g,p)
   var settled=g.snapshot()
   check(pred.won==g.won and not pred.splash,"prediction parity")
   for i in g.p.size():check(pred.paths[i][-1].distance_to(g.p[i])<.007,"end position")
   T.advice(g)
   T.coach(g)
   check(g.snapshot()==settled,"advice is passive")
   g.restore(before)
   shoot(g,p)
   check(g.snapshot()==settled,"undo and replay exact")
  check(g.won and g.turn==item[3].size(),"win "+key)
  check(T.earned(g)==expected and T.earned(g,expected)==expected,"one stamp per result "+key)
  if id==9:check((g.bridge_mask&4)!=0,"jade crossed")
  if id==10:check((g.relay_mask&8)!=0 and g.banked,"white relay and a bank")
  if id==11:check((g.bridge_mask&28)==28 and g.switch_index==1,"three crossings and white plate")
  awards[id]=T.earned(g,awards[id])
  if best[id]==0 or g.turn<best[id]:best[id]=g.turn
  print(key," shots=",g.turn," first=",g.first_goal," last=",g.last_goal," mark=",expected)
 for i in range(8,12):check(best[i]<=boards[i].par,"three stars attainable "+str(i))
 check(T.count_marks(awards,8,12)==8 and T.count_marks(awards)==21,"single ledger")
 check(T.pending(awards,best,8).id==12,"a complete old album offers the first new stage")
 for i in range(12,32):
  awards.append(0)
  best.append(0)
 for row in preload("res://checks/voyage_routes.gd").CASES:
  var item_id=row[1]
  var live=P.new(boards[item_id])
  for pull in row[3]:shoot(live,pull)
  check(live.won,"night route "+row[0])
  awards[item_id]=T.earned(live,awards[item_id])
  if best[item_id]==0 or live.turn<best[item_id]:best[item_id]=live.turn
 check(T.count_marks(awards)==46 and T.pending(awards,best,8).is_empty(),"do not ask to replay a complete album")
 awards[3]=8
 check(T.pending(awards,best,10).hint=="先收青珠","partial story seal one")
 awards[3]=16
 check(T.pending(awards,best,10).hint=="先收朱珠","partial story seal two")
 awards[3]=24
 for i in range(8,12):
  for m in T.marks(i):
   awards[i]=3^m.bit
   var item=T.pending(awards,best,i+1)
   check(item.id==i and item.mark==m.name and item.hint==m.hint,"identify uncollected route")
   awards[i]=3
 print("ENCORE routes=",CASES.size()," strokes with replay=",strokes," checks=",count," failures=",errors.size())
 quit(int(not errors.is_empty()))

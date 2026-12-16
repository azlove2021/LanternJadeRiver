extends SceneTree
## Regression replay, independent of audio, GUI and any user-profile saves.
## Run: godot --headless --path . --script checks/levels_and_routes.gd
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const RUNS=[
 ["1_lamp",0,32,[Vector2(0.000000000,1.179999948)]],
 ["2_bridge",1,2,[Vector2(0.000000000,0.413723171),Vector2(-1.279999971,0.000000000)]],
 ["2_dry",1,4,[Vector2(-0.300317317,0.509503841),Vector2(0.000000790,-0.753884196),Vector2(0.162788600,-0.693502426),Vector2(-1.040275455,0.000009864),Vector2(-0.965350986,-0.106292084),Vector2(0.000003058,0.726723731)]],
 ["3_direct",2,32,[Vector2(-0.432833731,0.000000000),Vector2(0.112199403,0.317467034),Vector2(-0.704005837,0.527992249)]],
 ["3_double",2,1,[Vector2(-1.039999962,0.779999971)]],
 ["4_bank",3,8,[Vector2(1.453727961,0.537750006),Vector2(-0.803346097,-0.275480181),Vector2(-0.237889439,0.847235858)]],
 ["4_jade",3,16,[Vector2(-0.486751944,0.168428987),Vector2(-0.237874299,0.847240031),Vector2(0.906863570,0.102171786),Vector2(-0.595456958,0.488191545)]],
 ["4_red",3,8,[Vector2(0.604764640,0.382257372),Vector2(-0.595454931,0.488194138),Vector2(-0.814617932,-0.291075528),Vector2(-0.237882406,0.847237825)]],
 ["5_dry",4,4,[Vector2(0.093068637,0.564757705),Vector2(-0.464762211,0.363096148),Vector2(0.000003891,-0.759092569),Vector2(0.161434993,-0.689953446),Vector2(-0.979256451,0.000012613),Vector2(-0.910854220,-0.107866392),Vector2(0.000016418,0.720923007)]],
 ["5_white",4,2,[Vector2(-0.251306802,0.520890534),Vector2(0.004346205,0.565457165),Vector2(-1.220000029,-0.000010080)]],
 ["6_bank",5,32,[Vector2(-0.987482011,0.978253186)]],
 ["6_low",5,0,[Vector2(0.038198277,0.521293879),Vector2(-0.361497045,-0.087459296),Vector2(0.000003473,-0.482158214),Vector2(0.263534665,-0.412195534),Vector2(-0.925425470,0.000007658),Vector2(-0.834789336,-0.134472519),Vector2(0.000001398,0.391037464)]],
 ["7_split",6,33,[Vector2(0.000000000,1.549999952)]],
 ["7_two",6,1,[Vector2(0.039507356,0.352527142),Vector2(-0.199708045,0.203472137),Vector2(-0.783753216,0.800081789),Vector2(0.092690192,-0.316614181),Vector2(0.712298930,0.771446764)]],
 ["8_jade",7,10,[Vector2(0.000000000,0.584380925),Vector2(-0.138552070,-0.311742127),Vector2(-0.875108540,0.064275317),Vector2(-0.000000979,-0.287514478),Vector2(1.279999971,0.000005410),Vector2(0.235303074,0.158952281),Vector2(0.829078794,-0.006795572),Vector2(0.000000706,0.325676084),Vector2(-1.279999971,-0.000011097)]],
 ["8_red",7,2,[Vector2(0.000000000,0.584380925),Vector2(-1.279999971,0.000000000),Vector2(-0.887901485,-0.088210337),Vector2(0.000002398,-0.298192501),Vector2(1.279999971,0.000003002)]],
]
var boards=[P.FIRST]+T.levels()
var n=0
var failures=0
var shots=0
var states=0
var events=[]
func check(ok,msg):
 n+=1
 if not ok:
  failures+=1
  printerr("FAIL ",msg)
func run(g,pulse):
 check(g.launch(pulse),"legal launch")
 shots+=1
 events=[]
 while g.in_motion:
  g.tick()
  for e in g.pulses:events.append(e[0])
 check(g.ticks<1240,"natural rest")
func compare(g,pulse):
 var s=g.snapshot()
 var predicted=g.trace(pulse,1250,true)
 check(g.snapshot()==s,"tracing must not stamp progress")
 run(g,pulse)
 var actual=g.snapshot()
 check(predicted.wins==g.won and predicted.left==g.get_left(),"rules trace")
 g.restore(s)
 check(g.snapshot()==s,"restored start")
 run(g,pulse)
 check(g.snapshot()==actual,"deterministic replay")
 states+=1
func slide(g,to):
 var d=g.p[0]-to
 var pull=P.DEAD+(P.LIMIT-P.DEAD)*pow(clampf((d.length()-.075)/P.MAX_PATH,0.,1.),1./1.34)
 compare(g,d.normalized()*pull)
func _initialize():
 var awards=[0,0,0,0,0,0,0,0]
 check(boards.size()==8,"stable map indices")
 check(T.total_marks(0,8)==13,"13 route stamps")
 check(T.count_marks(awards)==0,"no progress at start")
 for idx in boards.size():
  var b=boards[idx]
  check(b.id==idx,"board identity")
  var proto=P.new(b)
  check(not T.advice(proto).is_empty(),"opening guidance")
  for i in proto.p.size():
   var q=proto.p[i]
   check(not proto.shore(q),"do not spawn in water")
   check(absf(q.x)<P.HALF.x-P.R and absf(q.y)<P.HALF.y-P.R,"spawn bounds")
   for j in range(i):
    check(q.distance_to(proto.p[j])>P.R*2.,"separate actor spawns")
   for stone in b.bumpers:
    check(q.distance_to(stone.at)>stone.r+P.R,"do not spawn in bumper")
  for goal in b.goals:
   check(goal.kind in proto.kinds,"every goal has matching ball")
   check(proto.colors[proto.kinds.find(goal.kind)]==goal.color,"colour matches")
   check(not proto.shore(goal.at),"goal dry")
   for st in b.bumpers:
    check(goal.at.distance_to(st.at)>st.r+goal.r,"goal clear")
 for trial in RUNS:
  var g=P.new(boards[trial[1]])
  for pull in trial[3]:
   check(not g.won,"not finished too early")
   check(T.earned(g,13)==13,"no awards before win")
   compare(g,pull)
   check(not g.foul,"no hidden water resets")
  check(g.won and g.turn==trial[3].size(),"finish "+trial[0])
  var earned=T.earned(g)
  check(earned==trial[2],"stamp identity "+trial[0])
  check(T.earned(g,earned)==earned,"awards idempotent")
  awards[trial[1]]=T.earned(g,awards[trial[1]])
  check(T.advice(g)=="","no stale instruction on win")
  print("PASS ",trial[0]," shots=",g.turn," markBits=",earned," order=",g.first_goal," bridgeBits=",g.bridge_mask)
 check(T.count_marks(awards)==T.total_marks(0,8),"all route stamps in one save")
 check(T.count_marks([0,0,0,8])==0 and T.count_marks([0,0,0,16])==0,"one order insufficient")
 check(T.count_marks([0,0,0,24])==1,"two orders combine once")
 var den=P.new(boards[4])
 slide(den,Vector2(-4.1,.92))
 slide(den,den.board.switch_pos)
 check(not den.bridge_open and den.switch_index==-1 and "wrong_switch" in events,"blue cannot press white plate")
 var wet=P.new(boards[1])
 var p0=wet.p.duplicate()
 compare(wet,Vector2(-1.55,0))
 check(wet.foul and wet.p==p0 and not wet.bridge_open and wet.turn==1,"splash rollback still charges one shot")
 check(wet.bridge_mask==0 and wet.entered_left==0 and wet.entered_right==0,"no splash crossing")
 var wrong=P.new({"id":3,"start":Vector2(-2.8,0),"beads":[{"kind":"red","color":1,"at":Vector2(-1.45,0)}],"goals":[{"at":Vector2(2.9,-1.8),"r":.50,"kind":"red","color":1},{"at":Vector2(.65,0),"r":.5,"kind":"jade","color":2}],"bumpers":[],"water":[]})
 compare(wrong,Vector2(-.83,0))
 check("wrong_cup" in events and not wrong.won and not wrong.sunk[1],"wrong cup rebounds")
 var mid=P.new(boards[1])
 slide(mid,mid.board.switch_pos)
 compare(mid,Vector2(-.68,0))
 check(mid.bridge_open and mid.bridge_mask==0 and mid.entered_left!=0,"partial crossing is not complete")
 var paused=mid.snapshot()
 compare(mid,Vector2(-1.25,0))
 check(mid.bridge_mask==2,"complete interrupted crossing")
 mid.restore(paused)
 check(mid.bridge_mask==0 and mid.entered_left==2,"restore half crossing")
 print("ROUTES=",RUNS.size()," MARKS=",T.count_marks(awards),"/",T.total_marks(0,8)," ACTIONS=",states," REPLAYS=",shots," ASSERTIONS=",n," ERRORS=",failures)
 quit(int(failures>0))

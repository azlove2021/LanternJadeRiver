extends RefCounted
## 争月 • all state is per match. Blue always occupies slot zero in the
## renderer and the physics model. Both sides use the very same launch curve.
const P=preload("res://RiverPhysics.gd")
const ARENAS=["春水照影","听雨分荷","灯市回廊","双桥邀月"]
const THEMES=[0,1,2,4]
const RIVALS=["小锦鲤","青衣客","月下仙"]
const SKILLS=["初试","切磋","高手"]
const STYLES=["偏爱直推，轻重常有偏差","会撞开你的珠，偶尔失手","会借岸绕石，也会抢占月心"]
const HUMAN=0
const AI=1
const ROUNDS=4
const SHOTS=4
var strength:int
var first:int
var round_no=0
var shooter=0
const RINGS=[.50,1.05,1.72]
var hearts=[0,0]
var sums=[0,0]
var ledger=[]
var sandbox=false
var network=false
var local_side=0
var offset=0
var seeds=[0,0]
func preset(at,totals):
 sandbox=true
 offset=clampi(at,0,3)
 round_no=offset
 for i in 2:
  sums[i]=clampi(totals[i],0,3*offset)
  seeds[i]=sums[i]
  # Fill prior boards as evenly as possible. Only forced 3s count.
  hearts[i]=maxi(0,sums[i]-2*offset)
 setup()
var stage="aim"
var elapsed=0.
var pull=Vector2.ZERO
var game
var rng=RandomNumberGenerator.new()
var bids=[]
var best_bid=Vector2.ZERO
var best_value=-INF
var search_count=0
var strikes=[]
func _init(tier=0,starter=0,seed_value=-1):
 strength=clampi(tier,0,2)
 first=starter & 1
 if seed_value==-1:rng.randomize()
 else:rng.seed=seed_value
 setup()
static func board_for(i):
 var layout=[
  [Vector2(0,2.58),[Vector3(-2.48,.0,.39),Vector3(2.48,.0,.39)]],
  [Vector2(-2.84,1.92),[Vector3(-1.31,.29,.37),Vector3(1.31,-.29,.37)]],
  [Vector2(3.21,1.57),[Vector3(1.46,1.20,.44),Vector3(-1.46,-1.20,.44),Vector3(-2.2,1.06,.30),Vector3(2.2,-1.06,.30)]],
  [Vector2(-3.41,1.65),[Vector3(-1.68,.79,.46),Vector3(1.68,-.79,.46),Vector3(.78,1.55,.30),Vector3(-.78,-1.55,.30)]]][i]
 var stones=[]
 for b in layout[1]:stones.append({"at":Vector2(b.x,b.y),"r":b.z})
 return {"id":100+i,"art":THEMES[i],"name":ARENAS[i],"moon":true,
  "start":layout[0],"beads":[{"at":-layout[0],"color":1,"kind":"red"}],
  "goals":[],"bumpers":stones,"water":[]}
func setup():
 game=P.new(board_for(round_no))
 shooter=(first+round_no)%2
 prepare()
func prepare():
 stage="aim" if shooter==HUMAN else "think"
 elapsed=0.
 pull=Vector2.ZERO
 if shooter==AI:propose()
func can_shoot():
 return stage=="aim" and shooter==HUMAN and not game.in_motion
static func fire(world,side,stroke):
 if side not in [0,1] or not stroke.is_finite() or stroke.length()>P.LIMIT+.0001:return false
 if not world.launch(stroke):return false
 if side==AI:
  # Identical pre-integration impulse, transferred to the active marble only.
  world.vel[AI]=world.vel[HUMAN]
  world.vel[HUMAN]=Vector2.ZERO
  world.crossing=world.p[AI]
 return true
func shoot(side,stroke):
 if side!=shooter or (side==HUMAN and not can_shoot()) or (side==AI and stage!="show"):return false
 if not fire(game,side,stroke):return false
 stage="rolling"
 elapsed=0.
 strikes.append([round_no,side,stroke])
 return true
static func points(place:Vector2):
 # Compare marble centres at full board precision. Epsilon of 1 micrometre
 # covers float32 radial roundoff on exactly tangent samples.
 var r=place.length()
 for i in RINGS.size():
  if r<=RINGS[i]+.000001:return 3-i
 return 0
func standings():
 return [points(game.p[0]),points(game.p[1])]
func settle():
 if stage!="rolling" or game.in_motion:return
 elapsed=0.
 if game.turn<SHOTS:
  shooter=1-shooter
  prepare()
  return
 var d=standings()
 for i in 2:
  sums[i]+=d[i]
  if d[i]==3:hearts[i]+=1
 ledger.append({"score":d,"positions":game.p.duplicate()})
 stage="reveal"
func advance():
 if stage!="score" or round_no>=ROUNDS-1:return false
 round_no+=1
 setup()
 return true
func victor():
 if sums[0]!=sums[1]:return int(sums[1]>sums[0])
 if hearts[0]!=hearts[1]:return int(hearts[1]>hearts[0])
 return -1
static func stroke_for(direction,metres):
 var amount=pow(clampf((metres-.075)/P.MAX_PATH,.00007,1.),1./1.34)
 return -direction.normalized()*lerpf(P.DEAD,P.LIMIT,amount)
func propose():
 bids.clear()
 best_value=-INF
 best_bid=Vector2.ZERO
 search_count=0
 var a:Vector2=game.p[AI]
 var b:Vector2=game.p[HUMAN]
 var ray=-a.normalized() if a.length()>.001 else Vector2.DOWN
 var distance=a.length()
 # The bot can read visible positions, not the player's plans, grip or history.
 for deg in ([0.,-5.,5.] if strength==0 else ([0.,-4.,4.,-12.,12.] if strength==1 else [0.,-4.,4.,-12.,12.,-23.,23.])):
  bids.append(stroke_for(ray.rotated(deg_to_rad(deg)),distance))
 if strength==0 and round_no==3 and game.turn<2:
  # Even a novice can see the two pillars blocking the final board.
  for degree in [-15.,15.,-19.,19.]:
   bids.append(stroke_for(ray.rotated(deg_to_rad(degree)),distance*.85))
 # A nudge is legal even when parked right by the centre.
 bids.append(stroke_for(ray,.088))
 if strength>0:
  var to_rival=b-a
  var approach=maxf(.10,to_rival.length()-P.R*2.)
  for sample in ([0.] if strength==1 else [0.,-.28,.28]):
   var aim=to_rival+to_rival.orthogonal().normalized()*sample*P.R
   for extra in ([1.65] if strength==1 else [1.14,3.69]):
    bids.append(stroke_for(aim,approach+extra))
 if strength==1 and b.length()<=1.05:
  # A clear threat inside the inner ring: consider a firmer, wider counter.
  for dir in [-1.,1.]:
   bids.append(stroke_for(ray.rotated(dir*.41),distance*1.07))
  bids.append(stroke_for(b-a,a.distance_to(b)+2.))
 if strength==2:
  for dir in [-1.,1.]:
   for dist in [.71,1.23]:
    bids.append(stroke_for(ray.rotated(dir*.68),distance*dist))
 if strength==2:
  # Specular bank with normal restitution .77; final authority is a full
  # physics replay, including obstacles and the second marble.
  for axis in 2:
   for sign_i in [-1.,1.]:
    var edge=(P.HALF[axis]-P.R)*sign_i
    var virtual_end=Vector2.ZERO
    virtual_end[axis]=edge+edge/.77
    var inbound=virtual_end-a
    var strike=a+inbound*((edge-a[axis])/inbound[axis])
    var travel=inbound.normalized()
    travel[axis]*=-.77
    var route=a.distance_to(strike)+strike.length()/travel.length_squared()
    for factor in [1.,.94,1.06]:
     bids.append(stroke_for(inbound,route*factor))
  for i in [-1.,1.]:
   for deg in [8.,16.,29.,42.,52.]:
    bids.append(stroke_for(ray.rotated(i*deg_to_rad(deg)),distance*1.13))
func evaluate(stroke):
 var sim=P.new(game.board)
 sim.restore(game.snapshot())
 if not fire(sim,AI,stroke):return
 while sim.in_motion:sim.tick()
 var ours=sim.p[AI].length()
 var theirs=sim.p[HUMAN].length()
 var control=minf(1.65,theirs)
 var value=control*(.16 if strength==0 else .56)-ours
 var scored=points(sim.p[AI])
 var given=points(sim.p[HUMAN])
 value+=float(scored-given)*(.32 if strength==0 else (2.4 if game.turn==3 else .86))
 if scored==3:value+=.18
 if game.turn==3 and round_no==ROUNDS-1:
  var net=sums[AI]+scored-sums[HUMAN]-given
  var moon_balance=hearts[AI]+int(scored==3)-hearts[HUMAN]-int(given==3)
  value+=10.*signf(net if net!=0 else moon_balance)
 if value>best_value:
  best_value=value
  best_bid=stroke
func commit():
 # Bounded angular and length errors in the hand, never in the world.
 # Once shown, the actual release is immutable. No reroll on a bad forecast.
 var aim=best_bid.rotated(deg_to_rad(rng.randf_range(-1.,1.)*[13.,8.,3.1][strength]))
 var error=rng.randf_range(.38,1.)*[.109,.08,.032][strength]
 if rng.randi_range(0,1)==0:error=-error
 var power=P.power(aim.length())
 var used=clampf(power+error*clampf(power*5.,.14,1.),.007,1.)
 return aim.normalized()*lerpf(P.DEAD,P.LIMIT,used)
func tick(dt,budget=4200):
 if stage in ["aim","rolling","score"]:return ""
 elapsed+=minf(dt,.10)
 match stage:
  "think":
   var start=Time.get_ticks_usec()
   while search_count<bids.size():
    evaluate(bids[search_count])
    search_count+=1
    if Time.get_ticks_usec()-start>=budget:break
   if search_count==bids.size() and elapsed>=.47:
    pull=commit()
    stage="show"
    elapsed=0.
    return "aim"
  "show":
   if elapsed>=.78:return "fire"
  "reveal":
   if elapsed>=1.05:
    stage="score"
    return "score"
 return ""


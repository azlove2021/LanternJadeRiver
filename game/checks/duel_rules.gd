extends SceneTree
const Match=preload("res://MoonMatch.gd")
const P=preload("res://RiverPhysics.gd")
const Lens=preload("res://ShotLens.gd")
var count=0
var fail=0
var samples=0
func ck(v,why):
 count+=1
 if not v:
  fail+=1
  if fail<8:printerr("FAIL ",why)
func run(tier,first,seed_value,budget):
 var d=Match.new(tier,first,seed_value)
 var earned=[0,0]
 var hearts=[0,0]
 for scene in 4:
  var twin=P.new(Match.board_for(scene))
  ck(d.shooter==(first+scene)%2,"lead")
  for i in 4:
   var who=(first+scene+i)%2
   var next=(d.game.p[0]-d.game.p[1]).normalized()
   var stroke=Match.stroke_for(-next,1.9+float(i)*.7)
   ck(not d.shoot(1-who,stroke),"wrong side")
   if who==1:
    var phase=""
    for tick in 180:
     phase=d.tick(.04,budget)
     if phase=="fire":break
    ck(phase=="fire" and d.stage=="show","thinking")
    stroke=d.pull
   ck(d.shoot(who,stroke) and Match.fire(twin,who,stroke),"legal stroke")
   ck(not d.shoot(who,stroke),"double tap")
   ck(d.game.vel[1-who].is_zero_approx() and d.game.vel[who].length()>0.,"own impulse")
   while d.game.in_motion:
    d.game.tick()
    twin.tick()
    if d.game.in_motion and d.game.ticks%33==0:
     d.settle()
     ck(d.sums==earned and d.stage=="rolling","not during travel")
   ck(d.game.p==twin.p,"fixed-step")
   if i==3:
    for side in 2:
     var rank=Match.points(twin.p[side])
     earned[side]+=rank
     hearts[side]+=int(rank==3)
   for repeat in 3:d.settle()
   ck(d.sums==earned and d.hearts==hearts and d.ledger.size()==scene+int(i==3),"exactly once")
  for k in 22:d.tick(.06)
  ck(d.stage=="score","score held")
  ck(d.advance()==(scene<3) and not d.advance(),"next scene")
 ck(d.strikes.size()==16 and d.ledger.size()==4,"shots")
 return [d.sums,d.hearts,d.victor(),d.strikes]
func _initialize():
 for angle in 360:
  var direction=Vector2.from_angle(deg_to_rad(angle))
  for i in 3:
   for offset in [-.00001,0.,.00001]:
    ck(Match.points(direction*(Match.RINGS[i]+offset))==3-i-int(offset>0.),"circle edge")
 for tier in 3:
  for first in 2:
   for sample in 2:
    var seed_value=224+sample
    ck(run(tier,first,seed_value,0)==run(tier,first,seed_value,50000),"frame independence")
 for side in [-1.,1.]:
  for r in Match.RINGS:
   for delta in [-.003,-.001,-.0001,.0001,.001,.003]:
    var g=P.new(Match.board_for(0))
    var pull=Match.stroke_for(Vector2.UP,2.58+side*(r+delta))
    var preview=Lens.preview(g,pull)
    ck(g.turn==0 and g.launch(pull),"preview inert")
    while g.in_motion:g.tick()
    ck(g.p[0]==preview.paths[0][-1],"forecast equality")
    samples+=1
 print("DUEL_RULES ",count," checks, 24 matches, ",samples," critical endpoints; failures=",fail)
 quit(int(fail>0))


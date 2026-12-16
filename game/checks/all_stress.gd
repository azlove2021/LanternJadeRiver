extends SceneTree
## Reproducible rule fuzz for the 12 story and encore boards, not a performance benchmark.
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const L=preload("res://ShotLens.gd")
var rng=RandomNumberGenerator.new()
var shots=0
var assertions=0
var failures=0
var splashes=0
var checked=0
var worst=0
var current=[]
func ok(v,label):
 assertions+=1
 if not v:
  failures+=1
  if failures<8:printerr("FAILED ",label," shot=",shots," route=",current)
func _initialize():
 rng.seed=202612160017
 var boards=[P.FIRST]+T.levels()+T.challenges()
 for b in boards:
  for attempt in 12:
   var g=P.new(b)
   current=[b.id]
   for turn in 15:
    if g.won:break
    var angle=rng.randf()*TAU
    var d=Vector2.RIGHT.rotated(angle)
    var amt=rng.randf_range(.132,P.LIMIT)
    if turn%3==0:
     var target=1+rng.randi()%(g.p.size()-1)
     if not g.sunk[target]:d=(g.p[0]-g.p[target]).normalized().rotated(rng.randf_range(-.17,.17))
    if turn%5==1 and b.has("switch_pos") and not g.bridge_open:
     var target=g.p[0]-b.switch_pos
     d=target.normalized()
     amt=P.DEAD+(P.LIMIT-P.DEAD)*pow(clampf((target.length()-.075)/P.MAX_PATH,.005,1.),1./1.34)
    if turn%7==5:amt=P.LIMIT
    var pull=L.attract(g,d*amt,attempt%2==0)
    if pull.is_zero_approx():pull=Vector2.UP*amt
    var before=g.snapshot()
    var ghost=L.preview(g,pull)
    ok(before==g.snapshot(),"preview immutability")
    current.append(pull)
    ok(g.launch(pull),"launch")
    shots+=1
    var steps=0
    while g.in_motion:
     g.tick()
     steps+=1
    worst=maxi(worst,steps)
    ok(steps<700,"within preview horizon")
    ok(ghost.won==g.won and ghost.splash==g.foul,"preview parity")
    if g.foul:
     splashes+=1
     ok(g.p==before.p and g.sunk==before.sunk and g.bridge_open==before.bridge,"splash position rollback")
     ok(g.bridge_mask==before.bridges and g.first_goal==before.order_a and g.relay_mask==before.relay_mask,"splash history rollback")
    ok(g.turn==before.turn+1 and g.won==(g.get_left()==0),"scoring invariants")
    for i in g.p.size():
     var q=g.p[i]
     ok(q.is_finite() and g.vel[i].is_zero_approx(),"finite and still")
     if not g.foul:
      ok(ghost.paths[i][-1].distance_to(q)<.007,"trace endpoint")
     if g.sunk[i]:continue
     ok(absf(q.x)<4.499 and absf(q.y)<3.299,"board "+str(q))
     ok(not g.shore(q),"dry end "+str(q))
     for j in i:
      if g.sunk[j]:continue
      ok(q.distance_to(g.p[j])>.415,"separated "+str(g.p))
     for stone in b.bumpers:
      ok(q.distance_to(stone.at)>P.R+stone.r-.009,"stone separation")
    var before_coach=g.snapshot()
    T.coach(g)
    T.advice(g)
    ok(g.snapshot()==before_coach,"tips cannot change score")
    if turn%5==4:
     g.restore(before)
     ok(g.snapshot()==before,"full undo exact")
     checked+=1
     current.append("undo")
  print("BOARD ",b.id+1," TOTAL=",shots," MISSES=",failures)
 print("STRESS shots=",shots," checks=",assertions," failures=",failures," water=",splashes," undos=",checked," longest=",worst)
 quit(int(failures>0))

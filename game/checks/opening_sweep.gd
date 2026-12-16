extends SceneTree
## Sample the initial shot at 1.5° intervals; a search, not an impossibility proof.
## Count gameplay outcomes, not performance or player success. No UI or user data.
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const L=preload("res://ShotLens.gd")
func _initialize():
 var n=0
 var err=0
 var wins=0
 for b in T.challenges():
  for assist in [false,true]:
   var score=0
   var bridge=0
   var wet=0
   var chain=0
   var complete=0
   var best=0
   for power in [.16,.24,.32,.45,.60,.73,.85,1.]:
    var length=lerpf(P.DEAD,P.LIMIT,power)
    for i in 240:
     var g=P.new(b)
     var dir=Vector2.RIGHT.rotated(TAU*i/240.)
     var pull=dir*length
     var guided=L.attract(g,pull,assist)
     if not assist and guided!=pull:err+=1
     if absf(guided.length()-pull.length())>.00001:err+=1
     if not g.launch(guided):err+=1
     n+=1
     while g.in_motion:g.tick()
     if g.foul:wet+=1
     if g.shot_cups>0:score+=1
     if g.bridge_open:bridge+=1
     if g.won:complete+=1
     if g.relayed:chain+=1
     best=maxi(best,g.shot_cups)
   wins+=complete
   print("BOARD ",b.id+1," assist=",assist," score=",score," switch=",bridge," water=",wet," relay=",chain," simultaneous max=",best," finished=",complete)
 print("OPENING-SWEEP shots=",n," one-shot clears=",wins," input errors=",err)
 quit(int(err>0))

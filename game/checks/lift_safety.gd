extends SceneTree
## Real input code, synthetic screen coordinates: no time-dependent force.
## Do not equate a perturbation matrix with tests on actual thumbs.
var h
var err=0
var n=0
func ok(state,label):
 n+=1
 if not state:
  if err<10:printerr("FAIL ",label)
  err+=1
func _initialize():call_deferred("begin")
func begin():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.vibration=false
 h.assist=false
 h.guide=false
 h.precise=false
 h.load_chapter(0)
 await process_frame
 await process_frame
 var p=h.hud.safe.get_center()
 var outcomes=[]
 for mode in 3:
  h.travel=mode
  h.resize()
  var total=0
  var accidental=0
  var quick=0
  var jitter=0
  var range_count=0
  for direction in 16:
   var ray=Vector2.RIGHT.rotated(direction*TAU/16.)
   for d in [0.,1.,2.,3.,4.,5.,6.,7.,8.,9.,10.]:
    # In this matrix only, one sampled screen = 576px on its short axis.
    for coalesced in [true,false]:
     h.reset_input()
     h.finger(7,p,true)
     var u=p+ray*d*h.safe_short/576.
     if not coalesced:
      h.motion(7,p+ray*d*.5*h.safe_short/576.)
      h.motion(7,u)
     h.finger(7,u,false)
     total+=1
     if h.g.in_motion:
      accidental+=1
      h.click("undo")
     ok(h.g.turn==0 and h.film.is_empty(),"tap undo")
   # A full pull which returns to the tiny central disk before lift.
   for d in [1.,4.,7.,8.,9.,10.]:
    h.reset_input()
    h.finger(7,p,true)
    h.motion(7,p+ray*h.safe_short*.115)
    h.motion(7,p+ray*d*h.safe_short/576.)
    h.finger(7,p+ray*d*h.safe_short/576.,false)
    jitter+=1
    if h.g.in_motion:
     quick+=1
     h.click("undo")
   h.reset_input()
   var prev=0.
   for m in range(0,156):
    h.finger(3,p,true)
    var d=m*.01
    h.motion(3,p+ray*h.safe_short*h.TRAVELS[mode]*d/1.55)
    var power=h.current_pull().length()
    ok(power+.00001>=prev,"monotone "+str(mode))
    if m>=26:
     ok(absf(power-d)<.00001,"unchanged medium and long")
     range_count+=1
    prev=power
    h.reset_input()
   # Normal deliberate swipes, including a final UP without MOVE.
   for coalesced in [false,true]:
    for d in [.27,.45,.65,.85,1.28,1.55]:
     var u=p+ray*h.safe_short*h.TRAVELS[mode]*d/1.55
     h.finger(2,p,true)
     if not coalesced:h.motion(2,u)
     h.finger(2,u,false)
     ok(h.g.in_motion and h.g.turn==1 and absf(h.last_shot.length()-d)<.00001,"intentional swipe")
     h.click("undo")
  ok(accidental==0 and quick==0,"no 10px jitter or pull-back shot")
  outcomes.append([mode,accidental,total,quick,jitter,range_count])
 print("TAP [travel, accidental, total, partial-return accidental, partial-return total, unchanged] ",outcomes)
 print("SAFETY ",n," checks, ",err," failed")
 h.free()
 quit(int(err>0))

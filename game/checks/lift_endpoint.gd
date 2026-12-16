extends SceneTree
## Reproduce variable event packing. All trials have literal identical endpoints;
## only last reported MOVE position changes, not the actual finger release position.
const TR=preload("res://checks/route_tolerance.gd")
var h
var checks=0
var bad=0
var mounted=false
var tries=0
var baseline=0
var full=true
var mismatch=0
var finished=0
var guarded=0
func _initialize():call_deferred("begin")
func ck(ok,note):
 checks+=1
 if not ok:
  bad+=1
  if bad<=5:printerr("BAD ",note)
func touch(pt,down):
 var e=InputEventScreenTouch.new()
 e.index=1
 e.pressed=down
 e.position=pt
 root.push_input(e,true)
func drag(p,last):
 var e=InputEventScreenDrag.new()
 e.index=1
 e.relative=p-last
 e.position=p
 root.push_input(e,true)
func move_shot(v,missing,part):
 var base=h.hud.safe.get_center()
 var length=v.length()
 var u=base+v*h.safe_short/720.
 var pen=u-v.normalized()*minf(length*.40,missing)*h.safe_short/720.
 touch(base,true)
 if part>0:
  var prev=base
  for k in part:
   var pt=pen if k==part-1 else base.lerp(pen,float(k+1)/part)
   drag(pt,prev)
   prev=pt
 touch(u,false)
func finish():
 for i in 256:
  if not h.g.in_motion:return
  h._process(.045)
 ck(false,"stalled")
func begin():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 root.size=Vector2i(1280,720)
 await process_frame
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.guide=false
 h.music_on=false
 h.sound_on=false
 h.vibration=false
 h.assist=true
 h.travel=1
 h.resize()
 mounted=OS.get_environment("STUDY_BASELINE")=="1"
 for mode in [[0,0.],[1,0.],[1,.8],[2,.4],[3,.8],[6,1.],[12,1.6],[16,2.2],[24,2.7],[42,2.96],[8,4.0]]:
  var good=0
  var stages=0
  var differential=0
  var launches=0
  var abs_err=0.
  var same_first=0
  for row in TR.CASES:
   h.load_chapter(row[1])
   h.hud.queue_redraw()
   await process_frame
   await process_frame
   var stroke_i=0
   var pass_mark=true
   for step in row[3]:
    if h.g.won:break
    var v=Vector2(step.x,step.y)
    var prism=h.Palm.new()
    prism.configure(1000./(h.safe_short*h.TRAVELS[h.travel]),h.sw,h.safe_short*.018)
    var base=h.hud.safe.get_center()
    prism.down(1,base,true,0.)
    prism.move(1,base+v*h.safe_short/720.,10.)
    var wish=h.Lens.attract(h.g,prism.up(1,false,10.),h.assist)
    move_shot(v,mode[1],mode[0])
    ck(h.g.in_motion,"single release "+row[0])
    if not h.g.in_motion:break
    var error=wish.distance_to(h.last_shot)
    launches+=1
    if error>.00001:
     differential+=1
     abs_err=maxf(abs_err,absf(wish.length()-h.last_shot.length()))
    finish()
    if not (h.g.get_left()==step.z and int(h.g.bridge_open)==step.w and not h.g.foul):pass_mark=false
    if stroke_i==0 and pass_mark:same_first+=1
    stroke_i+=1
   if h.g.won:good+=1
   if h.g.won and h.Trails.earned(h.g)==row[2]:stages+=1
  print("LIFT moves=",mode[0]," px=",mode[1]," exact=",launches-differential,"/",launches," peak_delta=",snappedf(abs_err,.00001)," opening=",same_first,"/24 clears=",good,"/24 stamps=",stages,"/24")
  tries+=launches
  mismatch+=differential
  finished+=stages
  if not mounted:
   ck(stages==24,"route drift "+str(mode))
   ck(differential==0,"misread pointer "+str(mode))
 # After a held vector, lateral drift, light withdrawal or an interrupted tap
 # must retain course or cancel. The cue must not fire twice.
 h.load_chapter(0)
 h.assist=false
 h.guide=false
 h.precise=true
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 var center=h.hud.safe.get_center()
 for i in 24:
  for slip in [.2,.5,1.,1.8,2.66]:
   for way in [-PI/2.,PI/2.,PI]:
    var q=Vector2.RIGHT.rotated(TAU*i/24.)*h.safe_short*.12
    var p=center+q
    touch(center,true)
    drag(center+q*.6,center)
    drag(p,center+q*.6)
    var before=h.aim.pulling
    touch(p+q.normalized().rotated(way)*slip*h.safe_short/720.,false)
    ck(h.draft==before and h.g.turn==0,"held drift")
    h.reset_input()
    guarded+=1
 h.queue_free()
 for i in 12:await process_frame
 print("LIFTED shots=",tries," changed=",mismatch," stamped=",finished,"/264 lateral_or_bent=",guarded," checks=",checks," bad=",bad)
 quit(int(bad>0))

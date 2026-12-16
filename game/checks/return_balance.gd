extends SceneTree
## Real UI gesture test. The initial cases are intentionally centred near a
## reference line. On a miss, use only the displayed advice to correct a
## continuous horizontal drag. No course data is available to rescue().
const ROUTES={
 "12_red":[[-21,33],[-5,49],[-91,-2],[-60,-4],[-2,-21],[91,3],[61,0],[-1,-26],[-90,-2]],
 "12_gold":[[-21,33],[-8,25],[-89,0],[-60,5],[-1,19],[90,2],[61,5],[-1,19],[-91,-2]]
}
var h
var n=0
var failures=0
var fired=0
func _initialize():call_deferred("run")
func ck(ok,msg):
 n+=1
 if not ok:
  failures+=1
  if failures<14:printerr("FAIL ",msg)
func touch(q,down):
 var e=InputEventScreenTouch.new()
 e.index=4;e.position=q;e.pressed=down
 root.push_input(e,true)
func move(q,prev):
 var e=InputEventScreenDrag.new()
 e.index=4;e.position=q;e.relative=q-prev
 root.push_input(e,true)
func play(line,loss,up_full):
 var start=Vector2(535.,290.)*h.safe_short/576.
 var observed=start+(line-line.normalized()*loss)*h.safe_short/576.
 var end=start+line*h.safe_short/576. if up_full else observed
 var turn=h.g.turn
 touch(start,true)
 var p=start
 for part in [1,2,3,4]:
  var step=start.lerp(observed,float(part)/4.) if part<4 else observed
  move(step,p)
  p=step
 touch(end,false)
 ck(h.g.turn==turn+1 and h.g.in_motion,"input rejected")
 fired+=1
 for i in 270:
  if not h.g.in_motion:break
  h._process(.05)
 ck(not h.g.in_motion,"timeout")
var output=OS.get_environment("OUT_PATH")
var gl=DisplayServer.get_name()!="headless"
var probe_step=13.
var seen=0
var successful=0
func frame(label=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if gl and label!="" and output!="":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output+"/"+label+".png")
func tap(key):
 ck(h.hud.hitmap.has(key),key)
 if not h.hud.hitmap.has(key):return
 var p=h.hud.hitmap[key].get_center()
 touch(p,true)
 touch(p,false)
 await frame()
func rescue(label):
 var board=h.g.snapshot()
 var scope=h.film.duplicate()
 var original=h.draft
 seen+=1
 var msg=h.hud.shown_cue
 if not ("向左慢滑" in msg or "向右慢滑" in msg):return ["no_note",msg]
 if gl:await frame(label+"_initial")
 var center=h.hud.safe.get_center()
 var last=center
 touch(center,true)
 for k in ceili(278./probe_step):
  var move_by=Vector2.RIGHT*probe_step*h.safe_short/576.
  if "向左慢滑" in msg:move_by*=-1.
  elif not "向右慢滑" in msg:
   touch(last,false)
   return ["lost_"+str(k),msg]
  var pt=last+move_by
  move(pt,last)
  last=pt
  await frame(label+"_sliding" if k==3 else "")
  msg=h.hud.shown_cue
  ck(h.g.snapshot()==board and h.film==scope,"silent play")
  if "有珠入灯" in msg:
   touch(last,false)
   await frame(label+"_aligned")
   ck("有珠入灯" in h.hud.shown_cue and h.has_draft(),"lost cue after up")
   ck(absf(h.draft.length()-original.length())<.0001,"added power")
   await tap("confirm")
   for q in 250:
    if not h.g.in_motion:break
    h._process(.04)
   ck(h.g.get_left()==2 and h.g.turn==3,"did not score on confirm")
   successful+=1
   return ["rescued",k+1]
 touch(last,false)
 return ["exhausted",msg]
func run():
 if not preload("res://checks/Fresh.gd").ready():quit(3);return
 if OS.get_environment("STEP_PX")!="":probe_step=clampf(float(OS.get_environment("STEP_PX")),7.,24.)
 if not gl and OS.get_environment("LAYOUT")=="":root.size=Vector2i(1280,576)
 await process_frame
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.travel=1
 h.assist=true
 h.guide=true
 h.precise=false
 h.sound_on=false
 h.music_on=false
 h.music.stop()
 h.vibration=false
 h.hud.measure_override=280 if root.size.x==root.size.y else 360
 h.resize()
 print("screen=",root.size," short=",h.safe_short," sw=",h.sw," step=",probe_step)
 var samples=[0.,.4,.8,1.2,1.6,2.,2.25]
 for sign_x in [1.,-1.]:
  for key in ["12_red","12_gold"]:
   var results={}
   var attempts=[]
   var total=0
   var name=key+("_short" if sign_x==1. else "_long")
   for i in ([0.] if gl else samples):
    for j in ([1.6] if gl else samples):
     total+=1
     h.load_chapter(11)
     await frame()
     for index in 3:
      var line=ROUTES[key][index]
      play(Vector2(line[0],line[1]),[i,j,0.][index]*sign_x,false)
     await frame()
     ck(h.g.bridge_open and h.g.turn==3,"not at setup")
     if failures:break
     if h.g.get_left()<3:
      results["first"]=results.get("first",0)+1
      continue
     await tap("undo")
     await tap("reaim")
     var report=await rescue(name)
     results[report[0]]=results.get(report[0],0)+1
     if report[0]=="rescued":attempts.append(report[1])
     elif i==0.:print("DEVIATION ",name," ",i," ",j," ",report)
     h.reset_input()
    if failures:break
   print("DRAFT ",name," trials=",total," outcomes=",results," span=",[attempts.min(),attempts.max()] if not attempts.is_empty() else [])
   if failures:break
  if failures:break
 if not gl and root.size==Vector2i(1280,576):ck(seen==133 and successful==133,"retained accessibility grid")
 print("BALANCE observed=",seen," saved=",successful," checks=",n," failures=",failures)
 h.queue_free()
 for i in 18:await process_frame
 quit(int(failures>0))

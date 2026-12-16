extends SceneTree
## Verify a real missed shot can be pulled back into a deliberate new shot.
var h
var n=0
var fails=0
var strokes=0
var folder=OS.get_environment("OUT_PATH")
func ck(state,msg):
 n+=1
 if not state:
  fails+=1
  if fails<20:printerr("FAIL ",msg)
func frame(label=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 for k in h.hud.hitmap:
  var bounds=h.hud.hitmap[k]
  ck(h.hud.safe.encloses(bounds),"contained "+k)
  ck(minf(bounds.size.x,bounds.size.y)*h.hud.safe_dp/h.safe_short>=47.99,"reach "+k)
  for j in h.hud.hitmap:
   if j!=k:ck(not h.hud.hitmap[j].intersects(bounds),"gap "+k+" "+j)
 if folder!="" and label!="" and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(folder+"/"+label+".png")
func touch(p,down,i=7):
 var e=InputEventScreenTouch.new()
 e.index=i
 e.position=p
 e.pressed=down
 root.push_input(e,true)
func tap(k):
 if not h.hud.hitmap.has(k):
  ck(false,"button "+k+" on "+h.panel)
  return
 var pos=h.hud.hitmap[k].get_center()
 touch(pos,true)
 touch(pos,false)
func drag(delta):
 var p=h.hud.safe.get_center()
 touch(p,true)
 for i in 4:
  var e=InputEventScreenDrag.new()
  e.position=p+delta*(i+1)/4.
  e.index=7
  root.push_input(e,true)
 touch(p+delta,false)
func shoot(v):
 var d=Vector2(v.x,v.y*h.sw).normalized()*v.length()/h.P.LIMIT*h.safe_short*h.TRAVELS[h.travel]
 drag(d)
func finish():
 for i in 120:
  h._process(.055)
  if not h.g.in_motion and (not h.g.won or h.panel=="win"):break
func _initialize():call_deferred("run")
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.vibration=false
 h.sound_on=false
 h.music_on=false
 h.music.stop()
 h.assist=false
 var sizes=[Vector2i(1280,576),Vector2i(1280,720),Vector2i(1280,800),Vector2i(1280,960),Vector2i(1200,960),Vector2i(1080,960),Vector2i(976,976)]
 if DisplayServer.get_name()!="headless":sizes=[root.size]
 for size in sizes:
  root.size=size
  await process_frame
  await process_frame
  for density in [280.,320.,360.]:
   if DisplayServer.get_name()!="headless" and density!=280.:continue
   h.hud.measure_override=density
   for each in [0,1,2]:
    h.travel=each
    h.guide=each!=0
    h.precise=false
    var note=each==1
    h.load_chapter(1)
    await frame()
    var goal=Vector2(0.,.41372317)
    var wrong=Vector2(0.,.56).rotated(.085)
    shoot(wrong)
    finish()
    ck(h.g.turn==1 and not h.g.bridge_open,"setup misses")
    var recorded=h.last_shot
    await frame("01-miss" if note else "")
    tap("undo")
    await frame("02-recover" if note else "")
    ck(h.g.turn==0 and h.recalled==recorded and h.logbook.is_empty(),"exact undo")
    h.yaw=.50
    h.zoom=1.25
    h.update_view()
    await frame()
    tap("center")
    await frame()
    tap("reaim")
    await frame("03-finetune" if note else "")
    ck(h.draft==recorded and not h.precise and h.editing_last and h.g.turn==0,"no automatic shot")
    ck(h.guide==not h.prediction.is_empty(),"guide preference")
    var correction=Vector2(recorded.angle_to(goal)/.80,(h.P.power(recorded.length())-h.P.power(goal.length()))/1.72)*h.safe_short
    drag(correction)
    await frame("04-corrected" if note else "")
    ck(h.g.turn==0 and h.draft.distance_to(goal)<.00001 and h.editing_last,"micro-adjust no auto shot")
    tap("confirm")
    finish()
    ck(h.g.turn==1 and h.g.bridge_open and h.film.size()==1,"retried by hand")
    ck(not h.precise and not h.has_draft() and not h.can_recapture(),"preferences unchanged")
    await frame("05-bridge" if note else "")
    shoot(Vector2(-1.28,0.))
    finish()
    ck(h.g.turn==2 and h.g.won and h.best[1]==2,"normal mode returns")
    strokes+=3
    h.load_chapter(4)
    await frame()
    shoot(Vector2(-.6,.30))
    await frame()
    tap("undo")
    await frame()
    tap("reaim")
    await frame()
    tap("withdraw")
    ck(not h.has_draft() and h.g.turn==0 and h.can_recapture(),"withdraw")
    await frame()
    tap("reaim")
    var point=h.hud.safe.get_center()
    touch(point,true)
    touch(point+Vector2(220,0),true,8)
    touch(point,false)
    touch(point+Vector2(220,0),false,8)
    ck(not h.has_draft() and h.g.turn==0 and h.can_recapture(),"pinch does not shoot")
    await frame()
    tap("reaim")
    h.back()
    ck(not h.has_draft() and h.g.turn==0,"back cancels hold")
    h.load_chapter(5)
    ck(not h.can_recapture(),"no stale chapter")
 print("RETAKE ",n," assertions, ",strokes," attempted strokes, ",fails," failures")
 h.queue_free()
 for i in 5:await process_frame
 quit(int(fails>0))

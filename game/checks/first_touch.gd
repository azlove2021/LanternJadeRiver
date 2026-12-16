extends SceneTree
## Synthetic gesture follows the on-screen fingertip, without route vectors.
var h
var n=0
var failed=0
var frames=0
var shots=0
var folder=OS.get_environment("OUT_PATH")
func ok(v,label):
 n+=1
 if not v:
  failed+=1
  if failed<25:printerr("FAIL ",label)
func draw(name=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 frames+=1
 if folder!="" and name!="" and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(folder+"/"+name+".png")
func _initialize():call_deferred("run")
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.vibration=false
 h.assist=true
 h.guide=true
 var screens=[Vector2i(1280,576),Vector2i(1280,800),Vector2i(1280,960),Vector2i(976,976)]
 if DisplayServer.get_name()!="headless":screens=[root.size]
 for size in screens:
  root.size=size
  await process_frame
  await process_frame
  print("VISIBLE ",root.get_visible_rect().size," screen ",size)
  for i in 12:
   h.load_chapter(i)
   h.t=h.open_at+1.94
   await draw("chapter%02d"%(i+1))
   for id in h.hud.visible_tags:
    ok(not h.hud.near_ball(h.hud.visible_tags[id],true),"legible tag "+id)
   if h.g.board.has("switch_pos"):
    ok(h.hud.visible_tags.size()>0,"switch tag "+str(i+1))
   if i==2:ok(h.hud.visible_tags.has("传力白珠"),"relay tag")
  for id in [0,1]:
   for mode in 3:
    h.best.fill(0)
    h.travel=mode
    h.load_chapter(id)
    h.t=h.open_at+2.47
    await draw()
    var a=h.hud.gesture_from
    var b=h.hud.gesture_to
    ok(h.hud.gesture_box.has_area(),"instruction visible "+str(id)+" "+str(mode)+" "+str(size))
    ok(not h.hud.near_ball(h.hud.gesture_box,true),"hand outside marbles")
    h.finger(1,a,true)
    h.motion(1,b)
    await draw("force%02d"%(id+1) if mode==1 else "")
    ok(not h.hud.gesture_box.has_area(),"hint yields to touch")
    ok(absf(h.P.power(h.current_pull().length())-(.60 if id==0 else .205))<.001,"correct dial")
    h.finger(1,b,false)
    for frame in 150:
     h._process(.055)
     if not h.g.in_motion:break
    ok(h.g.turn==1 and (h.g.won if id==0 else h.g.bridge_open),"literal fingertip solves")
    shots+=1
    h.load_chapter(id)
    h.best[id]=1
    h.t=h.open_at+2.
    await draw()
    ok(not h.hud.gesture_box.has_area(),"not repeated for returning player")
 print("FINGERTIP ",n," assertions; ",frames," draws; ",shots," strokes; ",failed," failures")
 # Mixer owns the last voice until the next mix cycles on desktop.
 h.queue_free()
 for i in 5:await process_frame
 quit(int(failed>0))

extends SceneTree
## Return directly from the challenge map to the unclaimed seal. Full touch
## path: no predefined unlock fixture and no records injected by the test.
const Routes=preload("res://checks/route_tolerance.gd")
var h
var folder=OS.get_environment("OUT_PATH")
var n=0
var errors=0
var taps=0
var releases=0
var routes={}
func ck(ok,reason):
 n+=1
 if not ok:
  errors+=1
  if errors<10:printerr("FAIL ",reason," page=",h.panel," chapter=",h.level+1)
func draw(tag=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if folder!="" and tag!="" and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(folder+"/"+tag+".png")
func _initialize():call_deferred("go")
func touch(p,pressed,id=1):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.pressed=pressed
 e.position=p
 root.push_input(e,true)
func slide(start,to):
 var e=InputEventScreenDrag.new()
 e.index=1
 e.position=to
 e.relative=to-start
 root.push_input(e,true)
func hit(key,low=false):
 await draw()
 ck(h.hud.hitmap.has(key),"missing "+key)
 if not h.hud.hitmap.has(key):return
 var r=h.hud.hitmap[key]
 var p=r.get_center()
 if low:p.y=r.end.y-9.*h.hud.fit
 ck(h.hud.hovered(p)==key,"hit owner "+key)
 touch(p,true)
 touch(p,false)
 taps+=1
 await draw()
func play(route):
 var row=routes[route]
 ck(h.panel=="play" and h.level==row[1] and h.g.turn==0,"chapter entered")
 for v in row[3]:
  var p=h.hud.safe.get_center()
  var desired=p+Vector2(v.x,v.y)*h.safe_short/720.
  touch(p,true)
  var penultimate=desired-(desired-p).normalized()*1.7*h.safe_short/720.
  slide(p,penultimate)
  touch(desired,false)
  ck(h.g.in_motion,"accepted "+route)
  releases+=1
  if releases==1:
   var snap=h.g.snapshot()
   touch(p,true)
   slide(p,p+Vector2(50.,70.))
   touch(p+Vector2(50.,70.),false)
   ck(h.wait_for_stop and not h.aim.armed and h.g.snapshot()==snap,"rolling never queues")
   await draw("busy")
   ck("停稳再弹" in h.hud.shown_cue,"rolling cue")
  for frame in 300:
   h._process(.05)
   if not h.g.in_motion and h.glow_delay<=0.:break
  ck(not h.wait_for_stop,"canceled stale hint")
 ck(h.g.won and h.panel=="win","win "+route)
 ck(h.g.turn==row[3].size(),"one shot per gesture")
 ck(h.awards[row[1]]&row[2]==row[2],"target stamp")
func open_game():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.music_on=false
 h.vibration=false
 h.music.stop()
 h.hud.measure_override=float(OS.get_environment("DP_SHORT")) if OS.has_environment("DP_SHORT") else 280.
 h.resize()
 await draw()
func go():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 if DisplayServer.get_name()=="headless":
  root.size=Vector2i(976,976)
  await process_frame
 for row in Routes.CASES:routes[row[0]]=row
 await open_game()
 await hit("options")
 ck(h.hud.large_print,"initial reading size")
 await hit("reading")
 await hit("resume")
 await hit("map")
 await hit("page_1")
 ck(h.nav.page==1 and h.panel=="map","second volume")
 await hit("level8",true)
 ck(h.tracking.is_empty(),"first play: no forced challenge")
 await play("9_gold")
 await hit("map")
 await draw("first_seal")
 ck(h.next_mark(8).get("name","")=="藏金","missing alternative")
 await hit("level8",true)
 ck(h.tracking.get("name","")=="藏金","replay tracks missing mark")
 await draw("pursuit")
 await play("9_both")
 await hit("map")
 ck(h.next_mark(8).is_empty(),"all rewards, no more missing")
 await hit("level8",true)
 ck(h.tracking.is_empty(),"free replay")
 await hit("options")
 await hit("reading")
 ck(h.hud.large_print,"restore large text")
 await hit("resume")
 await hit("map")
 await hit("level11",true)
 await play("12_red")
 await hit("map")
 await draw("mixed")
 await hit("level11",true)
 ck(h.tracking.get("name","")=="灯河","last alternative")
 await play("12_gold")
 await hit("map")
 await draw("complete")
 ck(h.Trails.count_marks(h.awards)==4 and h.next_mark(11).is_empty(),"four seals")
 var saved=h.awards.duplicate()
 h.queue_free()
 for i in 10:await process_frame
 await open_game()
 ck(h.awards==saved and h.hud.large_print,"restart seals and reading preference")
 ck(h.next_mark(8).is_empty() and h.next_mark(11).is_empty(),"restart no repeat")
 h.queue_free()
 for i in 14:await process_frame
 print("RETURN assertions=",n," menu_taps=",taps," strokes=",releases," failed=",errors)
 quit(int(errors>0))

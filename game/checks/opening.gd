extends SceneTree
var host
var good=0
var failed=0
var out=OS.get_environment("OUT_PATH")
func _initialize():
 call_deferred("run")
func expect(ok,reason):
 if ok:good+=1
 else:
  failed+=1
  printerr("FAIL ",reason)
func shot(key):
 if not out or DisplayServer.get_name()=="headless":return
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var file=out+"/"+key+".png"
 root.get_texture().get_image().save_png(file)
func snapshot():
 return {"turn":host.g.turn,"game":host.g.snapshot(),"logbook":host.logbook.duplicate(true),"film":host.film.duplicate(true),"best":host.best.duplicate(true),"awards":host.awards.duplicate(true),"yaw":host.yaw,"zoom":host.zoom,"pivot":host.pivot,"save":FileAccess.get_file_as_bytes(host.RUNFILE).hex_encode() if FileAccess.file_exists(host.RUNFILE) else ""}
func run():
 if not preload("res://checks/Fresh.gd").ready():
  printerr("Use a fresh XDG_DATA_HOME and JADERIVER_TEST_PROFILE=isolated")
  quit(2)
  return
 host=load("res://River.tscn").instantiate()
 root.add_child(host)
 host.set_process(false)
 host.music.stop()
 host.sound_on=false
 for k in 32:
  host.load_chapter(k)
  host.yaw=.34
  host.zoom=1.28
  host.pivot=Vector2(-.32,.52)
  host.update_view()
  host.checkpoint_run()
  for phase in 2:
   if phase:
    host.start_shot(Vector2(.264,-.01))
    for i in 125:
     if not host.g.in_motion:break
     host._process(.035)
   var before=snapshot()
   host.click("help")
   expect(host.opening_allowed(),str(k)+" available")
   if k==0 and not phase:await shot("a_lesson")
   host.click("watch")
   expect(host.opening!=null and host.panel=="lesson",str(k)+" new instance")
   expect(host.opening.state!=host.g,str(k)+" distinct simulation")
   host.finger(7,Vector2(720,530),true)
   host.finger(8,Vector2(924,532),true)
   host.motion(7,Vector2(667,505))
   host.motion(8,Vector2(1102,485))
   host.finger(7,Vector2(667,505),false)
   host.finger(8,Vector2(1102,485),false)
   for i in 260:
    if host.opening.finished:break
    host._process(.034)
    if i==58 and not phase:await shot("b_lesson_%d"%(k+1))
   var lesson=host.opening
   expect(lesson.finished,str(k)+" tutorial reached teaching point")
   expect((k>=8 or not "goal" in lesson.events) and not lesson.state.won,str(k)+" no completed solution")
   if k in [1,4,7]:expect(lesson.state.bridge_open,str(k)+" demonstrates bridge")
   if k==5:expect("bank" in lesson.events,"VI bank shown")
   if k==2:expect(lesson.hits==2,"III two clicks shown")
   if k==0:expect(lesson.hits==1,"I first contact")
   if not phase:await shot("c_impact_%d"%(k+1))
   host.click("watch")
   expect(host.opening!=lesson and host.opening.t==0.,str(k)+" clean restart")
   host._process(.04)
   if phase:host.back()
   else:host.click("my_turn")
   expect(host.opening==null and host.panel=="play",str(k)+" returns")
   expect(snapshot()==before,str(k)+" exact state and saves restored")
   expect(not host.aim.armed and host.aim.fingers.is_empty(),str(k)+" no accidental input")
   if phase:
    host.click("undo")
    expect(host.g.turn==0 and host.logbook.is_empty(),str(k)+" historic undo remains")
 host.queue_free()
 await process_frame
 print("OPENING ",good," passed, ",failed," failed.")
 quit(int(failed!=0))


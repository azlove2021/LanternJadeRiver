extends SceneTree
var h
var n=0
var fails=0
var visible
var save_dir=OS.get_environment("OUT_PATH")
func check(condition,label):
 n+=1
 if not condition:
  fails+=1
  printerr("FAIL ",label)
 else:print("OK ",label)
func frame(name=""):
 await process_frame
 await process_frame
 if visible and name!="" and save_dir!="":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(save_dir+"/"+name+".png")
func touch(which,p,on=true):
 var e=InputEventScreenTouch.new()
 e.index=which
 e.position=p
 e.pressed=on
 root.push_input(e,true)
func move(which,p):
 var e=InputEventScreenDrag.new()
 e.index=which
 e.position=p
 root.push_input(e,true)
func click(id):
 if not h.hud.hitmap.has(id):
  check(false,"missing target: "+id)
  return
 var pt=h.hud.hitmap[id].get_center()
 touch(4,pt)
 touch(4,pt,false)
func swipe(etc):
 var pt=h.hud.safe.get_center()+Vector2(-215,36)*h.hud.fit
 touch(1,pt)
 move(1,pt+etc)
 touch(1,pt+etc,false)
func _initialize():
 if not preload("res://checks/Fresh.gd").ready():quit(3);return
 visible=DisplayServer.get_name()!="headless"
 call_deferred("start")
func start():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.load_chapter(0)
 h.precise=false
 h.sound_on=false
 h.music_on=false
 h.music.stop()
 h.guide=true
 h.assist=true
 h.travel=1
 h.resize()
 await frame()
 click("options")
 await frame("a_options")
 click("precision")
 await frame("b_checkbox")
 click("resume")
 await frame("c_before")
 check(h.precise and h.panel=="play","precision enabled through settings")
 swipe(Vector2(0,h.safe_short*.13))
 await frame("d_hold")
 check(h.has_draft() and h.g.turn==0,"release holds, no shot")
 check(h.prediction.get("won",false),"held preview predicts lamp")
 var draft=h.draft
 swipe(Vector2(.10*h.safe_short,0.))
 await frame("e_angle")
 check(is_equal_approx(h.draft.length(),draft.length()) and absf(draft.angle_to(h.draft)-.08)<.0001,"angle independent")
 var start=h.draft
 swipe(Vector2(0.,.04*h.safe_short))
 await frame("f_fine")
 check(h.draft.length()<start.length() and absf(h.draft.angle_to(start))<.0001,"force independent")
 click("withdraw")
 await frame()
 check(not h.has_draft() and h.g.turn==0,"withdraw discards locked shot")
 swipe(Vector2(0,h.safe_short*.13))
 await frame()
 touch(11,Vector2(770,520))
 touch(12,Vector2(1140,550))
 touch(11,Vector2(750,500),false)
 touch(12,Vector2(1020,510),false)
 await frame()
 check(not h.has_draft() and h.g.turn==0,"second finger cancels draft")
 swipe(Vector2(0,h.safe_short*.13))
 await frame()
 h.resize()
 await frame()
 check(not h.has_draft() and h.g.turn==0,"resize discards hold")
 swipe(Vector2(0,h.safe_short*.13))
 await frame()
 h.back()
 await frame()
 check(not h.has_draft() and h.g.turn==0,"back discards hold")
 swipe(Vector2(0,h.safe_short*.13))
 await frame()
 click("confirm")
 check(h.g.turn==1 and h.g.in_motion,"confirmation enters once")
 for i in 240:h._process(.016)
 await frame("g_outcome")
 check(h.g.won and h.panel=="win" and h.g.turn==1,"same preview and real win")
 click("replay")
 await frame("h_film")
 check(h.replaying and h.film.size()==1,"replay entrance")
 for i in 300:h._process(.016)
 await frame()
 check(not h.replaying and h.g.won and h.g.turn==1,"replay restores final")
 click("retry")
 await frame()
 h.precise=false
 h.assist=false
 for i in [0,1,2]:
  h.travel=i
  h.resize()
  for theta in [0.,.4,PI/2,PI,-.91]:
   var delta=Vector2.RIGHT.rotated(theta)*h.TRAVELS[i]*h.safe_short*.68
   var pt=h.hud.safe.get_center()
   touch(0,pt)
   move(0,pt+delta)
   check(absf(h.current_pull().length()-h.P.LIMIT*.68)<.0001,"distance invariant %d/%f"%[i,theta])
   check(absf(h.current_pull().angle_to(Vector2(delta.x,delta.y/h.sw)))<.0001,"angle conversion %d/%f"%[i,theta])
   move(0,pt)
   touch(0,pt,false)
   check(h.g.turn==0,"cancel return")
 print("HAND_FEEL ",n," checks, ",fails," failed")
 h.queue_free()
 await process_frame
 quit(int(fails>0))

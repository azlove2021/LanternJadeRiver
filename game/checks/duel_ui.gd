extends SceneTree
const Moon=preload("res://MoonMatch.gd")
var h
var fail=0
var n=0
var frames=0
var out=OS.get_environment("OUT_PATH")
func _initialize():call_deferred("run")
func ck(v,msg):
 n+=1
 if not v:
  fail+=1
  printerr("FAIL ",msg)
func snap(id=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 frames+=1
 for key in h.hud.hitmap:
  var a=h.hud.hitmap[key]
  ck(h.hud.safe.grow(1.).encloses(a),"%s %s not inside %s: %s"%[id,key,h.hud.safe,a])
  for other in h.hud.hitmap:
   if other==key:continue
   ck(not a.intersects(h.hud.hitmap[other]),"%s %s overlaps %s"%[id,key,other])
 if id!="":
  var buttons=[]
  var scale=Vector2(root.size)/root.get_visible_rect().size
  for key in h.hud.hitmap:buttons.append(key+str((h.hud.hitmap[key].get_center()*scale).round()))
  print("HUD ",id,": "," ".join(buttons))
  if out!="" and DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(out+"/"+id+".png")
func button(key):
 if not h.hud.hitmap.has(key):
  ck(false,"No button "+key+" @"+h.panel)
  return
 var p=h.hud.hitmap[key].get_center()
 h.finger(3,p,true)
 h.finger(3,p,false)
func rest():
 for i in 100:
  if not h.g.in_motion:break
  h._process(.05)
 ck(not h.g.in_motion,"stopped")
func pull(v):
 var anchor=h.hud.safe.get_center()+Vector2(176.,60.)*h.hud.fit
 var dir=v.normalized().rotated(h.yaw)
 var end=anchor+Vector2(dir.x,dir.y*h.sw).normalized()*v.length()*h.safe_short*h.TRAVELS[h.travel]/h.P.LIMIT
 h.finger(7,anchor,true)
 h.motion(7,end)
 return end
func state():
 var paths=["user://lantern.cfg","user://lantern.cfg.bak","user://lantern-run.bin"]
 var s=[]
 for f in paths:s.append(FileAccess.get_sha256(f) if FileAccess.file_exists(f) else "-")
 return s
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 if DisplayServer.get_name()=="headless":
  var size=OS.get_environment("TEST_SIZE").split("x")
  if size.size()==2:root.size=Vector2i(int(size[0]),int(size[1]))
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.vibration=false
 h.music_on=false
 h.music.stop()
 h.menu_melody.stop()
 h.hud.measure_override=float(OS.get_environment("DP_SHORT"))
 h.resize()
 h._process(.05)
 await snap("00-entrance")
 button("start")
 await snap("00-play")
 var q=pull(Vector2(.24,.41))
 h.finger(7,q,false)
 rest()
 ck(h.g.turn==1 and not h.g.won,"unfinished first story")
 var original=h.g
 var before=state()
 var baseline=h.g.snapshot()
 var previous=h.film.duplicate()
 await snap()
 button("home")
 await snap("01-home")
 button("duel")
 await snap("01-lobby")
 button("duel_lab")
 await snap("02-private")
 button("duel_jump")
 await snap("03-jump")
 button("jump_0")
 await snap("04-practice")
 q=pull(Vector2(0.,lerpf(.12,1.55,.60)))
 h.finger(7,q,false)
 rest()
 for i in 24:h._process(.06)
 ck(h.panel=="win" and h.g.won and not h.trial.is_empty(),"practice clear")
 await snap("05-clear")
 button("end_trial")
 ck(h.trial.is_empty() and h.g==original and h.g.snapshot()==baseline and h.film==previous and h.best[0]==0,"trial restored")
 ck(state()==before,"no trial writes")
 await snap()
 ck(h.panel=="duel_jump","returns to trial selector")
 button("duel_back")
 await snap()
 button("blue_more")
 button("red_less")
 button("duel2")
 button("lab_play")
 await snap("06-seeded")
 ck(h.duel!=null and h.duel.sandbox and h.duel.sums==[4,3] and h.duel.strength==2,"seeded match")
 button("duel_help")
 await snap("07-pause")
 var phase=h.duel.stage
 var time=h.duel.elapsed
 for i in 20:h._process(.08)
 ck(h.duel.elapsed==time and h.duel.stage==phase,"paused")
 button("duel_home")
 await snap("08-leave")
 button("duel_quit")
 await snap()
 ck(h.g==original and h.g.snapshot()==baseline and h.film==previous and state()==before,"duel restore")
 button("duel")
 await snap()
 button("duel0")
 button("duel_play")
 h.duel.rng.seed=179
 var d=h.duel
 await snap("09-moon")
 ck(d!=null and d.can_shoot(),"human lead")
 var cancel=pull(Vector2(0.,.62))
 h.finger(8,cancel+Vector2(92.,13.),true)
 h.motion(8,cancel+Vector2(153.,39.))
 h.finger(7,cancel,false)
 h.finger(8,cancel+Vector2(142.,22.),false)
 ck(not h.aim.armed and h.g.turn==0,"second finger cancels")
 h.center_view()
 button("duel_help")
 await snap()
 button("precision")
 button("duel_back")
 for board in 4:
  ck(d.round_no==board,"right arena")
  await snap("board%d"%board)
  for count in 4:
   var side=(board+count)%2
   ck(d.shooter==side and h.g.turn==count and h.panel=="play","turn "+str(count))
   if side==0:
    var dir=h.g.p[0]
    var stroke=Moon.stroke_for(-dir if dir.length()>.002 else Vector2.RIGHT,maxf(.35,dir.length()))
    q=pull(stroke)
    await snap("10-pull" if count==0 and board==0 else "")
    h.finger(7,q,false)
    if h.precise:
     ck(h.has_draft() and h.g.turn==count,"draft not fired")
     await snap("11-lock" if count==0 and board==0 else "")
     button("confirm")
   else:
    q=pull(Vector2(0.,.59))
    ck(not h.aim.armed,"blocked when AI")
    for j in 200:
     h._process(.05)
     if d.stage=="show":break
    ck(d.stage=="show","AI preview")
    await snap("12-red" if count==1 and board==0 else "")
    for j in 30:
     h._process(.05)
     if h.g.in_motion:break
    h.finger(7,q,false)
   ck(h.g.turn==count+1 and h.g.in_motion,"exactly one stroke")
   rest()
   await snap("13-reveal" if count==3 and board==0 else "")
  for j in 25:h._process(.06)
  ck(d.stage=="score" and h.panel=="duel_score","score panel")
  await snap("result%d"%board)
  if board!=3:button("duel_next")
 ck(h.shop.tours==1 and h.shop.balance()==(25 if d.victor()==0 else 10),"normal duel only rewards earned")
 ck(d.ledger.size()==4 and d.strikes.size()==16,"match completed")
 print("TALLY ",d.sums," ",d.hearts)
 button("duel_again")
 await snap("14-rematch")
 ck(h.duel.first==1 and h.duel.shooter==1 and h.duel.sums==[0,0],"rematch start toggles")
 h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 ck(h.panel=="duel_help","focus paused")
 h.click("duel_home")
 h.click("duel_quit")
 ck(h.g==original and h.g.snapshot()==baseline and h.film==previous and not h.precise,"restored")
 ck(h.panel=="home","returns to title")
 h.click("start")
 h.click("undo")
 ck(h.g.turn==0,"undo after no leak")
 h.queue_free()
 for i in 7:await process_frame
 print("DUEL_UI checks=",n," frames=",frames," failures=",fail)
 quit(int(fail>0))


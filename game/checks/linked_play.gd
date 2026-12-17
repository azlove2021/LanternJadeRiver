extends SceneTree
## Run this external driver with --main-pack on a byte-for-byte extract of the
## APK, two independent processes in a private loopback environment, no live
## game saves. Only side-specific simulated touch input manipulates the game.
var blue=OS.get_environment("LAN_SEAT")=="host"
var path=OS.get_environment("LAN_SYNC")
var out=OS.get_environment("OUT_PATH")
var short_dp=float(OS.get_environment("DP_SHORT"))
var key="host" if blue else "guest"
var h
var shown={}
var failures=0
var tests=0
var released=0
var results=0
var start=0
var done=false
var last_status=""
var first_open=false
func _initialize():call_deferred("run")
func ck(ok,why):
 tests+=1
 if not ok:
  failures+=1
  if failures<25:printerr("FAIL ",why)
 return ok
func draw(name=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if name=="" or shown.has(name):return
 shown[name]=true
 var keys=h.hud.hitmap.keys()
 for i in keys.size():
  var a=h.hud.hitmap[keys[i]]
  ck(h.hud.safe.grow(.08).encloses(a),"outside "+keys[i])
  ck(minf(a.size.x,a.size.y)*h.hud.safe_dp/h.safe_short>=47.89,"target "+keys[i])
  for j in i:ck(not a.intersects(h.hud.hitmap[keys[j]]),"overlap "+keys[i]+"/"+keys[j])
 print("CAPTURE ",key,"-",name," screen=",h.panel," keys=",keys)
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 ck(im.save_png(out+"/"+key+"-"+name+".png")==OK,"file "+name)
func finger(p,on):
 var event=InputEventScreenTouch.new()
 event.index=3
 event.position=p
 event.pressed=on
 root.push_input(event,true)
func tap(label):
 if not h.hud.hitmap.has(label):await draw()
 if not ck(h.hud.hitmap.has(label),"missing "+label+" on "+h.panel):return
 var q=h.hud.hitmap[label].get_center()
 ck(h.hud.hovered(q)==label,"actual hit "+label)
 finger(q,true);finger(q,false)
 await process_frame
func type_text(s):
 for i in s.length():await tap("num_"+("dot" if s[i]=="." else s[i]))
func signal_ready(filename,text):
 var file=FileAccess.open(filename,FileAccess.WRITE)
 if not ck(file!=null,"signal"):return
 file.store_string(text)
 file.close()
func game_is_empty():
 var home=OS.get_environment("XDG_DATA_HOME").simplify_path()
 if home=="" or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(home+"/"):return false
 for q in ["user://lantern.cfg","user://lantern.cfg.bak","user://lantern-run.bin"]:
  if FileAccess.file_exists(q):return false
 return true
func move():
 var d=h.duel
 var g=h.g
 var s=d.local_side
 var before=g.turn
 ck(s==int(not blue) and d.network and d.can_shoot(),"my seat")
 if d.round_no==0 and before<2:await draw("06-my-turn")
 var origin=g.p[s]
 var direction=-origin if origin.length()>.01 else Vector2.RIGHT
 if d.round_no==3 and before<2:direction=direction.rotated(.24 if blue else -.11)
 var dist=maxf(.15,origin.length()+(.088 if blue else -.27))
 var pull=d.stroke_for(direction,dist)
 var p=h.hud.safe.get_center()
 var v=Vector2(pull.x,pull.y*h.sw).normalized()*pull.length()/h.P.LIMIT*h.safe_short*h.TRAVELS[h.travel]
 var q=(p+v).round()
 finger(p,true)
 var drag=InputEventScreenDrag.new()
 drag.index=3;drag.position=q;drag.relative=q-p
 root.push_input(drag,true)
 ck(h.aim.armed and not h.prediction.is_empty() and h.prediction.paths[s][0]==origin,"crystal preview")
 if d.round_no==0 and before<2:await draw("07-my-cue")
 finger(q,false)
 ck((g.turn==before+1 if blue else d.stage=="pending"),"release accepted")
 released+=1
 print("TOUCH round=",d.round_no+1," turn=",before+1," seat=",s," drag=",q-p)
func flow():
 var d=h.duel
 var state=h.panel+" "+h.lan.phase
 if d!=null:state+=" "+str(h.lan.epoch)+" "+str(h.g.turn)+" "+d.stage
 if state!=last_status:print("STATE ",state);last_status=state
 if h.panel=="lan_error":
  ck(not blue and results==4 and shown.has("11-rematch"),"network error "+h.lan.notice)
  await draw("12-leave")
  await tap("lan_home")
  done=true
  return
 if h.panel=="lan_room" and h.lan.paired and not h.lan.own_ready:
  await draw("05-linked")
  await tap("lan_ready")
  return
 if d==null:return
 if h.lan.epoch==5:
  if not h.lan.barrier:
   ck(d.first==1 and d.shooter==1 and d.sums==[0,0],"rematch")
   await draw("11-rematch")
   if not blue:
    if not first_open:signal_ready(path+".red","1");first_open=true
   elif FileAccess.file_exists(path+".red"):
    await tap("duel_help");await draw()
    await tap("duel_home");await draw("12-leave")
    await tap("duel_quit")
    done=true
  return
 if h.panel=="duel_score" and not h.lan.own_ready:
  results+=1
  ck(d.ledger.size()==results and d.strikes.size()==4*results and h.shop.balance()==0,"network result")
  print("ROUND ",results," scores=",d.sums," ledger=",d.ledger[-1].score," hearts=",d.hearts," victor=",d.victor()," coins=",h.shop.balance())
  await draw("10-final" if results==4 else ("09-first" if results==1 else ""))
  await tap("duel_again" if results==4 else "duel_next")
  return
 if d.can_shoot() and h.panel=="play":await move()
 elif d.stage=="wait" and d.round_no==0 and not shown.has("08-wait"):await draw("08-wait")
func run():
 if not OS.has_feature("editor") or OS.has_feature("android") or OS.get_environment("JADERIVER_TEST_PROFILE")!="isolated" or not game_is_empty() or not out.is_absolute_path() or not path.is_absolute_path():
  printerr("This is a desktop-only fresh-profile integration test")
  quit(3);return
 if not FileAccess.file_exists("res://River.gdc") or FileAccess.file_exists("res://River.gd") or not OS.has_feature("duel_lab"):
  printerr("Use a matching APK resource pack, not a development script directory")
  quit(4);return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false;h.sound_on=false;h.vibration=false;h.music.stop();h.menu_melody.stop()
 h.hud.measure_override=short_dp
 h.resize()
 await draw("01-title")
 ck(h.panel=="home" and h.boards.size()==32 and h.lan.Wire.test_loop(),"private edition")
 await tap("lan")
 await draw("02-lobby")
 if blue:
  await tap("lan_host");await tap("lan_addr")
  await tap("num_clear")
  await type_text("127.0.0.1")
  await tap("lan_code");await draw("03-input")
  await tap("lan_open");await draw("04-room")
  if not ck(h.lan.phase=="listen","one host"):quit(1);return
  signal_ready(path,h.lan.code)
 else:
  await tap("lan_join");await type_text("127.0.0.1")
  await draw("03-input");await tap("lan_code")
  var code=FileAccess.get_file_as_string(path)
  if not ck(code.length()==6,"room signal"):quit(1);return
  await type_text(code);await draw("04-room")
  await tap("lan_connect")
 start=Time.get_ticks_msec()
 while not done and failures<12:
  for i in (9 if blue else 7):
   h._process(.074)
   if h.panel=="lan_error" or (h.duel!=null and h.duel.can_shoot()):break
  await flow()
  await process_frame
  if Time.get_ticks_msec()-start>460000:ck(false,"deadline");break
 ck(results==4 and released==8,"four rounds")
 ck(h.panel=="home" and h.duel==null and h.lan.phase=="off","restored")
 ck(game_is_empty() and h.shop.balance()==0 and h.g.turn==0,"no save or award")
 print("LINKED_RENDER ",key," checks=",tests," rounds=",results," releases=",released," images=",shown.size()," failures=",failures)
 quit(1 if failures>0 else 0)


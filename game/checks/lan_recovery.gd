extends SceneTree
## Desktop-only controlled interruption matrix against the signed APK's exact
## game payload. Two scenes in one process share a disposable nonempty profile.
## Their only network path is a real pair of local loopback TCP sockets.
const Wire=preload("res://LanWire.gd")
const Moon=preload("res://MoonMatch.gd")
const PHASES=["paired","one_ready","barrier","aim","drag","precision","rolling","rest_wait","guest_pending","help","leave_dialog","score","next_ready"]
var h=[]
var stored=[]
var tracked=[]
var digests={}
var checks=0
var errors=0
var rooms=0
var exits=0
var timeouts=0
func _initialize():call_deferred("run")
func ck(v,tag):
 checks+=1
 if not v:
  errors+=1
  if errors<10:printerr("FAIL room ",rooms," ",tag)
 return v
func saved():
 var out={}
 for name in DirAccess.get_files_at("user://"):
  if name.begins_with("lantern") or name.begins_with("pearl-"):
   out[name]=FileAccess.get_sha256("user://"+name)
 return out
func spawn():
 var u=load("res://River.tscn").instantiate()
 root.add_child(u)
 u.set_process(false)
 u.music_on=false;u.sound_on=false;u.vibration=false
 u.music.stop();u.menu_melody.stop()
 u.hud.measure_override=320.
 u.resize()
 return u
func solo(u,v):
 u.start_shot(v)
 for i in 140:
  u._process(.045)
  if not u.g.in_motion and u.glow_delay<=0.:break
func setup():
 h.append(spawn())
 var a=h[0]
 a.click("start")
 solo(a,Vector2(0.,1.18))
 if not ck(a.panel=="win" and a.shop.balance()==35,"solo first chapter"):return
 a.click("next")
 solo(a,Vector2(0.,.413723171))
 a.click("home")
 h.append(spawn())
 for u in h:
  ck(u.panel=="home" and u.level==1 and u.g.bridge_open and u.g.turn==1 and u.shop.balance()==35,"start with II checkpoint")
  stored.append(u.g.snapshot())
  tracked.append(u.g)
 digests=saved()
 ck(digests.size()>=3,"real save files")
func input_digits(u,s):
 for i in s.length():u.click("num_"+("dot" if s[i]=="." else s[i]))
func join():
 var a=h[0]
 var b=h[1]
 a.click("lan");a.click("lan_host");a.click("lan_addr");a.click("num_clear")
 input_digits(a,"127.0.0.1")
 a.click("lan_code");a.click("lan_open")
 if not ck(a.lan.phase=="listen" and a.lan.code.length()==6,"new room on same port"):return false
 rooms+=1
 b.click("lan");b.click("lan_join");b.click("num_clear")
 input_digits(b,"127.0.0.1");b.click("lan_code")
 input_digits(b,a.lan.code)
 b.click("lan_connect")
 for i in 120:
  a._process(.04);b._process(.04)
  if b.lan.paired:break
  await process_frame
 return ck(a.lan.paired and b.lan.paired and a.panel=="lan_room" and b.panel=="lan_room" and a.lan.wire.server==null,"two seats")
func wait_turn(n):
 var a=h[0]
 var b=h[1]
 for i in 160:
  for k in 3:
   a._process(.061)
   b._process(.046)
  if a.duel!=null and b.duel!=null and not a.lan.barrier and not b.lan.barrier and a.g.turn==n and b.g.turn==n:
   if n==4:
    if a.panel=="duel_score" and b.panel=="duel_score":return ck(a.duel.sums==b.duel.sums,"same scores")
   elif a.duel.can_shoot()!=b.duel.can_shoot() and not a.g.in_motion and not b.g.in_motion:
    return ck(a.g.p==b.g.p and h[n%2].duel.can_shoot(),"settled turn "+str(n))
  if a.panel=="lan_error" or b.panel=="lan_error":break
  await process_frame
 return ck(false,"turn timeout "+str(n))
func shoot(side):
 var u=h[side]
 var pos=u.g.p[side]
 var pull=Moon.stroke_for(-pos if pos.length()>.001 else Vector2.RIGHT,maxf(.25,pos.length()))
 u.start_shot(pull)
 return ck(u.g.in_motion if side==0 else u.duel.stage=="pending","allowed pull")
func reach(phase):
 if not await join():return false
 var a=h[0]
 var b=h[1]
 if phase=="paired":return true
 b.click("lan_ready")
 for i in 45:
  a._process(.044)
  if a.lan.remote_ready:break
  await process_frame
 if not ck(a.lan.remote_ready and not a.lan.own_ready and b.lan.own_ready,"one ready"):return false
 if phase=="one_ready":return true
 a.click("lan_ready")
 if phase=="barrier":return ck(a.duel!=null and a.lan.barrier and b.duel==null,"first scene barrier")
 if not await wait_turn(0):return false
 if phase=="aim":return true
 if phase=="drag" or phase=="precision":
  if phase=="precision":
   a.click("duel_help");a.click("precision");a.click("duel_back")
  var p=a.hud.safe.get_center()
  var q=p+Vector2(0.,.14*a.safe_short)
  a.finger(9,p,true);a.motion(9,q)
  if phase=="drag":return ck(a.aim.armed and not a.g.in_motion,"half drag")
  a.finger(9,q,false)
  return ck(a.has_draft() and not a.g.in_motion,"precision preview")
 if phase=="help" or phase=="leave_dialog":
  b.click("duel_help")
  if phase=="leave_dialog":b.click("duel_home")
  return ck(b.panel==("duel_help" if phase=="help" else "duel_leave"),"open dialog")
 if not shoot(0):return false
 if phase=="rolling":return ck(a.g.in_motion and not b.g.in_motion,"first shot on wire")
 if phase=="rest_wait":
  for i in 120:
   a._process(.071)
   if a.lan.barrier:break
  return ck(a.lan.barrier and not a.g.in_motion and b.g.turn==0,"awaiting first rest ACK")
 if not await wait_turn(1):return false
 if not shoot(1):return false
 if phase=="guest_pending":return ck(a.g.turn==1 and b.duel.stage=="pending","guest requested shot")
 if not await wait_turn(2) or not shoot(0):return false
 if not await wait_turn(3) or not shoot(1):return false
 if not await wait_turn(4):return false
 if phase=="score":return true
 b.click("duel_next")
 return ck(phase=="next_ready" and b.lan.own_ready and not a.lan.own_ready,"between scenes")
func restore():
 for step in 180:
  for u in h:u._process(.048)
  if h[0].panel=="lan_error" and h[1].panel=="lan_error":break
  await process_frame
 for side in 2:
  var u=h[side]
  if not ck(u.panel=="lan_error" and u.duel==null and u.lan.phase=="off" and u.lan.notice!="","visible disconnect"):return false
  ck(u.lan.wire.server==null and u.lan.wire.peer==null and u.lan.code.is_empty(),"sockets released")
  ck(not u.has_draft() and not u.aim.armed and not u.aim.locked and u.armed_button=="","gesture discarded")
  u.click("lan_home")
  u.finger(9,u.hud.safe.get_center(),false)
  ck(u.panel=="home" and u.g==tracked[side] and u.g.snapshot()==stored[side],"old board untouched")
  ck(not u.precise and u.shop.balance()==35 and saved()==digests,"no file/setting or balance change")
 exits+=1
 return errors==0
func exercise(phase,side,method):
 if not await reach(phase):return false
 var u=h[side]
 if method=="pause":
  u._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
  u._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 elif method=="close":
  u.lan.wire.peer.disconnect_from_host()
 else:
  var passive=h[1-side]
  var since=Time.get_ticks_msec()
  while Time.get_ticks_msec()-since<Wire.TIMEOUT_MSEC+3000:
   passive._process(.058)
   if passive.panel=="lan_error":break
   await create_timer(.12).timeout
  var delay=Time.get_ticks_msec()-since
  if not ck(passive.panel=="lan_error" and passive.lan.notice=="对方很久没有响应" and delay>=Wire.TIMEOUT_MSEC-1000,"real idle detection"):return false
  timeouts+=1
  print("IDLE silent_side=",side," wait_ms=",delay)
 return await restore()
func run():
 var home=OS.get_environment("XDG_DATA_HOME").simplify_path()
 if not Wire.test_loop() or FileAccess.file_exists("res://River.gd") or not FileAccess.file_exists("res://River.gdc"):
  printerr("Run the original APK payload in the isolated desktop test profile.")
  quit(3);return
 if not home.is_absolute_path() or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(home+"/") or not saved().is_empty():
  printerr("A fresh, isolated temporary profile is required.")
  quit(3);return
 setup()
 if errors:quit(1);return
 for phase in PHASES:
  for method in ["pause","close"]:
   for seat in 2:
    if not await exercise(phase,seat,method):
     printerr("MATRIX_STOP phase=",phase," side=",seat," method=",method)
     quit(1);return
  print("INTERRUPTION ",phase," pause=both close=both exits=",exits)
 if "--idle" in OS.get_cmdline_user_args():
  for seat in 2:
   if not await exercise("aim",seat,"idle"):quit(1);return
  ck(timeouts==2,"both timeout directions")
 for u in h:u.queue_free()
 await process_frame
 await process_frame
 var cold=spawn()
 ck(cold.panel=="home" and cold.shop.balance()==35 and saved()==digests,"cold wallet and files")
 cold.click("start")
 ck(cold.level==1 and cold.g.turn==1 and cold.g.bridge_open and cold.g.snapshot()==stored[1],"cold checkpoint")
 ck(exits==PHASES.size()*4+timeouts and rooms==exits,"all interruptions counted")
 print("RECOVERY pass=",errors==0," phases=",PHASES.size()," rooms=",rooms," pauses=",PHASES.size()*2," closes=",PHASES.size()*2," real_timeouts=",timeouts," restored=",exits," checks=",checks," errors=",errors)
 cold.queue_free()
 await process_frame
 quit(int(errors!=0))

extends SceneTree
## Optional integration peer. Excluded from APK. Two separate engine processes
## connect over a physical TCP stream on loopback; no simulated socket layer.
## Each game state and profile is private. A paired APK via the Android emulator
## can use 10.0.2.2 as host and the six digits printed by this script.
const Fresh=preload("res://checks/Fresh.gd")
const Wire=preload("res://LanWire.gd")
const Moon=preload("res://MoonMatch.gd")
var h
var host_seat=OS.get_environment("LAN_SEAT")!="guest"
var path=OS.get_environment("LAN_SYNC")
var external=OS.get_environment("LAN_KIND")=="android"
var started=0
var frames=0
var side=0
var checked=0
var sent=0
var bad=0
var previous=""
var results=0
var marked=0
var ended=false
var wall=0
var pending=0
var observed=0
var observed_turn=-1
var seen_ready=false
var opened=0
var baseline
var stall=clampf(float(OS.get_environment("LAN_DELAY_GUEST")),0.,60.)
var paused_once=false
func _initialize():call_deferred("run")
func verify(ok,label):
 checked+=1
 if not ok:
  bad+=1
  if bad<10:printerr("FAIL ",label)
func run():
 if not Fresh.ready() or not Wire.test_loop():
  printerr("Only isolated editor profiles can launch this integration peer")
  quit(3);return
 side=0 if host_seat else 1
 started=Time.get_ticks_msec()
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false;h.sound_on=false;h.vibration=false;h.music.stop();h.menu_melody.stop()
 h.hud.measure_override=320.
 h.resize()
 await process_frame
 baseline=h.g
 verify(h.panel=="home" and h.shop.balance()==0,"initial")
 h.click("lan")
 verify(h.panel=="lan_lobby","lobby")
 if host_seat:
  h.click("lan_host")
  h.click("lan_addr")
  h.click("num_clear")
  enter_string("127.0.0.1")
  h.click("lan_code")
  h.click("lan_open")
  verify(h.panel=="lan_room" and h.lan.code.length()==6 and h.lan.addr=="127.0.0.1","listening")
  if h.lan.phase!="listen":
   printerr("Cannot listen:",h.lan.note)
   quit(4);return
  print("ROOM PORT=",Wire.PORT," CODE=",h.lan.code)
  if path!="":
   var tmp=FileAccess.open(path,FileAccess.WRITE)
   if tmp==null:quit(5);return
   tmp.store_string(h.lan.code)
   tmp.close()
 else:
  var pin=OS.get_environment("LAN_CODE")
  verify(Wire.digits(pin,6) and pin.length()==6,"code")
  h.click("lan_join")
  enter_string("127.0.0.1")
  h.click("lan_code")
  enter_string(pin)
  h.click("lan_connect")
  verify(h.panel=="lan_wait","waiting")
 while not ended:
  for substep in (1 if external else (9 if host_seat else 3)):
   if ended:break
   h._process(.074)
   if not host_seat and not paused_once and stall>0. and h.duel!=null and h.lan.epoch==1:
    paused_once=true
    print("DELAY start ",Time.get_ticks_msec()," stage=",h.duel.stage," barrier=",h.lan.barrier)
    await create_timer(stall).timeout
    print("DELAY end ",Time.get_ticks_msec()," bytes=",h.lan.wire.peer.get_available_bytes())
   act()
  frames+=1
  if Time.get_ticks_msec()-started>(3600000 if external else 115000):
   printerr("TIMEOUT ",h.panel," ",h.lan.note," ",h.lan.phase)
   bad+=1;ended=true
  await process_frame
 if h.duel!=null:h.lan.stop_user()
 verify(h.g==baseline and h.best.max()==0 and h.awards.max()==0 and h.shop.balance()==0,"story unaffected")
 verify(Fresh.ready(),"no profile")
 if not external:
  verify(results==4 and sent==8,"four scenes complete")
  verify(marked==5,"rematch")
 print("DONE seat=",side," frames=",frames," scenes=",results," shots=",sent," tests=",checked," failures=",bad)
 quit(1 if bad>0 else 0)
func enter_string(s):
 for i in s.length():h.click("num_"+("dot" if s[i]=="." else s[i]))
func status():
 var d=h.duel
 var state=h.panel+" "+h.lan.phase
 if d!=null:state+=" scene=%d side=%d turn=%d %s lock=%d"%[h.lan.epoch,d.shooter,h.g.turn,d.stage,int(h.lan.barrier)]
 if previous!=state:
  print("STATE ",state)
  previous=state
func act():
 status()
 var now=Time.get_ticks_msec()
 var t=h.lan
 if h.panel=="lan_error":
  print("END ",t.notice)
  if not external:verify(marked==5 and not host_seat,"expected remote leave")
  ended=true
  return
 if h.panel=="lan_room" and t.paired and not t.own_ready:
  if external:
   if opened==0:opened=now
   if now-opened<1500:return
  h.click("lan_ready")
  verify(t.own_ready or h.duel!=null,"ready")
 var d=h.duel
 if d==null:return
 verify(d.network and d.local_side==side and not d.sandbox and d.bids.is_empty(),"two humans")
 if marked!=t.epoch:
  marked=t.epoch
  verify(d.first==(1 if marked==5 else 0) or external,"starter")
  verify((marked-1)%4==d.round_no,"board")
  seen_ready=false
  verify(t.barrier or d.stage in ["aim","wait","pending","rolling","sync"],"sync")
  observed_turn=-1
  verify(not h.write_progress(true) and h.shop.finish_duel()==0,"no ledger")
 if observed_turn!=h.g.turn and d.stage in ["aim","wait","sync","reveal"]:
  observed_turn=h.g.turn
  print("REST ",t.epoch," ",observed_turn," ",h.g.p," ",d.sums," ",d.hearts)
 if t.epoch==5 and not external:
  if not t.barrier and host_seat:
   if wall==0:wall=now
   if now-wall>450:
    h.back()
    verify(h.panel=="duel_help","leave rules")
    h.click("duel_home")
    verify(h.panel=="duel_leave","leave confirm")
    h.click("duel_quit")
    verify(h.panel=="home" and h.lan.phase=="off","close")
    # Listener released for immediate reuse.
    h.click("lan");h.click("lan_host");h.lan.addr="127.0.0.1";h.click("lan_open")
    verify(h.lan.phase=="listen","rebind")
    h.back();h.back();h.back()
    ended=true
  return
 if d.can_shoot() and h.panel=="play":
  if external:
   if pending==0:pending=now
   if now-pending<850:return
  pending=0
  var q=h.g.p[side]
  var goal=-q if q.length()>.001 else Vector2(1.,0.)
  if d.round_no==3 and h.g.turn<2:goal=goal.rotated(.235)
  var stroke=Moon.stroke_for(goal,maxf(.11,q.length()))
  if stroke.length()<=Moon.P.DEAD:stroke=Vector2(.21,.12)
  var preview=h.Lens.preview(h.g,stroke,side)
  verify(not preview.is_empty() and preview.paths[side][0]==q,"local cue preview")
  var index=h.g.turn
  h.start_shot(stroke)
  verify(h.g.turn==index+1 if host_seat else d.stage=="pending","own release")
  sent+=1
 elif d.stage=="wait" and h.panel=="play" and not external:
  var turn=h.g.turn
  h.start_shot(Vector2(.3,.3))
  verify(h.g.turn==turn and d.stage=="wait","foreign turn")
 if h.panel=="duel_score" and not t.own_ready:
  if not seen_ready:
   results+=1
   verify(d.ledger.size()==d.round_no+1 and d.strikes.size()==4*d.ledger.size(),"complete scoring")
   verify(h.shop.finish_duel()==0 and not h.write_progress(true),"no award")
   print("ROUND ",t.epoch," score=",d.sums," hearts=",d.hearts," winner=",d.victor()," coins=",h.shop.balance())
   seen_ready=true
  h.click("duel_again" if d.round_no==3 else "duel_next")


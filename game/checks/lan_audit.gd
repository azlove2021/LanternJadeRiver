extends SceneTree
## Local defensive regression tests. No external address is contacted. Both ends
## run the real game scene with production rules and their own TCP peer.
const Wire=preload("res://LanWire.gd")
const Fresh=preload("res://checks/Fresh.gd")
const Moon=preload("res://MoonMatch.gd")
var host
var guest
var tests=0
var bad=0
var strokes=0
var syncs=0
var wins=[0,0,0]
var matches=0
var worlds=[]
var history=[]
var profiles=[]
var small=0
var rng=RandomNumberGenerator.new()
func _initialize():call_deferred("run")
func ck(ok,label):
 tests+=1
 if not ok:
  bad+=1
  if bad<40:printerr("FAIL ",label," phase=",host.lan.phase if host!=null else ""," ",guest.lan.phase if guest!=null else "")
 return ok
func spawn():
 var player=load("res://River.tscn").instantiate()
 root.add_child(player)
 player.set_process(false)
 player.music_on=false;player.sound_on=false;player.vibration=false;player.music.stop();player.menu_melody.stop()
 player.hud.measure_override=320.
 player.resize()
 return player
func profile():
 var dict={}
 for key in ["user://lantern.cfg","user://lantern.cfg.bak","user://lantern-run.bin"]:
  if FileAccess.file_exists(key):dict[key]=FileAccess.get_sha256(key)
 return dict
func one_step(weak):
 weak._process(.062)
func serve():
 if host.panel=="lan_error":host.click("lan_home")
 if guest.panel=="lan_error":guest.click("lan_home")
 if host.panel!="home":host.lan.stop_user()
 if guest.panel!="home":guest.lan.stop_user()
 host.click("lan");host.click("lan_host");host.click("lan_addr")
 host.click("num_clear")
 for x in ["1","2","7","dot","0","dot","0","dot","1"]:host.click("num_"+x)
 host.click("lan_code");host.click("lan_open")
 return ck(host.lan.phase=="listen" and host.panel=="lan_room","bind loopback")
func invite(good):
 if guest.panel=="lan_error":guest.click("lan_retry")
 else:
  guest.click("lan");guest.click("lan_join")
 guest.lan.addr="127.0.0.1"
 guest.click("lan_code")
 var pin=host.lan.code if good else "%06d"%((int(host.lan.code)+1)%1000000)
 for i in 6:guest.click("num_"+pin[i])
 guest.click("lan_connect")
 ck(guest.panel=="lan_wait","waiting")
 for i in 80:
  one_step(host);one_step(guest)
  if guest.panel in ["lan_room","lan_error"]:break
  await process_frame
 if not good:
  return ck(guest.panel=="lan_error" and guest.lan.notice.begins_with("房间码不对") and host.lan.phase=="reject","wrong room")
 return ck(host.lan.paired and guest.lan.paired and host.lan.wire.server==null,"two seats only")
func join():
 if not serve() or not await invite(true):return false
 host.click("lan_back")
 ck(host.panel=="lan_cancel" and host.lan.paired,"confirm leave")
 host.back()
 guest.click("lan_ready");guest.click("lan_ready")
 one_step(host)
 ck(host.panel=="lan_room","no start before both are ready")
 host.click("lan_ready")
 return await ready_to_shoot(0)
func ready_to_shoot(turn):
 for i in 220:
  for k in (1 if strokes%2==0 else 5):one_step(host)
  for k in (4 if strokes%2==0 else 1):one_step(guest)
  if host.panel=="lan_error" or guest.panel=="lan_error":
   ck(false,"synchronization "+host.lan.notice+"/"+guest.lan.notice)
   return false
  if host.duel!=null and guest.duel!=null and host.g.turn==turn and guest.g.turn==turn and not host.lan.barrier and not guest.lan.barrier:
   if turn==4:
    if host.panel=="duel_score" and guest.panel=="duel_score":break
   elif host.duel.can_shoot()!=guest.duel.can_shoot() and host.duel.stage in ["aim","wait"] and guest.duel.stage in ["aim","wait"]:break
  if i>218:ck(false,"stuck on turn");return false
  await process_frame
 var a=host.duel
 var b=guest.duel
 if a==null or b==null:return false
 ck(host.g.p==guest.g.p and a.sums==b.sums and a.hearts==b.hearts,"truth")
 ck(a.round_no==b.round_no and a.shooter==b.shooter and a.strikes==b.strikes,"turn and strikes")
 ck(a.network and b.network and a.local_side==0 and b.local_side==1,"local perspective")
 ck(not host.write_progress(true) and not guest.write_progress(true),"network never awards")
 ck(guest.shop.finish_duel()==0 and host.shop.finish_duel()==0,"ledger gated")
 if turn==4:ck(a.ledger==b.ledger and a.victor()==b.victor(),"complete ledger")
 syncs+=1
 return true
func admitted_shot(k):
 var who=host if host.duel.can_shoot() else guest
 var other=guest if who==host else host
 var start=who.hud.safe.get_center()
 var original=who.g.turn
 var angle=rng.randf_range(-PI,PI)
 var length=rng.randf_range(.23,1.)
 var finish=start+Vector2.RIGHT.rotated(angle)*who.safe_short*who.TRAVELS[who.travel]*length
 var off=other.g.snapshot()
 other.finger(1,start,true);other.motion(1,finish);other.finger(1,finish,false)
 ck(other.g.snapshot()==off and not other.has_draft() and not other.aim.armed,"other hand cannot shoot")
 who.precise=(k%3)==0
 who.finger(1,start,true);who.motion(1,finish)
 var side=who.aim_side()
 var forecast=who.prediction
 var expected=who.g.p[side]
 ck(who.aim.armed and not forecast.is_empty() and forecast.paths[side][0]==expected,"cue follows own ball")
 who.finger(1,finish,false)
 if who.precise:
  ck(who.has_draft() and not who.g.in_motion,"hold draft")
  who.click("confirm")
 ck((who==host and who.g.turn==original+1) or (who==guest and who.g.turn==original and who.duel.stage=="pending"),"request only")
 var check_turn=who.g.turn
 who.start_shot(Vector2(.51,.04))
 ck(who.g.turn==check_turn,"one release only")
 if k==1:
  # Recreate the full 65-second heartbeat window in one frame on both seats.
  # Only valid calls on the paired stream; no arbitrary packet injection.
  var w=who.lan.wire
  for i in 23:
   w.last_tx=Time.get_ticks_msec()-Wire.PULSE_MSEC-1
   who.lan.poll()
  ck(w.fault.is_empty() and w.outgoing.is_empty(),"heartbeats enqueued")
 if k%7==2:
  other.click("duel_help")
  ck(other.panel=="duel_help","settings")
  for a in 5:one_step(host);one_step(guest)
  ck(other.g.turn==original+1,"background simulation under settings")
  if other.panel=="duel_help":other.click("duel_back")
 if not await ready_to_shoot(original+1):return false
 ck(who.release_pos==expected,"release position")
 strokes+=1
 return true
func rules():
 for s in ["","0.0.0.0","127.0.0.2","8.8.8.8","172.15.0.1","172.32.1.1","192.169.0.1","224.0.0.1","10.00.0.1","10.0.0.255","10.1.0.256","10.0.0.1:40532","localhost","::1","10.0.0.1\n","192.168.0.1 ","192.168.0.１","10.0.-2.2"," ", "1.2.3"]:
  ck(not Wire.ipv4(s),"reject "+s)
 for s in ["10.0.2.2","172.16.0.1","172.31.191.1","192.168.101.26","127.0.0.1"]:
  ck(Wire.ipv4(s),"accept "+s)
 for k in 1000:
  var v=rng.randf_range(-10.,10.)
  var q=Vector2(v,0.).x
  ck(Wire.decimal(Wire.number(q))==q,"wire exact float32")
 for q in [Vector2(NAN,1),Vector2(1,INF),Vector2.ZERO,Vector2(.05,0),Vector2(2,0)]:
  ck(not preload("res://LanTable.gd").valid_pull(q),"invalid pull")
func consistency():
 var t=host.lan
 var pin=t.code
 var snapshot=host.g.snapshot()
 for msg in [
   [Wire.VERSION,"READY","1"],
   [Wire.VERSION,"ASK","0","0","1","31","25"],
   [Wire.VERSION,"ASK","1","1","1","31","25"],
   [Wire.VERSION,"ASK","1","0","0","31","25"],
   [Wire.VERSION,"FIRE","1","0","0","31","25"],
   [Wire.VERSION,"GO","1","0"],
   [Wire.VERSION,"REST","1","0"],
   [Wire.VERSION,"ACK","1","0"],
   [Wire.VERSION,"ASK","1","0","1","NaN","0"],
   [Wire.VERSION,"ASK","1","0","1","-1","0"],
   [Wire.VERSION,"START","1","0","1"],
   [Wire.VERSION,"HELLO",pin],
   [Wire.VERSION,"SCORE","1","0","12"],
   [Wire.VERSION,"PING","0"]]:
  ck(not t.message(PackedStringArray(msg)),"reject unexpected role or revision "+msg[1])
 ck(host.g.snapshot()==snapshot and host.duel.sums==[0,0] and host.duel.ledger.is_empty(),"bad input harmless")
func pause_then_exit():
 host._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 ck(host.panel=="lan_error" and host.lan.phase=="off","paused")
 host._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 for i in 60:
  one_step(guest)
  if guest.panel=="lan_error":break
  await process_frame
 ck(guest.panel=="lan_error" and guest.lan.phase=="off","peer sees leave")
 for i in 2:
  var h=worlds[i]
  ck(h.duel==null and h.g.snapshot()==history[i] and profile()==profiles[i],"saved state isolated")
  h.click("lan_home")
  ck(h.panel=="home","home available")
func run():
 if not Fresh.ready() or not Wire.test_loop():quit(3);return
 rng.seed=491230
 rules()
 host=spawn()
 host.click("start")
 host.enter_board(1)
 host.start_shot(Vector2(.11,.36))
 while host.g.in_motion:host._process(.06)
 ck(host.g.turn==1,"in progress")
 host.click("home")
 guest=spawn()
 worlds=[host,guest]
 for player in worlds:
  history.append(player.g.snapshot())
  profiles.append(profile())
  ck(player.panel=="home" and player.g.turn==1,"resume available")
 if not serve():quit(1);return
 var old=host.lan.code
 for i in 5:
  if not await invite(false):quit(1);return
  if i==4:ck(host.lan.wrong==0 and host.lan.code!=old,"room code renewed")
  host.lan.wire.skip_until=Time.get_ticks_msec()-1
  one_step(host)
 if not await invite(true):quit(1);return
 host.back();host.click("lan_exit")
 for i in 40:
  one_step(guest)
  if guest.panel=="lan_error":break
  await process_frame
 ck(guest.panel=="lan_error","leave pre-game")
 if not await join():quit(1);return
 consistency()
 if not await admitted_shot(1):quit(1);return
 for bad_number in [Wire.number(INF),Wire.number(NAN),Wire.number(5.),Wire.number(.01)]:
  ck(not host.lan.message(PackedStringArray([Wire.VERSION,"ASK","1","1","1",str(bad_number),"0"])),"bad guest pull")
 await pause_then_exit()
 if not await join():quit(1);return
 for k in 12:
  for i in 4:
   if not await admitted_shot(k*4+i):quit(1);return
  if host.duel.round_no==3:
   wins[host.duel.victor()+1]+=1
   matches+=1
   print("MATCH ",matches," lead=",host.duel.first," points=",host.duel.sums," hearts=",host.duel.hearts," winner=",guest.duel.victor())
  var left=host if k%2==0 else guest
  var right=guest if left==host else host
  var key="duel_again" if host.duel.round_no==3 else "duel_next"
  left.click(key);left.click(key)
  one_step(right)
  ck(left.panel=="duel_score" and right.panel=="duel_score","two ready taps required")
  right.click(key)
  if not await ready_to_shoot(0):quit(1);return
  ck(host.duel.first==int(floori(float(k+1)/4.)%2),"rematch alternates")
 await pause_then_exit()
 if not await join():quit(1);return
 for i in 2:one_step(guest);one_step(host)
 host.lan.wire.last_rx=Time.get_ticks_msec()-Wire.TIMEOUT_MSEC-1
 one_step(host)
 ck(host.panel=="lan_error" and host.lan.notice.contains("响应"),"timeout")
 guest.lan.stop_user()
 ck(profile()==profiles[0],"unchanged storage")
 print("LAN_AUDIT assertions=",tests," matches=",matches," strokes=",strokes," syncs=",syncs," draws/host/guest=",wins," failed=",bad)
 quit(int(bad>0))


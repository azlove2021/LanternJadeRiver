extends SceneTree
## Long-form integration peer. The Python launcher gives each process a
## disposable profile. All scores, turn changes and positions must travel
## over the game's real TCP channel; rendezvous files only exchange the
## six-digit room number and indicate when both players saw the last screen.
const Wire=preload("res://LanWire.gd")
const Moon=preload("res://MoonMatch.gd")
const ROOMS=6
const SERIES=4
var h
var id=int(OS.get_environment("TIDE_ID"))
var dir=OS.get_environment("TIDE_GATE")
var started=0
var fails=0
var tests=0
var shots=0
var scenes=0
var rest_count=0
var locks=0
var aims=0
var frames=0
var ledger=""
var story={}
var hashes={}
var wallet=0
var pointer
var selector=RandomNumberGenerator.new()
func _initialize():call_deferred("go")
func ck(ok,msg):
 tests+=1
 if not ok:
  fails+=1
  if fails<10:printerr("FAIL session=",id," ",msg)
 return ok
func alive():
 return fails==0 and Time.get_ticks_msec()-started<555000
func profile():
 var track={}
 for file in DirAccess.get_files_at("user://"):
  if file.begins_with("lantern") or file.begins_with("pearl-"):
   track[file]=FileAccess.get_sha256("user://"+file)
 return track
func launch():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false;h.sound_on=false;h.vibration=false;h.music.stop();h.menu_melody.stop()
 h.hud.measure_override=320. if id==0 else 480.
 h.resize()
 await process_frame
 await process_frame
func settle_solo(v):
 h.start_shot(v)
 for j in 135:
  h._process(.043)
  if not h.g.in_motion and h.glow_delay<=0:break
 ck(not h.g.in_motion and not h.g.foul,"solo setup")
func base():
 if id==0:
  h.click("start")
  settle_solo(Vector2(0.,1.18))
  ck(h.g.won and h.panel=="win" and h.shop.balance()==35,"first clear")
  h.click("next")
  settle_solo(Vector2(0.,.413723171))
 else:
  h.click("map");h.click("page_3");h.click("level31")
  settle_solo(Vector2(.349677920,.349678159))
 ck(h.g.bridge_open and h.level==(1 if id==0 else 31) and h.g.turn==1,"home checkpoint")
 h.click("home")
 ck(h.panel=="home","title")
 story=h.g.snapshot()
 hashes=profile()
 pointer=h.g
 wallet=h.shop.balance()
 ck(hashes.size()>=3 and wallet==(35 if id==0 else 0),"distinct nonempty profiles")
func signal_at(file,text):
 var path=dir.path_join(file)
 if not ck(not FileAccess.file_exists(path),"new rendezvous"):return
 var f=FileAccess.open(path,FileAccess.WRITE)
 if not ck(f!=null,"set up rendezvous"):return
 f.store_string(text)
 f.close()
func received(file):
 var path=dir.path_join(file)
 if FileAccess.file_exists(path):return FileAccess.get_file_as_string(path)
 return ""
func keyin(s):
 for i in s.length():h.click("num_"+("dot" if s[i]=="." else s[i]))
func join(n,side):
 h.click("lan")
 var fn="room-%d"%n
 if side==0:
  h.click("lan_host");h.click("lan_addr");h.click("num_clear")
  keyin("127.0.0.1")
  h.click("lan_code");h.click("lan_open")
  if not ck(h.lan.phase=="listen" and h.lan.code.length()==6,"listen after role swap"):return
  signal_at(fn,h.lan.code)
 else:
  h.click("lan_join")
  keyin("127.0.0.1")
  h.click("lan_code")
  var pin=""
  while alive() and pin.length()!=6:
   pin=received(fn)
   await process_frame
  if not ck(Wire.digits(pin,6) and pin.length()==6,"fresh code"):return
  keyin(pin)
  h.click("lan_connect")
  ck(h.panel=="lan_wait","waiting")
func pull(n,side):
 var d=h.duel
 var pos=h.g.p[side]
 var dir1=-pos if pos.length()>.02 else Vector2.RIGHT
 var v=Moon.stroke_for(dir1.rotated(selector.randf_range(-.38,.38)),maxf(.20,pos.length()+selector.randf_range(-.40,1.05)))
 if shots%6==3:v=Vector2.RIGHT.rotated(selector.randf_range(-PI,PI))*selector.randf_range(.32,1.50)
 var precise=(shots+n)%3==0
 if h.precise!=precise:
  h.click("duel_help");h.click("precision");h.click("duel_back")
  ck(h.panel=="play" and h.precise==precise,"menu/settings restore")
 var p=h.hud.safe.get_center()
 var q=p+Vector2(v.x,v.y*h.sw).normalized()*v.length()/h.P.LIMIT*h.safe_short*h.TRAVELS[h.travel]
 var turn=h.g.turn
 h.finger(4,p,true);h.motion(4,q)
 ck(h.aim.armed and h.prediction.get("paths",[]).size()==2 and h.prediction.paths[side][0]==pos,"cue")
 h.finger(4,q,false)
 if precise:
  ck(h.has_draft() and not h.g.in_motion,"pending adjustment")
  h.click("confirm")
  aims+=1
 ck(h.g.turn==turn+1 if side==0 else (h.g.turn==turn and d.stage=="pending"),"allowed one release")
 var old=h.g.turn
 h.start_shot(v)
 ck(h.g.turn==old,"double release suppressed")
 shots+=1
func record(n):
 var d=h.duel
 var q=h.g.p
 var v=[n,h.lan.epoch,h.g.turn,d.round_no,d.first,d.shooter,d.sums,d.hearts,Wire.number(q[0].x),Wire.number(q[0].y),Wire.number(q[1].x),Wire.number(q[1].y)]
 ledger+=str(v)+"\n"
 rest_count+=1
func play(n,side):
 var t=h.lan
 var epoch=0
 var turn=-1
 var done=0
 var seen=0
 var state="seen-%d-"%n
 var quitter=(n/2)%2
 var mark=rest_count
 while alive():
  frames+=1
  var budget=8 if side==0 else 5
  if frames%19==0:budget=1
  for sub in budget:
   h._process([.026,.048,.071,.033][(frames+id+sub)%4])
   if h.panel=="lan_error":
    ck(done==SERIES*4 and side!=quitter,"unexpected disconnect "+t.notice)
    h.click("lan_home")
    return
   if h.panel=="lan_room" and t.paired and not t.own_ready:h.click("lan_ready")
   var d=h.duel
   if d==null:continue
   if t.epoch!=epoch:
    ck(t.epoch==epoch+1 and d.round_no==epoch%4 and d.first==((epoch/4)%2),"epoch and opening")
    ck(d.network and d.bids.is_empty() and d.local_side==side and not d.sandbox,"no AI")
    epoch=t.epoch
    turn=-1
   if h.g.turn!=turn and not h.g.in_motion and d.stage in ["sync","wait","aim","reveal","score"]:
    ck(h.g.turn==turn+1 and d.strikes.size()==4*d.round_no+h.g.turn,"every rest observed")
    record(n)
    turn=h.g.turn
   if d.can_shoot() and h.panel=="play":
    if not ck(not t.barrier and d.shooter==side,"shoot permission"):return
    pull(n,side)
   elif d.stage=="wait" and seen!=rest_count:
    seen=rest_count
    h.start_shot(Vector2(.20,.23))
    ck(d.stage=="wait" and not h.g.in_motion,"watcher cannot shoot")
    locks+=1
   if h.panel=="duel_score" and not t.own_ready and done<epoch:
    ck(d.ledger.size()==d.round_no+1 and h.g.turn==4 and not t.barrier,"settlement")
    ck(h.shop.finish_duel()==0 and not h.write_progress(true) and h.shop.balance()==wallet,"no rewards")
    done+=1
    scenes+=1
    if d.round_no==3:print("RESULT room=",n+1," series=",done/4," blue_red=",d.sums," hearts=",d.hearts," first=",d.first)
    if done==SERIES*4:
     ck(rest_count-mark==20*SERIES,"synchronization count")
     signal_at(state+str(id),"1")
    else:h.click("duel_again" if d.round_no==3 else "duel_next")
   if done==SERIES*4 and side==quitter and received(state+str(1-id))=="1":
    h.click("duel_home")
    ck(h.panel=="duel_leave_score","confirm after score")
    h.click("duel_back")
    ck(h.panel=="duel_score","cancel exit")
    h.click("duel_home");h.click("duel_quit")
    ck(h.panel=="home" and t.phase=="off","close session")
    return
  await process_frame
 ck(false,"session timeout")
func go():
 started=Time.get_ticks_msec()
 selector.seed=776605+id*773
 var home=OS.get_environment("XDG_DATA_HOME").simplify_path()
 if not Wire.test_loop() or FileAccess.file_exists("res://River.gd") or not FileAccess.file_exists("res://River.gdc"):
  printerr("Use the release payload and the isolated desktop test launcher")
  quit(3);return
 if not home.is_absolute_path() or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(home+"/") or not profile().is_empty() or not dir.is_absolute_path():
  printerr("Fresh profiles and a new temporary directory are required")
  quit(3);return
 await launch()
 base()
 for n in ROOMS:
  if not alive():break
  var side=(n+id)%2
  await join(n,side)
  await play(n,side)
  if not ck(h.panel=="home" and h.duel==null and h.lan.phase=="off","restore after room "+str(n)):break
  ck(h.g==pointer and h.g.snapshot()==story and hashes==profile() and h.shop.balance()==wallet,"original game and files")
  print("ROOM_END ",n+1," local_side=",side," total_scenes=",scenes," fires=",shots," wallet=",wallet)
  signal_at("exit-%d-%d"%[n,id],"1")
  while alive() and received("exit-%d-%d"%[n,1-id])!="1":await process_frame
 if h.lan.phase!="off":h.lan.stop_user()
 h.queue_free()
 await process_frame
 await process_frame
 await launch()
 ck(h.panel=="home" and h.shop.balance()==wallet and profile()==hashes,"cold profile")
 h.click("start")
 ck(h.g.snapshot()==story and h.g.bridge_open and h.g.turn==1,"cold bridge")
 ck(shots==ROOMS*SERIES*8 and scenes==ROOMS*SERIES*4 and rest_count==ROOMS*SERIES*20,"totals")
 print("DIGEST ",ledger.sha256_text())
 print("TIDES id=",id," rooms=",ROOMS," matches=",scenes/4," scenes=",scenes," own_shots=",shots," precise=",aims," watcher_locks=",locks," rests=",rest_count," checks=",tests," failures=",fails)
 h.queue_free();await process_frame
 quit(int(fails!=0))

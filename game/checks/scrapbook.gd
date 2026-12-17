extends SceneTree
## Reproducible release-gallery capture. Run in a fresh disposable XDG_DATA_HOME
## with JADERIVER_TEST_PROFILE=isolated. Supports --main-pack (APK payload).
## Supply the witness record using -- <absolute path>/ROUTE-WITNESSES-v2.3.0.json.
## Only touch, back and regular simulation steps. No level, score or state edits.
var h
var out=OS.get_environment("OUT_PATH")
var dp=float(OS.get_environment("DP_SHORT"))
var short_run=OS.get_environment("GALLERY_MENU_ONLY")=="1"
var gl=DisplayServer.get_name()!="headless"
var checks=0
var fail=0
var touch_count=0
var shots=0
var images=0
var mark_count=0
var cases={}
func _initialize():call_deferred("run")
func safe():
 var dir=OS.get_environment("XDG_DATA_HOME").simplify_path()
 if OS.get_environment("JADERIVER_TEST_PROFILE")!="isolated" or not dir.is_absolute_path():return false
 if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(dir+"/"):return false
 for k in ["lantern.cfg","lantern.cfg.bak","lantern-run.bin"]:
  if FileAccess.file_exists("user://"+k):return false
 if gl and not DirAccess.dir_exists_absolute(out):return false
 return true
func ck(ok,why):
 checks+=1
 if not ok:
  fail+=1
  if fail<18:printerr("FAIL ",why)
 return ok
func open_game():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.hud.measure_override=dp if dp>=280. else 320.
 h.resize()
 # Dummy audio driver is used; do not toggle the player's settings in captures.
 for i in 25:h._process(.025)
 await draw()
func draw(name=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if name=="":return
 var keys=h.hud.hitmap.keys()
 for i in keys.size():
  var a=h.hud.hitmap[keys[i]]
  ck(h.hud.safe.grow(.08).encloses(a),"outside "+keys[i]+" "+name)
  ck(minf(a.size.x,a.size.y)*h.hud.safe_dp/h.safe_short>=47.87,"target "+keys[i]+" "+name)
  for j in i:ck(not a.intersects(h.hud.hitmap[keys[j]]),"overlap "+keys[i]+"/"+keys[j]+" "+name)
 print("FRAME ",name," ",h.panel," chapter=",h.level+1," shot=",h.g.turn," badges=",h.Trails.count_marks(h.awards)," balance=",h.shop.balance())
 if not gl:return
 await RenderingServer.frame_post_draw
 var dest=out.path_join(name+".png")
 if not ck(not FileAccess.file_exists(dest),"refuse overwrite "+name):return
 ck(root.get_texture().get_image().save_png(dest)==OK,"save "+name)
 images+=1
func finger(p,on):
 var e=InputEventScreenTouch.new()
 e.index=4;e.position=p;e.pressed=on
 root.push_input(e,true)
func tap(k):
 await draw()
 if not ck(h.hud.hitmap.has(k),k+" @ "+h.panel+" "+str(h.hud.hitmap.keys())):return
 var p=h.hud.hitmap[k].get_center()
 ck(h.hud.hovered(p)==k,"hit "+k)
 finger(p,true);finger(p,false)
 touch_count+=1
 for j in 3:h._process(.021)
 await draw()
func back():
 h.back()
 await draw()
func drag(delta,image_name=""):
 var p=h.hud.safe.get_center().round()
 var q=p+delta
 var before=h.g.turn
 finger(p,true)
 var e=InputEventScreenDrag.new()
 e.index=4;e.position=q;e.relative=q-p
 root.push_input(e,true)
 ck(h.aim.armed,"armed on "+str(h.level+1))
 if image_name!="":
  for j in 9:h._process(.021)
  await draw(image_name)
 finger(q,false)
 for k in 240:
  h._process(.021)
  if not h.g.in_motion and h.glow_delay<=0.:break
 ck(h.g.turn==before+1 and not h.g.in_motion and not h.g.foul,"accepted "+str(h.level+1)+" "+str(delta))
 shots+=1
func lobby():
 ck(h.panel=="home" and not h.land.visible,"cold start on title")
 await draw("01-home")
 await tap("map");await draw("02-atlas")
 await tap("page_3");await draw("03-atlas4")
 await tap("seals");await draw("04-seals")
 await tap("detail_31");await draw("05-detail")
 await back();await back()
 ck(h.panel=="map","map origin")
 await back()
 await tap("help");await tap("night_help");await draw("06-rules")
 await back();await back()
 await tap("duel");await draw("07-duel")
 await tap("duel_back")
 await tap("trials");await tap("page_3");await draw("08-testing")
 await tap("jump_31");await draw("09-trial32")
 await tap("end_trial");await tap("lab_from_jump")
 await tap("arena3");await tap("duel2")
 for k in 7:await tap("blue_more")
 for k in 3:await tap("red_more")
 await draw("10-sandbox")
 await back();await back()
 ck(h.panel=="home" and h.level==0 and h.g.turn==0 and h.shop.balance()==0 and h.best.max()==0,"sandbox isolated")
 await tap("options");await draw("11-settings")
 await back()
 await tap("shop");await draw("12-market");await tap("shop_back")
 ck(h.panel=="home","shop origin")
func campaign():
 var tour=["1_lamp","2_bridge","3_double","4_bank","5_white","6_bank","7_split","8_red","9_gold","10_east","11_relay","12_red"]
 for i in range(13,33):tour.append(str(i))
 tour+=["2_dry","3_direct","4_jade","5_dry","8_jade","9_both","10_west","11_roof","12_gold","16b","20b","23b","28b","32b"]
 await tap("start")
 for i in tour.size():
  if fail>0:return
  var k=tour[i]
  var row=cases[k]
  var id=int(row.id)
  if i>0 and i<32:await tap("next")
  elif i==32:await tap("pursue")
  elif i>32:
   if not h.hud.hitmap.has("seals"):await tap("map")
   await tap("seals")
   await tap("page_"+str(floori(id*.125)))
   await tap("detail_"+str(id))
   await tap("level"+str(id))
  if not ck(h.panel=="play" and h.level==id,"entered "+k):return
  if i<32 and i in [0,12,13,14,17,21,23,25,26,28,29,30,31]:
   for m in 11:h._process(.021)
   await draw("board-%02d"%(i+1))
  var seq=row.drag_at_720 if id<12 else row.pulls_m
  for j in seq.size():
   var dx=Vector2(seq[j][0],seq[j][1])
   var delta=dx*h.safe_short/720.
   if id>=12:delta=Vector2(dx.x,dx.y*h.sw).normalized()*dx.length()/h.P.LIMIT*h.safe_short*h.TRAVELS[h.travel]
   var tag=""
   if i in [12,16,17,21,23,29,30,31] and j==0:tag="cue-%02d"%(i+1)
   await drag(delta,tag)
   if i==1 and j==0:
    var state=h.g.snapshot()
    await tap("home");await draw("13-continue")
    await tap("start")
    ck(h.panel=="play" and h.g.snapshot()==state and h.g.bridge_open,"bridge remained on return")
   if i==31 and j in [0,4]:await draw("stage-32-%d"%(j+1))
  if not ck(h.panel=="win" and h.g.won,"won "+k):return
  for z in 42:h._process(.021)
  await draw()
  mark_count=h.Trails.count_marks(h.awards)
  if i in [0,12,30,31,45]:await draw("won-"+k)
  if i==31:
   ck(h.best.count(0)==0,"all 32 won")
   for n in 32:ck(h.best[n]<=h.boards[n].par,"par "+str(n))
  print("ROUTE ",k," shots=",h.g.turn," sum=",shots," marks=",mark_count," balance=",h.shop.balance()," replay_count=",h.saved_films.size())
 ck(h.next_badge.is_empty() and mark_count==46 and h.shop.balance()==1190 and shots==188,"all marks and coins")
 await tap("pursue")
 await tap("page_3");await draw("end-01-stamps")
 var old_best=h.best.duplicate()
 var old_marks=h.awards.duplicate()
 # Simulated clock can run 100x real time. Let the audio mixer complete
 # its last two effects before destroying or recreating the game scene.
 await create_timer(1.35).timeout
 h.queue_free()
 await process_frame;await process_frame
 await open_game()
 ck(h.best==old_best and h.awards==old_marks and h.saved_films.size()==32,"reboot retained records")
 await draw("end-02-home")
 await tap("map");await tap("page_3");await draw("end-03-atlas")
 await tap("scores");await tap("page_3");await draw("end-04-replays")
 await back()
 if h.panel=="map":await back()
 if not ck(h.panel=="home","home after medals"):return
 await tap("shop");await draw("end-05-market")
 for id in [5,6,7,8,9]:
  await tap("shop_pick"+str(id));await tap("shop_buy")
  if id==7:await draw("end-06-confirm")
  await tap("shop_confirm");await tap("shop_equip")
  ck(h.shop.active(id),"equipped "+str(id))
 await draw("end-07-tools")
 await tap("shop_back");await draw("end-08-cosmetic")
 ck(h.shop.balance()==890 and h.equipped==7 and h.shop.tools==3,"wallet after 5")
func run():
 if not safe():
  printerr("Requires an empty, disposable test profile with a new screenshot directory.")
  quit(3);return
 var args=OS.get_cmdline_user_args()
 var path=args[0] if args.size() else "res://docs/ROUTE-WITNESSES-v2.3.0.json"
 var record=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not ck(record is Dictionary and record.get("routes",[]).size()==49,"witnesses"):quit(2);return
 for row in record.routes:cases[row.route]=row
 await open_game()
 await lobby()
 if not short_run and not fail:await campaign()
 print("SCRAPBOOK size=",root.size," safe_dp=",dp," shots=",shots," taps=",touch_count," marks=",mark_count," checks=",checks," images=",images," failures=",fail)
 await create_timer(1.35).timeout
 h.queue_free()
 for j in 8:await process_frame
 quit(int(fail!=0))

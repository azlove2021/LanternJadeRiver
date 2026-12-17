extends SceneTree
## End-to-end touch, replay, collection and local-save check. Never run against
## a player profile. Requires imported Godot assets and an empty user folder.
## XDG_DATA_HOME="$(mktemp -d)" JADERIVER_TEST_PROFILE=isolated godot --headless --path . --resolution 1280x720 --script checks/encore_journey.gd
const FIX=preload("res://checks/route_tolerance.gd")
var h
var errs=[]
var n=0
var out=OS.get_environment("OUT_PATH")
var cases={}
const s=720.
func _initialize():call_deferred("run")
func ck(ok,title):
 n+=1
 if not ok:
  errs.append(title)
  printerr("FAIL ",title)
func tap(p,on):
 var e=InputEventScreenTouch.new()
 e.index=2
 e.position=p
 e.pressed=on
 root.push_input(e,true)
func step():
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
func snap(tag):
 await step()
 if DisplayServer.get_name()!="headless" and out!="" and DirAccess.dir_exists_absolute(out):
  root.get_texture().get_image().save_png(out+"/"+str(root.size.x)+"x"+str(root.size.y)+"_"+tag+".png")
func hit(key):
 await step()
 ck(h.hud.hitmap.has(key),str(h.panel)+" has "+key+" "+str(h.hud.hitmap.keys()))
 if not h.hud.hitmap.has(key):return
 var q=h.hud.hitmap[key].get_center()
 ck(h.hud.hovered(q)==key,"center hit "+key)
 tap(q,true)
 tap(q,false)
 await step()
func drag(dx):
 var start=h.hud.safe.get_center().round()
 var tip=start+Vector2(dx[0],dx[1])*h.safe_short/s
 tap(start,true)
 var e=InputEventScreenDrag.new()
 e.index=2
 e.position=tip
 e.relative=tip-start
 root.push_input(e,true)
 tap(tip,false)
 for k in 240:
  h._process(.021)
  if not h.g.in_motion and h.glow_delay<=0.:break
func open_game():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.music_on=false
 h.vibration=false
 h.music.stop()
 await step()
func round_trip():
 var before=h.g.snapshot()
 var total=h.Trails.count_marks(h.awards)
 var mode=h.equipped
 await hit("replay")
 ck(h.replaying,"playback active")
 for i in 1600:
  h._process(.034)
  if not h.replaying:break
 ck(not h.replaying and h.panel=="win","playback returns")
 ck(h.g.snapshot()==before,"playback position")
 ck(h.Trails.count_marks(h.awards)==total and mode==h.equipped,"playback rewards stable")
func run():
 if not preload("res://checks/Fresh.gd").ready() or FileAccess.file_exists("user://lantern.cfg") or FileAccess.file_exists("user://lantern-run.bin"):
  printerr("An empty, isolated test profile is required.")
  quit(3)
  return
 for row in FIX.CASES:cases[row[0]]=row
 var names=["1_lamp","2_bridge","3_double","4_bank","5_white","6_bank","7_split","8_red","9_gold","10_east","11_relay","12_red","2_dry","3_direct","4_jade","5_dry","8_jade","9_both","10_west","11_roof","12_gold"]
 var levels=[1,2,3,3,4,5,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21]
 var extras=[]
 var base=[]
 for row in preload("res://checks/voyage_routes.gd").CASES:
  cases[row[0]]=row
  if row[0].ends_with("b"):extras.append(row[0])
  else:base.append(row[0])
 names=names.slice(0,12)+base+names.slice(12)+extras
 for i in 25:levels.append(22+i)
 var turns=0
 await open_game()
 ck(h.panel=="home","cold start on title")
 await hit("start")
 ck(h.Trails.count_marks(h.awards)==0,"fresh profile")
 ck(h.last_available()==0,"only first skin unlocked")
 for i in names.size():
  var key=names[i]
  var id=int(cases[key][1])
  if i>0 and i<32:await hit("next")
  elif i==32:await hit("pursue")
  elif i>32:
   if not h.hud.hitmap.has("seals"):await hit("map")
   await hit("seals")
   await hit("page_"+str(floori(id*.125)))
   await hit("detail_"+str(id))
   await hit("level"+str(id))
  ck(h.panel=="play" and h.level==id,"entered "+key)
  if i>=32:
   ck(not h.tracking.is_empty(),"pursue "+key)
   if id==3:ck(h.tracking.hint=="先收青珠","half seal course")
  if h.panel!="play" or h.level!=id:
   print(errs)
   quit(4)
   return
  for dx in cases[key][3]:
   var turn=h.g.turn
   if id>=12:
    var delta=Vector2(dx.x,dx.y*h.sw).normalized()*dx.length()/h.P.LIMIT*s*h.TRAVELS[h.travel]
    drag([delta.x,delta.y])
   else:drag(dx)
   turns+=1
   ck(h.g.turn==turn+1,"accepted "+key+" "+str(dx))

  ck(h.panel=="win" and h.g.won,"winner "+key)
  ck(h.Trails.count_marks(h.awards)==levels[i],"score "+key)
  for z in 40:h._process(.021)
  await step()
  if h.COST.has(levels[i]) and levels[i]!=levels[i-1]:
   var tier=h.COST.find(levels[i])
   ck(h.unlocked==tier and h.last_available()==tier,"earned pearl "+key)
   await hit("cabinet")
   ck(h.inspected==tier,"show pearl")
   if tier==4:await snap("last-skin")
   await hit("inlay")
   ck(h.panel=="win" and h.equipped==tier,"equipped "+key)
  if i in [2,11,20,31,45]:
   await round_trip()
   await snap("story-"+key)
  print("REG ",key, " marks=",h.Trails.count_marks(h.awards)," tier=",h.equipped)
 ck(h.next_badge.is_empty(),"nothing left")
 await hit("pursue")
 ck(h.panel=="seals","all collected page")
 await snap("all-marks")
 await hit("page_0")
 await snap("story-marks")
 var keep=h.best.duplicate()
 var old=h.awards.duplicate()
 h.queue_free()
 await process_frame
 await process_frame
 await open_game()
 ck(h.best==keep and h.awards==old,"full ledger on reopen")
 ck(h.equipped==4 and h.last_available()==4,"pearl and rank retained")
 ck(h.shop.balance()==1190 and h.best.count(0)==0 and h.saved_films.size()==32,"fresh reload of all official progress")
 print("JOURNEY ",n," checks, ",turns," strokes, ",h.Trails.count_marks(h.awards)," seals, errs=",errs)
 h.queue_free()
 await process_frame
 quit(int(not errs.is_empty()))

extends SceneTree
## Personal film test. Creates only isolated QA progress. No live records modified.
const Routes=preload("res://checks/levels_and_routes.gd")
const Encore=preload("res://checks/encore_routes.gd")
const Reel=preload("res://BestReel.gd")
var h
var failures=0
var n=0
var folder=OS.get_environment("OUT_PATH")
func check(ok,name):
 n+=1
 if not ok:
  failures+=1
  if failures<20:printerr("FAIL ",name)
func _initialize():call_deferred("run")
func create():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false
 h.sound_on=false
 h.vibration=false
 h.music.stop()
 h.menu_melody.stop()
func frames(name=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 for key in h.hud.hitmap:
  var bounds=h.hud.hitmap[key]
  check(h.hud.safe.encloses(bounds),"contained "+key)
  for second in h.hud.hitmap:
   if key!=second:check(not h.hud.hitmap[second].intersects(bounds),"separated "+key+" "+second)
 if folder!="" and name!="" and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(folder+"/"+name+".png")
func tap(key):
 if not h.hud.hitmap.has(key):
  check(false,"missing "+key+" on "+h.panel)
  return
 var pt=h.hud.hitmap[key].get_center()
 h.finger(1,pt,true)
 h.finger(1,pt,false)
func rest():
 for frame in 240:
  h._process(.06)
  if not h.g.in_motion and (not h.g.won or h.panel=="win"):break
func observation():
 return [h.level,h.g.snapshot(),h.best.duplicate(),h.awards.duplicate(),h.film.duplicate(),h.logbook.duplicate(true),h.zoom,h.pivot,h.yaw,h.equipped,FileAccess.get_file_as_bytes(h.RUNFILE),FileAccess.get_file_as_bytes("user://lantern.cfg")]
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 create()
 check(h.saved_films.is_empty(),"no pre-made sequences")
 var solutions=Routes.RUNS+Encore.CASES+preload("res://checks/voyage_routes.gd").CASES
 for row in solutions:
  h.load_chapter(row[1])
  for shot in row[3]:
   h.start_shot(shot)
   rest()
  check(h.g.won,row[0]+" solved")
  check(h.saved_films.has(h.level) and h.saved_films[h.level].size()==h.best[h.level],row[0]+" best")
  check(Reel.read(h.level,h.RULESET,h.best[h.level])==h.saved_films[h.level],"serialized")
 check(h.saved_films.size()==32 and h.Trails.count_marks(h.awards)==46,"all real achievements")
 h.queue_free()
 for wait_frame in 5:await process_frame
 create()
 h.hud.measure_override=280.
 check(h.saved_films.size()==32,"re-open")
 h.load_chapter(1)
 h.start_shot(Vector2(0.,.41372317))
 rest()
 h.zoom=1.33
 h.pivot=Vector2(.52,-.93)
 h.yaw=.36
 h.update_view()
 var baseline=observation()
 await frames()
 tap("map")
 await frames()
 tap("scores")
 await frames("01-archive")
 check(h.panel=="scores","my best")
 for i in 32:
  if i>0 and i%8==0:
   tap("page_"+str(floori(i*.125)))
   await frames("03-encore")
  tap("best_%d"%i)
  await frames("02-first" if i==0 else "")
  check(h.panel=="film" and h.archive!=null,"selected")
  if h.archive==null:break
  h._process(.06)
  tap("pausefilm")
  var s=h.archive.game.snapshot()
  for t in 30:h._process(.07)
  check(h.archive.game.snapshot()==s and not h.archive.playing,"pause")
  if h.archive.shots.size()>1:
   tap("nextshot")
   await frames("04-pause" if i==11 else "")
   h._process(.04)
   check(h.archive.current==1 and not h.archive.playing and h.archive.game.turn==1,"seek")
   tap("prevshot")
   await frames()
   check(h.archive.current==0 and h.archive.game.turn==0,"previous")
  tap("pausefilm")
  for t in 2100:
   h._process(.07)
   if h.archive==null or h.archive.done:break
  check(h.archive!=null and h.archive.done and not h.archive.invalid and h.archive.game.won,"complete")
  check(h.archive.game.turn==h.best[i],"same best")
  await frames()
  tap("pausefilm")
  check(h.archive.playing and h.archive.game.turn==0,"watch again")
  for tick in 14:h._process(.07)
  if i%2==0:tap("album")
  else:h.back()
  await frames()
  check(h.panel=="scores" and h.archive==null,"back")
  check(observation()==baseline,"live round unchanged "+str(i))
 tap("map")
 await frames()
 tap("resume")
 check(observation()==baseline and h.panel=="play" and h.g.bridge_open,"return to bridge")
 var payload=FileAccess.get_file_as_bytes(Reel.path(1))
 for cut in range(0,payload.size(),4):
  h.LocalTrail.write_blob(Reel.path(1),payload.slice(0,cut))
  check(Reel.read(1,h.RULESET,h.best[1]).is_empty(),"torn film "+str(cut))
 var changed=payload.duplicate()
 changed[15]=changed[15]^0x10
 h.LocalTrail.write_blob(Reel.path(1),changed)
 check(Reel.read(1,h.RULESET,h.best[1]).is_empty(),"bit flip")
 h.queue_free()
 for wait_frame in 5:await process_frame
 create()
 check(not h.saved_films.has(1) and h.best[1]==2 and h.Trails.count_marks(h.awards)==46,"bad film only")
 check(h.g.bridge_open and h.g.turn==1 and h.panel=="home","still resumed")
 h.click("start")
 h.start_shot(Vector2(-1.28,0.))
 rest()
 check(h.saved_films.has(1) and h.saved_films[1].size()==2,"matching score restores missing film")
 h.queue_free()
 for i in 5:await process_frame
 print("ALBUM ",n," checks; ",failures," failures")
 quit(int(failures>0))

extends SceneTree
var h
var visible
var failed=0
var n=0
var out=OS.get_environment("OUT_PATH")
var record=[]
func _initialize():
 visible=DisplayServer.get_name()!="headless"
 if not preload("res://checks/Fresh.gd").ready():quit(3);return
 call_deferred("test")
func check(ok,label):
 n+=1
 if not ok:
  printerr("FAIL ",label)
  failed+=1
func scene(label):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 var hm=h.hud.hitmap
 var min_unit=99999.
 for key in hm:
  var area=hm[key]
  if not h.hud.safe.encloses(area):
   check(false,"outside "+label+" "+key+" "+str(area)+" safe="+str(h.hud.safe))
  else:check(true,label+" contained")
  min_unit=minf(min_unit,minf(area.size.x,area.size.y)/h.hud.fit)
  check(minf(area.size.x,area.size.y)*h.hud.safe_dp/h.safe_short>=47.99,"physical target "+key+" "+label)
  check(minf(area.size.x,area.size.y)>=h.hud.touch_span*h.hud.fit-.1,"touch_size "+key+" "+label)
  for key2 in hm:
   if key==key2:continue
   check(not area.intersects(hm[key2]),"hit overlap "+label+" "+key+" / "+key2)
 record.append([label,h.panel,hm.size(),snappedf(min_unit,.01),h.hud.touch_span])
 if visible and out!="" and not label.begins_with("_"):
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+"/"+label+".png")
func click(id):
 if not h.hud.hitmap.has(id):
  check(false,"missing control "+id+" in "+h.panel)
  return
 var p=h.hud.hitmap[id].get_center()
 h.finger(11,p,true)
 h.finger(11,p,false)
func rest():
 for i in 215:
  h._process(.045)
  if not h.g.in_motion and (not h.g.won or h.panel=="win"):break
func test():
 var res=OS.get_environment("LAYOUT").split("x")
 if res.size()==2:
  root.size=Vector2i(int(res[0]),int(res[1]))
  await process_frame
  await process_frame
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false
 h.sound_on=false
 h.music.stop()
 h.vibration=false
 h.load_chapter(0)
 h.hud.measure_override=maxf(1.,float(OS.get_environment("DP_SHORT"))) if OS.get_environment("DP_SHORT")!="" else 320.
 h.resize()
 if res.size()==2:check(absf(h.hud.safe.size.aspect()-float(res[0])/float(res[1]))<.01,"viewport dimensions applied")
 print("SAFE ",h.hud.safe," FIT ",h.hud.fit," DP ",h.hud.safe_dp," TOUCH ",h.hud.touch_span)
 await scene("01-play")
 check(h.hud.hitmap.has("watch"),"dedicated tutorial")
 click("watch")
 h._process(.05)
 await scene("02-lesson")
 check(h.panel=="lesson","tutorial starts directly")
 click("my_turn")
 await scene("_afterlesson")
 check(h.g.turn==0 and h.panel=="play","tutorial intact")
 click("options")
 await scene("03-options")
 click("help")
 await scene("04-help")
 click("resume")
 await scene("_settings")
 check(h.panel=="options","help returns to the actual caller")
 click("resume")
 await scene("_game")
 h.viewed_demo=false
 h.long_silence=9.
 h._process(.01)
 await scene("05-offer")
 check(h.should_offer_lesson(),"offer after idling")
 h.start_shot(Vector2(.255,0))
 rest()
 await scene("06-short")
 var before=h.g.snapshot()
 click("retry")
 await scene("07-guard")
 check(h.panel=="guard" and h.g.snapshot()==before,"active protected")
 h.back()
 await scene("_resume")
 check(h.panel=="play" and h.g.snapshot()==before,"back cancels")
 click("map")
 await scene("08-atlas")
 click("page_1")
 await scene("09-encore")
 check(h.hud.hitmap.has("level11"),"four encores")
 click("level8")
 await scene("10-switch")
 check(h.panel=="guard" and h.g.snapshot()==before,"switch protected")
 click("keep")
 await scene("_back")
 check(h.panel=="map" and h.g.snapshot()==before,"selection retained")
 click("seals")
 await scene("11-challengebook")
 click("page_0")
 await scene("12-stamps")
 click("map")
 await scene("_atlasagain")
 click("cabinet")
 await scene("22-cabinet")
 click("skin4")
 await scene("23-locked")
 check(h.inspected==4 and h.equipped==0,"no free unlock")
 click("inlay")
 await scene("_post-cabinet")
 check(h.panel=="seals","shortcut to seek")
 click("page_0")
 await scene("_post-seek")
 click("detail_3")
 await scene("_seal_3")
 click("level3")
 await scene("_newguard")
 click("abandon")
 await scene("13-track")
 check(h.level==3 and not h.tracking.is_empty(),"track badge")
 h.load_chapter(0)
 h.start_shot(Vector2(0,1.08))
 rest()
 await scene("14-victory")
 check(h.panel=="win","playable after guard")
 click("next")
 await scene("15-rain")
 h.load_chapter(8)
 await scene("16-encore1")
 h.load_chapter(9)
 await scene("17-encore2")
 h.load_chapter(10)
 await scene("18-encore3")
 h.load_chapter(11)
 await scene("19-encore4")
 h.load_chapter(6)
 h.zoom=1.38
 h.yaw=.49
 h.update_view()
 await scene("20-turned")
 h.center_view()
 h.precise=true
 h.draft=Vector2(0,1.25)
 h.prediction=h.Lens.preview(h.g,h.draft)
 await scene("21-precision")
 if out!="":
  var f=FileAccess.open(out+"/targets.json",FileAccess.WRITE)
  f.store_string(JSON.stringify(record," "))
  f.close()
 print("POLISH_UI ",n," checks, ",failed," errors")
 h.queue_free()
 await process_frame
 quit(int(failed>0))

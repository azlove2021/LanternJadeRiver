extends SceneTree
## Touch-driven navigation smoke. Works with an offscreen GL display and an
## empty, temporary XDG_DATA_HOME; all screenshots are direct viewport reads.
const Fresh=preload("res://checks/Fresh.gd")
var h
var output=OS.get_environment("OUT_PATH")
var tag=OS.get_environment("LAYOUT")
var short_dp=float(OS.get_environment("DP_SHORT"))
var checks=0
var failures=0
var gl=DisplayServer.get_name()!="headless"
func _initialize():call_deferred("run")
func check(ok,reason):
 checks+=1
 if not ok:
  failures+=1
  if failures<22:printerr("FAIL ",reason)
func frame(name=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 var keys=h.hud.hitmap.keys()
 for i in keys.size():
  var key=keys[i]
  var box=h.hud.hitmap[key]
  check(h.hud.safe.grow(.05).encloses(box),"outside "+h.panel+" "+str(key)+" "+str(box))
  var smaller=minf(box.size.x,box.size.y)*h.hud.safe_dp/h.safe_short
  check(smaller>=47.88,"touch "+h.panel+" "+str(key)+" "+str(smaller))
  for j in i:
   check(not box.intersects(h.hud.hitmap[keys[j]]),"overlap "+h.panel+" "+str(key)+" and "+str(keys[j]))
 if not name.is_empty():
  print("FRAME ",name," panel=",h.panel," keys=",keys," size=",h.hud.safe)
  if output!="" and gl:
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(output+"/"+tag+"-"+name+".png")==OK,"write")
func touch(p,down):
 var e=InputEventScreenTouch.new()
 e.index=4;e.position=p;e.pressed=down
 root.push_input(e,true)
func tap(key):
 check(h.hud.hitmap.has(key),"missing "+key+" on "+h.panel)
 if h.hud.hitmap.has(key):
  var p=h.hud.hitmap[key].get_center()
  touch(p,true);touch(p,false)
 await frame()
func run():
 if not Fresh.ready():
  printerr("Use a new isolated test profile")
  quit(3)
  return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false;h.sound_on=false;h.vibration=false;h.music.stop();h.menu_melody.stop()
 h.hud.measure_override=short_dp if short_dp!=0. else 320.
 h.resize()
 await frame("01-title")
 check(h.panel=="home" and not h.land.visible,"cold-start")
 if h.panel!="home" or not h.hud.hitmap.has("map"):quit(1);return
 await tap("map")
 await frame("02-atlas")
 await tap("page_3")
 await frame("03-atlas4")
 await tap("seals")
 await frame("04-seals")
 await tap("detail_31")
 await frame("05-detail32")
 h.back();await frame()
 h.back();await frame()
 check(h.panel=="map","map return")
 await tap("level31");await frame("06-finale")
 check(h.panel=="play" and h.level==31,"chapter 32")
 await tap("watch");await frame("07-lesson")
 h.back();await frame()
 h.back();await frame("08-options")
 await tap("home");await frame("09-continue")
 await tap("duel");await frame("10-ai");await tap("duel_back")
 await tap("shop");await frame("11-market");await tap("shop_back")
 await tap("trials");await frame("12-trial")
 await tap("page_2");await tap("jump_17");await frame("13-bank")
 await tap("end_trial")
 await tap("lab_from_jump");await frame("14-lab")
 h.back();await frame()
 h.back();await frame()
 check(h.panel=="home","return title")
 await tap("options");await tap("help");await frame("15-help")
 h.back();await frame()
 check(h.panel=="options","back to settings")
 h.back();await frame()
 await tap("start");await frame("16-continue")
 check(h.level==31 and h.panel=="play" and h.land.visible and h.g.turn==0,"restored")
 print("HALL ",tag," assertions=",checks," failures=",failures)
 quit(int(failures!=0))


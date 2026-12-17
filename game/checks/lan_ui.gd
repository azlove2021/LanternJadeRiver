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
 await tap("lan")
 await frame("02-lan")
 await tap("lan_host")
 await frame("03-host")
 await tap("lan_addr")
 await tap("num_clear")
 await type_text("12.1.1.1")
 await tap("lan_code")
 check(h.panel=="lan_join","reject public address in keypad")
 await frame("04-bad-ip")
 await tap("num_clear")
 await type_text("127.0.0.1")
 await tap("lan_code")
 await frame("05-host-selected")
 await tap("lan_open")
 check(h.panel=="lan_room","host waiting")
 await frame("06-room")
 h.back()
 await frame()
 check(h.panel=="lan_host","close listener")
 await tap("lan_back")
 await tap("lan_join")
 await type_text("10.0.2.2")
 await frame("07-ip")
 await tap("lan_code")
 await type_text("002")
 await frame("08-code")
 await tap("lan_connect")
 check(h.panel=="lan_join","reject short code")
 await tap("num_del")
 await type_text("2049")
 check(h.lan.code=="002049","preserve leading zeroes")
 h.back();await frame();h.back();await frame();h.back();await frame()
 check(h.panel=="home" and h.lan.phase=="off" and Fresh.ready(),"back to home")
 await tap("help")
 await tap("night_help")
 await frame("09-night")
 h.back();await frame();h.back();await frame()
 check(h.panel=="home","nested rules")
 await tap("trials")
 await tap("page_3")
 await tap("jump_31")
 await frame("10-night32")
 print("LAN_UI ",tag," assertions=",checks," failures=",failures)
 quit(1 if failures else 0)
func type_text(value):
 for i in value.length():await tap("num_"+("dot" if value[i]=="." else value[i]))


extends SceneTree
## Fresh profile; win a real stage from each theme to unlock the paintings.
const Routes=preload("res://checks/levels_and_routes.gd")
var host
var n=0
var failures=0
var folder=OS.get_environment("OUT_PATH")
var visible=DisplayServer.get_name()!="headless"
func _initialize():call_deferred("run")
func ck(value,note):
 n+=1
 if not value:
  failures+=1
  if failures<20:printerr("FAIL ",note)
func view(tag=""):
 host.hud.queue_redraw()
 await process_frame
 await process_frame
 var map=host.hud.hitmap
 for k in map:
  var r=map[k]
  ck(host.hud.safe.encloses(r),"visible "+k)
  ck(minf(r.size.x,r.size.y)*host.hud.safe_dp/host.safe_short>=47.99,"large enough "+k)
  for j in map:
   if j!=k:ck(not map[j].intersects(r),"touch overlap "+k+" "+j)
 if visible and tag!="" and folder!="":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(folder+"/"+tag+".png")
func finger(where,down,id=31):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.pressed=down
 e.position=where
 root.push_input(e,true)
func tap(key):
 if not host.hud.hitmap.has(key):
  ck(false,"missing "+key+" in "+host.panel)
  return
 var p=host.hud.hitmap[key].get_center()
 finger(p,true)
 finger(p,false)
func keydown(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 root.push_input(e,true)
func rest():
 for i in 120:
  host._process(.06)
  if not host.g.in_motion and (not host.g.won or host.panel=="win"):break
func kept():
 return [host.g.snapshot(),host.level,host.film.duplicate(),host.logbook.duplicate(true),host.awards.duplicate(),host.best.duplicate(),host.left_hand,host.guide,host.yaw,host.pivot,host.zoom,host.equipped,FileAccess.get_file_as_bytes("user://lantern.cfg"),FileAccess.get_file_as_bytes(host.RUNFILE)]
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 host=load("res://River.tscn").instantiate()
 root.add_child(host)
 host.vibration=false
 host.sound_on=false
 host.set_process(false)
 host.hud.measure_override=280.
 host.resize()
 await view()
 tap("map")
 await view()
 tap("postcards")
 await view("01-first")
 ck(host.panel=="postcards" and host.landscape==0 and host.painted(0),"free spring")
 for i in [1,2,3]:
  tap("painting_%d"%i)
  await view("02-locked" if i==1 else "")
  ck(not host.painted(i) and not host.hud.hitmap.has("clean"),"no premature unlock "+str(i))
  keydown(KEY_SPACE)
  ck(not host.pristine,"no lock bypass")
 host.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 ck(host.panel=="map","system back")
 for id in [0,1,4,12]:
  var route=Routes.RUNS[id]
  host.load_chapter(route[1])
  for v in route[3]:
   host.start_shot(v)
   rest()
  host._process(.83)
  ck(host.g.won and host.painted(host.THEME[host.level]),"unlocked "+route[0])
  await view("earned-"+str(id))
 host.load_chapter(1)
 host.start_shot(Vector2(0.,.41372317))
 rest()
 host.yaw=.31
 host.zoom=1.3
 host.update_view()
 var stable=kept()
 var screens=[Vector2i(1280,576),Vector2i(1280,800),Vector2i(1280,960),Vector2i(976,976)]
 if visible:screens=[root.size]
 for screen in screens:
  root.size=screen
  await process_frame
  await process_frame
  await view()
  tap("map")
  await view()
  tap("postcards")
  await view()
  ck(host.landscape==1,"current scene")
  for i in 4:
   tap("painting_%d"%i)
   await view("theme"+str(i))
   ck(host.music_tag==i and host.landscape==i,"music follows painting")
   tap("clean")
   await view("clean"+str(i))
   ck(host.pristine and host.hud.hitmap.keys()==["reveal"],"no buttons over art")
   var p=host.hud.safe.get_center()
   finger(p,true)
   finger(p+Vector2(85.,32.),true,32)
   finger(p,false)
   finger(p+Vector2(85.,32.),false,32)
   ck(host.pristine,"pinch not a game input")
   tap("reveal")
   await view()
   ck(not host.pristine and host.panel=="postcards","one tap reveals")
  keydown(KEY_RIGHT)
  ck(host.landscape==0,"next wraps")
  keydown(KEY_LEFT)
  ck(host.landscape==3,"previous wraps")
  keydown(KEY_ENTER)
  ck(host.pristine,"keyboard clean")
  host.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  ck(not host.pristine and host.panel=="postcards","first back restores controls")
  await view()
  keydown(KEY_ESCAPE)
  ck(host.panel=="map" and host.music_tag==1,"back restores theme")
  await view()
  tap("resume")
  ck(host.panel=="play" and kept()==stable and host.g.bridge_open,"no user state mutation")
  await view()
  tap("map")
  await view()
  tap("postcards")
  await view()
  tap("album_back")
  await view()
  tap("resume")
  ck(kept()==stable and host.g.turn==1,"button back")
 host.queue_free()
 for i in 5:await process_frame
 print("POSTCARDS ",n," checks, ",failures," failed")
 quit(int(failures>0))

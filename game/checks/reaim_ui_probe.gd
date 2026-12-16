extends SceneTree
## Launch only against the merged game. Isolated guide on/off, mode split and
## exact user actions on production XII, using actual touchscreen events.
const Read=preload("res://ReaimRead.gd")
var host
var n=0
var errors=[]
var shots=0
var folder=OS.get_environment("OUT_PATH")
func ck(ok,msg):
 n+=1
 if not ok:
  errors.append(msg)
  printerr("FAIL ",msg)
func _initialize():call_deferred("run")
func touch(pos,down):
 var e=InputEventScreenTouch.new()
 e.index=2
 e.position=pos
 e.pressed=down
 root.push_input(e,true)
func drag(pos,delta):
 var e=InputEventScreenDrag.new()
 e.index=2
 e.position=pos+delta
 e.relative=delta
 root.push_input(e,true)
func draw(tag=""):
 host.hud.queue_redraw()
 await process_frame
 await process_frame
 if folder!="" and tag!="" and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(folder+"/"+tag+".png")
func active(key):
 if not host.hud.hitmap.has(key):
  ck(false,"missing "+key)
  return
 var at=host.hud.hitmap[key].get_center()
 touch(at,true)
 touch(at,false)
func state():
 return [host.g.snapshot(),host.logbook.duplicate(true),host.film.duplicate(),host.best.duplicate(),host.awards.duplicate()]
func run():
 if not preload("res://checks/Fresh.gd").ready():
  printerr("Only run against a clean test profile.")
  quit(3)
  return
 host=load("res://River.tscn").instantiate()
 root.add_child(host)
 host.set_process(false)
 host.sound_on=false
 host.vibration=false
 host.music_on=false
 host.music.stop()
 for chapter in [1,11]:
  var labels=["II","XII"]
  var k=int(chapter>=8)
  for precision in [false,true]:
   for show in [false,true]:
    host.load_chapter(chapter)
    host.assist=false
    host.precise=precision
    host.guide=show
    var base=state()
    await draw()
    var at=host.hud.safe.get_center()
    var nudge=(Vector2(0,28) if k==0 else Vector2(-21,38))*host.safe_short/720.
    touch(at,true)
    drag(at,nudge)
    host._process(.03)
    await draw(labels[k]+"-hold-"+str(int(precision))+"-"+str(int(show)))
    ck(host.prediction.is_empty()!=show,"preview option "+labels[k])
    var mark=Read.describe(host.g,host.prediction,precision)
    ck((mark.get("kind","")=="plate_short") if show else mark.is_empty(),"correct actual shot read "+labels[k])
    ck(state()==base,"hold info is read-only")
    touch(at+nudge,false)
    chk_after(precision)
    host.reset_input()
 for show in [false,true]:
  host.load_chapter(11)
  host.assist=false
  host.precise=true
  host.guide=show
  await draw()
  var center=host.hud.safe.get_center()
  var short=Vector2(-21,38)*host.safe_short/720.
  touch(center,true)
  drag(center,short)
  touch(center+short,false)
  ck(host.has_draft() and host.g.turn==0,"draft not fired")
  var first=host.current_pull()
  var nudge=Vector2(0.,-.0254)*host.safe_short
  touch(center,true)
  drag(center,nudge)
  host._process(.03)
  touch(center+nudge,false)
  ck(host.P.power(host.current_pull().length())>host.P.power(first.length()),"up-swiping adds power")
  ck(host.g.turn==0,"edited only")
  await draw("XII-edited-"+str(int(show)))
  active("confirm")
  ck(host.g.turn==1,"only confirm launches")
  rest()
  ck(host.g.bridge_open,"tiny correction opens bridge")
  await draw("XII-bridge-"+str(int(show)))
 print("REAIM UI ",n," checks, ",shots," shots, errors=",errors)
 host.queue_free()
 await process_frame
 quit(int(not errors.is_empty()))
func rest():
 for j in 300:
  host._process(.021)
  if not host.g.in_motion:break
func chk_after(precision:bool):
 ck(host.g.turn==int(not precision),"arcade versus precision launch")
 if not precision:
  shots+=1
  rest()
  ck(not host.g.bridge_open,"the observed near-stop was real")
 else:ck(host.has_draft(),"prepared state survives pointer release")

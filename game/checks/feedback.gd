extends SceneTree
## Check live guidance, not just a prerecorded hint. Each sequence forces several
## MOVE events inside a single physics tick to expose stale-prediction failures.
var h
var out=OS.get_environment("OUT_PATH")
var n=0
var failed=0
var evaluated=0
var suppressed=0
var launches=0
var drafts=0
func check(v,note):
 n+=1
 if not v:
  failed+=1
  if failed<20:printerr("FAIL ",root.size," ",h.level+1 if h else -1," ",note," [",h.hud.shown_cue if h else "","]")
func draw(tag=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if out!="" and not tag.is_empty() and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+"/"+tag+".png")
func _initialize():call_deferred("begin")
func touch(pt,down,id=1):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.pressed=down
 e.position=pt
 root.push_input(e,true)
func motion(pt,prev):
 var e=InputEventScreenDrag.new()
 e.index=1
 e.position=pt
 e.relative=pt-prev
 root.push_input(e,true)
func button(key):
 check(h.hud.hitmap.has(key),"missing "+key)
 if not h.hud.hitmap.has(key):return
 var p=h.hud.hitmap[key].get_center()
 touch(p,true)
 touch(p,false)
func snap():
 return [h.g.snapshot(),h.film.duplicate(),h.logbook.duplicate(true),h.best.duplicate(),h.awards.duplicate(),h.equipped]
func settle():
 for k in 300:
  if not h.g.in_motion:return
  h._process(.05)
 check(false,"settlement timeout")
func begin():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 var read=preload("res://ReaimRead.gd")
 for fine in [false,true]:
  for kind in ["cup_short","contact_short","plate_short","plate_long","fast"]:
   var sample=read.marker(kind,Vector2.ZERO,Vector2.ZERO,1,fine)
   var ceiling=kind.ends_with("short")
   check("角度" in read.advice(sample,1. if ceiling else .005,fine),"force boundary")
   check(sample.text==read.advice(sample,.55,fine),"middle power")
   check(sample.text==read.advice(sample,.005 if ceiling else 1.,fine),"opposite limit")
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.vibration=false
 h.music_on=false
 h.music.stop()
 h.travel=1
 var profiles=[[1280,576,360],[1280,720,320],[1280,960,420],[976,976,280],[976,976,600]]
 if DisplayServer.get_name()!="headless":profiles=[[root.size.x,root.size.y,int(OS.get_environment("DP_SHORT"))]]
 for profile in profiles:
  root.size=Vector2i(profile[0],profile[1])
  await process_frame
  h.hud.measure_override=profile[2]
  h.resize()
  h.assist=false
  h.guide=true
  h.precise=false
  h.load_chapter(1)
  h.best.fill(0)
  h.t=h.open_at+1.56
  await draw("open")
  check(h.hud.gesture_box.has_area(),"open hand")
  var center=h.hud.safe.get_center()
  var u=h.safe_short/720.
  var prior=snap()
  touch(center,true)
  var prev=center
  for p in [[Vector2(0,36),"","搭桥"],[Vector2(0,28),"plate_short","多拉"],[Vector2(-2,42),"plate_long","少拉"],[Vector2(0,36),"","搭桥"]]:
   var at=center+p[0]*u
   motion(at,prev)
   prev=at
   await draw("held"+str(evaluated) if evaluated<=3 else "")
   check(not h.lens_dirty and h.prediction==h.Lens.preview(h.g,h.current_pull()),"matches current simulated ending")
   check(h.hud.witness.get("kind","")==p[1] and p[2] in h.hud.shown_cue,"observed wording "+p[2])
   check(h.hud.marked_at==Vector2.INF,"no extra marker while flicking")
   check(not h.hud.gesture_box.has_area() and snap()==prior,"guide yields, score untouched")
   evaluated+=1
  touch(prev,false)
  settle()
  check(h.g.turn==1 and h.g.bridge_open,"real switch matches")
  launches+=1
  h.load_chapter(1)
  await draw()
  prior=snap()
  touch(center,true)
  motion(center+Vector2(0.,28.)*u,center)
  touch(center+Vector2(0.,28.)*u,false)
  settle()
  await draw()
  check(h.g.turn==1 and not h.g.bridge_open,"short, no switch")
  launches+=1
  button("undo")
  await draw()
  button("reaim")
  await draw("recovered")
  check(h.editing_last and h.has_draft() and snap()==prior,"draft, original game restored")
  check(h.hud.witness.get("kind","")=="plate_short" and "重瞄" in h.hud.shown_cue and "上滑加力" in h.hud.shown_cue,"recovered feedback")
  check(h.hud.marked_at==Vector2.INF or h.hud.safe.has_point(h.hud.marked_at),"marker in frame")
  var delta=(h.P.power(36.*1.55/720./h.TRAVELS[1])-h.P.power(h.draft.length()))/1.72
  var to=center+Vector2.UP*delta*h.safe_short
  touch(center,true)
  motion(to,center)
  touch(to,false)
  await draw("corrected")
  check(h.hud.witness.is_empty() and "搭桥" in h.hud.shown_cue,"positive after correction")
  check(h.has_draft() and snap()==prior,"no silent auto shot")
  button("confirm")
  settle()
  check(h.g.turn==1 and h.g.bridge_open,"manual correction")
  launches+=1
  for row in [[11,Vector2(-21,38),"plate_short"],[11,Vector2(-27,50),"plate_long"],[10,Vector2(-123,-3),"cup_wide"]]:
   for show in [false,true]:
    h.guide=show
    h.precise=true
    h.load_chapter(row[0])
    await draw()
    var before=snap()
    var target=center+row[1]*u
    touch(center,true)
    motion(target,center)
    touch(target,false)
    await draw(("hold_"+row[2]) if show else "")
    check(h.has_draft() and before==snap(),"held without mutating")
    if show:
     check(h.hud.witness.get("kind","")==row[2],"truth "+row[2])
     check(h.hud.witness.get("text","MISSING") in h.hud.shown_cue,"shown "+row[2])
     if h.hud.marked_at!=Vector2.INF:
      check(h.hud.safe.has_point(h.hud.marked_at),"visible marker inside")
      check(not h.hud.near_ball(h.hud.rect_for(h.hud.marked_at,19,19),true),"avoids live ball")
     evaluated+=1
    else:
     check(h.hud.witness.is_empty() and h.hud.marked_at==Vector2.INF and h.prediction.is_empty(),"guide really off")
     suppressed+=1
    button("withdraw")
    await draw()
    check(h.hud.witness.is_empty() and h.hud.marked_at==Vector2.INF and before==snap(),"clear diagnosis after withdrawal")
    drafts+=1
  h.load_chapter(0)
  h.precise=false
  h.guide=true
  h.best[0]=1
  h.t=h.open_at+1.7
  h.long_silence=9.
  await draw("returning")
  check(not h.hud.gesture_box.has_area() and h.hud.visible_tags.is_empty() and not h.should_offer_lesson(),"returning player not interrupted")
 h.queue_free()
 for k in 24:await process_frame
 print("FEEDBACK checks=",n," shown=",evaluated," hidden=",suppressed," launches=",launches," withdrawn=",drafts," errors=",failed)
 quit(int(failed>0))

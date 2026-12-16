extends "res://checks/return_balance.gd"
## Real nudge, cancellation and retracing at four aspect ratios. No hidden
## aiming controls: the only change in level state comes from user input.
func run():
 if not preload("res://checks/Fresh.gd").ready():quit(3);return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.travel=1
 h.assist=true
 h.precise=false
 h.sound_on=false
 h.music_on=false
 h.music.stop()
 h.vibration=false
 var configurations=[[1280,576,360],[1280,720,320],[1280,960,600],[976,976,280]]
 if gl:configurations=[[root.size.x,root.size.y,280 if root.size.x==root.size.y else 360]]
 var scenarios=0
 var recenters=0
 for profile in configurations:
  root.size=Vector2i(profile[0],profile[1])
  await process_frame
  h.hud.measure_override=profile[2]
  h.resize()
  for guide in ([true] if gl else [false,true]):
   for key in (["12_red"] if gl else ["12_red","12_gold"]):
    for dist in ([-1.6] if gl else [-1.6,1.6]):
     scenarios+=1
     h.hud.seen_recapture=false
     h.guide=guide
     h.load_chapter(11)
     await frame()
     for ix in 3:
      var v=ROUTES[key][ix]
      play(Vector2(v[0],v[1]),dist if ix==1 else 0.,false)
     for k in 80:h._process(.04)
     await frame("learn")
     ck(h.g.turn==3 and h.g.get_left()==3 and h.g.bridge_open,"intended miss")
     ck(h.hud.balance.is_empty(),"no earlier hint")
     ck(("撤回" in h.hud.shown_cue and "重瞄" in h.hud.shown_cue)==guide,"post-shot neutral tip")
     await tap("undo")
     var snapshot=h.g.snapshot()
     var undo=h.logbook.duplicate(true)
     ck(h.g.turn==2 and h.can_recapture(),"undo stack")
     h.yaw=deg_to_rad(34.)
     h.zoom=1.21
     h.update_view()
     await frame()
     if not h.hud.hitmap.has("reaim"):
      await tap("center")
      recenters+=1
     await tap("reaim")
     await frame("retake")
     ck(h.has_draft() and h.editing_last and h.hud.seen_recapture,"known option")
     ck(h.hud.balance.has("text")==guide,"respect preference")
     var before=h.draft
     var start=h.hud.safe.get_center()
     var where=start
     touch(where,true)
     if not guide:
      move(where+Vector2(-40.,0.),where)
      where+=Vector2(-40.,0.)
      await frame()
      ck(h.hud.balance.is_empty() and not "慢滑" in h.hud.shown_cue,"silent")
     else:
      var direction=-1 if "向左慢滑" in h.hud.shown_cue else 1
      for step in 22:
       var p=where+Vector2(direction*13.*h.safe_short/576.,0.)
       move(p,where)
       where=p
       await frame()
       if "有珠入灯" in h.hud.shown_cue:break
      ck(h.hud.balance.get("balanced",false) and "有珠入灯" in h.hud.shown_cue,"balanced confirmation")
     touch(where,false)
     await frame("aligned")
     ck(absf(h.draft.length()-before.length())<.0001,"force mutated")
     ck(h.g.snapshot()==snapshot and h.logbook==undo,"no silent confirm")
     await tap("withdraw")
     ck(h.hud.balance.is_empty() and h.g.snapshot()==snapshot,"all marks dismissed")
     await tap("reaim")
     ck(h.draft==before,"no draft mutation")
     var active=h.hud.hitmap["confirm"].get_center()
     touch(active,true)
     move(start,active)
     touch(start,false)
     await frame()
     ck(h.g.snapshot()==snapshot,"dragging off button cancels")
     touch(start,true)
     h._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
     touch(start,false)
     await frame()
     ck(not h.has_draft() and h.hud.balance.is_empty() and h.g.snapshot()==snapshot,"focus loss clears")
     if failures:break
    if failures:break
   if failures:break
  if failures:break
 print("MODES scenarios=",scenarios," switched_to_centre=",recenters," checks=",n," failures=",failures)
 h.queue_free()
 for k in 18:await process_frame
 quit(int(failures>0))

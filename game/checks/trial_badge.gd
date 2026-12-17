extends SceneTree
# Run only inside a fresh profile. Uses exported app resources with an external test.
var h
var checks=0
var failures=0
var visible=0
var blocked=0
var conflicts=0
var sample=0
var save_dir=OS.get_environment("OUT_PATH")
var visual=DisplayServer.get_name()!="headless"
func _initialize():call_deferred("run")
func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",why)
func files():
 var state=[]
 for path in ["user://lantern.cfg","user://lantern.cfg.bak","user://lantern-run.bin"]:
  state.append(FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "-")
 return state
func redraw():
 h.hud.queue_redraw()
 await process_frame
 await process_frame
func click_button(key):
 if not h.hud.hitmap.has(key):
  check(false,key+" missing; panel="+h.panel)
  return
 var p=h.hud.hitmap[key].get_center()
 h.finger(1,p,true)
 h.finger(1,p,false)
func handle():
 var ui=h.hud
 return Vector2(ui.safe.position.x+maxf(128.,ui.touch_span*.5+12.)*ui.fit if not h.left_hand else ui.safe.end.x-maxf(128.,ui.touch_span*.5+12.)*ui.fit,ui.safe.end.y-187.*ui.fit)
func panel():
 var ui=h.hud
 var z=minf(ui.legible(34.),46.)
 var sz=Vector2(z*3.+26.,z*1.4)
 var p=handle()-Vector2(0.,ui.touch_span*.5+9.+sz.y*.5)*ui.fit
 return ui.rect_for(p,sz.x,sz.y)
func frame(id,left,large):
 var ui=h.hud
 var at=handle()
 var hidden=ui.near_ball(ui.hit_rect(at,221.,90.),true)
 var exists=ui.hitmap.has("end_trial")
 check(exists==not hidden,"button visibility changed")
 check(not ui.hitmap.has("duel"),"trial must not open duel")
 if not exists:
  blocked+=1
  print("SAMPLE ",id," ",int(left)," ",int(large)," prior ball guard")
  return
 visible+=1
 var key=ui.hitmap["end_trial"]
 var badge=panel()
 check(key.is_equal_approx(ui.hit_rect(at,217.,92.)),"button moves")
 check(ui.hovered(at)=="end_trial","exit not tappable")
 check(ui.safe.grow(.01).encloses(key),"button clipped")
 check(ui.safe.grow(.01).encloses(badge),"badge clipped")
 check(badge.end.y+8.*ui.fit<key.position.y,"badge touches exit HIT region")
 for k in ui.hitmap:
  if k=="end_trial":continue
  check(not ui.hitmap[k].intersects(badge),"badge overlaps "+k)
  check(not ui.hitmap[k].intersects(key),"exit overlaps "+k)
 var conflict=ui.near_ball(badge,true)
 if conflict:conflicts+=1
 if not conflict:
  check(badge.is_equal_approx(ui.trial_warning),"caption rectangle unexpected")
  var point=badge.get_center()
  check(ui.hovered(point)=="disabled:trial_warning","caption must not behave like exit")
  h.finger(1,point,true)
  check(not h.aim.armed,"caption does not arm")
  h.finger(1,point,false)
  check(not h.trial.is_empty() and h.level==id and h.g.turn==0,"caption must not exit or shoot")
 var scale=Vector2(root.size)/root.get_visible_rect().size
 var ext=Rect2(badge.position*scale,badge.size*scale)
 print("SAMPLE ",id," ",int(left)," ",int(large)," ",(at*scale).round()," ",ext," conflict=",conflict," hit=",key)
 if id==11:
  check(not conflict,"XII badge over a ball")
  check(ext.size.x>=54. and ext.size.y>=20.,"XII badge too small")
 if visual and id==11 and save_dir!="":
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  var name="trial12-"+("left" if left else "right")+"-"+("large" if large else "normal")
  check(image.save_png(save_dir+"/"+name+".png")==OK,"capture failed")
  print("PNG ",name," ",image.get_size()," ",ext," ",ui.fit," ",ui.safe_dp)
func sample_pixels(im,at):
 # In this controlled 1280x576 GL probe the filled label is mostly #102932.
 # The isolated exit caption is #fff9e8. Measure actual rendered pixels, not model flags.
 var deep=0
 var gold=0
 var letters=0
 var scale=Vector2(root.size)/root.get_visible_rect().size
 var region=Rect2i(panel().position*scale,panel().size*scale)
 for x in range(region.position.x+2,region.end.x-2):
  for y in range(region.position.y+2,region.end.y-2):
   var rgb=im.get_pixel(x,y).to_html(false)
   if rgb=="102932":deep+=1
   if rgb=="ffdb8d":gold+=1
 for x in range(15,135):
  for y in range(444,488):
   if im.get_pixel(x,y).to_html(false)=="fff9e8":letters+=1
 var exit_active=h.hud.hitmap.has("end_trial") and h.hud.hovered(at)=="end_trial"
 check(exit_active,"guard hid existing exit")
 check(letters>80,"no visible white exit caption")
 return [deep,gold,letters,int(exit_active)]
func camera_probe():
 # Only run this authored projection and pixel matrix at its reference size.
 var ui=h.hud
 var at=handle()
 var badge=panel()
 var selected=OS.get_environment("TEST_SIZE")=="1280x576" and OS.get_environment("DP_SHORT")=="320"
 if not selected:return
 var count=0
 var exits=0
 var guarded=[]
 for zoom in [.77,1.,1.25,1.56,1.7,1.97,2.1]:
  for yaw in [-1.57,-.785,-.22,0.,.22,.785,1.57,3.14]:
   for x in [-3.9,-2.,-1.,0.,1.,2.,3.9]:
    for y in [-2.8,-1.,0.,1.,2.8]:
     h.yaw=yaw
     h.zoom=zoom
     h.pivot=Vector2(x,y)
     h.update_view()
     count+=1
     if ui.near_ball(ui.hit_rect(at,221.,90.),true):continue
     exits+=1
     if ui.near_ball(badge,true):guarded.append([zoom,yaw,x,y])
 print("PROJECTION points=",count," visible_exit=",exits," caption_guard=",guarded.size())
 check(count==1960 and guarded.size()>0,"projection guard never reached")
 var target=ProjectSettings.get_setting("application/config/version","")=="2.3.0"
 var table=["id,zoom,yaw_rad,pan_x,pan_y,background_rgb_matches,gold_rgb_matches,exit_letters_rgb_matches,exit_hit"]
 var j=0
 for row in guarded:
  j+=1
  h.zoom=row[0]
  h.yaw=row[1]
  h.pivot=Vector2(row[2],row[3])
  h.update_view()
  await redraw()
  check(ui.near_ball(badge,true),"no conflict after camera update")
  check(ui.trial_warning.size==Vector2.ZERO,"hidden warning must release its hit area")
  check(ui.hitmap.has("end_trial") and ui.hovered(at)=="end_trial","guard hid existing exit")
  if visual and save_dir!="":
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   var p=sample_pixels(im,at)
   if target:check(p[0]<100,"opaque warning remained over ball or target")
   table.append(",".join(([j]+row+p).map(func(v):return str(v))))
   if j==1 or OS.get_environment("BADGE_ALL_FRAMES")=="1":
    var name="trial12-guarded" if j==1 else "trial12-guarded-%02d"%j
    check(im.save_png(save_dir+"/"+name+".png")==OK,"guard capture failed")
 h.center_view()
 await redraw()
 check(not ui.near_ball(badge,true),"still occluded at centre")
 check(ui.hitmap.has("end_trial") and ui.hovered(at)=="end_trial","no restored exit")
 if visual and save_dir!="":
  await RenderingServer.frame_post_draw
  var restored=root.get_texture().get_image()
  var p=sample_pixels(restored,at)
  if target:check(p[0]>800 and p[1]>90,"warning not restored on re-centre")
  table.append(",".join((["restored",1,0,0,0]+p).map(func(v):return str(v))))
  var out=FileAccess.open(save_dir+"/trial12-guards.csv",FileAccess.WRITE)
  out.store_string("\n".join(table)+"\n")
  out.close()
  check(restored.save_png(save_dir+"/trial12-restored.png")==OK,"restore capture failed")
  print("PIXELGUARD tested230=",target," frames=",j," restored=",p)
func run():
 if not preload("res://checks/Fresh.gd").ready():
  printerr("FAIL isolated fresh profile required")
  quit(3)
  return
 if not visual:
  var shape=OS.get_environment("TEST_SIZE").split("x") if OS.get_environment("TEST_SIZE")!="" else "1280x576".split("x")
  root.size=Vector2i(int(shape[0]),int(shape[1]))
 seed(221)
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.sound_on=false
 h.vibration=false
 h.music_on=false
 h.music.stop()
 h.menu_melody.stop()
 h.hud.measure_override=float(OS.get_environment("DP_SHORT")) if OS.get_environment("DP_SHORT")!="" else 320.
 h.resize()
 h._process(.05)
 await redraw()
 var saved=files()
 var old=h.g
 var snapshot=old.snapshot()
 var balance=h.shop.balance()
 var ids=[11] if visual else [11,0,1,2,3,4,5,6,7,8,9,10]
 if not visual:ids.append_array(range(12,32))
 for id in ids:
  h.left_hand=false
  h.hud.large_print=true
  h.resize()
  await redraw()
  if id==11:
   for key in ["duel","duel_lab","duel_jump","page_1","jump_11"]:
    click_button(key)
    await redraw()
  else:h.start_trial(id)
  check(not h.trial.is_empty() and h.panel=="play" and h.level==id,"entered trial "+str(id))
  for left in [false,true]:
   for large in [true,false]:
    h.left_hand=left
    h.hud.large_print=large
    h.resize()
    h._process(.05)
    await redraw()
    sample+=1
    await frame(id,left,large)
    if id==11 and not left and large:await camera_probe()
  if h.hud.hitmap.has("end_trial"):click_button("end_trial")
  else:h.end_trial()
  check(h.g==old and h.g.snapshot()==snapshot and h.trial.is_empty(),"story changed")
  check(h.shop.balance()==balance,"balance changed")
  check(files()==saved,"wrote trial")
  await redraw()
  check(not h.hud.hitmap.has("end_trial"),"stale trial button")
 h.queue_free()
 for i in 7:await process_frame
 print("BADGE ",OS.get_environment("TEST_SIZE")," dp=",OS.get_environment("DP_SHORT")," samples=",sample," visible=",visible," prior_guard=",blocked," conflicts=",conflicts," checks=",checks," failures=",failures)
 quit(int(failures>0))

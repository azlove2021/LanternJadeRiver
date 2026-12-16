extends SceneTree
var h
var count=0
var failures=0
func _initialize():
 if not preload("res://checks/Fresh.gd").ready():quit(3);return
 call_deferred("begin")
func test(ok,s):
 count+=1
 if not ok:
  failures+=1
  printerr("FAIL ",s)
func down(id,pos,pressed=true):
 var e=InputEventScreenTouch.new()
 e.position=pos
 e.index=id
 e.pressed=pressed
 root.push_input(e,true)
func drag(id,pos):
 var e=InputEventScreenDrag.new()
 e.position=pos
 e.index=id
 root.push_input(e,true)
func pinch(start,finish,amount,angle):
 var span=Vector2.RIGHT*h.safe_short*.135
 var end=span.rotated(angle)*amount
 down(1,start-span)
 down(3,start+span)
 drag(1,finish-end)
 drag(3,finish+end)
 down(3,finish+end,false)
 down(1,finish-end,false)
func begin():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.precise=false
 h.assist=false
 h.sound_on=false
 h.vibration=false
 h.music.stop()
 h.travel=1
 h.load_chapter(0)
 await process_frame
 await process_frame
 var c=h.hud.safe.get_center()
 for degrees in [0.,30.,-31.,90.,-90.,145.,-165.,179.]:
  for ratio in [.80,1.,1.42,1.9]:
   h.load_chapter(0)
   var b=c+Vector2(48.,37.)
   var shifted=b+Vector2(-38.,22.)
   var spot=Vector2((b.x-c.x),(b.y-c.y)/h.sw)*h.land.cam.size/root.get_visible_rect().size.y
   pinch(b,shifted,ratio,deg_to_rad(degrees))
   test(h.land.on_screen(spot).distance_to(shifted)<1.1,"anchor movement %s, %s"%[degrees,ratio])
   test(absf(h.zoom-ratio)<.01,"zoom %s"%ratio)
   test(absf(h.yaw-deg_to_rad(degrees))<.01,"rotation %s"%degrees)
   test(not h.aim.armed and not h.aim.locked and not h.g.in_motion and h.g.turn==0,"no extra launch")
   var end=c+(h.land.on_screen(h.g.p[0])-h.land.on_screen(h.g.p[1])).normalized()*h.safe_short*.15
   down(17,c)
   drag(17,end)
   test(h.aim.pulling.normalized().distance_to(Vector2.DOWN)<.002,"aligned pull: %s %s"%[degrees,h.aim.pulling])
   down(17,end,false)
   test(h.g.turn==1 and h.g.in_motion,"one actual stroke")
   for i in 60:h._process(.065)
   test(h.g.won,"same first-hit outcome")
   h.center_view()
   test(not h.moved_view(),"reset")
   await process_frame
 print("VIEW ",count," checks; failures=",failures)
 h.queue_free()
 await process_frame
 quit(int(failures>0))

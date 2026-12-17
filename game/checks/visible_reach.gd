extends SceneTree
## Targeted regression: the gauge is a readout, but if it is visible at rest,
## it must leave room to draw a full-radius shot without clipping or landing
## on a button. A clear central anchor must always remain available.
const SIZES=[[1280,576,360],[1280,720,320],[1280,960,320],[960,960,280],[1280,800,480],[1040,992,600],[2340,1080,400],[1792,1536,560]]
var h
var tested=0
var centers=0
var moved=0
var hidden=0
var errors=0
func _initialize():call_deferred("run")
func test(origin,delta):
 var tip=origin+delta
 var ok=h.hud.safe.has_point(tip) and h.hud.hovered(tip)=="" and h.hud.hovered(origin)==""
 h.finger(18,origin,true)
 h.motion(18,tip)
 ok=ok and absf(h.aim.pulling.length()-h.P.LIMIT)<.001
 h.finger(18,tip,false,true)
 if not ok or h.g.turn!=0 or h.g.in_motion:
  errors+=1
  if errors<=8:printerr("FAIL full pull ",root.size," stage ",h.level+1," ",origin," to ",tip)
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.assist=false
 h.sound_on=false
 h.guide=false
 h.quiet_motion=true
 h.vibration=false
 for profile in SIZES:
  root.size=Vector2i(profile[0],profile[1])
  h.hud.measure_override=profile[2]
  await process_frame
  await process_frame
  for board in 32:
   h.load_chapter(board)
   for travel in 3:
    h.travel=travel
    for hand in [false,true]:
     h.left_hand=hand
     h.resize()
     await process_frame
     await process_frame
     var origin=h.hud.gauge_position(false)
     if origin.x<0.:
      hidden+=1
      if h.hud.gauge_position(true).x<0.:errors+=1
     elif origin!=h.hud.pad_pos:moved+=1
     for i in 16:
      var delta=Vector2.DOWN.rotated(i*TAU/16.)*h.safe_short*h.TRAVELS[travel]
      test(h.hud.safe.get_center(),delta)
      centers+=1
      if origin.x>=0.:
       test(origin,delta)
       tested+=1
 h.queue_free()
 for i in 10:await process_frame
 print("VISIBLE_REACH central=",centers," visible_dials=",tested," relocated=",moved," defer_to_drag=",hidden," errors=",errors)
 quit(int(errors>0 or centers!=24576 or tested<24000))

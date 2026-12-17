extends SceneTree
## Replay each new route through the Android-style touch event handlers using
## rotated, zoomed and offset cameras. The viewport uses fractional pixels;
## these are mathematical gesture invariants, not a human accuracy claim.
const ANGLES=[-141.,-87.,-28.,33.,80.,169.]
const ZOOMS=[.82,1.18,1.41,1.55,1.78,1.94]
const PUBLISHED="ed1633dca66a6755e7fc47b995282aa6e8745d8c4d939479e1a5c0908ccc25c1"
var h
var checks=0
var errors=0
var pinches=0
var launches=0
var precision=0
var undos=0
var won=0
var old
var save_files={}
var max_error=0.
var adjusted=0
func _initialize():call_deferred("run")
func ck(v,tag):
 checks+=1
 if not v:
  errors+=1
  if errors<10:printerr("FAIL ",tag," board=",h.level+1," panel=",h.panel," turn=",h.g.turn)
 return v
func saves():
 var results={}
 for filename in DirAccess.get_files_at("user://"):
  if filename.begins_with("lantern") or filename.begins_with("pearl-"):
   results[filename]=FileAccess.get_sha256("user://"+filename)
 return results
func down(i,p,on):
 var e=InputEventScreenTouch.new()
 e.index=i;e.position=p;e.pressed=on
 root.push_input(e,true)
func move(i,p):
 var e=InputEventScreenDrag.new()
 e.index=i;e.position=p
 root.push_input(e,true)
func pinch(rotation,ratio):
 if h.moved_view():h.click("center")
 var begin=h.hud.safe.get_center()
 var finish=begin+Vector2(.017,-.033)*h.safe_short
 var r=Vector2.RIGHT*h.safe_short*.119
 var q=r.rotated(rotation)*ratio
 var turn=h.g.turn
 down(1,begin-r,true)
 down(3,begin+r,true)
 move(1,finish-q)
 move(3,finish+q)
 if pinches%2==0:
  down(1,finish-q,false)
  down(3,finish+q,false)
 else:
  down(3,finish+q,false)
  down(1,finish-q,false)
 pinches+=1
 ck(absf(h.zoom-ratio)<.001 and absf(h.yaw-rotation)<.001 and h.pivot.length()>.01,"camera transform")
 ck(not h.g.in_motion and h.g.turn==turn and h.aim.fingers.is_empty() and not h.aim.armed and not h.aim.locked,"dual gesture never fires")
func settle():
 for i in 160:
  h._process(.05)
  if not h.g.in_motion and h.glow_delay<=0.:break
 return ck(not h.g.in_motion and not h.g.foul,"settled interaction")
# Pulls expressed by the physics solver are not screen distances. The shortest
# few percent are an eased thumb-rest zone. Invert that monotone segment only.
func screen_length(meters):
 var gate=clampf(.018*h.P.LIMIT/h.TRAVELS[h.travel],.12,.2)
 if meters>=.26 or gate<=.121:return meters
 adjusted+=1
 var lo=gate
 var hi=.26
 for j in 24:
  var value=(lo+hi)*.5
  var t=(value-gate)/(.26-gate)
  var y=.12+.14*t*t*(3.-2.*t)+(.26-gate)*t*t*(t-1.)
  if y<meters:lo=value
  else:hi=value
 return (lo+hi)*.5
func stroke(v,view):
 pinch(deg_to_rad(ANGLES[view]),ZOOMS[view])
 var origin=h.hud.safe.get_center()
 # Read the projection from the live 3D camera, not Palm's inverse formula.
 var tangent=h.land.on_screen(v.normalized()*4.)-h.land.on_screen(Vector2.ZERO)
 var vector=tangent.normalized()*screen_length(v.length())/h.P.LIMIT*h.TRAVELS[h.travel]*h.safe_short
 var before=h.g.snapshot()
 var n=h.g.turn
 down(6,origin,true)
 move(6,origin+vector)
 var error=h.aim.unassisted.distance_to(v)
 max_error=maxf(max_error,error)
 if not ck(h.aim.armed and error<.00002,"inverse camera mapping"):return false
 if not ck(absf(h.aim.pulling.length()-v.length())<.00002,"force unaffected by assist"):return false
 down(6,origin+vector,false)
 if h.precise:
  if not ck(h.has_draft() and not h.g.in_motion and h.g.turn==n,"holds until confirm"):return false
  h.click("confirm")
  precision+=1
 if not ck(h.g.in_motion and h.g.turn==n+1,"one shot only"):return false
 launches+=1
 if not settle():return false
 if h.g.won:return true
 var after=h.g.snapshot()
 var sent=h.last_shot
 h.click("undo")
 if not ck(h.g.snapshot()==before and h.can_recapture(),"undo includes keys, bridge and order"):return false
 h.click("reaim")
 if not ck(h.has_draft() and h.draft==sent and h.editing_last,"recover original vector"):return false
 h.click("confirm")
 if not settle():return false
 if not ck(h.g.snapshot()==after,"repeat exactly after undo"):return false
 undos+=1
 return true
func trial(row,profile):
 var idx=int(row.id)
 h.click("page_"+str(floori(idx*.125)))
 h.click("jump_"+str(idx))
 if not ck(h.panel=="play" and h.level==idx and not h.trial.is_empty(),"entered private trial"):return false
 h.click("options")
 if h.precise!=(profile%2==1):h.click("precision")
 if h.left_hand!=(profile>=3):h.click("hand")
 if h.guide!=(profile%3!=1):h.click("guide")
 if h.assist!=(profile in [0,2,3]):h.click("assist")
 for i in 3:
  if h.travel==profile%3:break
  h.click("travel")
 h.click("resume")
 if not ck(h.panel=="play" and h.travel==profile%3 and h.precise==(profile%2==1) and h.left_hand==(profile>=3) and h.guide==(profile%3!=1) and h.assist==(profile in [0,2,3]),"profile applied"):return false
 for k in row.pulls_m.size():
  var t=row.pulls_m[k]
  if not stroke(Vector2(t[0],t[1]),(profile+k)%6):return false
 if not ck(h.g.won and h.panel=="win" and h.g.turn==row.pulls_m.size() and h.Trails.earned(h.g)==int(row.mark_mask),"new route "+str(row.route)):return false
 if not ck(h.shop.last_gain==0 and not h.record_changed and h.new_marks.is_empty(),"no rewards"):return false
 won+=1
 h.click("trial_next")
 return ck(h.panel=="duel_jump" and h.g.snapshot()==old and h.trial.is_empty() and h.shop.balance()==35 and saves()==save_files,"restore real progress")
func run():
 var home=OS.get_environment("XDG_DATA_HOME").simplify_path()
 var args=OS.get_cmdline_user_args()
 if OS.get_environment("JADERIVER_TEST_PROFILE")!="isolated" or not FileAccess.file_exists("res://River.gdc") or FileAccess.file_exists("res://River.gd"):
  printerr("Use the exact APK payload in an isolated desktop test profile.")
  quit(3);return
 if not home.is_absolute_path() or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(home+"/") or not saves().is_empty():
  printerr("Fresh temporary profiles are required.")
  quit(3);return
 if args.size()!=1 or FileAccess.get_sha256(args[0])!=PUBLISHED:
  printerr("Published witness document required.")
  quit(3);return
 var screen=OS.get_environment("TEST_SIZE")
 if screen.is_empty():screen="1600x720"
 var profiles={"1600x720":[1600,720,320],"1440x1080":[1440,1080,576],"1200x1110":[1200,1110,438],"900x900":[900,900,280]}
 if screen not in profiles:
  printerr("Use one of the four documented test sizes")
  quit(3);return
 var preset=profiles[screen]
 root.size=Vector2i(preset[0],preset[1])
 var data=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false;h.sound_on=false;h.vibration=false;h.music.stop();h.menu_melody.stop()
 h.hud.measure_override=float(preset[2])
 h.resize()
 await process_frame
 await process_frame
 print("TOUCH_RECT requested_px=",screen," root=",root.size," logical_viewport=",root.get_visible_rect().size," safe=",h.hud.safe.size," injected_short_dp=",h.hud.measure_override)
 h.click("start")
 h.start_shot(Vector2(0.,1.18))
 settle()
 h.click("next")
 h.start_shot(Vector2(0.,.413723171))
 settle()
 h.click("home")
 old=h.g.snapshot()
 save_files=saves()
 ck(h.level==1 and h.g.turn==1 and h.g.bridge_open and h.shop.balance()==35 and save_files.size()>=3,"formal game parked")
 h.click("trials")
 for profile in 6:
  var count=0
  for row in data.routes:
   if int(row.id)<12:continue
   if not trial(row,profile):break
   count+=1
   await process_frame
  print("CONTROL profile=",profile," travel=",profile%3," left=",profile>=3," precise=",profile%2==1," cleared=",count)
  if errors>0:break
 ck(launches==558 and won==150 and undos==408 and pinches==558 and precision==279,"counts")
 h.back()
 ck(h.panel=="home" and h.level==1 and h.g.snapshot()==old and h.shop.balance()==35 and saves()==save_files,"returned to actual story")
 print("TWIST checks=",checks," failures=",errors," cleared=",won," dual_gestures=",pinches," valid_launches=",launches," precision_confirms=",precision," undo_repeats=",undos," low_force_corrections=",adjusted," max_pull_error_m=",max_error)
 h.queue_free()
 await process_frame
 quit(int(errors!=0))

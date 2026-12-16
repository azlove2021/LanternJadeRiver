extends SceneTree
## Continuous, real-scene QA. Keep it on a temporary profile; software desktop
## numbers are stability signals, not phone frame-rate or temperature claims.
const Routes=preload("res://checks/levels_and_routes.gd")
const Encore=preload("res://checks/encore_routes.gd")
var host
var start=0
var frame_count=0
var actions=0
var shots=0
var games=0
var failures=0
var long_run=false
var duration=0
var peak_nodes=0
var peak_orphans=0
var samples=0
func _initialize():call_deferred("run")
func ck(value,note):
 if not value:
  failures+=1
  if failures<10:printerr("FAIL ",note," stage=",host.level," panel=",host.panel," turn=",host.g.turn)
func elapsed():return Time.get_ticks_msec()-start
func frames(n=1):
 for i in n:
  await process_frame
  frame_count+=1
func tap(key):
 await frames(2)
 if not host.hud.hitmap.has(key):
  ck(false,"missing "+key)
  return
 var point=host.hud.hitmap[key].get_center()
 host.finger(1,point,true)
 await frames()
 host.finger(1,point,false)
 actions+=1
func shoot(v):
 var p=host.hud.safe.get_center()+Vector2(0.,-host.safe_short*.05)
 var delta=Vector2(v.x,v.y*host.sw).normalized()*host.safe_short*host.TRAVELS[1]*v.length()/host.P.LIMIT
 var before=host.g.turn
 host.finger(14,p,true)
 for i in 4:
  host.motion(14,p+delta*(float(i+1)/4.))
  await frames()
 host.finger(14,p+delta,false)
 shots+=1
 ck(host.g.turn==before+1,"stroke accepted")
 await settle()
func settle():
 var ticks=0
 while host.g.in_motion or (host.g.won and host.panel!="win"):
  await frames()
  ticks+=1
  if ticks>900:
   ck(false,"stalled on settlement")
   return
func monitor(label):
 var nodes=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
 var orphans=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
 var resources=int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
 var objects=int(Performance.get_monitor(Performance.OBJECT_COUNT))
 var vram=int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))/1048576.
 var mem=int(Performance.get_monitor(Performance.MEMORY_STATIC))/1048576.
 peak_nodes=maxi(peak_nodes,nodes)
 peak_orphans=maxi(peak_orphans,orphans)
 print("SAMPLE ",label," ",elapsed()," ",games," ",shots," ",frame_count," ",actions," ",nodes," ",orphans," ",resources," ",objects," ",snappedf(mem,.01)," ",snappedf(vram,.01)," ",failures)
 samples+=1
func play(row):
 var id=row[1]
 await tap("map")
 if host.encore!=(id>=8):await tap("switchtab")
 await tap("level%d"%id)
 ck(host.level==id and host.panel=="play","entered "+row[0])
 if failures:return
 if id in [0,1,10]:
  await tap("watch")
  await frames(10)
  await tap("my_turn")
  ck(host.g.turn==0 and host.opening==null,"lesson isolated")
 if id==1:
  await shoot(Vector2(0.,.56))
  await tap("undo")
  await tap("reaim")
  ck(host.has_draft(),"recapture after undo")
  await tap("withdraw")
  ck(host.g.turn==0 and not host.has_draft(),"dismiss")
 for shot in row[3]:
  await shoot(shot)
  if failures:return
 ck(host.g.won and host.panel=="win","route "+row[0])
 if failures:return
 games+=1
 monitor(row[0])
 if id in [0,1,3,6,8,11]:
  await tap("map")
  var snapshot=host.g.snapshot()
  await tap("scores")
  await tap("best_%d"%id)
  await frames(11)
  if host.archive!=null and host.archive.shots.size()>1:
   await tap("nextshot")
   await tap("prevshot")
   await tap("pausefilm")
  await tap("album")
  await tap("map")
  await tap("postcards")
  await tap("clean")
  await frames(4)
  await tap("reveal")
  await tap("album_back")
  await tap("resume")
  ck(snapshot==host.g.snapshot(),"non-destructive review")
  monitor("post"+row[0])
func run():
 if not preload("res://checks/Fresh.gd").ready():
  quit(3)
  return
 start=Time.get_ticks_msec()
 duration=clampi(int(OS.get_environment("QA_DURATION")),20,2400)*1000
 host=load("res://River.tscn").instantiate()
 root.add_child(host)
 host.assist=false
 host.vibration=false
 host.precise=false
 host.travel=1
 host.resize()
 await frames(4)
 print("BEGIN fields=level elapsed_ms games shots frames taps nodes orphan_nodes resources objects static_MB video_MB failures seconds=",duration/1000," size=",root.size," actual=",root.get_visible_rect().size)
 var line=[]
 for k in [0,1,4,5,9,10,12,15]:line.append(Routes.RUNS[k])
 for k in [7,0,2,4]:line.append(Encore.CASES[k])
 while elapsed()<duration or games<2:
  await play(line[games%line.size()])
  if failures or elapsed()>duration+65000:break
 monitor("finished")
 host.queue_free()
 for i in 8:await process_frame
 print("ENDURANCE elapsed_ms=",elapsed()," clears=",games," strokes=",shots," actions=",actions," frames=",frame_count," sample_nodes_max=",peak_nodes," sample_orphans_max=",peak_orphans," errors=",failures)
 quit(int(failures>0))

extends SceneTree
## The formal 49-route record can be replayed either in a clean source checkout
## or by --main-pack on the APK payload. No files in user:// are needed or read.
## All coordinates are physical pull vectors in metres: the shot is opposite.
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const S=preload("res://Shop.gd")
var boards=[P.FIRST]+T.levels()+T.challenges()
var failures=0
var checks=0
var strokes=0
func ck(ok,reason):
 checks+=1
 if not ok:
  failures+=1
  if failures<=24:printerr("FAIL ",reason)
 return ok
func generate():
 var raw=load("res://checks/levels_and_routes.gd").RUNS + load("res://checks/encore_routes.gd").CASES + load("res://checks/voyage_routes.gd").CASES
 var touch={}
 for fixed in load("res://checks/route_tolerance.gd").CASES:
  touch[fixed[0]]=[]
  for a in fixed[3]:touch[fixed[0]].append([a.x,a.y])
 var rows=[]
 for entry in raw:
  var sequence=[]
  for pull in entry[3]:sequence.append([pull.x,pull.y])
  var case={"route":entry[0],"id":entry[1],"mark_mask":entry[2],"pulls_m":sequence}
  # Independent integer touches from the earlier manual fixture; not a
  # universal conversion from raw physics to phone pixels.
  if touch.has(entry[0]):case.drag_at_720=touch[entry[0]]
  rows.append(case)
 rows.sort_custom(func(a,b):return a.id<b.id if a.id!=b.id else a.route<b.route)
 return {"schema":1,"version":"2.3.0","units":"Pull vector in metres [x right, y down]; release is opposite to pull. 0-based board ID. Fresh board per route. No assist for pulls_m. Legacy drag_at_720 is a separate UI fixture (see checks/scrapbook.gd).","routes":rows}
func _initialize():
 var args=OS.get_cmdline_user_args()
 var creating=args.size()==2 and args[0]=="--write-new"
 var path=args[-1] if not args.is_empty() else "res://docs/ROUTE-WITNESSES-v2.3.0.json"
 if creating and (FileAccess.file_exists(path) or not path.ends_with(".json")):
  printerr("Use a new, non-existing .json output path.")
  quit(3);return
 var record=generate() if creating else JSON.parse_string(FileAccess.get_file_as_string(path))
 if not ck(record is Dictionary and record.get("schema")==1 and record.get("version")=="2.3.0" and record.get("routes",[]).size()==49,"header"):
  quit(3);return
 var seen=[]
 var count=[]
 var best=[]
 var marks=[]
 for i in 32:
  best.append(0);marks.append(0);count.append(0)
 for row in record.routes:
  if not ck(row is Dictionary and row.get("id",-1)>=0 and row.id<32 and row.get("route","")!="" and not row.route in seen and row.get("pulls_m",[]).size() in range(1,40),"route header"):continue
  var i=int(row.id)
  var g=P.new(boards[i])
  seen.append(row.route)
  var beat=[]
  for physical in row.pulls_m:
   if not ck(physical.size()==2,"vector length"):break
   var p=Vector2(physical[0],physical[1])
   if not ck(p.is_finite() and p.length()<=P.LIMIT+.00001 and g.launch(p),str(row.route)+": rejected stroke"):break
   while g.in_motion and g.ticks<1000:g.tick()
   ck(not g.in_motion and not g.foul,str(row.route)+": failed to settle")
   beat.append([g.get_left(),g.lit_stars,int(g.bridge_open),g.ticks])
   strokes+=1
  var obtained=T.earned(g)
  if not ck(g.won and g.turn==row.pulls_m.size() and obtained==row.mark_mask,str(row.route)+": result, mask "+str(obtained)):continue
  if creating:row.settles=beat
  else:
   # JSON numbers read as floats; compare each field numerically.
   if ck(row.get("settles",[]).size()==beat.size(),"settle count"):
    for j in beat.size():
     if ck(row.settles[j].size()==4,"settle fields"):
      for k in 4:ck(beat[j][k]==row.settles[j][k],row.route+" stopped differently at stroke "+str(j+1))
  count[i]+=1
  marks[i]=T.earned(g,marks[i])
  if best[i]==0 or g.turn<best[i]:best[i]=g.turn
  print("PASS ",row.route," chapter=",i+1," shots=",g.turn," mark=",obtained)
 var chapters=[]
 for i in 32:
  var b=boards[i]
  ck(count[i]>=1 and 0<best[i] and best[i]<=b.par,str(i)+": par not met")
  chapters.append({"chapter":i+1,"id":i,"name":b.name,"par":b.par,"hint":b.hint,"subtitle":b.subtitle,
   "best_witness":best[i],"num_routes":count[i],"mark_mask":marks[i],"marks":T.marks(i)})
 var income=S.story_income(boards,best,marks)
 ck(T.count_marks(marks)==46 and income==1190,"ledger")
 if creating:
  record.chapters=chapters
  record.settle_fields=["goals_left","star_mask","bridge_open","physics_ticks"]
  record.campaign_income=income
  if failures==0:
   var f=FileAccess.open(path,FileAccess.WRITE)
   if ck(f!=null,"write new JSON"):
    f.store_string(JSON.stringify(record,"  ",true,true)+"\n");f.close()
 else:
  if ck(record.get("chapters",[]).size()==32,"chapters"):
   for i in 32:
    var c=record.chapters[i]
    var z=chapters[i]
    for k in ["name","subtitle","hint","chapter","id","par","best_witness","mark_mask","num_routes"]:
     ck(c[k]==z[k],"chapter "+str(i+1)+" "+k)
    if ck(c.marks.size()==z.marks.size(),"marks"):
     for j in z.marks.size():
      for k in ["name","hint","bit"]:ck(c.marks[j][k]==z.marks[j][k],"mark "+str(i+1)+" "+k)
  ck(record.get("campaign_income",0)==income,"income")
 print("WITNESSES routes=",seen.size()," strokes=",strokes," levels=",chapters.size()," marks=",T.count_marks(marks)," coins=",income," checks=",checks," failures=",failures)
 quit(int(failures!=0))

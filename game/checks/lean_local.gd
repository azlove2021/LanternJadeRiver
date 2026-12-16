extends SceneTree
## Independent finite-difference test only; never linked into the game.
const Read=preload("res://ReaimRead.gd")
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const H=preload("res://Palm.gd")
const L=preload("res://ShotLens.gd")
const TR=preload("res://checks/route_tolerance.gd")
var boards=[P.FIRST]+T.levels()+T.challenges()
var probes=0
var incidents=0
var invalid=0
var better=0
var sank=0
var switched=0
var declined=0
var other=0
var linked={}
var left=0
var right=0
func visible(g,pred,i):
 if pred.paths[i].size()<2:return INF
 var path=pred.paths[i]
 var flight=path[1]-path[0]
 for target in g.board.goals:
  if target.kind==g.kinds[i]:return absf((target.at-g.p[i]).angle_to(flight))
 return INF
func study(g,v,label):
 var pred=L.preview(g,v)
 var before=g.snapshot()
 var note=Read.lean(g,pred)
 probes+=1
 if g.snapshot()!=before:invalid+=1
 if not note.has("text"):return
 incidents+=1
 var i=note.bead
 if note.amount>0:left+=1
 else:right+=1
 linked[g.board.id+1]=linked.get(g.board.id+1,0)+1
 var m=visible(g,pred,i)
 var next=L.preview(g,v.rotated(deg_to_rad(-.25*signf(note.amount))))
 var n=visible(g,next,i)
 if i in next.sunk:
  sank+=1
 elif n<m-.00001:
  better+=1
 elif n==INF:
  switched+=1
  if switched<5:print("LOST ",label," ",snappedf(rad_to_deg(m),.1)," ",note," ",pred.contacts)
 elif n>m+.00001:
  declined+=1
  if declined<5:print("WORSE ",label," ",snappedf(rad_to_deg(m),.1)," -> ",snappedf(rad_to_deg(n),.1)," ",note," ",pred.contacts)
 else:
  other+=1
func _initialize():
 for fixture in TR.CASES:
  var g=P.new(boards[fixture[1]])
  for entry in fixture[3]:
   var hand=H.new()
   hand.configure(1000./(720.*H.TRAVEL),.7797933583373243,720.*.018)
   var point=Vector2(720.,360.)
   hand.down(2,point,true,.1)
   hand.move(2,point+Vector2(entry.x,entry.y),.2)
   var reference=L.attract(g,hand.up(2,false,.3),true)
   var before=g.snapshot()
   for angle in [-19.,-13.,-8.,-6.,-4.,-3.,-2.,-1.,0.,1.,2.,3.,4.,6.,8.,13.,19.]:
    for gain in [.7,.85,1.]:
     var v=reference.rotated(deg_to_rad(angle))*gain
     if v.length()>P.DEAD:study(g,v,[fixture[0],g.turn+1,angle,gain])
   if g.snapshot()!=before:invalid+=1
   g.launch(reference)
   while g.in_motion:g.tick()
  if not g.won:invalid+=1
 print("LABELS ",linked," left=",left," right=",right)
 print("ARCS probes=",probes," note=",incidents," sank=",sank," straighter=",better," lost=",switched," worsened=",declined," inconclusive=",other," mutation_or_clear_errors=",invalid)
 quit(int(invalid>0 or better+sank!=incidents or left<100 or right<100 or linked.size()<8))

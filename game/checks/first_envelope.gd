extends SceneTree
## Synthetic attempt grid: do not present as new-player success rates.
const P=preload("res://RiverPhysics.gd")
const Hand=preload("res://Palm.gd")
const Lens=preload("res://ShotLens.gd")
const Routes=preload("res://TrailLevels.gd")
func _initialize():
 var boards=[P.FIRST,Routes.levels()[0]]
 var total=0
 var mismatch=0
 var critical=0
 var target=0
 for j in 2:
  for mode in [.147,.187,.23]:
   for assist in [false,true]:
    var good=0
    var probes=0
    var rows=[]
    for strength in range(40,86,5) if j==0 else range(10,33,2):
     var got=0
     for angle in range(-12,13,2):
      var distance=roundf(576.*mode*lerpf(P.DEAD,P.LIMIT,strength*.01)/P.LIMIT)
      var delta=(Vector2.DOWN.rotated(deg_to_rad(angle))*distance).round()
      var input=Hand.new()
      input.configure(1000./(576.*mode),.77979336,576.*.018)
      input.down(0,Vector2.ZERO,true,0.)
      input.move(0,delta,0.)
      var board=P.new(boards[j])
      var pull=Lens.attract(board,input.pulling,assist)
      var preview=Lens.preview(board,pull)
      var requested=preview.get("won",false) if j==0 else preview.get("switch",false)
      var fired=board.launch(pull)
      while board.in_motion:board.tick()
      var passed=board.won if j==0 else board.bridge_open
      if passed:got+=1
      if requested!=passed:mismatch+=1
      if assist and ((j==0 and strength==60) or (j==1 and strength==20)) and abs(angle)<=4:
       target+=1
       if not passed:critical+=1
      probes+=1
      total+=1
     rows.append([strength,got])
     good+=got
    print("GATE ",j+1," travel=",mode," assist=",assist," attempts=",probes," positive=",good," [dial, fitted /13]=",rows)
 print("ENTRY probes=",total," preview discrepancy=",mismatch," norm cases=",target," misses=",critical)
 quit(int(mismatch>0 or critical>0))

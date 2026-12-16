extends SceneTree
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
var boards=[P.FIRST]+T.levels()+T.challenges()
var n=0
var failures=0
func test(id,p,expect):
 var g=P.new(boards[id])
 assert(T.coach(g)=="")
 assert(g.launch(p))
 assert(T.coach(g)=="")
 while g.in_motion:g.tick()
 var before=g.snapshot()
 var line=T.coach(g)
 n+=1
 if (expect!="" and not expect in line) or (expect=="" and line!="") or g.snapshot()!=before:failures+=1
 print(id+1," ",p," ",expect," => ",line)
func _initialize():
 test(0,Vector2(0,1.55),"")
 test(0,Vector2(0,.21),"方向")
 test(0,Vector2(0,.58),"补一弹")
 test(0,Vector2(0,.69),"轻弹")
 test(1,Vector2(0,.20),"%")
 test(1,Vector2(0,.56),"越过")
 test(1,Vector2(0,.416),"木桥")
 test(1,Vector2(-1.55,0),"落水")
 test(4,Vector2(-.251307,.520891),"木桥")
 test(4,Vector2(-.251307,.520891)*.77,"白珠")
 test(5,Vector2(-.98,.97),"")
 test(6,Vector2(0,1.55),"")
 test(2,Vector2(-.32,.24),"方向对了")
 test(10,Vector2(-.40,0.),"方向对了")
 test(10,Vector2(-.50,0.),"方向对了")
 print("COACH ",n," failures=",failures)
 quit(int(failures>0))

extends SceneTree
const Palm=preload("res://Palm.gd")
var checks=0
var fail=0
func check(v,msg):
 checks+=1
 if not v:
  fail+=1
  printerr("FAIL ",msg)
func _initialize():
 var h=Palm.new()
 var p=Vector2(300,430)
 h.configure(2.1,.81)
 h.down(0,p,true,0.)
 h.move(0,p+Vector2(0,140),.16)
 var v=h.up(0,false)
 check(v.y>.3,"back pointer continues")
 h.down(0,p,true,1.)
 h.move(0,p+Vector2(0,140),1.65)
 check(h.up(0,false)==v,"duration independent")
 h.down(0,p,true,2.)
 h.move(0,p+Vector2(0,140),2.3)
 h.down(1,p,true,2.31)
 check(h.up(1,false).is_zero_approx() and h.up(0,false).is_zero_approx(),"second finger cancels first")
 h.down(0,p,true,3.)
 h.move(0,p+Vector2(0,140),3.30)
 h.clear()
 check(h.up(0,false).is_zero_approx(),"stale release")
 h.down(0,p,true,4.)
 h.move(0,p+Vector2(2,1),4.08)
 check(h.up(0,false).is_zero_approx(),"deadzone")
 h.down(0,p,false,5.)
 h.move(0,p+Vector2(0,140),5.2)
 check(h.up(0,false).is_zero_approx(),"empty miss not armed")
 h.down(0,p,true,6.)
 h.move(0,p+Vector2(0,140),6.2)
 h.move(0,p,6.5)
 check(h.up(0,false).is_zero_approx(),"return to zero")
 print("TOUCH ",checks," ",fail," failures")
 quit(int(fail>0))

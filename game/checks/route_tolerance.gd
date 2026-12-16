extends SceneTree
## Freeze the original authoring matrix; do NOT optimize it during a run.
## 720 short edge, normal travel, default camera, no physical Android device.
## Each Vector4i is (dx,dy,remaining marbles,bridge open), not a frame delta.
## Restore the same pre-shot position before each independent disturbance.
const P=preload("res://RiverPhysics.gd")
const T=preload("res://TrailLevels.gd")
const Palm=preload("res://Palm.gd")
const L=preload("res://ShotLens.gd")
const CASES=[
 ["1_lamp",0,32,[Vector4i(-1,102,0,0)]],
 ["2_bridge",1,2,[Vector4i(0,36,1,1),Vector4i(-111,0,0,1)]],
 ["2_dry",1,4,[Vector4i(-30,41,1,0),Vector4i(-10,-65,1,0),Vector4i(19,-59,1,0),Vector4i(-90,0,1,0),Vector4i(-84,-7,1,0),Vector4i(17,60,0,0)]],
 ["3_direct",2,32,[Vector4i(-38,0,1,0),Vector4i(13,26,1,0),Vector4i(-65,40,0,0)]],
 ["3_double",2,1,[Vector4i(-98,56,0,0)]],
 ["4_bank",3,8,[Vector4i(128,37,1,0),Vector4i(-71,-19,1,0),Vector4i(-31,69,0,0)]],
 ["4_jade",3,16,[Vector4i(-43,12,2,0),Vector4i(-27,70,1,0),Vector4i(79,7,1,0),Vector4i(-56,35,0,0)]],
 ["4_red",3,8,[Vector4i(56,27,2,0),Vector4i(-57,37,1,0),Vector4i(-72,-20,1,0),Vector4i(-31,69,0,0)]],
 ["5_dry",4,4,[Vector4i(10,49,1,0),Vector4i(-44,26,1,0),Vector4i(4,-66,1,0),Vector4i(17,-59,1,0),Vector4i(-85,-2,1,0),Vector4i(-79,-7,1,0),Vector4i(-5,61,0,0)]],
 ["5_white",4,2,[Vector4i(-26,42,1,1),Vector4i(1,49,1,1),Vector4i(-107,2,0,1)]],
 ["6_bank",5,32,[Vector4i(-96,74,0,0)]],
 ["6_low",5,0,[Vector4i(4,45,1,0),Vector4i(-32,-6,1,0),Vector4i(3,-42,1,0),Vector4i(27,-33,1,0),Vector4i(-80,-1,1,0),Vector4i(-73,-9,1,0),Vector4i(0,34,0,0)]],
 ["7_split",6,33,[Vector4i(0,135,0,0)]],
 ["7_two",6,1,[Vector4i(4,31,2,0),Vector4i(-21,13,2,0),Vector4i(-73,64,1,0),Vector4i(15,-24,1,0),Vector4i(69,57,0,0)]],
 ["8_jade",7,10,[Vector4i(0,51,2,1),Vector4i(-14,-26,2,1),Vector4i(-76,4,2,1),Vector4i(-2,-24,2,1),Vector4i(111,0,1,1),Vector4i(22,11,1,1),Vector4i(72,0,1,1),Vector4i(-1,28,1,1),Vector4i(-110,0,0,1)]],
 ["8_red",7,2,[Vector4i(0,51,2,1),Vector4i(-111,0,1,1),Vector4i(-77,-6,1,1),Vector4i(-1,-26,1,1),Vector4i(110,2,0,1)]],
 ["10_east",9,1,[Vector4i(0,91,1,0),Vector4i(21,-36,1,0),Vector4i(74,4,1,0),Vector4i(3,55,1,1),Vector4i(-114,0,0,1)]],
 ["10_west",9,2,[Vector4i(81,2,2,0),Vector4i(3,55,2,1),Vector4i(-114,0,1,1),Vector4i(-82,0,1,1),Vector4i(1,-48,1,1),Vector4i(26,1,1,1),Vector4i(1,90,0,1)]],
 ["11_relay",10,1,[Vector4i(-123,-1,1,0),Vector4i(-3,38,1,0),Vector4i(-95,73,0,0)]],
 ["11_roof",10,2,[Vector4i(-21,34,2,0),Vector4i(-95,75,1,0),Vector4i(33,-41,1,0),Vector4i(-124,-1,0,0)]],
 ["12_gold",11,1,[Vector4i(-25,42,3,1),Vector4i(-10,31,3,1),Vector4i(-112,-1,2,1),Vector4i(-75,6,2,1),Vector4i(-1,24,2,1),Vector4i(113,0,1,1),Vector4i(76,6,1,1),Vector4i(0,24,1,1),Vector4i(-114,1,0,1)]],
 ["12_red",11,2,[Vector4i(-25,42,3,1),Vector4i(-6,61,3,1),Vector4i(-114,3,2,1),Vector4i(-76,-6,2,1),Vector4i(2,-24,2,1),Vector4i(113,0,1,1),Vector4i(76,0,1,1),Vector4i(0,-32,1,1),Vector4i(-112,-3,0,1)]],
 ["9_both",8,2,[Vector4i(25,31,3,0),Vector4i(66,49,2,0),Vector4i(-35,11,2,0),Vector4i(-26,-22,2,0),Vector4i(-68,51,1,0),Vector4i(33,-27,1,0),Vector4i(0,98,0,0)]],
 ["9_gold",8,1,[Vector4i(0,99,2,0),Vector4i(28,11,2,0),Vector4i(66,51,1,0),Vector4i(-47,-6,1,0),Vector4i(-68,51,0,0)]],
]
var boards=[P.FIRST]+T.levels()+T.challenges()
var errors=[]
var n=0
func check(ok,msg):
 n+=1
 if not ok:
  errors.append(msg)
  if errors.size()<6:printerr("FAIL ",msg)
func test(g,offset):
 var hand=Palm.new()
 hand.configure(1000./(720.*Palm.TRAVEL),.7797933583373243,720.*.018)
 var p=Vector2(720.,360.)
 hand.down(2,p,true,.1)
 hand.move(2,p+offset,.2)
 var raw=hand.up(2,false,.3)
 var before=g.snapshot()
 check(L.attract(g,raw,false)==raw,"assist-off must be identity")
 var pull=L.attract(g,raw,true)
 check(absf(raw.length()-pull.length())<.00001,"no added strength")
 check(g.snapshot()==before,"no state effects")
 check(g.launch(pull),"legal gesture")
 while g.in_motion:g.tick()
 var after=g.snapshot()
 var line=T.coach(g)
 check(g.snapshot()==after,"coach is passive")
 return line
func _initialize():
 var steady=[0,0]
 var last=[0,0]
 var stages=[0,0]
 var routes=[0,0]
 var scene=0
 var early=0
 var hints=0
 for item in CASES:
  var page=int(item[1]>=8)
  routes[page]+=1
  var g=P.new(boards[item[1]])
  var idx=0
  for entry in item[3]:
   idx+=1
   var before=g.snapshot()
   var center=Vector2(entry.x,entry.y)
   var good=0
   for dx in range(-4,5,2):
    for dy in range(-4,5,2):
     g.restore(before)
     var line=test(g,center+Vector2(dx,dy))
     if not g.foul and g.get_left()==entry.z and int(g.bridge_open)==entry.w:
      good+=1
      if idx==item[3].size() and g.won and T.earned(g)==item[2]:last[page]+=1
     elif g.won and idx<item[3].size():early+=1
     elif not line.is_empty():hints+=1
   if item[0]=="4_bank" and idx==1:
    print("IV bank first step: ",good,"/25")
    check(good>=22,"bank opening lost tolerance")
   steady[page]+=good
   stages[page]+=1
   g.restore(before)
   test(g,center)
   check(not g.foul and g.get_left()==entry.z and int(g.bridge_open)==entry.w,"exact "+item[0]+" "+str(idx))
   scene+=1
  check(g.won and T.earned(g)==item[2],"original route "+item[0])
 for page in 2:
  print(["Story","Encore"][page]," stages=",steady[page],"/",25*stages[page]," endings=",last[page],"/",25*routes[page])
 check(steady[0]>=1502 and last[0]>=378,"preserve story baseline")
 check(steady[1]>=1169 and last[1]>=181,"preserve encore baseline")
 print("TOLERANCE center shots=",scene," early wins=",early," coach lines on deviations=",hints," checks=",n," failures=",errors.size())
 quit(int(not errors.is_empty()))

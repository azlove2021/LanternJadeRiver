extends RefCounted
## Autoplay one idea on a completely separate fresh board.
## Never touches the player's game, undo, award, best score or saved inputs.
const P=preload("res://RiverPhysics.gd")
const DRAW_BEGIN=.52
const DRAW_END=1.83
const RELEASE=2.53
# Deliberately avoid showing the full seventh-level double. Teach a lay-up instead.
const GESTURES=[
 Vector2(0.,1.18),Vector2(0.,.41372317),Vector2(-1.04,.78),
 Vector2(.60476464,.38225737),Vector2(-.25130680,.52089053),
 Vector2(-.98748201,.97825319),Vector2(.03950736,.35252714),
 Vector2(0.,.58438092),
 Vector2(.249731,.38775),Vector2(.921,0.),Vector2(-1.33,0.),Vector2(-.2513068,.52089053)]
const EXTRA_ANCHORS=[Vector2(1.37,2.18),Vector2(-2.94,-2.05),Vector2(1.76,2.46),Vector2(1.93,-2.01)]
const LEAD=[
 "对准红珠。手往下拉，蓝珠就往上弹。",
 "先别碰金珠。轻轻拉一点，让蓝珠停在铜钮。", 
 "找准三珠连线，先瞄白珠的正中。",
 "先往朱珠身后挪，留一条出手的直线。",
 "别让蓝珠停上去。这枚铜钮只要白珠。",
 "先忘记灯槽。让朱珠冲向岸边那点金纹。",
 "轻轻靠近朱珠，给第二弹留一点角度。",
 "开桥前先收力，把蓝珠留在铜钮上。",
 "也可以先让开正中，准备从两翼点灯。",
 "看河道下方。先绕过水，再找铜钮。",
 "对准第一颗白珠，留心接力的方向。",
 "白珠要停下，不是撞过铜钮就算。"]
const AFTER=[
 "亮圈就是传力的地方。接下来换你来试。",
 "蓝珠稳稳停下，木桥才会落下。路过不算。",
 "蓝传白，白传青。记住刚才那两声脆响。",
 "这是给朱珠让路。换你来，也可以先收青珠。",
 "白珠留下压台，金珠就能过河了。",
 "借一次岸边的回弹，绕开中间的石墩。",
 "试试先送走一颗。高手还能让两盏灯同时亮。",
 "桥通了。两颗花珠要往相反的方向走。",
 "绕到花珠背后送它。也可以先点金灯。",
 "浅滩够宽。现在找一条过石墩的路。",
 "两次接力后，青珠就沿着这一条线走。",
 "木桥放平了，先想好哪颗花珠最后进灯。"]
var state
var level=0
var pull=Vector2.ZERO
var t=0.
var elapsed=0.
var sim=0.
var finished=false
var last_mark=Vector2.ZERO
var cues=[]
var shot=false
var hits=0
var events=[]
func _init(board):
 level=board.id
 state=P.new(board)
 pull=GESTURES[level]
func amount():
 return smoothstep(DRAW_BEGIN,DRAW_END,t)
func advance(dt):
 cues.clear()
 var d=minf(.0833,dt)
 t+=d
 if finished:
  elapsed+=d
  return
 if t<RELEASE:return
 if not shot:
  shot=true
  state.launch(pull)
  cues.append("flick")
 sim+=d*.67
 while sim>=P.STEP and state.in_motion and not finished:
  sim-=P.STEP
  state.tick()
  for e in state.pulses:
   var kind=e[0]
   events.append(kind)
   last_mark=e[1]
   if kind=="hit":
    hits+=1
    cues.append("clack")
    if level==0 or (level==2 and hits==2) or (level==10 and hits==3):finished=true
   elif kind=="bank" and level==5 and e[2]==1:
    finished=true
    cues.append("wall")
   elif kind=="bridge":
    finished=true
    cues.append("bridge")
  if not state.in_motion:
   finished=true
   if level in [3,6,8,9]:last_mark=state.p[0]


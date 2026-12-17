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
 Vector2(.249731,.38775),Vector2(.921,0.),Vector2(-1.33,0.),Vector2(-.2513068,.52089053),
 Vector2(-0.819504440,0.655603528),
 Vector2(-1.273422599,-0.000000000),
 Vector2(-0.000000000,1.010644555),
 Vector2(-1.024258375,0.714615941),
 Vector2(-1.142394543,0.987438381),
 Vector2(-0.862760425,-1.287689567),
 Vector2(-1.141526341,0.988442004),
 Vector2(-1.273144960,0.811912477),
 Vector2(-1.191999912,0.894000232),
 Vector2(-0.459619462,0.459619343),
 Vector2(-1.450000048,0.000000000),
 Vector2(-0.000000000,0.972792566),
 Vector2(-0.000000000,0.581835032),
 Vector2(-0.416690230,-0.000000000),
 Vector2(-1.010984063,-0.000000000),
 Vector2(-1.281806588,-0.000000000),
 Vector2(-1.450000048,0.000000000),
 Vector2(-0.348308593,0.348308593),
 Vector2(-0.930000007,1.240000010),
 Vector2(0.349677920,0.349678159)]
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
const NIGHT_AFTER=["慢盏要轻，到灯边太快会滑过去。",
 "金星亮起，金灯解锁。再去找青珠。",
 "朱灯亮了，青灯的锁也开了。",
 "青珠也有一颗星。这次让它先走也行。",
 "金珠先碰上岸，回来的路能经过星。",
 "先撞岸的是蓝珠，让它反弹再撞朱珠。",
 "青灯亮后，下一盏要轻一点。",
 "另一边也能借岸，两种顺序都有印记。",
 "两颗白珠连着传力，最后才轮到青。",
 "白星亮起，金灯开了。下一弹先换位置。",
 "先点青灯，转身还要找近处的朱珠。",
 "灯口的数字告诉你下一盏点哪一颗。",
 "桥已放下。先过青星，再点青灯。",
 "木桥落下就不会升起。白珠还能传力。",
 "沿浅滩换了岸，还要经过蓝星再停钮。",
 "浅滩一直开着，另一边还要把桥放下。",
 "白珠传金。上方朱梅是下一盏。",
 "桥放下了。再想想朱珠该借哪一面岸。",
 "擦过朱珠。下一步，蓝珠能否再碰到白珠？",
 "白珠留在岸上。青走浅滩，朱金走桥。"]
func advice():
 if level>=12:return NIGHT_AFTER[level-12] if finished else state.board.hint
 return AFTER[level] if finished else LEAD[level]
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
    if level in [0,12,30] or (level==20 and hits==3) or (level==2 and hits==2) or (level==10 and hits==3):finished=true
   elif kind=="bank" and ((level in [5,16] and e[2]==1) or (level==17 and e[2]==0)):
    finished=true
    cues.append("wall")
   elif kind=="bridge":
    finished=true
    cues.append("bridge")
  if not state.in_motion:
   finished=true
   if level in [3,6,8,9,26]:last_mark=state.p[0]


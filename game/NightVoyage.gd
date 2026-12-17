extends RefCounted
## 13–32 夜航篇。手工落点以米计，x 向右，y 向下。
## Blue never sinks. A star is a persistent stamp, not a bonus for any contact.
## Gates belong to the table (mirrored in the preview, undo and film simulators).
const COLOR={"red":1,"jade":2,"gold":4,"relay":5,"player":0}
const WHO={"red":"朱","jade":"青","gold":"金","relay":"白","player":"蓝"}
const R="red"
const J="jade"
const G="gold"
const W="relay"
const B="player"
static func m(kind,x,y):
 return {"kind":kind,"at":Vector2(x,y),"color":COLOR[kind]}
static func c(kind,x,y,slow=0.):
 var cup=m(kind,x,y)
 cup.r=.555
 if slow>0.:cup.vmax=slow
 return cup
static func k(x,y,r=.39):
 return {"at":Vector2(x,y),"r":r}
static func star(key,x,y,who="",radius=.46):
 return {"kind":key,"who":key if who=="" else who,"at":Vector2(x,y),"r":radius}
static func river(key,u,v,cx,y1,y2,south=1.87,width=1.16):
 return {"water":[Rect2(cx-width*.5,-3.5,width,3.5+south)],"switch_pos":Vector2(u,v),"switch_r":.52,
  "switch_kind":key,"bridge":Rect2(cx-width*.5-.03,y1,width+.06,y2-y1)}
static func scene(no,art,name,subtitle,hint,par,x,y,b,cups,stones,extra={},runes=[],order=[]):
 var layout={"id":no-1,"art":art,"name":name,"subtitle":subtitle,"hint":hint,"par":par,
  "start":Vector2(x,y),"beads":b,"goals":cups,"bumpers":stones,"water":[]}
 layout.merge(extra,true)
 if no==30:layout.bank_edge=Vector2(2.14,3.50)
 if not runes.is_empty():layout.runes=runes
 if not order.is_empty():layout.order=order
 return layout
static func boards() -> Array[Dictionary]:
 return [
  # 13–16 · Give each rule a quiet entrance before combining it with another.
  scene(13,0,"薄荷听露","慢盏，轻弹入灯","羽纹是慢盏。瞄准朱珠，先试六成力。",2,-3.65,1.50,
   [m(R,-1.15,-.50)],[c(R,1.35,-2.50,4.8)],
   [k(-2.62,-1.83,.48),k(.26,.46,.54),k(2.83,.87,.41)]),
  scene(14,6,"初星引航","过星，点亮灯槽","金珠经过金星，金灯的锁才会打开。",3,-3.92,.78,
   [m(G,-2.22,.78),m(J,-1.43,-1.54)],[c(G,3.47,.78),c(J,1.76,-1.54)],
   [k(-.76,-.35,.4),k(2.86,-1.05),k(1.14,2.07)],{},[star(G,.18,.78)]),
  scene(15,2,"梅开见月","先朱灯，后青灯","灯槽上有锁。先点亮朱梅，再收青月。",3,0.,2.66,
   [m(J,1.68,1.06),m(R,0.,.64)],[c(J,3.63,1.06),c(R,0.,-2.33)],
   [k(1.21,-.36,.47),k(-1.54,.93,.39),k(-2.84,-1.47,.55)],{},[],[R,J]),
  scene(16,1,"双星照岸","两道星轨，任选先后","两颗花珠各过自己的星。先选一颗。",5,-3.8,1.85,
   [m(R,-2.08,.65),m(J,2.39,.76)],[c(R,2.10,-2.266),c(J,.75,2.5)],
   [k(-1.97,-1.76,.46),k(.11,1.79,.34),k(.51,-.11,.35)],{},
   [star(R,-.43,-.50),star(J,1.57,1.63)]),
  # 17–20 · A flower banks, then a cue banks. The third scene couples the two
  # lanes; in the last a bank and a direct route compete for the same space.
  scene(17,5,"檐下摘星","金珠借岸，反弹过星","瞄准金珠，让它借上岸回身摘星。",3,-3.763,-.442,
   [m(G,-2.4,-1.62)],[c(G,2.9,-1.05)],
   [k(-.01,-1.26,.64),k(-.63,.38,.34),k(1.43,1.33,.51)],{"bank_at":Vector2(-.47,-3.50)},[star(G,1.31,-2.12)]),
  scene(18,0,"回澜问石","借下岸，换蓝珠的方向","石阵挡在正面。让蓝珠先弹下岸试试。",3,-3.79,.38,
   [m(R,.80,.30)],[c(R,2.58,-1.48)],
   [k(-1.45,.23,.65),k(-2.68,-1.73,.38),k(1.83,1.35,.49)],{"bank_edge":Vector2(-1.84,3.50)},[star(R,1.70,-.60)]),
  scene(19,6,"鱼跃长亭","先弹青月，后送朱梅","青月绕不过亭子？让青珠借上岸回身。",5,-3.82,-.46,
   [m(J,-2.5,-1.58),m(R,-1.43,1.28)],[c(J,2.83,-1.34),c(R,3.68,1.28,5.4)],
   [k(-.55,-1.46,.54),k(.69,-.4,.48),k(2.42,2.36,.37)],{"bank_at":Vector2(-.42,-3.5)},[],[J,R]),
  scene(20,2,"碎月归潮","隔岸争辉，两路皆通","上下两灯共用一个起点。哪一盏先亮？",5,-3.82,.04,
   [m(G,-2.32,-.98),m(J,-2.12,1.12)],[c(G,2.83,-1.76),c(J,2.8,1.58)],
   [k(.33,-1.35,.55),k(.65,1.29,.48),k(-1.64,-.05,.33)],{"bank_at":Vector2(.41,-3.5),"bank_edge":Vector2(.39,3.50)}),
  # 21–24 · White can carry energy, be a key itself or move aside for a return.
  scene(21,6,"双鹭传书","双白接力，送青过星","认准两颗白珠的连线，传力给青珠。",2,-3.62,2.45,
   [m(W,-2.66,1.73),m(W,-1.46,.83),m(J,-.26,-.07)],[c(J,2.54,-2.17)],
   [k(-2.4,-.5,.52),k(.42,1.52,.56),k(2.75,.09,.4)],{},[star(J,1.16,-1.135)]),
  scene(22,1,"松间解扣","白珠是钥匙，金珠入灯","白珠穿过白星，打开金灯。别让它堵住金珠。",4,-3.63,2.53,
   [m(W,-2.83,1.73),m(G,-1.63,-1.42)],[c(G,3.45,-1.42)],
   [k(-.74,-.37,.44),k(.25,1.56,.56),k(2.64,.77,.45)],{},[star(G,-1.99,.89,W)]),
  scene(23,0,"荷间并蒂","隔荷传力，也可先收近灯","先传青，还是先取朱？白珠只帮一条线。",5,-3.73,1.64,
   [m(W,-2.47,1.64),m(J,.33,1.64),m(R,-1.63,-1.68)],[c(J,3.75,1.64),c(R,1.52,-1.68,5.25)],
   [k(-1.,.02,.56),k(2.01,-.08,.54),k(3.03,-2.,.42)],{},[star(J,2.12,1.64)]),
  scene(24,7,"拾阶寻光","青、金、朱，三灯次第开","先送青珠。灯口上的数字是点灯次序。",6,-3.69,2.48,
   [m(R,.9,-1.54),m(J,-3.69,.54),m(G,-1.33,.97)],
   [c(R,3.55,-1.54),c(J,-3.69,-2.17),c(G,2.91,.97)],
   [k(-1.7,-1.19,.44),k(.87,-.19,.45),k(1.78,2.34,.39)],{},[star(G,.02,.97)], [J,G,R]),
  # 25–28 · The switch may be on either shore. Some ferry crossings are optional.
  scene(25,0,"清泉扣桥","停蓝、过桥、轻收尾","蓝珠停钮放桥。青珠过星入灯，再轻送朱珠。",5,-3.84,1.80,
   [m(J,-2.26,-.98),m(R,-2.68,.40)],[c(J,3.28,-.98),c(R,-2.68,2.45,4.8)],
   [k(1.71,.78,.48),k(-1.33,1.61,.36)],river(B,-3.84,-.98,-.04,-1.74,-.18),[star(J,1.53,-.98)],[J,R]),
  scene(26,5,"一苇行舟","白珠搭桥，再借白珠","白珠压台，桥就固定。再借它传力给金珠。",4,-4.01,-.63,
   [m(W,-3.12,-.63),m(G,-.99,-.63)],[c(G,3.36,-.63)],
   [k(-2.69,1.43,.54),k(2.36,-2.08,.4),k(1.72,1.41,.38)],
   river(W,-2.13,-.63,.39,-1.35,.08),[star(G,1.9,-.63)]),
  scene(27,6,"隔水点星","过浅滩，找回蓝星","先沿浅滩到右岸。蓝珠经过蓝星，停上铜钮。",5,-3.35,2.54,
   [m(G,1.86,-1.12)],[c(G,-3.49,-1.12)],
   [k(-2.17,.38,.48),k(.68,.67,.34),k(2.03,1.23,.38)],
   river(B,3.25,-1.12,-.77,-1.86,-.38,1.71),[star(G,3.25,.47,B)]),
  scene(28,2,"雁返斜阳","浅滩与长桥，来回两路","金珠走浅滩，青珠走桥。打完还要换岸。",8,-3.95,2.43,
   [m(G,-2.26,2.43),m(J,2.,-.91)],[c(G,3.52,2.43),c(J,-3.41,-.91)],
   [k(-1.41,.20,.4),k(1.53,.75,.35),k(3.62,-2.24,.36)],
   river(B,3.23,-.91,.03,-1.77,-.14,1.62),[star(G,.18,2.43)]),
  # 29–32 · Long-form compositions and one deliberately short breathing space.
  scene(29,1,"折梅次第","白传金，金开朱，朱开青","先借白珠点金，再到上方收朱。留青到最后。",8,-3.84,.23,
   [m(W,-2.59,.23),m(G,-.32,.23),m(J,1.74,1.84),m(R,-1.37,-1.9)],
   [c(J,-2.72,1.84,5.54),c(G,3.39,.23),c(R,2.83,-1.90)],
   [k(-2.33,1.04,.28),k(.43,-.84,.39),k(2.27,-.75,.27)],
   {},[star(R,.44,-1.9),star(J,-.07,1.84)],[G,R,J]),
  scene(30,7,"赤影双舟","白珠压台，借岸收朱","白珠停台通金灯，过桥再借下岸送朱。",7,-3.84,2.61,
   [m(W,-3.1,1.87),m(G,-1.54,-.51),m(R,1.41,2.)],
   [c(R,3.72,1.13),c(G,3.48,-.51)],
   [k(-1.82,-1.95,.48),k(2.60,1.41,.31),k(1.78,-2.16,.4)],
   river(W,-2.16,.93,.05,-1.16,.24,1.48),[star(G,1.51,-.51),star(R,2.75,2.89,R,.35)]),
  scene(31,6,"一线穿云","一珠两响，双灯同明","蓝珠朝右上弹出。擦过朱梅，还会遇见白珠。",4,-3.58,2.17,
   [m(R,-2.492,.234),m(W,-1.38,.44),m(G,-.24,.22)],[c(R,-2.821,-2.416),c(G,2.02,-.21,6.1)],
   [k(-.6,-1.55,.53),k(.8,1.66,.45),k(2.92,-1.36,.4),k(-1.35,2.66,.35)],
   {},[star(R,-2.644,-1.),star(G,.81,.01)]),
  scene(32,7,"灯火归江","两岸三星，一盏留给归舟","白珠停台。朱金走桥，青走浅滩，各过同色星。",11,3.82,2.66,
   [m(W,3.17,2.01),m(R,1.54,-1.37),m(G,-2.,.10),m(J,1.81,2.46)],
   [c(R,-3.45,-1.37),c(G,3.71,.10),c(J,-3.41,2.46,5.34)],
   [k(-1.52,-2.31,.39),k(-2.7,1.35,.43),k(2.93,-2.20,.38)],
   river(W,2.14,.98,-.29,-2.03,.84,1.64),[star(R,-1.93,-1.37),star(G,1.04,.10),star(J,-.39,2.46)])
 ]
# An imprint should express a decision, not just “cleared”. A few open boards
# have mutually exclusive pairs. The evidence is always read from a settled run.
const STAMPS=[
 [["露珠","一弹入慢盏"]],
 [["启明","金珠先入灯，三弹内"]],
 [["次第","两弹点亮朱青"]],
 [["东风","先朱后青"],["西风","先青后朱"]],
 [["檐星","花珠借岸入灯"]],
 [["回澜","蓝珠借岸，一弹过星"]],
 [["亭月","借岸入灯，五弹内"]],
 [["长潮","先金再青，至少一珠借岸"],["短潮","先青再金，至少一珠借岸"]],
 [["鹭影","借白传青，一弹入灯"]],
 [["解扣","先开星锁，三弹内送金"]],
 [["远荷","先青，白珠传力"],["近荷","先朱，五弹内"]],
 [["循光","五弹内按序收齐"]],
 [["泉眼","青珠从桥上过河"]],
 [["一苇","白珠搭桥，再传金过桥"]],
 [["蓝星","蓝珠引星，三弹内过桥"]],
 [["雁去","先金，青珠过桥"],["雁归","先青过桥，后金"]],
 [["梅枝","白传金，七弹内收齐"]],
 [["双舟","送金过桥，朱珠借岸"]],
 [["穿云","同一弹亮两灯"]],
 [["归灯","先朱，朱金皆过桥"],["远帆","先青，朱金皆过桥"]]
]
static func marks(id:int) -> Array[Dictionary]:
 var list:Array[Dictionary]=[]
 if id<12 or id>=12+STAMPS.size():return list
 for i in STAMPS[id-12].size():
  var pair=STAMPS[id-12][i]
  list.append({"name":pair[0],"hint":pair[1],"bit":1<<i})
 return list
static func earned(g,old:int) -> int:
 if not g.won:return old
 var n=g.turn
 var first=g.first_goal
 var crossed=g.bridge_mask
 var bits=0
 match g.board.id+1:
  13:bits=int(n==1)
  14:bits=int(first==G and n<=3)
  15:bits=int(n<=2)
  16:bits=1 if first==R else 2
  17:bits=int(g.banked)
  18:bits=int(n==1 and (g.shot_banks&1)!=0)
  19:bits=int(g.banked and n<=5)
  20:
   if g.banked:bits=1 if first==G else 2
  21:bits=int(g.relayed and n==1)
  22:bits=int(n<=3)
  23:bits=int(g.relay_mask&4!=0) if first==J else (2 if n<=5 else 0)
  24:bits=int(n<=5)
  25:bits=int(crossed&2!=0)
  26:bits=int(g.switch_index==1 and crossed&4!=0 and g.relay_mask&4!=0)
  27:bits=int(crossed&2!=0 and n<=3)
  28:
   if crossed&4:bits=1 if first==G else 2
  29:bits=int(n<=7 and g.relay_mask&4!=0)
  30:bits=int(crossed&4!=0 and g.bank_mask&8!=0)
  31:bits=int(g.double_goal)
  32:
   if crossed&12==12:bits=1 if first==R else (2 if first==J else 0)
 return old|bits

static func clue(g) -> String:
 if g.won:return ""
 if g.foul:return "落水了，星灯与球位都已还原。"
 if g.turn==0:return g.board.hint
 if g.board.has("switch_pos") and not g.bridge_open:
  if g.board.id==26:return "沿浅滩到右岸，蓝珠过星，停稳铜钮。"
  return WHO[g.board.switch_kind]+"珠停上铜钮，落桥后便能自由移动。"
 var order=g.board.get("order",[])
 var must=""
 for kind in order:
  if not g.sunk[g.kinds.find(kind)]:
   must=kind
   break
 for key in g.board.get("runes",[]):
  if must!="" and must!=key.kind:continue
  if not g.has_star(key.kind):
   var actor=WHO[key.who]
   return actor+"珠经过"+actor+"星，解开"+WHO[key.kind]+"灯的锁。"
 if must!="":return "接下来点亮"+WHO[must]+"灯，再收下一颗。" if g.get_left()>1 else "最后收"+WHO[must]+"珠。顺着灯口的方向送。"
 if g.get_left()==1:
  for cup in g.board.goals:
   if g.sunk[g.kinds.find(cup.kind)]:continue
   if cup.get("vmax",8.)<=6.15:return "羽纹慢盏，"+WHO[cup.kind]+"珠到灯口要轻。"
   return "换个角度，把"+WHO[cup.kind]+"珠送进同色灯槽。"
 return g.board.hint


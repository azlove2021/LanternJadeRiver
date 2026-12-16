extends RefCounted
## Encore, a quartet that tests planning over a whole table.  board.id is the
## stable save index and board.art maps the environment to an existing season.
## No timers / scores based on wall-clock time. Optimal routes are not mandatory.
static func boards() -> Array[Dictionary]:
 return [
  {
   "id":8,"art":0,"name":"燕剪春风","subtitle":"三向分灯，先留回身路",
   "hint":"三盏灯朝向不同。收完这一颗，下一颗从哪边送？","par":6,
   "start":Vector2(0.,2.35),
   "beads":[{"at":Vector2(-1.72,.06),"color":1,"kind":"red"},{"at":Vector2(1.72,.06),"color":2,"kind":"jade"},{"at":Vector2(0.,.88),"color":4,"kind":"gold"}],
   "goals":[{"at":Vector2(-3.48,-1.72),"r":.56,"kind":"red","color":1},{"at":Vector2(3.48,-1.72),"r":.56,"kind":"jade","color":2},{"at":Vector2(0.,-2.43),"r":.56,"kind":"gold","color":4}],
   "bumpers":[{"at":Vector2(-1.02,-1.20),"r":.37},{"at":Vector2(1.02,-1.20),"r":.37},{"at":Vector2(-2.92,1.45),"r":.37},{"at":Vector2(2.92,1.45),"r":.37}],
   "water":[]
  },
  {
   "id":9,"art":1,"name":"荷塘回渡","subtitle":"铜钮在对岸，先找浅滩",
   "hint":"铜钮在左，蓝珠在右。河水尽头还有一条浅滩。","par":7,
   "start":Vector2(2.58,2.47),
   "beads":[{"at":Vector2(2.58,.37),"color":1,"kind":"red"},{"at":Vector2(-2.09,-.95),"color":2,"kind":"jade"}],
   "goals":[{"at":Vector2(2.58,-2.5),"r":.54,"kind":"red","color":1},{"at":Vector2(3.60,-.95),"r":.53,"kind":"jade","color":2}],
   "bumpers":[{"at":Vector2(.98,.89),"r":.42},{"at":Vector2(-2.28,1.02),"r":.34},{"at":Vector2(-4.02,.94),"r":.34}],
   "water":[Rect2(-1.28,-3.50,1.26,5.06)],
   "switch_pos":Vector2(-3.43,-.95),"switch_r":.53,"switch_kind":"player",
   "bridge":Rect2(-1.31,-1.65,1.32,1.40)
  },
  {
   "id":10,"art":6,"name":"双璧映月","subtitle":"连珠传青，借檐送朱",
   "hint":"两颗白珠连着传力。朱珠的直路被挡，试试借岸。","par":6,
   "start":Vector2(-3.62,1.21),
   "beads":[{"at":Vector2(-2.55,1.21),"color":5,"kind":"relay"},{"at":Vector2(-1.28,1.21),"color":5,"kind":"relay"},{"at":Vector2(.02,1.21),"color":2,"kind":"jade"},{"at":Vector2(-1.75,-1.56),"color":1,"kind":"red"}],
   "goals":[{"at":Vector2(3.72,1.21),"r":.57,"kind":"jade","color":2,"vmax":8.4},{"at":Vector2(2.82,-1.14),"r":.57,"kind":"red","color":1}],
   "bumpers":[{"at":Vector2(.08,-1.48),"r":.60},{"at":Vector2(-.09,-.03),"r":.40}],
   "bank_at":Vector2(0.,-3.50),"water":[]
  },
  {
   "id":11,"art":7,"name":"花市巡游","subtitle":"白珠搭桥，三色会灯",
   "hint":"让白珠稳稳落台。三盏灯分两岸，先看看归来时走哪条路。","par":9,
   "start":Vector2(-3.74,2.85),
   "beads":[{"at":Vector2(-3.19,1.71),"color":5,"kind":"relay"},{"at":Vector2(-1.86,-1.72),"color":1,"kind":"red"},{"at":Vector2(1.82,-.45),"color":2,"kind":"jade"},{"at":Vector2(-1.84,.82),"color":4,"kind":"gold"}],
   "goals":[{"at":Vector2(3.55,-1.72),"r":.53,"kind":"red","color":1},{"at":Vector2(-3.54,-.45),"r":.53,"kind":"jade","color":2},{"at":Vector2(3.55,.82),"r":.53,"kind":"gold","color":4}],
   "bumpers":[{"at":Vector2(2.07,1.98),"r":.38},{"at":Vector2(-1.88,2.28),"r":.38}],
   "water":[Rect2(-.62,-3.50,1.24,5.56)],
   "switch_pos":Vector2(-2.41,.18),"switch_r":.49,"switch_kind":"relay",
   "bridge":Rect2(-.65,-2.42,1.30,3.94)
  }
 ]

static func marks(id:int) -> Array[Dictionary]:
 match id:
  8:return [{"bit":1,"name":"摘金","hint":"先点金灯，五弹内全亮"},{"bit":2,"name":"藏金","hint":"最后一盏才点金灯"}]
  9:return [{"bit":1,"name":"回渡","hint":"先点朱灯，青珠经桥入灯"},{"bit":2,"name":"先行","hint":"先让青珠过桥入灯，再收朱珠"}]
  10:return [{"bit":1,"name":"连璧","hint":"借珠接力，先点青灯"},{"bit":2,"name":"檐影","hint":"先点朱灯，至少一次借岸入灯"}]
  11:return [{"bit":1,"name":"灯河","hint":"先点金灯，三色都过桥"},{"bit":2,"name":"归市","hint":"最后收金珠，九弹内全亮"}]
 return []

static func earned(g,old:int=0) -> int:
 if not g.won:return old
 match g.board.id:
  8:
   if g.first_goal=="gold" and g.turn<=5:old|=1
   if g.last_goal=="gold":old|=2
  9:
   if (g.bridge_mask & 4)!=0:old|=1 if g.first_goal=="red" else 2
  10:
   if g.first_goal=="jade" and (g.relay_mask & (1<<3)):old|=1
   if g.first_goal=="red" and g.banked:old|=2
  11:
   if g.first_goal=="gold" and (g.bridge_mask & 28)==28:old|=1
   if g.last_goal=="gold" and g.turn<=9:old|=2
 return old

static func advice(g) -> String:
 if g.won:return ""
 if g.foul:return "落水了，球位已恢复。试试换个角度。"
 if g.get_left()==1:
  for i in range(1,g.p.size()):
   if g.sunk[i] or g.kinds[i]=="relay":continue
   if g.board.id==9 and not g.bridge_open and g.kinds[i]=="jade":return "沿浅滩绕到左岸，停在铜钮，等木桥落下。"
   if g.board.id==11 and not g.bridge_open:return "白珠要停在铜钮上才搭桥。"
   if g.board.id==10:
    if g.kinds[i]=="red" and g.p[i].x<-.63 and g.p[i].y<-.4:return "朱灯隔着石墩，想想哪一面岸能帮忙。"
    if g.kinds[i]=="jade" and g.p[i].x<1.:return "白珠可以传力，也可以绕过去直接送青珠。"
   return "还剩"+{"gold":"金珠","red":"朱珠","jade":"青珠"}.get(g.kinds[i],"一颗")+"，慢慢瞄，留意前方石墩。"
 match g.board.id:
  8:
   if g.first_goal!="":return "试着留个角度，下一弹能少绕一点路。"
  9:
   if g.bridge_open:return "桥开了，青珠能回到右岸了。"
   if g.p[0].x< -1.3:return "到左岸了，试着让蓝珠停稳在铜钮上。"
  11:
   if g.bridge_open:
    if g.first_goal=="jade":return "朱灯和金灯都在右岸，打完一颗别忘了回身。"
    if g.first_goal!="":return "还有两盏灯分在两岸。过桥后，换个方向试试。"
    return "归位看灯槽：青月在左，朱梅右上，金菱右下。"
 return g.board.hint

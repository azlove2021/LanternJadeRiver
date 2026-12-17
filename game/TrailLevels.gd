extends RefCounted
## Hand-authored layouts. Metres: x right, y down. Keep stable IDs for saves.
## The first lesson lives in RiverPhysics.FIRST; chapter index here starts at 1.
const Night=preload("res://NightVoyage.gd")
const COUNT=32
const Encore=preload("res://Challenge.gd")
static func challenges() -> Array[Dictionary]:
 var deck=Encore.boards()
 deck.append_array(Night.boards())
 return deck
static func levels() -> Array[Dictionary]:
 return [
  {
   "id":1,"name":"听雨启桥","subtitle":"停稳铜钮，放下木桥",
   "hint":"蓝珠先停上铜钮。也能绕南岸，不用开桥。","par":3,
   "start":Vector2(-3.75,.80),"beads":[{"at":Vector2(-2.30,-.75),"color":4,"kind":"gold"}],
   "goals":[{"at":Vector2(3.50,-.75),"r":.52,"kind":"gold","color":4}],"bumpers":[],
   "water":[Rect2(-.54,-3.50,1.08,5.32)],
   "switch_pos":Vector2(-3.75,-.75),"switch_r":.49,"switch_kind":"player",
   "bridge":Rect2(-.57,-1.41,1.14,1.32)
  },
  {
   "id":2,"name":"回廊双响","subtitle":"借一颗白珠传力",
   "hint":"对准白珠中心。听，连续两声脆响！","par":3,
   "start":Vector2(-2.80,1.92),
   "beads":[{"at":Vector2(-1.936,1.272),"color":5,"kind":"relay"},{"at":Vector2(-.696,.342),"color":2,"kind":"jade"}],
   "goals":[{"at":Vector2(1.304,-1.158),"r":.54,"kind":"jade","color":2,"vmax":8.4}],
   "bumpers":[{"at":Vector2(-1.25,-.90),"r":.48},{"at":Vector2(1.05,1.70),"r":.38}],
   "water":[]
  },
  {
   "id":3,"name":"双灯分流","subtitle":"两盏灯，各认一颗珠",
   "hint":"先选一盏。蓝珠绕到花珠身后，再送入同色槽。","par":4,
   "start":Vector2(0,2.55),
   "beads":[{"at":Vector2(-2.45,-.20),"color":1,"kind":"red"},{"at":Vector2(2.45,.72),"color":2,"kind":"jade"}],
   "goals":[{"at":Vector2(-.84,-1.52),"r":.51,"kind":"red","color":1},{"at":Vector2(3.18,-1.88),"r":.50,"kind":"jade","color":2}],
   "bumpers":[{"at":Vector2(.12,-.30),"r":.59},{"at":Vector2(2.11,-1.10),"r":.39}],
   "water":[]
  },
  {
   "id":4,"name":"借珠横渡","subtitle":"白珠压台，金珠过桥",
   "hint":"白珠停在铜台才开桥。蓝珠压不动。","par":4,
   "start":Vector2(-3.70,2.67),
   "beads":[{"at":Vector2(-3.15,1.53),"color":5,"kind":"relay"},{"at":Vector2(-1.90,-.75),"color":4,"kind":"gold"}],
   "goals":[{"at":Vector2(3.36,-.75),"r":.52,"kind":"gold","color":4}],
   "bumpers":[{"at":Vector2(-.90,.78),"r":.33},{"at":Vector2(2.30,1.0),"r":.40}],
   "water":[Rect2(-.54,-3.50,1.08,5.32)],
   "switch_pos":Vector2(-2.37,.00),"switch_r":.49,"switch_kind":"relay",
   "bridge":Rect2(-.57,-1.41,1.14,1.32)
  },
  {
   "id":5,"name":"雨檐回音","subtitle":"檐下一响，朱珠回身",
   "hint":"让朱珠撞檐边的金纹，反弹进灯槽。","par":3,
   "start":Vector2(-2.82,-.50),
   "beads":[{"at":Vector2(-1.75,-1.56),"color":1,"kind":"red"}],
   "goals":[{"at":Vector2(2.82,-1.14),"r":.56,"kind":"red","color":1}],
   "bumpers":[{"at":Vector2(.08,-1.48),"r":.62},{"at":Vector2(-.09,.95),"r":.40}],
   "bank_at":Vector2(0,-3.50),"water":[]
  },
  {
   "id":6,"name":"月下传灯","subtitle":"拨开朱珠，借白传青",
   "hint":"轻擦朱珠右侧。蓝珠会往另一边走。","par":4,
   "start":Vector2(0,2.10),
   "beads":[{"at":Vector2(-.287,.50),"color":1,"kind":"red"},{"at":Vector2(.88,-.09),"color":5,"kind":"relay"},{"at":Vector2(1.57,-.796),"color":2,"kind":"jade"}],
   "goals":[{"at":Vector2(-2.66,-2.07),"r":.54,"kind":"red","color":1},{"at":Vector2(2.81,-2.07),"r":.54,"kind":"jade","color":2,"vmax":8.4}],
   "bumpers":[{"at":Vector2(.00,-1.69),"r":.60},{"at":Vector2(-2.47,1.21),"r":.33},{"at":Vector2(2.47,1.21),"r":.33}],
   "water":[]
  },
  {
   "id":7,"name":"两岸迎春","subtitle":"一桥通，两岸灯火明",
   "hint":"蓝珠停上铜钮，两颗花珠要向相反方向过桥。","par":7,
   "start":Vector2(-2.79,1.55),
   "beads":[{"at":Vector2(-1.95,-1.25),"color":1,"kind":"red"},{"at":Vector2(1.95,.12),"color":2,"kind":"jade"}],
   "goals":[{"at":Vector2(3.39,-1.25),"r":.53,"kind":"red","color":1},{"at":Vector2(-3.60,.12),"r":.53,"kind":"jade","color":2}],
   "bumpers":[{"at":Vector2(-1.75,1.55),"r":.42},{"at":Vector2(1.77,1.60),"r":.42}],
   "water":[Rect2(-.61,-3.50,1.22,5.48)],
   "switch_pos":Vector2(-2.79,-1.25),"switch_r":.48,"switch_kind":"player",
   "bridge":Rect2(-.64,-1.97,1.28,2.81)
  }
 ]

## A composite medal (bit 24) is earned only after two independent wins.
## IDs II/III preserve the original ribbon/alternative encoded bits.
static func marks(id:int) -> Array[Dictionary]:
 if id>=12:return Night.marks(id)
 if id>=8:return Encore.marks(id)
 match id:
  0:return [{"bit":32,"name":"初灯","hint":"一弹点亮朱灯"}]
  1:return [{"bit":2,"name":"渡桥","hint":"让金珠从桥上过河"},{"bit":4,"name":"南岸","hint":"不开桥，沿南岸送金珠"}]
  2:return [{"bit":1,"name":"双响","hint":"蓝传白、白传青，同一弹入槽"},{"bit":32,"name":"亲送","hint":"不用白珠传力入槽"}]
  3:return [{"bit":24,"name":"双灯","hint":"两局分别先收朱珠、先收青珠"}]
  4:return [{"bit":2,"name":"借桥","hint":"白珠压台后送金过桥"},{"bit":4,"name":"绕渡","hint":"不开桥，从南岸绕过水渠"}]
  5:return [{"bit":32,"name":"檐响","hint":"同一弹让朱珠撞岸后入槽"}]
  6:return [{"bit":1,"name":"传灯","hint":"借白珠把青珠送进槽"},{"bit":32,"name":"双明","hint":"一弹收齐两色珠"}]
  7:return [{"bit":2,"name":"会桥","hint":"朱、青两珠都经桥渡河"},{"bit":8,"name":"逆潮","hint":"先收青珠，再收朱珠"}]
 return []

static func earned(g,old:int=0) -> int:
 if not g.won:return old
 if g.board.id>=12:return Night.earned(g,old)
 if g.board.id>=8:return Encore.earned(g,old)
 match g.board.id:
  0:
   if g.turn==1:old|=32
  1,4:
   if g.bridge_mask!=0:old|=2
   elif not g.bridge_open:old|=4
  2:old|=1 if g.relayed else 32
  3:old|=8 if g.first_goal=="red" else 16
  5:
   if g.banked:old|=32
  6:
   if g.relay_mask & (1<<g.kinds.find("jade")):old|=1
   if g.double_goal:old|=32
  7:
   if (g.bridge_mask & 6)==6:old|=2
   if g.first_goal=="jade":old|=8
 return old

## start chooses the first page to inspect. Prioritize unplayed boards, then
## unearned marks, wrapping once. Return {} (not an arbitrary replay) at 100%.
static func pending(awards,best,start:int=0) -> Dictionary:
 var deck=levels()+challenges()
 var size=deck.size()+1
 for phase in 2:
  for step in size:
   var id=posmod(start+step,size)
   var bname="石阶引灯" if id==0 else deck[id-1].name
   if phase==0:
    if id>=best.size() or int(best[id])==0:
     return {"id":id,"name":bname,"mark":"初探","hint":"点亮这一幅的全部花灯"}
    continue
   var previous=int(awards[id]) if id<awards.size() else 0
   for m in marks(id):
    if previous&m.bit==m.bit:continue
    var tip=m.hint
    if id==3 and previous&24:tip="先收青珠" if previous&8 else "先收朱珠"
    return {"id":id,"name":bname,"mark":m.name,"hint":tip}
 return {}

static func count_marks(awards, first:int=0, stop:int=COUNT) -> int:
 var total=0
 for i in range(maxi(first,0),mini(awards.size(),stop)):
  for m in marks(i):
   if (int(awards[i]) & m.bit)==m.bit:total+=1
 return total

static func total_marks(first:int=0,stop:int=COUNT) -> int:
 var total=0
 for i in range(maxi(first,0),mini(stop,COUNT)):total+=marks(i).size()
 return total

## A successful positional play need not score immediately. A dry bypass
## remains valid after either setup STOP; never steer it back to the switch.
static func _dry_detour(g) -> String:
 if g.bridge_open or g.board.id not in [1,4]:return ""
 var gold=g.kinds.find("gold")
 if gold<1 or g.sunk[gold]:return ""
 var strip=g.board.water[0]
 var pt=g.p[gold]
 if pt.x>strip.end.x:return "金珠已绕到对岸，找好角度再送进金灯。"
 if pt.y>strip.end.y-.055:return "金珠到了南岸。沿岸也能绕过水渠。"
 return ""

static func advice(g) -> String:
 if g.board.id>=12:return Night.clue(g)
 if g.board.id>=8:return Encore.advice(g)
 if g.won:return ""
 if g.foul:return "落水了，球位已恢复。试试换个角度。"
 match g.board.id:
  0:return "朝朱珠反方向拉，松手弹出蓝珠。" if g.turn==0 else "蓝珠撞朱珠，朱珠进红槽。"
  1,4:
   if g.bridge_open:return "木桥落下了。让金珠顺着桥面滚向金槽。"
   var hint=_dry_detour(g)
   if not hint.is_empty():return hint
   if g.turn>0:
    if g.board.id==4:return "白珠停稳才能开桥。也可沿南岸绕行。"
    return "蓝珠停稳才能开桥。也可沿南岸绕行。"
  3,6,7:
   if g.board.id==7 and not g.bridge_open:return g.board.hint
   if g.first_goal=="red":return "轮到青珠了，送进玉槽。"
   if g.first_goal=="jade":return "轮到朱珠了，送进红槽。"
   if g.board.id==7:return "对岸的灯槽才是目的地，朱青各走一边。"
 if g.turn>0 and g.board.id==5:return "可以借岸反弹，也能从两座石墩间绕过。"
 if g.turn>0 and g.board.id==2:return "不借白珠也能过关，绕到青珠后面试试。"
 return g.board.hint

## Only suggest a change in strength when the actual travel segment approached
## the intended place. A setup shot is allowed: don't treat every miss as a fault.
static func coach(g) -> String:
 if g.won or g.in_motion or g.turn<1 or g.history.is_empty():return ""
 if g.foul:return "落水了，球位已恢复。"
 if g.board.id>=12:
  if g.too_fast:return "到灯口还太快，撤回后稍微收力。"
  if g.locked_kind!="":return "灯槽还没开。"+Night.clue(g)
  if g.lit_stars!=g.history.get("stars",0):return "摘到星了！"+Night.clue(g)
 if g.switch_used:return "木桥落下了，可以过河了。"
 if g.shot_cups>0:
  if g.board.id==7:return "越过桥，绕到另一颗珠背后。"
  return advice(g)
 var detour=_dry_detour(g)
 if not detour.is_empty() and g.history.p[g.kinds.find("gold")].distance_to(g.p[g.kinds.find("gold")])>.3:return detour
 var start=g.history.p[0]
 var dir=g.stroke_direction
 var tip=g.p[0]
 if g.board.has("switch_pos") and not g.bridge_open:
  var spot=g.board.switch_pos
  var white=g.board.get("switch_kind","player")=="relay"
  var marble=g.kinds.find("relay") if white else 0
  var who="白珠" if white else "蓝珠"
  var radius=g.board.get("switch_r",.45)
  if white and tip.distance_to(spot)<radius:return "这里要让白珠停在铜台上。"
  var from=g.history.p[marble]
  var to=g.p[marble]
  if from.distance_to(to)>.01:
   var course=(to-from).normalized()
   var ahead=(spot-from).dot(course)
   if ahead>0. and absf((spot-from).cross(course))<radius:
    if (spot-to).dot(course)<0.:return who+"越过铜台了，少拉一点。"
    if not white and g.hits==0 and g.first_target==-2:
     # Direct player-to-plate nudge, CUE only. No hints for complex rebounds.
     var remain=tip.distance_to(spot)
     var strength=roundi(100.*pow(clampf((remain-.075)/12.3,0.,1.),1./1.34))
     if remain<1. and strength<4:return "轻轻一拨，停在铜台上。"
     return "对准铜台，再用约 %d%% 力。"%strength
    if white:return "白珠还没到铜台，可补一弹。"
 if g.hits==0:
  if g.first_target==-1:return "借岸回弹，试试换个角度。"
  # A quiet lay-up on a puzzle board is intentional as often as not.
  # Keep the visible strategy tip rather than blaming a short drag.
  if g.board.id>=7 or not detour.is_empty():return ""
  for i in range(1,g.p.size()):
   if g.sunk[i]:continue
   var aim=g.p[i]-start
   if aim.dot(dir)>tip.distance_to(start) and absf(aim.cross(dir))<.39:
    return "方向对了，下一弹多拉一点。"
  return "蓝珠换好了位置，再瞄一瞄。"
 # Diagnose the travel we observed, never a predicted score or inferred
 # intention. Tiny deliberate setup taps should not be treated as misses.
 if g.bridge_open and g.first_target>0 and g.board.has("bridge"):
  var i=g.first_target
  var span=g.board.bridge
  var src=g.history.p[i]
  var dst=g.p[i]
  var crossed=(src.x<span.position.x and dst.x>span.end.x) or (src.x>span.end.x and dst.x<span.position.x)
  if crossed and (g.bridge_mask & (1<<i))!=0 and (g.history.bridges & (1<<i))==0:
   var path=g.first_secondary_out.normalized()
   for cup in g.board.goals:
    if cup.kind!=g.kinds[i]:continue
    var leg=cup.at-src
    var miss=absf(path.cross(leg))
    if path.dot(leg.normalized())>.92 and miss>cup.r+.015 and miss<cup.r*3.5:
     var bead={"gold":"金珠","red":"朱珠","jade":"青珠"}.get(cup.kind,"花珠")
     return bead+"过了桥，方向稍偏。撤回后微调角度。"
 if g.board.id==10 and g.first_target==4 and (g.shot_banks & 16):
  return "朱珠借到岸了，再调一点角度试试。"
 if g.board.id==5 and (g.shot_banks & 2):return "朱珠弹回来啦，补一弹试试。"
 if g.board.id==5 and g.first_target==1 and g.p[1].y>-.61 and g.p[1].y<.29:
  if g.p[1].x<-.69:return "朱珠正对两墩之间的空隙，可以从这里过。"
  if g.p[1].x>.92:return "朱珠绕过石墩了，下一弹找好角度。"
 if g.board.id in [2,10] and g.first_target==1:
  var jade=g.kinds.find("jade")
  # White can run straight and still stop short of the next bead.
  # Do not tell a player to correct an angle that was already right.
  if not g.sunk[jade] and g.shot_banks==0:
   for w in range(1,jade):
    var path=g.p[w]-g.history.p[w]
    var gap=g.p[w+1]-g.p[w]
    if path.length()<.04 or gap.length()<=.43 or g.history.p[w+1]!=g.p[w+1]:continue
    if gap.dot(path)>0. and absf(gap.cross(path.normalized()))<.14:
     return "白珠方向对了。撤回后再多拉一点。"
  if jade>0 and not g.sunk[jade] and g.ball_tree[jade]>=2:
   for cup in g.board.goals:
    if cup.kind!="jade":continue
    var span=cup.at-g.history.p[jade]
    var drift=g.p[jade]-g.history.p[jade]
    if drift.length()>span.length() and drift.normalized().dot(span.normalized())>.90:
     return "接上力了。撤回后，试着再瞄准白珠正中。"
  if g.board.id==10 and not g.sunk[jade] and g.ball_tree[2]>0 and g.ball_tree[jade]==0:
   return "两颗白珠碰上了，接下来要把力传给青珠。"
 if g.board.id==2 and g.first_target==1 and g.ball_tree[2]==0:return "白珠没接上力，正对珠心试试。"
 if g.board.id==6 and g.turn>1 and g.get_left()>1:return "不必一弹双收，先选一盏灯。"
 for i in range(1,g.p.size()):
  if g.sunk[i] or g.kinds[i]=="relay":continue
  var start_i=g.history.p[i]
  var moved=g.p[i]-start_i
  if moved.length()<.03:continue
  for cup in g.board.goals:
   if cup.kind!=g.kinds[i]:continue
   var now=cup.at-g.p[i]
   if now.length()<cup.r+.50:return "只差一点，试试轻弹。"
   if now.normalized().dot(moved.normalized())>.975:return "花珠正朝灯槽走，还能补一弹。"
 return "调整蓝珠位置，或撤回再试。"

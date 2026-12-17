extends RefCounted
## 灯市 • integer-only offline economy. No stored balance, generic grant path,
## consumables, random drops, clock checks or economic effect on physics.
const Trails=preload("res://TrailLevels.gd")
const P=preload("res://RiverPhysics.gd")
const Lens=preload("res://ShotLens.gd")
const TITLES=["雪鹤","星槎","流萤","留影尺","观星镜"]
const PRICES=[30,75,140,20,35] # Immutable price table for ledger version 1.
const DESCRIPTIONS=[
 "白鹤振翅，掠过一痕青山。",
 "银帆载星，驶向天河深处。",
 "水草微摇，萤火照亮夏夜。",
 "撤回后重瞄，金色虚线对照原蓝珠路线。",
 "瞄准时标出花珠预计停点和离槽心距离。"]
var host
var tours=0
var wins=0
var owned=0
var tools=0
var selected=5
var pending=-1
var origin="cabinet"
var message=""
var last_gain=0
var shadow=[]
var shadow_key=[]

func _init(owner):
 host=owner

static func story_income(boards,best,marks):
 var total=0
 for i in mini(Trails.COUNT,mini(boards.size(),mini(best.size(),marks.size()))):
  if typeof(best[i])!=TYPE_INT or best[i]<=0:continue
  total+=20
  if best[i]<=boards[i].par+2:total+=5
  if best[i]<=boards[i].par:total+=5
  if typeof(marks[i])==TYPE_INT and marks[i]>=0:
   for m in Trails.marks(i):
    if (marks[i]&m.bit)==m.bit:total+=5
 return total

static func duel_income(finished,won):
 var total=0
 for i in 3:
  if finished&(1<<i):
   total+=10
   if won&(1<<i):total+=15
 return total

static func spent(mask):
 var total=0
 for i in PRICES.size():
  if mask&(1<<i):total+=PRICES[i]
 return total

static func valid(c):
 if not c.has_section("market"):return true # 2.0.2 or 2.1.4
 var limits={"version":1,"owned":31,"tools":3,"tours":7,"wins":7}
 var m={}
 for key in limits:
  var value=c.get_value("market",key,false)
  if typeof(value)!=TYPE_INT or value<0 or value>limits[key]:return false
  m[key]=value
 if m.version!=1 or (m.tools & (m.owned>>3))!=m.tools or (m.wins&m.tours)!=m.wins:return false
 var best=[]
 var marks=[]
 for i in Trails.COUNT:
  best.append(c.get_value("result",str(i),0))
  marks.append(c.get_value("awards",str(i),0))
 var earned_total=story_income([P.FIRST]+Trails.levels()+Trails.challenges(),best,marks)+duel_income(m.tours,m.wins)
 return spent(m.owned)<=earned_total

func restore(c):
 owned=c.get_value("market","owned",0)
 tools=c.get_value("market","tools",0)
 tours=c.get_value("market","tours",0)
 wins=c.get_value("market","wins",0)

func store(c):
 for key in ["owned","tools","tours","wins"]:c.set_value("market",key,get(key))
 c.set_value("market","version",1)

func earned():
 return story_income(host.boards,host.trial.get("best",host.best),host.trial.get("awards",host.awards))+duel_income(tours,wins)

func balance():
 return earned()-spent(owned)

static func valid_id(id):
 return typeof(id)==TYPE_INT and id>=5 and id<5+TITLES.size()

func owns(id):
 return valid_id(id) and (owned&(1<<(id-5)))!=0

func active(id):
 if not owns(id):return false
 return host.equipped==id if id<8 else (tools&(1<<(id-8)))!=0

func can_trade():
 return host.trial.is_empty() and host.duel==null and not host.replaying and host.opening==null and host.archive==null

func back():
 if pending!=-1:pending=-1
 else:host.panel=origin
 message=""
 host.hud.hitmap.clear()
 host.hud.queue_redraw()

func click(key):
 if host.panel!="shop":
  if key!="shop":return key.begins_with("shop_")
  if host.panel in ["duel_lobby","cabinet","home"] and can_trade():
   origin=host.panel
   selected=host.equipped if host.equipped>=5 else 5
   pending=-1
   message=""
   host.panel="shop"
  return true
 if key=="shop_back":
  back()
  return true
 if not can_trade():return true
 message=""
 if pending!=-1:
  if key=="shop_confirm":buy(pending)
 elif key.begins_with("shop_pick") and key in ["shop_pick5","shop_pick6","shop_pick7","shop_pick8","shop_pick9"]:
  selected=int(key.right(1))
 elif key=="shop_buy" and valid_id(selected) and not owns(selected):
  var gap=PRICES[selected-5]-balance()
  if gap<=0:pending=selected
  else:message="还差 %d 金币 · 看「赚金币」"%gap
 elif key=="shop_equip":equip(selected)
 elif key=="shop_info":pending=-2
 host.hud.hitmap.clear()
 host.hud.queue_redraw()
 return true

func buy(id):
 if not valid_id(id) or id!=selected or id!=pending or host.panel!="shop" or not can_trade() or owns(id):return false
 pending=-1
 if balance()<PRICES[id-5]:return false
 var before=owned
 owned|=1<<(id-5)
 if not host.write_progress():
  owned=before
  message="存档失败，未扣金币"
  return false
 message="已收藏「"+TITLES[id-5]+"」 · "+("点右下角戴上" if id<8 else "点右下角开启")
 if host.sound_on:host.burst_audio("seal",1.12,-8.)
 return true

func equip(id):
 if not owns(id) or id!=selected or pending!=-1 or host.panel!="shop" or not can_trade():return false
 if id<8 and active(id):return false
 var prev=host.equipped
 var old_tools=tools
 if id<8:host.equipped=id
 else:tools^=1<<(id-8)
 if not host.write_progress():
  host.equipped=prev
  tools=old_tools
  message="存档失败，未改动"
  return false
 if id<8:host.land.set_skin(host.equipped)
 message=("已戴上" if id<8 else ("已开启" if active(id) else "已关闭"))+"「"+TITLES[id-5]+"」"
 if id>=8 and active(id) and not host.guide:message+=" · 请打开球路"
 if host.sound_on:host.burst_audio("clear",1.18,-12.)
 return true

func finish_duel():
 var d=host.duel
 if d==null or d.network or d.sandbox or not host.trial.is_empty() or d.round_no!=3 or d.stage!="reveal":return 0
 if d.ledger.size()!=4 or d.strikes.size()!=16 or d.offset!=0 or d.strength not in [0,1,2]:return 0
 var bit=1<<d.strength
 var old_tours=tours
 var old_wins=wins
 tours|=bit
 if d.victor()==0:wins|=bit
 if old_tours==tours and old_wins==wins:return 0
 if not host.write_progress(true):
  tours=old_tours
  wins=old_wins
  return 0
 return duel_income(tours,wins)-duel_income(old_tours,old_wins)

func allow_tools():
 return host.duel==null and host.panel=="play" and host.guide and host.opening==null and host.archive==null and not host.replaying and not host.g.in_motion and not host.g.won and not host.aim.locked and (host.aim.armed or host.has_draft())

func old_line():
 if not active(8) or not allow_tools() or not host.editing_last or not host.has_draft() or host.recalled.is_zero_approx():return []
 var key=[host.g,host.g.turn,host.g.p.duplicate(),host.recalled,host.g.bridge_open]
 if shadow_key!=key:
  shadow_key=key
  var pred=Lens.preview(host.g,host.recalled)
  shadow=pred.paths[0].duplicate() if not pred.is_empty() else []
 return shadow

func star():
 if not active(9) or not allow_tools() or host.lens_dirty:return {}
 var pred=host.prediction
 if pred.is_empty() or pred.splash:return {}
 # Report the first moving scoring marble (skip relay beads). Distances are
 # centre to centre in marble diameters, not a speed-insensitive goal claim.
 var ordered=[]
 if pred.hit_id>0:ordered.append(pred.hit_id)
 for i in range(1,pred.paths.size()):
  if i!=pred.hit_id:ordered.append(i)
 for i in ordered:
  if host.g.sunk[i] or host.g.kinds[i]=="relay" or pred.paths[i].size()<2:continue
  var pos=pred.paths[i][-1]
  var gap=INF
  for cup in host.g.board.goals:
   if cup.kind==host.g.kinds[i]:gap=minf(gap,pos.distance_to(cup.at))
  if is_finite(gap):
   return {"at":pos,"id":i,"gap":gap/(2.*P.R),"sunk":i in pred.sunk}
 return {}

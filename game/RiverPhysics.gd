extends RefCounted
## Shared deterministic shot simulation (units are metres). Android/controller rendering does not own rules.
const STEP=1./240.
const R=.21
const DRAG=5.1
const LIMIT=1.55
const DEAD=.12
const MAX_PATH=12.3
const HALF=Vector2(4.70,3.50)
const FIRST={
 "id":0,"name":"石阶引灯","subtitle":"江南水埠","hint":"借蓝珠的力，将朱砂珠送入灯槽",
 "par":1,"start":Vector2(0,2.53),"beads":[{"at":Vector2(0,.57),"color":1,"kind":"red"}],
 "goals":[{"at":Vector2(0,-2.36),"r":.56,"kind":"red","color":1,"vmax":12.0}],
 "bumpers":[{"at":Vector2(-2.98,-1.20),"r":.36},{"at":Vector2(2.98,-1.20),"r":.36}],
 "water":[]
}
var board:Dictionary
var p=[]
var vel=[]
var prev=[]
var kinds=[]
var colors=[]
var sunk=[]
var skipped=[]
var heading=[]
var reflections=[]
var ball_tree=[]
var crossing=Vector2.ZERO
var first_target=-2
var first_blown=Vector2.ZERO
var first_out=Vector2.ZERO
var first_secondary=Vector2.ZERO
var first_secondary_out=Vector2.ZERO
var speed_at_goal=0.
var stroke_direction=Vector2.ZERO
var in_motion=false
var bridge_open=false
var won=false
var turn=0
var hits=0
var relay=false
var foul=false
var ticks=0
var history:Dictionary
var pulses=[]
var switch_used=false
# Route evidence lives in physics, not the HUD. A preview, undo or water reset
# must not leave a collectible stamped. These are all value types.
var switch_index=-1
var first_goal=""
var last_goal=""
var relayed=false
var relay_mask=0
var banked=false
var shot_banks=0
var bridge_mask=0
var entered_left=0
var entered_right=0
var double_goal=false
var shot_cups=0
# On the night-voyage tables only. Rune state is part of the turn snapshot,
# never global. A wet stroke, undo and movie rewind all restore the same bits.
var lit_stars=0
var too_fast=false
var locked_kind=""
var bank_mask=0
func has_star(kind):
 for i in board.get("runes",[]).size():
  if board.runes[i].kind==kind and (lit_stars&(1<<i))==0:return false
 return true
func open_cup(kind):
 if not has_star(kind):return false
 for gate_kind in board.get("order",[]):
  if kind==gate_kind:return true
  if not sunk[kinds.find(gate_kind)]:return false
 return true
func light_stars(i):
 for j in board.runes.size():
  if lit_stars&(1<<j):continue
  var seal=board.runes[j]
  if kinds[i]!=seal.who or p[i].distance_squared_to(seal.at)>seal.r*seal.r:continue
  lit_stars|=1<<j
  pulses.append(["star",seal.at,i,1.])

func _init(chapter=FIRST):
 board=chapter
 p.append(board.start)
 kinds.append("player")
 colors.append(0)
 for b in board.beads:
  p.append(b.at)
  kinds.append(b.kind)
  colors.append(b.color)
 for i in p.size():
  vel.append(Vector2.ZERO)
  prev.append(p[i])
  heading.append(Vector2.ZERO)
  sunk.append(false)
  skipped.append(false)
  ball_tree.append(0)
 reflections.assign(board.get("bumpers",[]))
func snapshot():
 return {"stars":lit_stars,"fast":too_fast,"locked":locked_kind,"bank_mask":bank_mask,"switch_i":switch_index,"order_a":first_goal,"order_b":last_goal,
  "relayed":relayed,"relay_mask":relay_mask,"banked":banked,"banks":shot_banks,"bridges":bridge_mask,"left":entered_left,"right":entered_right,
  "double_goal":double_goal,"shot_cups":shot_cups,"p":p.duplicate(),"prev":prev.duplicate(),"vel":vel.duplicate(),"angles":heading.duplicate(),"sunk":sunk.duplicate(),"skipped":skipped.duplicate(),"tree":ball_tree.duplicate(),"motion":in_motion,"bridge":bridge_open,"won":won,"turn":turn,"hits":hits,"relay":relay,"foul":foul,"ticks":ticks,"pulses":pulses.duplicate(),"cross":crossing,"ft":first_target,"fb":first_blown,"fo":first_out,"fs":first_secondary,"fso":first_secondary_out,"course":stroke_direction,"press":switch_used,"contact_speed":speed_at_goal}
func restore(s):
 lit_stars=s.get("stars",0)
 too_fast=s.get("fast",false)
 locked_kind=s.get("locked","")
 bank_mask=s.get("bank_mask",0)
 switch_index=s.switch_i
 first_goal=s.order_a
 last_goal=s.order_b
 relayed=s.relayed
 relay_mask=s.relay_mask
 banked=s.banked
 shot_banks=s.banks
 bridge_mask=s.bridges
 entered_left=s.left
 entered_right=s.right
 double_goal=s.double_goal
 shot_cups=s.shot_cups
 p=s.p.duplicate()
 prev=s.prev.duplicate()
 vel=s.vel.duplicate()
 heading=s.angles.duplicate()
 sunk=s.sunk.duplicate()
 skipped=s.skipped.duplicate()
 ball_tree=s.tree.duplicate()
 in_motion=s.motion
 bridge_open=s.bridge
 won=s.won
 turn=s.turn
 hits=s.hits
 relay=s.relay
 foul=s.foul
 ticks=s.ticks
 pulses=s.pulses.duplicate()
 crossing=s.cross
 first_target=s.ft
 first_blown=s.fb
 first_out=s.fo
 first_secondary=s.fs
 first_secondary_out=s.fso
 stroke_direction=s.course
 switch_used=s.press
 speed_at_goal=s.contact_speed
static func power(amt):
 return clampf((amt-DEAD)/(LIMIT-DEAD),0.,1.)
func launch(pull):
 if in_motion or won or pull.length()<=DEAD:return false
 history=snapshot()
 turn+=1
 stroke_direction=-pull.normalized()
 vel[0]=stroke_direction*sqrt(2.*DRAG*(.075+MAX_PATH*pow(power(pull.length()),1.34)))
 in_motion=true
 first_target=-2
 first_out=Vector2.ZERO
 first_secondary_out=Vector2.ZERO
 first_secondary=Vector2.ZERO
 first_blown=Vector2.ZERO
 crossing=p[0]
 speed_at_goal=0.
 switch_used=false
 shot_banks=0
 too_fast=false
 locked_kind=""
 shot_cups=0
 relay=false
 foul=false
 hits=0
 ticks=0
 ball_tree.fill(0)
 skipped.fill(false)
 pulses.clear()
 return true
func get_left():
 var count=0
 for i in range(1,p.size()):
  if kinds[i]!="relay" and not sunk[i]:count+=1
 return count
func shore(q):
 if bridge_open and board.get("bridge",Rect2()).grow(-.055).has_point(q):return false
 for strip in board.get("water",[]):
  if strip.grow(-.085).has_point(q):return true
 return false
func rest_foul(q,i):
 var new_turn=turn
 restore(history)
 turn=new_turn
 in_motion=false
 foul=true
 pulses=[["splash",q,i,1.]]
func arrive(i):
 var near=false
 for cup in board.goals:
  if i!=0 and kinds[i]!=cup.kind:
   if kinds[i]!="relay":
    # Wrong-coloured glass hits the lip instead of falling into a painted void.
    rebound(i,cup.at,cup.r-.065,"wrong_cup")
   continue
  if i!=0 and (board.has("order") or board.has("runes")) and not open_cup(cup.kind):
   if p[i].distance_to(cup.at)<cup.r-.065+R:locked_kind=cup.kind
   rebound(i,cup.at,cup.r-.065,"locked")
   continue
  var dist=cup.at.distance_to(p[i])
  if dist>=cup.r:continue
  near=true
  if skipped[i]:continue
  var speed=vel[i].length()
  if i==0:
   if speed<cup.get("vmax",7.6):
    skipped[i]=true
    # Shooting marble never scores. A quick ripple explains why it stays on the board.
    pulses.append(["blue_cup",p[i],0,.35])
   return
  if speed>cup.get("vmax",7.6):
   too_fast=true
   skipped[i]=true
   pulses.append(["skip",p[i],i,speed])
   continue
  speed_at_goal=speed
  sunk[i]=true
  p[i]=cup.at
  vel[i]=Vector2.ZERO
  if first_goal=="":first_goal=kinds[i]
  last_goal=kinds[i]
  shot_cups+=1
  if shot_cups>=2:double_goal=true
  if shot_banks & (1<<i):
   banked=true
   bank_mask|=1<<i
  if ball_tree[i]>=2:
   relay=true
   relayed=true
   relay_mask|=1<<i
  pulses.append(["goal",p[i],i,speed])
  return
 if not near:skipped[i]=false
func record(i,j,pos):
 if first_target!=-2 or i!=0:return
 first_target=j
 crossing=pos
 first_blown=p[0]
 first_out=vel[0]
 if j>=0:
  first_secondary=p[j]
  first_secondary_out=vel[j]
func rebound(i,at,r,event="stone"):
 var axis=p[i]-at
 var span=R+r
 if axis.length_squared()>=span*span:return
 var n=axis.normalized() if not axis.is_zero_approx() else Vector2.UP
 p[i]=at+n*(span+.0005)
 var incoming=-vel[i].dot(n)
 if incoming<=0.:return
 vel[i]+=n*incoming*1.79
 record(i,-1,p[i])
 if incoming>.33:pulses.append([event,p[i]-n*R,i,incoming])
func banks(i):
 var reflect=HALF-Vector2.ONE*R
 for k in 2:
  if absf(p[i][k])<=reflect[k]:continue
  var sign_x=signf(p[i][k])
  p[i][k]=sign_x*(reflect[k]-.0005)
  var bounce=vel[i][k]*sign_x
  if bounce<=0.:continue
  vel[i][k]=-vel[i][k]*.77
  record(i,-1,p[i])
  if bounce>.33:
   shot_banks|=1<<i
   pulses.append(["bank",p[i],i,bounce])
func contact(i,j):
 var diff=p[j]-p[i]
 if diff.length_squared()>=(2.*R)*(2.*R):return
 var len=diff.length()
 var axis=diff/len if len>.00001 else Vector2.RIGHT
 var move=(2.*R-len)*.5+.00004
 p[i]-=move*axis
 p[j]+=move*axis
 var entering=(vel[i]-vel[j]).dot(axis)
 if entering<.001:return
 var donor=i if vel[i].dot(axis)>=-vel[j].dot(axis) else j
 var receiver=j if donor==i else i
 var impact=axis*entering*.949
 vel[i]-=impact
 vel[j]+=impact
 if entering>.34:
  hits+=1
  if entering>1. and receiver!=0:
   if donor==0:ball_tree[receiver]=maxi(ball_tree[receiver],1)
   elif kinds[donor]=="relay" and ball_tree[donor]>0:ball_tree[receiver]=2
  pulses.append(["hit",(p[i]+p[j])*.5,j,entering])
 record(i,j,p[i])
# Only credit a full crossing. A target can stop on the bridge between shots;
# entering half-way then backing out must not grant the route stamp.
func track_crossing(i):
 var deck=board.bridge.grow(-.055)
 var q=p[i]
 var bit=1<<i
 if q.y<deck.position.y or q.y>=deck.end.y:
  entered_left &= ~bit
  entered_right &= ~bit
  return
 if q.x<deck.position.x:
  if entered_right & bit:bridge_mask |= bit
  entered_right &= ~bit
  entered_left &= ~bit
 elif q.x>=deck.end.x:
  if entered_left & bit:bridge_mask |= bit
  entered_left &= ~bit
  entered_right &= ~bit
 elif prev[i].x<deck.position.x:entered_left |= bit
 elif prev[i].x>=deck.end.x:entered_right |= bit

func tick():
 pulses=[]
 if not in_motion:return
 prev=p.duplicate()
 ticks+=1
 var moving=false
 for i in p.size():
  if sunk[i]:continue
  var speed=vel[i].length()
  if speed<.0003:continue
  var lost=minf(speed,DRAG*STEP)
  var delta=vel[i]*(STEP*(1.-.5*lost/speed))
  p[i]+=delta
  heading[i]+=delta/R
  vel[i]*=1.-lost/speed
  if shore(p[i]):
   rest_foul(p[i],i)
   return
  if bridge_open and i!=0 and kinds[i]!="relay":
   track_crossing(i)
  if board.has("runes"):light_stars(i)
  arrive(i)
  if sunk[i]:continue
  banks(i)
  for wall in reflections:rebound(i,wall.at,wall.r)
  if vel[i].length_squared()>.00005:moving=true
 for i in p.size():
  if sunk[i]:continue
  for j in range(i+1,p.size()):
   if not sunk[j]:contact(i,j)
 if moving and ticks<1240:return
 in_motion=false
 vel.fill(Vector2.ZERO)
 if not bridge_open and board.has("switch_pos"):
  var required=board.get("switch_kind","player")
  var radius=board.get("switch_r",.43)
  var wrong=-1
  for i in p.size():
   if sunk[i] or p[i].distance_to(board.switch_pos)>=radius:continue
   if kinds[i]!=required:
    if history.p[i].distance_to(board.switch_pos)>=radius:wrong=i
    continue
   # Snap only when clear. An occupied disk must never teleport balls into each other.
   var clear=true
   for j in p.size():
    if j!=i and not sunk[j] and p[j].distance_to(board.switch_pos)<2.*R+.001:
     clear=false
     break
   bridge_open=true
   switch_used=true
   switch_index=i
   prev[i]=p[i]
   if clear:p[i]=board.switch_pos
   pulses.append(["bridge",board.switch_pos,i,1.])
   break
  if not bridge_open and wrong>=0:
   pulses.append(["wrong_switch",board.switch_pos,wrong,.45])
 won=get_left()==0
func trace(pull,cap_ticks=480,exact=false):
 if in_motion or won or pull.length()<=DEAD:return {}
 var s=snapshot()
 var older=history
 launch(pull)
 var last=p[0]
 for i in cap_ticks:
  tick()
  last=p[0]
  if not in_motion or (first_target!=-2 and not exact):break
 var result={"hit_id":first_target,"hit":crossing if first_target!=-2 else last,"out":first_out,"target":first_secondary,"target_out":first_secondary_out,"left":get_left(),"wins":won}
 restore(s)
 history=older
 return result

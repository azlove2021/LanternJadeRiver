extends RefCounted
## Brass lamps and an honest sample: all three glass previews are rendered
## from the exact same shader and blue body used by the physical striker.
const S=preload("res://Shop.gd")
const P=preload("res://RiverPhysics.gd")
const PEARLS=[preload("res://art/skin5.png"),preload("res://art/skin6.png"),preload("res://art/skin7.png")]

static func coin(h,p,r):
 h.circ(p,r,h.BRASS)
 h.circ(p-Vector2.DOWN*2.*h.fit,r*.92,h.GOLD)
 h.circ(p-Vector2.DOWN*2.*h.fit,r*.75,Color("db8b26"))
 h.arc(p,r*.8,3.4,5.6,h.WHITE,2.2)
 h.box(h.GOLD,Vector2.ONE*r*.9,p,2.)
 h.box(h.DEEP,Vector2.ONE*r*.56,p,2.)
 h.glint(p+Vector2(-.7,-.67)*r*h.fit,r*.26,h.WHITE)

static func tool_art(h,at,id):
 var f=h.fit
 h.circ(at,76.,Color("103345"))
 h.circ(at,70.,Color("175469"))
 h.circ(at,62.,Color("16445e"))
 if id==8:
  var a=at+Vector2(-46,35)*f
  var b=at+Vector2(42,-33)*f
  h.ink_line(a,b,h.BRASS,32.)
  h.ink_line(a,b,h.GOLD,27.)
  for n in 11:
   var p=a.lerp(b,.1+.08*n)
   var d=Vector2(.61,.79)*f
   h.ink_line(p-d*11.,p+d*(3. if n%5==0 else -3.),h.INK,2.6)
  for j in 7:h.circ(at+Vector2(-55.+j*9.,-4.-j*7.)*f,3.7,h.GOLD)
  h.glint(at+Vector2(15,-59)*f,11.,h.WHITE)
 else:
  h.ink_line(at+Vector2(17,17)*f,at+Vector2(45,45)*f,h.BRASS,22.)
  h.ink_line(at+Vector2(17,17)*f,at+Vector2(45,45)*f,h.GOLD,15.)
  var p=at-Vector2(11,11)*f
  h.circ(p,43.,h.GOLD)
  h.circ(p,36.,Color("186ea2"))
  h.arc(p,30.,3.5,5.2,h.BLUE,4.)
  h.glint(p,25.,h.WHITE)
  h.glint(at+Vector2(45,-36)*f,10.,h.GOLD)
  h.circ(p+Vector2(18,15)*f,3.,h.GOLD)

static func shop(h):
 var m=h.host.shop
 var f=h.fit
 var t=h.tall
 if m.pending==-2:
  var b=h.modal(1190,862*t)
  h.heading(b,"赚金币",-323*t,69.)
  var details=["首通 +20 · 首次二星、三星各 +5","每枚新灯印加 5，同一枚只领一次","AI 每档首次打满四景 +10 · 首胜另 +15","同网对战、试关、调分、回看和重复成绩不发金币"]
  for i in 4:
   h.text(details[i],b+Vector2(0,(-198.+90.*i)*t)*f,h.legible(37.),h.INK if i<3 else h.FADE,false,0,h.INK,1070)
  h.text("共得 %d   ·   已用 %d   ·   剩余 %d"%[m.earned(),S.spent(m.owned),m.balance()],b+Vector2(0,172*t)*f,h.legible(40.),h.RED,false,0,h.INK,1060)
  h.button("shop_back","回灯市",b+Vector2(0,304*t)*f,344,99,true)
  return
 var id=m.selected
 var slot=id-5
 var label=S.TITLES[slot]
 var cost=S.PRICES[slot]
 if m.pending>=5:
  var b=h.modal(890,713*t)
  h.heading(b,"收藏"+label+"？",-247*t,62.)
  coin(h,b+Vector2(-162,-108*t)*f,28.)
  h.text("花费 %d 金币"%cost,b+Vector2(33,-108*t)*f,h.legible(47.),h.RED)
  h.text("现有 %d   ·   购买后剩 %d"%[m.balance(),m.balance()-cost],b+Vector2(0,-15*t)*f,h.legible(38.),h.INK,false,0,h.INK,783.)
  h.text("本机永久收藏 · 购买后可随时"+("换戴" if id<8 else "开关"),b+Vector2(0,69*t)*f,h.legible(32.),h.FADE,false,0,h.INK,794.)
  # Buttons are deliberately far from the first purchase touch. A double
  # tap cannot accidentally consent, apply, or switch off an item.
  h.button("shop_back","再想想",b+Vector2(197,226*t)*f,322,101)
  h.button("shop_confirm","确认购买",b+Vector2(-197,226*t)*f,322,101,true)
  return
 var c=h.modal(1264,912*t)
 h.heading(c,"灯市",-350*t,78.)
 h.button("shop_info","赚金币",c+Vector2(-428,-344*t)*f,247,84)
 var wallet=c+Vector2(399,-345*t)*f
 h.shape(wallet,329,84,19,h.TEAL,h.DEEP)
 coin(h,wallet-Vector2(107,0)*f,29.)
 h.text("%d 金币"%m.balance(),wallet+Vector2(38,0)*f,h.legible(40.),h.GOLD,false,0,h.INK,194.)
 for i in 5:
  var code=i+5
  var got=m.owns(code)
  var on=m.active(code)
  var active=id==code
  var p=c+Vector2((i-2)*239.,-78.*t)*f
  h.hitmap["shop_pick%d"%code]=h.hit_rect(p,224,334*t)
  h.shape(p,222.,334*t,17.,h.GOLD if active else h.SAND,h.RED if active else h.BRASS)
  h.shape(p,212.,324*t,15.,Color("297d76") if active else Color("285160"),Color("0e323e") if i<3 else Color("242e50"))
  var at=p-Vector2(0,59.*t)*f
  h.circ(at,82,h.DEEP)
  h.arc(at,82.,0.,TAU,h.GOLD if active else h.BRASS,2.7)
  if i<3:h.draw_texture_rect(PEARLS[i],h.rect_for(at,157.,157.),false)
  else:tool_art(h,at,code)
  if active:
   var phase=1. if h.host.quiet_motion else sin(2.7*h.host.t)
   h.glint(at+Vector2(63,-52)*f,12.+phase*2.,h.GOLD)
   h.glint(at+Vector2(-67,49)*f,7.-phase*2.,h.GOLD)
  h.text(S.TITLES[i],p+Vector2(0,53.*t)*f,minf(h.legible(43.),51.),h.WHITE,true)
  if got:
   var desc=("已戴上" if i<3 else "已开启") if on else ("已拥有" if i<3 else "已关闭")
   h.text(desc,p+Vector2(0,112.*t)*f,h.legible(33.),h.BLUE if on else h.GOLD,false,0,h.INK,183.)
  else:
   coin(h,p+Vector2(-58,112.*t)*f,18.)
   h.text(str(S.PRICES[i]),p+Vector2(25,112.*t)*f,minf(51.,h.legible(39.)),h.GOLD)
 h.text(S.DESCRIPTIONS[slot],c+Vector2(0,148.*t)*f,h.legible(37.),h.INK,false,0,h.INK,1128.)
 var note="皮肤 · 只换花纹，不改手感 · 适用于闯关和 AI 对战" if id<8 else "道具 · 只在闯关和试关生效 · 需打开球路"
 h.text(m.message if m.message!="" else note,c+Vector2(0,214.*t)*f,h.legible(31.),h.RED if m.message!="" else h.FADE,false,0,h.INK,1100.)
 h.button("shop_back","返回",c+Vector2(-350,339.*t)*f,309,101)
 if not m.owns(id):
  var gap=cost-m.balance()
  if gap<=0:h.button("shop_buy","购买 · %d 金币"%cost,c+Vector2(239,339.*t)*f,477,101,true)
  else:
   var at=c+Vector2(239,339.*t)*f
   h.shape(at,470,98,15,h.SAND,Color("d5b077"))
   h.text("还差 %d 金币"%gap,at,h.legible(39.),h.INK)
 elif id<8 and m.active(id):
  h.text("已戴上「"+label+"」",c+Vector2(239,339.*t)*f,h.legible(42.),h.TEAL)
 else:
  var act="戴上" if id<8 else ("关闭" if m.active(id) else "开启")
  h.button("shop_equip",act+"「"+label+"」",c+Vector2(239,339.*t)*f,477,101,true)

static func aids(h):
 var m=h.host.shop
 if m.tools==0 or not m.allow_tools():return
 var f=h.fit
 var history=m.old_line()
 for i in range(1,history.size()):
  var a=h.host.land.on_screen(history[i-1],P.R)
  var b=h.host.land.on_screen(history[i],P.R)
  if i==1:
   var skip=h.host.land.upward_size(history[0])*1.24
   if a.distance_to(b)<=skip:continue
   a+=a.direction_to(b)*skip
  if a.distance_to(b)<2.:continue
  h.draw_dashed_line(a,b,Color(h.DEEP,.68),maxf(2.,5.7*f),19.*f)
  h.draw_dashed_line(a,b,h.GOLD,maxf(1.,2.75*f),19.*f)
 if history.size()>1:
  var point=h.host.land.on_screen(history[-1],P.R)
  h.arc(point,12.,0.,TAU,h.DEEP,5.)
  h.arc(point,12.,0.,TAU,h.GOLD,2.6)
 var focus=m.star()
 if focus.is_empty():return
 var q=h.host.land.on_screen(focus.at,P.R)
 var r=clampf(h.host.land.upward_size(focus.at)/f,23.,57.)
 var hue=h.BEADS[h.host.g.colors[focus.id]]
 h.arc(q,r,0.,TAU,Color(h.DEEP,.82),5.)
 h.arc(q,r,0.,TAU,hue,2.7)
 for j in 4:
  var d=Vector2.RIGHT.rotated(PI*.5*j)*f
  h.ink_line(q+d*(r-6.),q+d*(r+9.),h.DEEP,5.)
  h.ink_line(q+d*(r-6.),q+d*(r+9.),h.WHITE,2.4)
 var tag="预计入槽" if focus.sunk else "距槽心 %.1f 球径"%focus.gap
 var w=204. if focus.sunk else 364.
 var bounds=h.safe.grow(-9.*f)
 var offset=r+54.
 # Never cover the striker, the marbles, the controls, or a goal to show
 # a measurement. The ring alone is sufficient in a crowded zoomed view.
 var obstacles=[]
 var g=h.host.g
 for i in g.p.size():
  if not g.sunk[i]:obstacles.append(h.host.land.on_screen(g.p[i],P.R))
 for cup in g.board.goals:obstacles.append(h.host.land.on_screen(cup.at,.02))
 for shift in [Vector2(0,-offset-12.),Vector2(0,offset+12.),Vector2(-w*.5-r-32.,0),Vector2(w*.5+r+32.,0)]:
  var at=q+shift*f
  var rect=h.rect_for(at,w,61.)
  if not bounds.encloses(rect):continue
  if rect.position.y<bounds.position.y+123.*f or rect.end.y>bounds.end.y-163.*f:continue
  var blocked=false
  for p in obstacles:
   if rect.grow(r*f*1.34).has_point(p):
    blocked=true
    break
  if blocked:continue
  h.box(Color(h.DEEP,.95),Vector2(w,61.),at,17.)
  h.text(tag,at,minf(39.,h.legible(31.)),h.GOLD if focus.sunk else h.WHITE,false,0,h.INK,w-20.)
  return

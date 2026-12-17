extends RefCounted
## Independent rim badges. They never cover the goal motif, a marble, another
## badge or a star. In extreme close-ups hiding a badge beats hiding a shot.
static func reserve(h,g,cup,occupied,size,prefer):
 var land=h.host.land
 var f=h.fit
 var center=land.on_screen(cup.at,.10)
 var rad=land.upward_size(cup.at)*cup.r/.21
 var gap=(size+4.)*f
 var axis=Vector2(1.,-.95).normalized()
 for scale in [1.,1.22]:
  for j in [0,2,-2,4,1,-1,3,-3]:
   var dir=axis.rotated(float(j+prefer)*TAU/8.)
   var q=center+dir*rad*scale
   if not h.safe.grow(-gap).has_point(q):continue
   if q.y<h.safe.position.y+(h.touch_span+3.)*f or q.y>h.safe.end.y-104.*f:continue
   if q.distance_to(center)<gap+rad*.46:continue
   var blocked=false
   for i in g.p.size():
    if not g.sunk[i] and q.distance_to(land.on_screen(g.p[i],.21))<land.upward_size(g.p[i])+gap:
     blocked=true;break
   if blocked:continue
   for a in g.board.get("runes",[]):
    if q.distance_to(land.on_screen(a.at,.04))<rad*a.r/cup.r+gap:
     blocked=true;break
   if blocked:continue
   for rock in g.board.bumpers:
    if q.distance_to(land.on_screen(rock.at,.15))<rad*rock.r/cup.r+gap:
     blocked=true;break
   if blocked:continue
   for a in occupied:
    if q.distance_to(a[0])<a[1]+gap:
     blocked=true;break
   if blocked:continue
   occupied.append([q,gap])
   return q
 return Vector2.INF
static func paint(h,g):
 if g.board.id<12 or g.board.get("moon",false):return []
 var f=h.fit
 var occupied=[]
 for cup in g.board.goals:
  var id=g.kinds.find(cup.kind)
  if id<1 or g.sunk[id]:continue
  var locked=not g.open_cup(cup.kind)
  var idx=g.board.get("order",[]).find(cup.kind)
  var slow=cup.get("vmax",8.)<=6.15
  if not locked and idx<0 and not slow:continue
  var rad=h.host.land.upward_size(cup.at)/f*cup.r/.21
  var size=clampf(rad*.362,17.,29.)
  if idx>=0 or locked:
   var pos=reserve(h,g,cup,occupied,size,0)
   var tint=h.GOLD if locked else Color("aaf5d2")
   if pos.is_finite():
    h.circ(pos,size+2.,h.DEEP)
    h.arc(pos,size,0.,TAU,tint,2.45)
    if idx>=0:
     if locked:
      var u=size*f
      h.arc(pos-Vector2(0.,.29)*u,size*.40,PI,TAU,tint,2.6)
      h.box(tint,Vector2(1.24,1.09)*size,pos+Vector2(0.,.168)*u,3.0)
      h.text(str(idx+1),pos+Vector2(0,.146)*u,size*1.22,h.DEEP)
     else:h.text(str(idx+1),pos,size*1.42,tint)
    else:padlock(h,pos,size/26.)
  if slow:
   var pen=reserve(h,g,cup,occupied,size,4 if locked or idx>=0 else 0)
   if pen.is_finite():
    h.circ(pen,size+2.,h.DEEP)
    h.arc(pen,size,0.,TAU,Color("aaf5d2"),2.45)
    feather(h,pen,size/25.)
 return occupied
static func padlock(h,p,s):
 var u=s*h.fit
 h.arc(p+Vector2(0,-4.)*u,8.*s,PI,TAU,h.GOLD,4.*s)
 h.box(h.GOLD,Vector2(25,19)*s,p+Vector2(0.,6.)*u,4.)
 h.circ(p+Vector2(0.,4.)*u,3.3*s,h.DEEP)
 h.ink_line(p+Vector2(0.,6.)*u,p+Vector2(0.,10.)*u,h.DEEP,2.7*s)
static func feather(h,p,s):
 var a=s*h.fit
 var pts=PackedVector2Array()
 for pt in [Vector2(-9,9),Vector2(-10,0),Vector2(-8,-6),Vector2(-4,-3),Vector2(-5,-9),Vector2(4,-14),Vector2(14,-16),Vector2(11,-6),Vector2(8,-2),Vector2(2,-1),Vector2(6,2),Vector2(.5,7)]:
  pts.append(p+pt*a)
 h.draw_colored_polygon(pts,h.WHITE)
 h.ink_line(p+Vector2(-14,15)*a,p+Vector2(7,-8)*a,h.GOLD,3.1*s)
static func lesson(h):
 var c=h.modal(1174,874.*h.tall)
 h.heading(c,"夜航机关",-323.*h.tall,70)
 var rules=[
  ["星","让星上同色的珠子穿过","不用停稳，摘星后再送进灯槽"],
  ["序","看灯口的数字，按顺序点亮","带锁的灯槽会把花珠弹开"],
  ["羽","羽纹是慢盏，太快会越过灯口","撤回后重瞄，轻一点再试"],
  ["桥","铜钮要停稳，方块提示珠色","桥落下后，压台的珠子也能移动"]]
 for i in 4:
  var at=c+Vector2(0.,(-211.+i*121.)*h.tall)*h.fit
  h.seal(at-Vector2(442.,0.)*h.fit,rules[i][0],86.)
  h.text(rules[i][1],at+Vector2(54.,-28.*h.tall)*h.fit,h.legible(35.),h.INK,false,0,h.INK,890.)
  h.text(rules[i][2],at+Vector2(54.,25.*h.tall)*h.fit,h.legible(30.),h.FADE,false,0,h.INK,890.)
 h.button("night_back","返回玩法",c+Vector2(0.,309.*h.tall)*h.fit,346.,95.,true)


extends Node2D
## Brass-edged lacquer, silk, vermilion knots and a tiny koi accompanist.
const Read=preload("res://ReaimRead.gd")
const MarketPaint=preload("res://ShopPaint.gd")
var witness={}
var balance={}
var seen_recapture=false
var shown_cue=""
var marked_at=Vector2.INF
const P=preload("res://RiverPhysics.gd")
const Trails=preload("res://TrailLevels.gd")
const SPIRIT=preload("res://art/koi_spirit.png")
const DISPLAY=preload("res://art/RiverBrush.ttf")
const PARCH=Color("ffefcc")
const INK=Color("162f36")
const DEEP=Color("102932")
const FADE=Color("32555a")
const TEAL=Color("147c73")
const BRASS=Color("bc7b42")
const GOLD=Color("ffdb8d")
const WHITE=Color("fff9e8")
const RED=Color("b7382b")
const SAND=Color("d2b68a")
const FONT_DARK=Color("223539")
const BLUE=Color("9dfdfe")
const LETTERS=["壹","贰","叁","肆","伍","陆","柒","捌","玖","拾","拾壹","拾贰"]
const BEADS=[Color("88f4ff"),Color("ff6c50"),Color("48ebab"),Color("d997ff"),Color("ffcb3f"),Color("fff5d7")]
var host
var view:Rect2
var safe:Rect2
var fit=1.
var font=SystemFont.new()
var styles={}
var hitmap={}
var pad_pos=Vector2.ZERO
var pad_r=78.
var compact=false
var touch_span=148.
var safe_dp=320.
var layout_mode="wide"
var measure_override=0.
var tall=1.
var pearls=[]
var visible_tags={}
var gesture_box=Rect2()
var gesture_from=Vector2.ZERO
var gesture_to=Vector2.ZERO
func tap_target(density,frame_short,logical_short):
 # Density-derived target where possible; conservative 320dp phone fallback.
 # Reflow on narrow/square canvases; 280dp short side is our smallest target.
 safe_dp=logical_short*160./maxf(1.,density) if logical_short>0. and density>0. else 320.
 if measure_override>0.:safe_dp=measure_override
 return clampf(ceilf(frame_short*48./safe_dp/fit),148.,236.)
func hit_rect(at,w,h):
 return rect_for(at,maxf(w,touch_span),maxf(h,touch_span))

var large_print=true
func _ready():
 large_print=bool(host.config.get_value("touch","reading",true))
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 for i in 5:
  var path="res://art/skin%d.png"%i
  pearls.append(load(path) if ResourceLoader.exists(path) else null)
 font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","Noto Sans SC","Droid Sans Fallback","PingFang SC","sans-serif"])
 font.font_weight=610
func text(s,p,px,c=INK,fancy=false,edge=0,stroke=INK,max_width=0.):
 if s=="":return
 var f=DISPLAY if fancy else font
 var z=maxi(10,roundi(px*fit))
 var a=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z)
 if max_width>0. and a.x>max_width*fit:
  z=maxi(10,floori(z*max_width*fit/a.x))
  a=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z)
 var q=Vector2(p.x-a.x*.5,p.y+(f.get_ascent(z)-f.get_descent(z))*.5).round()
 if edge:draw_string_outline(f,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,maxi(1,roundi(edge*fit)),stroke)
 draw_string(f,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)
func styled(r,c,radius):
 var k=[c,radius]
 if not styles.has(k):
  var f=StyleBoxFlat.new()
  f.bg_color=c
  f.set_corner_radius_all(radius)
  f.corner_detail=8
  f.anti_aliasing=true
  styles[k]=f
 draw_style_box(styles[k],r)
func box(c,sz,at,r=15):
 styled(Rect2(at-sz*fit*.5,sz*fit),c,maxi(1,roundi(r*fit)))
func ink_line(a,b,c,w=2.):
 draw_line(a,b,c,maxf(1.,w*fit),true)
func circ(p,r,c):draw_circle(p,r*fit,c,true,-1.,true)
func arc(p,r,a,b,c,w=2.):draw_arc(p,r*fit,a,b,62,c,maxf(1.,w*fit),true)
func glint(p,r,c):
 var pts=PackedVector2Array()
 for i in 8:pts.append(p+Vector2.RIGHT.rotated(i*PI*.25)*r*fit*(1. if i%2==0 else .30))
 draw_colored_polygon(pts,c)
func rect_for(p,w,h):
 return Rect2(p-Vector2(w,h)*fit*.5,Vector2(w,h)*fit)
func shape(at,w,h,cut,col,low):
 var pts=PackedVector2Array()
 var tint=PackedColorArray()
 var a=w*.5
 var b=h*.5
 for v in [Vector2(-a+cut,-b),Vector2(a-cut,-b),Vector2(a,-b+cut),Vector2(a,b-cut),Vector2(a-cut,b),Vector2(-a+cut,b),Vector2(-a,b-cut),Vector2(-a,-b+cut)]:
  pts.append(at+v*fit)
  tint.append(col.lerp(low,(v.y+b)/h))
 draw_polygon(pts,tint)
func plaque(at,w,h,hot=false):
 shape(at+Vector2(0,6)*fit,w+3,h+2,13,Color(DEEP,.38),Color(DEEP,.40))
 shape(at,w+2,h+2,13,Color("49301f"),Color("412c27"))
 shape(at,w,h,12,Color("ffebad"),Color("bd7940"))
 shape(at,w-5,h-5,11,Color("b84123") if hot else Color("214950"),Color("81281e") if hot else Color("102d35"))
 shape(at,w-12,h-12,9,Color("d75437") if hot else Color("295758"),Color("a43623") if hot else Color("16353b"))
 ink_line(at+Vector2(-w*.5+17,-h*.5+5)*fit,at+Vector2(w*.5-17,-h*.5+5)*fit,Color(GOLD,.33),1.)
func bead(p,r,inner=GOLD,outer=BRASS):
 circ(p,r+2.2,Color("402c26"))
 circ(p,r,outer)
 circ(p-Vector2(0,r*.17)*fit,r*.81,inner)
 circ(p-Vector2(r*.25,r*.37)*fit,r*.18,Color(WHITE,.97))
func tassel(p,amount=1.):
 var dir=Vector2(2.5*sin(host.t*1.65),15.)*fit*amount
 ink_line(p,p+dir,GOLD,2.)
 bead(p+dir,5.*amount,Color("7de7ca"),Color("19705d"))
 for j in range(-3,4):
  var low=p+dir*2.8+Vector2(j*1.65*amount,2.*cos(j*.6))*fit
  ink_line(p+dir*1.3,low,Color("bc3828") if j<2 else Color("dd542a"),2.)
 ink_line(p+dir*1.56-Vector2(4.,0)*fit,p+dir*1.56+Vector2(4.,0)*fit,GOLD,2.)
func seal(at,c,size=57.,hot=true):
 var s=size
 if c.length()==2:
  # Two-glyph ordinal: traditional vertical seal rather than tiny side-by-side text.
  var height=s*1.49
  shape(at+Vector2(0,3)*fit,s+1,height+1,8,Color("692c28"),Color("522921"))
  shape(at,s,height,8,Color("ffd895"),Color("e7b16f"))
  shape(at,s-7,height-7,6,Color("ca4129") if hot else Color("5a756c"),Color("a2271f") if hot else Color("435e58"))
  for i in 2:text(c[i],at+Vector2(0,(i-.5)*s*.65)*fit,s*.62,WHITE,true)
  return
 shape(at+Vector2(0,3)*fit,s+1,s+1,9,Color("692c28"),Color("522921"))
 shape(at,s,s,9,Color("e36441") if hot else Color("6a837a"),Color("b33025") if hot else Color("42635d"))
 shape(at,s-7,s-7,7,Color("ffd895"),Color("e7b16f"))
 shape(at,s-10,s-10,6,Color("ca4129") if hot else Color("5a756c"),Color("a2271f") if hot else Color("435e58"))
 if c.length()==1:text(c,at,s*.72,WHITE,true)
 else:text(c,at,s*.39,WHITE,true)
func measure(viewport,limits):
 view=Rect2(Vector2.ZERO,viewport)
 safe=limits
 fit=clampf(minf(safe.size.y/975.,safe.size.x/1370.),.49,1.55)
 compact=safe.size.aspect()<1.53
 var logical_short=0.
 var density=160.
 if OS.get_name()=="Android":
  var pixels=Vector2(DisplayServer.screen_get_size())
  logical_short=minf(pixels.x*safe.size.x/maxf(1.,view.size.x),pixels.y*safe.size.y/maxf(1.,view.size.y))
  density=DisplayServer.screen_get_dpi()
 touch_span=tap_target(density,host.safe_short,logical_short)
 tall=maxf(1.,touch_span/168.)
 layout_mode="fold" if safe.size.x/fit<1550. else ("phone" if safe.size.x/fit<1870. else "wide")
 pad_r=(68. if compact else 81.)*fit
 # Anchor the gauge with one complete drag radius on both axes on every display.
 # Keep the drag scale identical from the dial and from the playfield.
 var travel=host.safe_short*host.TRAVELS[host.travel]
 var margin=maxf((117. if compact else 166.)*fit,travel+16.*fit)
 pad_pos=Vector2(safe.position.x+margin if host.left_hand else safe.end.x-margin,safe.end.y-maxf(196.*fit,travel+18.*fit))
 hitmap.clear()
 queue_redraw()
func hovered(p):
 for key in hitmap:
  if hitmap[key].has_point(p):return key
 return ""
func area_ball(p):return safe.has_point(p)
# Internal cap: prioritize essential cues; let tablets keep natural sizes.
func legible(base=26.):
 if not large_print:return base
 return maxf(base,minf(60.,ceilf(12.15*host.safe_short/(safe_dp*fit))))
# The gold bead rides the upper edge of the existing caption. It has no hit
# region and no effect on the shot. A thin pair of cuts frames the centre.
func balance_bead(mid):
 var ready=balance.balanced
 var extent=113.*fit
 var shift=signf(balance.amount)*sqrt(clampf(absf(balance.amount)/1.06,0.,1.))
 var p=mid+Vector2.RIGHT*extent*shift
 var ink=Color("103439")
 var edge=Color("e0b776")
 ink_line(mid-Vector2.RIGHT*(extent+7.*fit),mid+Vector2.RIGHT*(extent+7.*fit),ink,12.)
 ink_line(mid-Vector2.RIGHT*extent,mid+Vector2.RIGHT*extent,edge,2.5)
 for step in [-1.,1.]:
  circ(mid+Vector2.RIGHT*extent*step,3.6,edge)
  var tick=mid+Vector2.RIGHT*12.*fit*step
  ink_line(tick-Vector2.DOWN*5.*fit,tick+Vector2.DOWN*5.*fit,edge,3.)
 circ(p,10.2,ink)
 circ(p,7.1,Color("9dfff1") if ready else GOLD)
 if ready:glint(p,11.,Color("fffde7"))
 else:circ(p+Vector2(-1.5,-2.)*fit,2.7,Color("fffcdd"))
func readout(msg,color,base=27.,reserve=0.):
 var z=legible(base)
 var line_limit=minf(1280.,(safe.size.x/fit)-50.-reserve*2.)
 var width=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z*fit)).x/fit
 var lines=[msg]
 if width>line_limit-69.:
  var nearest=0
  var half=floori(msg.length()*.5)
  for p in range(3,msg.length()-3):
   if msg[p] in ["，","。","、","：","！","、","？"] and absi(p-half)<absi(nearest-half):nearest=p
  if nearest<half-3 or nearest>half+3:nearest=half-1
  if "重瞄 · " in msg:nearest=msg.find("重瞄 · ")+3
  elif "% · " in msg:nearest=msg.find("% · ")+2
  var last=nearest+1
  if msg[nearest] in ["，","。","、","：","·"]:last=nearest
  lines=[msg.left(last).strip_edges(),msg.substr(nearest+1).strip_edges()]
  width=0.
  for line in lines:width=maxf(width,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(z*fit)).x/fit)
 var w=clampf(width+74.,395.,line_limit)
 var h=maxf(65.,z*1.24*lines.size()+25.)
 var center=Vector2(safe.get_center().x,safe.end.y-(h*.5+23.)*fit)
 plaque(center,w,h)
 if not balance.is_empty() and host.guide and host.editing_last and host.has_draft() and host.panel=="play":
  balance_bead(center-Vector2.DOWN*(h*.5+3.)*fit)
 for k in lines.size():
  var pt=center+Vector2(0,(float(k)-(lines.size()-1)*.5)*z*1.20)*fit
  text(lines[k],pt,z,color,false,0,INK,w-58.)
 for sign_x in [-1.,1.]:glint(center+Vector2(sign_x*(w*.5-18.),0.)*fit,6.,GOLD)
func button(key,label,at,w=180.,h=68.,hot=false):
 hitmap[key]=hit_rect(at,w+4.,h+5.)
 at+=Vector2.DOWN*(3. if host.armed_button==key else 0.)*fit
 plaque(at,w,h,hot)
 var small=legible()>42.
 if small:
  if key=="retry" and label=="再弹一次":label="再弹"
  if key=="replay":label="回看"
  if key=="cabinet" and label.begins_with("新珠"):label="新珠"
  if key=="seals":label="印记册"
  if key=="album" or key=="album_back":label="返回"
  if key=="pausefilm" and label=="再看一次":label="重看"
  if key=="watch":label="再看" if host.opening!=null else "看示范"
  if key=="my_turn":label="试一弹"
  if key.begins_with("painting_") and label.ends_with(" · 锁"):label=label.left(4)+"·锁"
  if key=="resume" and label=="回到棋盘":label="返回"
  if key=="resume" and label=="返回棋盘":label="返回"
  if key=="keep":label="继续本局"
  if key=="pursue" and label.begins_with("拾遗"):label="拾遗 · "+label.get_slice(" · ",1)
  if key=="inlay" and label.begins_with("戴上"):label="换上"+host.INLAYS[host.inspected]
 var z=minf(legible(32.),h*.71)
 text(label,at,z,WHITE,false,0,INK,w-18.)
func tool(key,label,at,lit=false,enabled=true):
 hitmap[key if enabled else "disabled:"+key]=hit_rect(at,108,108)
 var cap=legible()
 var p=at-Vector2(0.,maxf(16.,cap*.44))*fit
 if host.armed_button==key:p+=Vector2.DOWN*3.*fit
 var fg=GOLD if lit else WHITE
 if not enabled:fg=Color("b4c9ba")
 circ(p+Vector2.DOWN*3.*fit,35.,Color(INK,.39))
 circ(p,34.,Color("503324"))
 circ(p,32.6,GOLD if enabled else Color("c8b999"))
 circ(p,30.,Color("b03a24") if lit else Color("153841"))
 arc(p,27.,3.46,5.98,Color("fcdfac",.46),1.4)
 if key=="retry" or key=="undo":
  if key=="retry":
   arc(p,15,-PI*.55,PI*1.09,fg,3.7)
   ink_line(p+Vector2(-19,-11)*fit,p+Vector2(-15,0)*fit,fg,3.6)
   ink_line(p+Vector2(-15,0)*fit,p+Vector2(-6,-6)*fit,fg,3.6)
  else:
   arc(p+Vector2(4,4)*fit,12,-PI/2,PI/2,fg,4.)
   ink_line(p+Vector2(-15,-8)*fit,p+Vector2(5,-8)*fit,fg,4.)
   ink_line(p+Vector2(-6,-17)*fit,p+Vector2(-16,-8)*fit,fg,4.)
   ink_line(p+Vector2(-6,1)*fit,p+Vector2(-16,-8)*fit,fg,4.)
 elif key=="reaim":
  arc(p,12.,0.,TAU,fg,2.8)
  circ(p,3.6,fg)
  for arm in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT]:
   ink_line(p+arm*8.*fit,p+arm*20.*fit,fg,3.)
  ink_line(p+Vector2(-3,8)*fit,p+Vector2(-12,20)*fit,WHITE,4.)
 elif key=="watch":
  var glyph=PackedVector2Array([p+Vector2(-9,-15)*fit,p+Vector2(15,0)*fit,p+Vector2(-9,15)*fit])
  draw_colored_polygon(glyph,fg)
  if enabled and lit and not host.quiet_motion:
   arc(p,39.+3.*sin(host.t*3.),0.,TAU,Color(GOLD,.7),2.8)
 elif key=="map":
  for s in [-1,1]:
   var q=p+Vector2(8*s,0)*fit
   box(fg,Vector2(14,26),q,2)
   ink_line(q+Vector2(-4,-5)*fit,q+Vector2(4,-5)*fit,INK,1.5)
   ink_line(q+Vector2(-4,0)*fit,q+Vector2(4,0)*fit,INK,1.5)
   ink_line(q+Vector2(10*s,-16)*fit,q+Vector2(10*s,16)*fit,fg,3.)
 elif key=="guide":
  for i in 5:circ(p+Vector2(i*7.-14.,sin(i*.75)*-9.+5.)*fit,2.8,fg)
  if not lit:ink_line(p-Vector2(12,13)*fit,p+Vector2(12,13)*fit,fg,3.)
 elif key=="options":
  for i in 3:
   var q=p+Vector2(0,i*11.-11.)*fit
   ink_line(q-Vector2(15,0)*fit,q+Vector2(15,0)*fit,fg,3.)
   circ(q+Vector2(6. if i==1 else -6.,0.)*fit,4.8,fg)
 elif key=="center":
  arc(p,13,0.,TAU,fg,2.6)
  for a in 4:
   var v=Vector2.RIGHT.rotated(a*PI*.5)
   ink_line(p+v*9.*fit,p+v*20.*fit,fg,3.)
  circ(p,4.,fg)
 else:text("?",p,37,fg)
 var tag=p+Vector2(0,30.+cap*.65)*fit
 box(Color(DEEP,.98),Vector2(cap*2.42,cap*1.23),tag,15)
 text(label,tag,cap,fg,false,1,Color("112e35"))
func near_ball(area,always=false):
 if not always and not host.moved_view():return false
 for i in host.g.p.size():
  if host.g.sunk[i]:continue
  var pos=host.land.on_screen(host.g.p[i],P.R)
  if area.grow(host.land.upward_size(host.g.p[i])+6.*fit).has_point(pos):return true
 for cup in host.g.board.goals:
  var pos=host.land.on_screen(cup.at,.09)
  if area.grow(host.land.upward_size(cup.at)*cup.r/P.R).has_point(pos):return true
 return false
func toolbar():
 var l=safe.position
 var r=safe.end
 var h=touch_span*.5+5.
 var top=Vector2(r.x-h*fit,l.y+h*fit)
 var gap=touch_span+14.
 var acts=[["options","设置"],["retry","重来"],["map","图卷"],["guide","球路"],["center","归位"] if host.moved_view() else ["watch","示范"],["undo","撤回"],["help","玩法"]]
 var avail=safe.size.x/fit
 if host.can_recapture():acts.insert(6,["reaim","重瞄"])
 if avail-acts.size()*gap<315.:acts.pop_back()
 if avail-acts.size()*gap<257.:acts.remove_at(3) # Guide still in Settings
 if host.can_recapture() and acts.size()>=6 and avail-acts.size()*gap<145.:
  # Narrowest square: retain undo and recapture. The demo remains in Settings;
  # while rotated centre first before using recapture.
  acts.remove_at(4 if host.logbook.is_empty() else (5 if host.moved_view() else 3))
 if avail-acts.size()*gap<224.:gap=touch_span+3.
 var room=avail-acts.size()*gap
 var merge=room<594.
 var w=clampf(room-34.,260.,337.)
 var title=l+Vector2(w*.5+17.,h)*fit
 if room<280.:
  var pad=l+Vector2(55.,h)*fit
  seal(pad,LETTERS[host.level],64.)
  var small_z=minf(legible(27.),50.)
  var widest=clampf(room-99.,75.,121.)
  var left_info=pad+Vector2(44.+widest*.5,0.)*fit
  text("%d弹"%host.g.turn,left_info-Vector2(0,small_z*.59)*fit,small_z,WHITE,false,4,INK,widest)
  text(("余%d" if small_z>38. else "余%d珠")%host.g.get_left(),left_info+Vector2(0,small_z*.59)*fit,small_z,GOLD,false,4,INK,widest)
 elif not near_ball(rect_for(title,w+14.,116.)):
  plaque(title,w,104.)
  var mark=title-Vector2(w*.5-49.,0.)*fit
  tassel(mark+Vector2(0,51.)*fit,.72)
  seal(mark,LETTERS[host.level],66.)
  text(host.g.board.name,title+Vector2(39,-17)*fit,45,WHITE,true,1,DEEP,w-108.)
  var desc=("残局 %d / 4"%(host.level-7)) if host.level>=host.STORY else ("正篇 %d / 8"%(host.level+1))
  if merge:desc="%d 弹 · 余 %d 珠"%[host.g.turn,host.g.get_left()]
  text(desc,title+Vector2(39,27)*fit,minf(legible(22.),32.),GOLD,false,0,INK,w-102.)
 if not merge:
  var stat=title+Vector2(293,0)*fit
  if not near_ball(rect_for(stat,216.,82.)):
   plaque(stat,210.,74.)
   text("%d弹"%host.g.turn,stat-Vector2(51,0)*fit,minf(legible(28.),37.),WHITE,false,0,INK,92)
   ink_line(stat-Vector2(0,18)*fit,stat+Vector2(0,18)*fit,Color(GOLD,.5),1.4)
   text("余%d珠"%host.g.get_left(),stat+Vector2(48,0)*fit,minf(legible(25.),33.),GOLD,false,0,INK,94.)
 if host.replaying:
  button("stop","结束回看",top-Vector2(59,0)*fit,214,80,true)
  return
 if host.has_draft():
  button("withdraw","收杆",top-Vector2(328,0)*fit,185,88)
  button("confirm","出珠",top-Vector2(62,0)*fit,232,96,true)
  return
 for i in acts.size():
  var a=acts[i]
  var p=top-Vector2(gap*i,0.)*fit
  var lit=(a[0]=="guide" and host.guide) or a[0] in ["center","reaim"] or (a[0]=="watch" and host.should_offer_lesson())
  var active=true
  if a[0]=="undo":active=not host.logbook.is_empty()
  if a[0]=="watch":active=host.opening_allowed()
  tool(a[0],a[1],p,lit,active)
func spirit(at,size,tilt=0.,flip=false,alpha=1.):
 var dims=Vector2(SPIRIT.get_size())
 var bound=fit*size
 var axis=Vector2(-1. if flip else 1.,1.)
 draw_set_transform(at,tilt,axis*bound/maxf(dims.x,dims.y))
 draw_texture(SPIRIT,-dims*.5,Color(1.,1.,1.,alpha))
 draw_set_transform(Vector2.ZERO)
func koi(at,size):
 var dir=sin(host.t*3.4)*.085
 spirit(at+Vector2(-1,-5)*fit,77.*size,dir+.12)
 for k in 2:
  var phase=fposmod(host.t*.6+k*.47,1.)
  var q=at+Vector2(31.+phase*10.,-10.-phase*32.)*fit
  arc(q,(2.+4.*phase)*size,0,TAU,Color(BLUE,.7*(1.-phase)),1.5)
func gauge_position(holding=false):
 # The gauge is only a readout. If a player starts on it anyway, leave room
 # for a full pull in every direction. Move it only if a ball or cup needs
 # the space. While pulling, show the value away from the player's finger.
 var r=pad_r/fit
 var origin=pad_pos
 if not (compact and holding) and not near_ball(rect_for(origin,2.*r,2.*r),true):return origin
 if holding or host.g.in_motion:
  var corner=Vector2(safe.position.x+(r+19.)*fit if host.left_hand else safe.end.x-(r+19.)*fit,safe.end.y-(r+31.)*fit)
  if not near_ball(rect_for(corner,2.*r,2.*r),true):return corner
  return Vector2(-1.,-1.)
 var travel=host.safe_short*host.TRAVELS[host.travel]+4.*fit
 var sign_x=1. if host.left_hand else -1.
 for shift in [Vector2(0.,-.10),Vector2(.10,0.),Vector2(.09,-.10),Vector2(0.,-.18),Vector2(.17,0.),Vector2(.17,-.10),Vector2(.11,-.18)]:
  var q=origin+Vector2(shift.x*sign_x,shift.y)*host.safe_short
  if not safe.grow(-travel).has_point(q):continue
  if q.y-travel<safe.position.y+(touch_span+8.)*fit:continue
  var area=rect_for(q,2.*r+10.,2.*r+10.)
  if near_ball(area,true):continue
  var table=host.g.board
  if table.has("switch_pos") and area.grow(host.land.upward_size(table.switch_pos)*table.switch_r/P.R).has_point(host.land.on_screen(table.switch_pos,.09)):continue
  var clear=true
  for obstacle in table.bumpers:
   if area.grow(host.land.upward_size(obstacle.at)*obstacle.r/P.R).has_point(host.land.on_screen(obstacle.at,.12)):
    clear=false
    break
  if clear:return q
 return Vector2(-1.,-1.)
func pad():
 if host.replaying:return
 var r=pad_r/fit
 var holding=host.aim.armed or host.has_draft()
 var pos=gauge_position(holding)
 if pos.x<0.:return
 var rest=not host.g.in_motion and host.glow_delay<=0.
 var power=P.power(host.current_pull().length())
 var shade=Color("12655e") if rest else Color("31545b")
 circ(pos+Vector2(0,6)*fit,r+4.,Color(DEEP,.43))
 circ(pos,r+4.,Color("462d22"))
 circ(pos,r+2.,GOLD)
 circ(pos,r-.6,BRASS)
 circ(pos,r-3.,DEEP)
 circ(pos,r-9.,shade)
 arc(pos,r-13.,.20,2.82,Color("87cfb0",.55),1.5)
 arc(pos,r-14.,3.35,5.81,Color("91e9cf",.88),2.)
 for i in 36:
  var axis=Vector2.RIGHT.rotated(i*TAU/36.)
  ink_line(pos+axis*(r-7.)*fit,pos+axis*(r-(3. if i%3==0 else 5.))*fit,GOLD,1.5)
 if power>0.:
  arc(pos,r-6.,-PI/2.,-PI/2.+TAU*power,GOLD,8.)
  bead(pos+Vector2.UP.rotated(power*TAU)*(r-6.)*fit,5.,WHITE,GOLD)
 if not holding:
  koi(pos+Vector2(1,-13.+sin(host.t*2.6)*2.5)*fit,.95 if compact else 1.16)
  var label=("拉后微调" if host.precise else "力度表") if rest else ("已入灯" if host.g.won else "滚动中")
  var tag=pos+Vector2(0.,r*.364)*fit
  if legible()>34.:label={"力度表":"力度","拉后微调":"微调","滚动中":"滚动","已入灯":"入灯"}.get(label,label)
  var z=minf(legible(),39.)
  var w=minf(r*1.54,z*label.length()+17.)
  box(Color("08262d"),Vector2(w,maxf(33.,z*1.21)),tag,15)
  text(label,tag,z,WHITE,false,0,DEEP,w-9.)
 else:
  circ(pos,r-16.,Color("0c3038"))
  text("%d%%"%roundi(power*100.),pos+Vector2(0,-12)*fit,legible(40.),WHITE,false,0,DEEP,2.*r-29.)
  text("收杆" if power<=0 else "力度",pos+Vector2(0,28)*fit,minf(legible(),32.),GOLD)
# A miss indicator explains what was actually simulated. Show it only in an
# explicitly held draft; no suggested trajectory or auto-correction.
func mark_witness():
 if not host.has_draft() or witness.is_empty() or not host.guide:return
 var tag=witness.kind
 if tag in ["water","stone","fast"]:return
 var mark=host.land.on_screen(witness.at,P.R)
 var target=host.land.on_screen(witness.other,P.R)
 if mark.distance_to(target)<10.*fit or not safe.grow(-22.*fit).has_point(mark):return
 if near_ball(rect_for(mark,19.,19.),true):return
 if mark.y<safe.position.y+touch_span*fit or mark.y>safe.end.y-135.*fit:return
 marked_at=mark
 var axis=mark.direction_to(target).angle()
 for q in [0.,PI]:
  arc(mark,11.,axis+q-.78,axis+q+.78,DEEP,6.)
  arc(mark,11.,axis+q-.78,axis+q+.78,GOLD,3.)
func draw_read():
 if host.editing_last and host.has_draft():seen_recapture=true
 balance={}
 witness={}
 marked_at=Vector2.INF
 shown_cue=""
 if not host.guide or host.g.won or host.g.in_motion or host.aim.locked or host.replaying:return
 if not host.aim.armed and not host.has_draft():return
 if host.current_pull().length()<=P.DEAD:return
 # Coalesced moves can arrive after _process(). Never render the previous
 # trajectory or show a diagnosis for last frame's angle next to the new cue.
 if host.lens_dirty:host.refresh_lens()
 if not host.prediction.is_empty():
  witness=Read.describe(host.g,host.prediction,host.has_draft())
  if host.has_draft() and host.editing_last and (not host.aim.armed or hovered(host.aim.point)==""):
   balance=Read.lean(host.g,host.prediction)
func aim_copy():
 var draft=host.has_draft()
 var power=P.power(host.current_pull().length())
 if power<=0.:return "向后拉，拉回起点取消"
 if host.aim.armed and hovered(host.aim.point)!="":return "松手取消这次调整" if draft else "松手取消这一弹"
 var pred=host.prediction if host.guide and not host.lens_dirty else {}
 var msg=""
 if host.precise and not draft:msg="松手可微调，点出珠才发射"
 elif balance.has("text"):msg=balance.text
 elif pred.get("splash",false):msg="会落水，横滑调角度" if draft else "会落水，换个角度"
 elif pred.get("won",false):msg="最后一盏能亮，点出珠" if draft else "松手点亮最后一盏灯"
 elif pred.get("switch",false):msg="能停稳搭桥，点出珠" if draft else "松手搭桥，蓝珠停稳" if host.g.board.get("switch_kind","player")=="player" else "松手搭桥，白珠停稳"
 elif not pred.get("sunk",[]).is_empty():msg="有珠入灯，点出珠" if draft else "有珠入灯，松手弹出"
 elif not witness.is_empty():msg=Read.advice(witness,power,draft)
 elif draft:msg="左右调角度，上下调力度"
 elif host.level==0 and host.g.turn==0 and host.guide and power<.55:msg="对准红珠反向拉，再多拉点"
 else:msg="松手弹，拉回起点取消"
 # A single diagnosis on first recovery, measurable comparison once edited.
 if draft and host.editing_last and not host.aim.armed:
  var change=rad_to_deg(host.recalled.angle_to(host.current_pull()))
  var delta=roundi((power-P.power(host.recalled.length()))*100.)
  if absf(change)>=.05 or delta!=0:
   if not pred.get("splash",false) and not pred.get("switch",false) and pred.get("sunk",[]).is_empty() and witness.is_empty() and balance.is_empty():msg="转角 %+.1f°，原力度 %d%%"%[change,roundi(P.power(host.recalled.length())*100.)]
  return "%d%% · 重瞄 · "%roundi(power*100.)+msg
 var assisted=host.assist_active and host.guide and not host.precise and not draft
 return ("辅瞄 " if assisted else "")+("%d%% · "%roundi(power*100.))+msg
func recovery_tip():
 # One invitation while discovery is still useful. Never replace a setup cue,
 # an explicit switch notice, a disabled guide, a stored trick or a live aim.
 if seen_recapture or not host.guide or host.panel!="play" or host.replaying:return ""
 if host.g.won or host.g.in_motion or host.has_draft() or host.aim.armed or host.aim.locked:return ""
 if host.moved_view() or host.logbook.is_empty() or host.can_recapture() or not hitmap.has("undo"):return ""
 if host.g.foul and host.notice_t>0. and host.brief.begins_with("落水了"):
  return "落水已回原位 · 可撤回再重瞄"
 if host.notice_t>0. or host.long_silence<2.6 or host.long_silence>5.6:return ""
 if not host.tracking.is_empty() and host.long_silence<3.5:return ""
 if host.g.foul:return "想微调？先撤回，再重瞄"
 if host.g.switch_used or host.g.shot_cups>0:return ""
 var i=host.g.first_target
 if i>0 and i<host.g.kinds.size() and host.g.kinds[i]!="relay":return "想微调？先撤回，再重瞄"
 return ""
func hint():
 var center=Vector2(safe.get_center().x,safe.end.y-65.*fit)
 var msg=host.brief if host.notice_t>0. else Trails.advice(host.g)
 var color=WHITE
 if host.can_recapture() and not host.has_draft() and not host.aim.armed and host.moved_view() and not hitmap.has("reaim"):msg="先点归位，再点重瞄可调上次的角度和力度"
 if host.replaying:msg="回看本局   ·   第 %d / %d 弹"%[host.g.turn,host.film.size()]
 elif host.aim.locked:
  msg="双指缩放、旋转或挪动画面，松手不会出珠"
 elif host.has_draft() or host.aim.armed:
  msg=aim_copy()
  if host.has_draft() or (host.guide and host.prediction.get("won",false)):color=GOLD
  if witness.get("kind","")=="water":color=Color("ffbc88")
 elif host.g.won:msg="灯火归位，收珠入卷"
 elif host.g.in_motion and host.notice_t<=0.:
  if not host.wait_for_stop:return
  msg="珠子还在滚，停稳再弹"
 elif host.notice_t<=0. and host.precise and host.g.turn==0:msg="回拉后松手可微调，确认再点出珠"
 elif host.notice_t<=0. and host.level==0 and host.g.turn==0 and host.best[0]==0:msg="在任意空处向下拉到六成，松手撞红珠" if not host.moved_view() else "瞄准红珠反向拉到六成，松手弹出"
 elif host.notice_t<=0. and host.level==1 and host.g.turn==0 and not host.moved_view() and host.best[1]==0:msg="轻轻往下拉到两成，让蓝珠停在铜钮上"
 elif host.notice_t<=0. and host.moved_view():msg="双指可挪动棋盘，点「归位」看全景"
 if host.should_offer_lesson() and host.notice_t<=0. and fmod(host.long_silence,12.)>=7.5:
  msg="不知怎么下手？点上方「示范」看开局一弹" if hitmap.has("watch") else "开局示范在「设置」里的「玩法与示范」"
  color=GOLD
 elif not host.tracking.is_empty() and not host.g.in_motion and not host.g.won and not host.replaying and not host.aim.armed and not host.aim.locked and not host.has_draft() and host.notice_t<=0. and fmod(host.long_silence,8.)<3.5:
  msg="寻印 · "+host.tracking.name+"   "+host.tracking.hint
  color=GOLD
 var retry_help=recovery_tip()
 if not retry_help.is_empty():
  msg=retry_help
  color=GOLD
 if msg=="":return
 if host.moved_view() and near_ball(rect_for(center,646.,72.)) and not host.aim.armed and not host.has_draft():return
 if host.level==0 and msg.begins_with("在任意空处"):msg="空处下拉到 60%，松手撞红珠"
 if host.level==1 and msg.begins_with("轻轻往下"):msg="这次轻一点，下拉到 20%"
 if msg.begins_with("已撤回，"):msg="已撤回 · 点重瞄调整这一弹"
 if msg.begins_with("不知怎么"):msg="点「示范」看开局一弹"
 shown_cue=msg
 readout(msg,color,27.,175. if host.aim.armed or host.has_draft() else 0.)
func trail_preview():
 if (host.aim.armed or host.has_draft()) and host.current_pull().length()>P.DEAD:
  var pred=host.prediction
  if host.guide and not pred.is_empty():
   for i in pred.paths.size():
    var path=pred.paths[i]
    if path.size()<2:continue
    var color=WHITE if i==0 else BEADS[host.g.colors[i]]
    var travelled=0.
    for k in range(1,path.size()):
     var start=host.land.on_screen(path[k-1],P.R)
     var finish=host.land.on_screen(path[k],P.R)
     var distance=start.distance_to(finish)
     if distance<2.:continue
     var course=(finish-start).normalized()
     var spacing=(14. if i==0 else 16.)*fit
     var d=fmod(host.t*.71,1.)*spacing+fposmod(-travelled,spacing)
     while d<distance:
      var x=start+course*d
      if d+travelled>host.land.upward_size(path[0])*1.24:
       var fill=color if k<2 else Color(color,.76)
       circ(x,4.7,Color(DEEP,.68))
       circ(x,2.95,fill)
      d+=spacing
     travelled+=distance
    var dest=host.land.on_screen(path[-1],P.R)
    if i in pred.sunk:
     arc(dest,29.+2.*sin(host.t*5.),0.,TAU,Color(GOLD,.95),3.)
     for n in 3:glint(dest+Vector2.RIGHT.rotated(host.t*1.5+n*TAU/3)*33.*fit,6.,GOLD)
    elif not pred.splash:
     circ(dest,7.3,Color(INK,.69))
     circ(dest,4.2,color)
   if pred.splash:
    var where=host.land.on_screen(pred.hazard,.1)
    circ(where,17.,Color("983e2d"))
    for i in [-1.,1.]:
     var v=Vector2(7.,7.*i)*fit
     ink_line(where-v,where+v,WHITE,3.)
   if pred.hit_id>0:
    var q=host.land.on_screen(pred.hit,P.R)
    var r=host.land.upward_size(pred.hit)/fit
    arc(q,r,0.,TAU,Color(INK,.73),4.)
    arc(q,r,0.,TAU,Color(WHITE,.86),1.8)
  cue(host.g.p[0],host.current_pull(),0.)
  if host.has_draft():return
  var anchor=host.aim.anchor
  var tip=host.aim.point
  var span=(tip-anchor).limit_length(host.safe_short*host.TRAVELS[host.travel])
  var end=anchor+span
  if anchor.distance_to(host.land.on_screen(host.g.p[0],P.R))>65.*fit:
   arc(anchor,host.aim.idle_radius/fit,0,TAU,Color(INK,.43),4.)
   arc(anchor,host.aim.idle_radius/fit,0,TAU,Color(WHITE,.92),2.)
   ink_line(anchor,end,Color(INK,.49),4.)
   ink_line(anchor,end,Color(WHITE,.81),1.9)
   arc(end,17.,0,TAU,Color(WHITE,.84),2.)
 elif host.t-host.release_time<.125:
  cue(host.release_pos,host.release_vec,(host.t-host.release_time)/.125)
func cue(world,pull,flash):
 var center=host.land.on_screen(world,P.R)
 var bearing=(host.land.on_screen(world+pull,P.R)-center).normalized()
 var strength=P.power(pull.length())
 var neck=host.land.upward_size(world)+fit*((8.+32.*strength)*(1.-smoothstep(0.,.47,flash))+17.*smoothstep(.48,1.,flash))
 var tip=center+bearing*neck
 var length=fit*(99.+69.*strength)*(1.-smoothstep(.50,1.,flash))
 if length<9.:return
 var low_end=safe.end.y-111.*fit
 if bearing.y>.08 and absf(tip.x-safe.get_center().x)<370.*fit:
  length=minf(length,maxf(20.*fit,(low_end-tip.y)/bearing.y))
 if bearing.y<-.10:length=minf(length,maxf(20.*fit,(safe.position.y+123.*fit-tip.y)/bearing.y))
 var tail=tip+bearing*length
 var side=Vector2(-bearing.y,bearing.x)
 var a=fit*3.1
 var b=fit*7.2
 # Polished bamboo cue with lacquer binding and a chalked indigo tip.
 draw_colored_polygon(PackedVector2Array([tip-side*a*1.6,tail-side*b*1.4,tail+side*b*1.4,tip+side*a*1.6]),Color(INK,.86))
 draw_colored_polygon(PackedVector2Array([tip-side*a,tail-side*b,tail+side*b,tip+side*a]),Color("e5ac61"))
 ink_line(tip-side*a*.45,tail-side*b*.49,Color("fff0ac"),2.)
 ink_line(tip,tip.lerp(tail,.07),Color("32699b"),5.)
 ink_line(tip.lerp(tail,.62),tail,Color("983026"),10.)
 for dot in [.59,.64,.73,.89,.94]:
  var q=tip.lerp(tail,dot)
  ink_line(q-side*b*.84,q+side*b*.84,GOLD,2.)
 circ(tail,6.8,DEEP)
 circ(tail,4.9,GOLD)
func slug(p,label,w):
 var z=minf(legible(22.),46.)
 var width=maxf(w,16.+label.length()*z)
 var height=maxf(38.,z*1.34)
 var bounds=rect_for(p,width,height)
 if not safe.encloses(bounds) or near_ball(bounds,true):return false
 var gauge=gauge_position(false)
 if gauge.x>=0. and bounds.grow(pad_r+8.*fit).has_point(gauge):return false
 for item in visible_tags.values():
  if item.intersects(bounds.grow(4.*fit)):return false
 for stone in host.g.board.bumpers:
  var center=host.land.on_screen(stone.at,.10)
  var radius=host.land.upward_size(stone.at)*stone.r/P.R
  if bounds.grow(radius).has_point(center):return false
 box(Color(DEEP,.94),Vector2(width,height),p,18)
 text(label,p,z,WHITE,false,0,INK,width-8.)
 visible_tags[label]=bounds
 return true
func anchor_label(p,caption,offset_left=false):
 # A label can move; a ball must remain visible even on the square layout.
 var x=maxf(123.,minf(legible(22.),46.)*2.+78.)
 var offsets=[Vector2(0,-89),Vector2(-x,0),Vector2(x,0),Vector2(0,89),Vector2(x,-70),Vector2(-x,-70)]
 if offset_left:offsets=[offsets[1],offsets[0],offsets[3],offsets[2],offsets[4],offsets[5]]
 for v in offsets:
  if slug(p+v*fit,caption,115.):return
func hand_hint(player):
 # Two silent, non-interactive demonstrations on fresh tables; the fingertip
 # travels exactly the distance a real shot needs at this player's pull setting.
 if host.level not in [0,1] or host.best[host.level]>0 or host.g.turn!=0:return
 if host.quiet_motion or host.entered or not host.guide or host.viewed_demo or host.aim.locked:return
 var dt=host.t-host.open_at
 if dt<.48 or dt>7.55:return
 var phase=fposmod(dt-.48,3.55)
 var opacity=smoothstep(0.,.27,phase)*(1.-smoothstep(2.38,2.92,phase))
 if opacity<=.01:return
 var ratio=smoothstep(.42,1.76,phase)
 var goal=.60 if host.level==0 else .205
 var amount=lerpf(P.DEAD,P.LIMIT,goal)
 var distance=host.safe_short*host.TRAVELS[host.travel]*amount/P.LIMIT
 var origin=player+(Vector2(190,-96) if host.level==0 else Vector2(154,83))*fit
 var end=origin+Vector2.DOWN*distance
 var area=Rect2(origin-Vector2(32,40)*fit,Vector2(maxf(179.,78.+minf(legible(),52.)*2.42)*fit,distance+132*fit))
 if not safe.encloses(area) or near_ball(area,true):return
 gesture_box=area
 gesture_from=origin
 gesture_to=end
 var finger=origin.lerp(end,ratio)
 var ink=Color("163b43",opacity)
 var paper=Color("fff4cf",opacity)
 var red=Color("bb3928",opacity)
 var gold=Color("ffbe59",opacity)
 var pulse=1.+.13*sin(phase*7.)
 for j in 9:
  var pos=origin.lerp(end,float(j)/8.)
  circ(pos,4.,Color(INK,.4*opacity))
  circ(pos,2.2,Color(WHITE,.83*opacity))
 if ratio>.02:
  ink_line(origin,finger,Color(INK,.83*opacity),7.)
  ink_line(origin,finger,gold,3.)
 arc(origin,14.,0.,TAU,ink,4.)
 arc(origin,12.,0.,TAU,paper,2.)
 arc(finger,24.*pulse,0.,TAU,Color(INK,.67*opacity),4.)
 arc(finger,21.*pulse,0.,TAU,Color(WHITE,.95*opacity),2.5)
 # Small lacquer cuff, ivory finger and separate thumb. It is not a ball or arrow.
 var cursor=finger+Vector2(7,3)*fit
 for pass_index in 2:
  var col=ink if pass_index==0 else paper
  var thick=5. if pass_index==0 else 0.
  var base=cursor+Vector2(21,41)*fit
  box(col,Vector2(48+thick,35+thick),base,13)
  for j in 4:
   var high=[0.,16.,20.,26.][j]
   var a=cursor+Vector2(j*11,high)*fit
   var b=cursor+Vector2(j*11+10.,44)*fit
   ink_line(a,b,col,11.+thick)
   circ(a,(11.+thick)*.5,col)
  var thumb=cursor+Vector2(-15,31)*fit
  ink_line(thumb,base+Vector2(-7,9)*fit,col,12.+thick)
  circ(thumb,(12.+thick)*.5,col)
 box(ink,Vector2(44,18),cursor+Vector2(25,64)*fit,4)
 box(red,Vector2(39,13),cursor+Vector2(25,64)*fit,3)
 glint(cursor+Vector2(25,64)*fit,5.,gold)
 var label="按住" if phase<.42 else ("下拉" if phase<1.78 else ("微调" if host.precise else "松手"))
 var hand_z=minf(legible(),52.)
 var pos=finger+Vector2(42.+hand_z*1.20,-3)*fit
 box(ink,Vector2(hand_z*2.35,hand_z*1.34),pos,20)
 text(label,pos,hand_z,paper)
func scene_wind():
 # Borders breathe; no particle or opaque decoration crosses a scoring route.
 if host.quiet_motion or host.moved_view() or host.viewing:return
 var theme=host.THEME[host.level if host.duel==null else Moon.THEMES[host.duel.round_no]]
 var tm=host.t
 var steady=not host.aim.armed and not host.has_draft()
 var frame_alpha=.91 if steady else .48
 var a=host.land.on_screen(Vector2(-4.99,0)).x
 var b=host.land.on_screen(Vector2(4.99,0)).x
 if a<fit*35. or b>view.size.x-35.*fit:return
 var amount=[21,113,35,42][theme]
 for i in amount:
  var speed=1.04 if theme==1 else .090 if theme==0 else .067
  var loop=fposmod(tm*speed*(1.+fmod(i*.531,.53))+i*.741,1.)
  var alpha=frame_alpha*smoothstep(0.,.12,loop)*(1.-smoothstep(.69,1.,loop))
  var u=fposmod(i*.5787+.17,1.)
  var dir=1. if i%2==0 else -1.
  var lim=(a if dir>0. else view.size.x-b)-13.*fit
  var x=lim*u if dir>0. else view.size.x-lim*u
  var y=loop*view.size.y if theme in [0,1] else (1.-loop)*view.size.y
  var p=Vector2(x+sin(i*14.2+loop*5.27)*8.*fit,y)
  if theme==1:
   var l=8.+13.*fposmod(i*.49,1.)
   ink_line(p,p+Vector2(-l*.23,l)*fit,Color("f2faff",alpha*.73),1.5)
  elif theme==0:
   var width=4.2+3.1*sin(fmod(i*.11,1.)*PI)
   draw_set_transform(p,tm*.91+i*2.51,Vector2(1.,.57+.25*sin(tm*2.03+i*.2)))
   circ(Vector2.ZERO,width,Color("f07a65",alpha*.72))
   circ(Vector2(-1.1,-.78)*fit,width*.91,Color("fff5da" if i%3==0 else "ffbdc0",alpha*.91))
   draw_set_transform(Vector2.ZERO)
  else:
   var sparkle=sin(tm*2.2+i)*.5+.5
   var r=2.1+sparkle*3.1
   circ(p,r*2.,Color("ffbd61",alpha*.16))
   glint(p,r,Color("ffe383",alpha*.98))
   circ(p,r*.42,Color("fffee3",alpha))
func actors():
 if host.g.in_motion or host.panel!="play" or host.g.won:return
 var world=host.g.p[0]
 var p=host.land.on_screen(world,P.R*1.04)
 var r=host.land.upward_size(world)/fit+7.
 draw_set_transform(p,0.)
 arc(Vector2.ZERO,r,0.,TAU,Color(DEEP,.8),4.8)
 arc(Vector2.ZERO,r,0.,TAU,Color(BLUE,.98),2.4)
 arc(Vector2.ZERO,r+5.+1.5*sin(host.t*3.2),host.t*.92,host.t*.92+1.6,GOLD,2.8)
 draw_set_transform(Vector2.ZERO)
 if not host.aim.armed and not host.has_draft() and not host.viewing and not host.moved_view() and not host.replaying:
  if host.level==0 and host.g.turn==0 and host.best[0]==0 and not host.viewed_demo and not host.entered:
   slug(p-Vector2(r+116.,2.)*fit,"你的蓝珠",116.)
   var a=host.land.on_screen(host.g.board.goals[0].at,.12)
   slug(a+Vector2(193,0)*fit,"红珠入灯",116.)
   ink_line(a+Vector2(57.,0)*fit,a+Vector2(91.,0)*fit,BRASS,2.)
  elif host.g.board.has("switch_pos") and not host.g.bridge_open:
   var at=host.land.on_screen(host.g.board.switch_pos,.04)
   anchor_label(at,"白珠停此" if host.g.board.get("switch_kind","player")=="relay" else "蓝珠停此",host.level in [4,11])
  elif host.level==2 and host.g.turn==0:
   anchor_label(host.land.on_screen(host.g.p[1],P.R),"传力白珠")
  elif host.level==5 and host.g.turn==0:
   slug(host.land.on_screen(host.g.board.bank_at,.05)+Vector2(98,12)*fit,"借岸回弹",110.)
  hand_hint(p)
func effects():
 if host.quiet_motion:return
 for trace in host.rolling:
  if trace[1]<=0.:continue
  var q=host.land.on_screen(trace[0],P.R)
  var v=trace[3]*.036
  var q1=host.land.on_screen(trace[0]-v,P.R)
  ink_line(q,q1,Color(trace[2],.25*trace[1]/.22),12.*trace[1]/.22)
  ink_line(q,q1,Color(trace[2],.61*trace[1]/.22),3.)
 for pulse in host.ripples:
  var x=1.-pulse[1]/pulse[2]
  var q=host.land.on_screen(pulse[0])
  var size=(.12+(.52+pulse[4]*.48)*x)*safe.size.y/host.land.cam.size
  if x<1.:
   draw_set_transform(q,0.,Vector2(1.,host.sw))
   draw_arc(Vector2.ZERO,size,0.,TAU,48,Color(pulse[3],(1.-x)*.85),maxf(1.5,5.5*(1.-x))*fit,true)
   if x>.14:draw_arc(Vector2.ZERO,size*.76,0.,TAU,52,Color(pulse[3],(1.-x)*.7),maxf(1.,2.3*(1.-x))*fit,true)
   draw_set_transform(Vector2.ZERO)
 for a in host.fragments:
  var q=host.land.on_screen(a[0],a[4]+.18)
  if a[2]>0.:
   glint(q,a[3]*1.75,Color(a[5],minf(a[2]*4.,.92)))
 for a in host.callouts:
  var q=host.land.on_screen(a[0],.21)-Vector2(0,26.+54.*a[1])*fit
  if a[3] in ["叮","嗒"]:q.x+=48.*fit
  text(a[3],q,36+int(a[4]*9),Color(a[2],1.-a[1]),true,4,Color(INK,1.-a[1]))
func cloud(p,side,r,col):
 var offset=Vector2(side,0)*fit
 var axis=Vector2.DOWN*fit
 var size=r
 for i in 3:
  var center=p+offset*(size*(i-1.)*.92)+axis*size*(.21 if i!=1 else 0.)
  var radius=size*(.47 if i!=1 else .72)
  arc(center,radius,PI*.97,TAU*1.005,col,1.4)
 ink_line(p-offset*size*1.36+axis*size*.23,p+offset*size*2.10+axis*size*.23,col,1.2)
 ink_line(p-offset*size*.97+axis*size*.43,p+offset*size*1.20+axis*size*.43,col,1.3)
func modal(w,h):
 hitmap={}
 draw_rect(view,Color("06212a",.67))
 var p=safe.get_center()
 var side=Vector2(w/2.,0)*fit
 shape(p+Vector2.DOWN*13.*fit,w+28,h+24,30,Color(DEEP,.39),Color(DEEP,.51))
 shape(p,w+24,h+22,26,Color("482c20"),Color("713b1e"))
 shape(p,w+19,h+18,26,Color("ffc473"),Color("c4864d"))
 shape(p,w+11,h+10,24,Color("214749"),Color("122d31"))
 shape(p,w,h,21,Color("fffae3"),Color("f5dfb8"))
 shape(p,w-25,h-25,15,Color("caa06d"),Color("c89557"))
 shape(p,w-28,h-28,15,Color("fff8dd"),Color("f8e2b9"))
 for s in [-1.,1.]:
  var watermark=Color(BRASS,.29)
  cloud(p+Vector2((w*.5-84.)*s,-h*.5+55)*fit,-s,22.,watermark)
  cloud(p+Vector2((w*.5-121.)*s,-h*.5+71)*fit,-s,13.,watermark)
  cloud(p+Vector2((w*.5-79.)*s,h*.5-57.)*fit,s,19.,watermark)
  var rod=p+side*s
  box(Color("572c25"),Vector2(21.,h*.84),rod,8)
  box(Color("a94b30"),Vector2(13.,h*.84),rod,6)
  ink_line(rod-Vector2(2,h*.405)*fit,rod+Vector2(-2,h*.405)*fit,Color("dd8357"),2.)
  for j in [-1.,1.]:
   var tip=rod+Vector2(0,j*h*.398)*fit
   box(BRASS,Vector2(29.,27.),tip,6.)
   box(GOLD,Vector2(31.,7.),tip-Vector2(0,j*5.)*fit,4.)
   bead(p+Vector2((w*.5-30)*s,(h*.5-30)*j)*fit,4.)
 tassel(p+Vector2(w*.5,h*.405)*fit,1.12)
 return p
func heading(c,s,y,scale=62):
 text(s,c+Vector2(0,y)*fit,scale,INK,true)
 for u in [-1.,1.]:
  var q=c+Vector2(u*(scale*s.length()*.49+44.),y)*fit
  glint(q,8.,BRASS)
  ink_line(q+Vector2(18.*u,0)*fit,q+Vector2(94.*u,0)*fit,BRASS,1.8)
  ink_line(q+Vector2(18.*u,4)*fit,q+Vector2(61.*u,4)*fit,Color(BRASS,.53),1.)
func victory_confetti(c,elapsed):
 if host.quiet_motion:return
 for i in 39:
  var side=1. if i%2==0 else -1.
  var k=float(i)
  var duration=1.26+fmod(k*.637,.93)
  var progress=(elapsed-fmod(k*.38,.66))/duration
  if progress<=0. or progress>1.:continue
  var span=sin(progress*PI)
  var step=Vector2(side*(394.+(123.+fmod(k*317.,260.))*sin(progress*PI*.77)),32.-(201.+fmod(k*473.,290.))*span+progress*271.)
  var q=c+step*fit
  var color=[GOLD,Color("ff8d63"),Color("79e8c5"),Color("fff4bf")][i%4]
  glint(q,3.+7.*span,Color(color,span*.98))
func red_stamp(at,name,age,size=136.,tilt=-.095):
 if age<0. or name.length()!=2:return
 # Square vermilion seal, read top-to-bottom, right-to-left. Speckling is
 # deterministic; no per-frame randomness or changing the path of a shot.
 var up=1.-smoothstep(0.,.19,age)
 var scale=size/128.*(1.+.26*up)
 draw_set_transform(at,tilt,Vector2.ONE*scale)
 var pigment=Color("b72e23")
 var paper=Color("ffedc8")
 box(pigment,Vector2(127,128),Vector2.ZERO,9)
 box(paper,Vector2(119,120),Vector2.ZERO,7)
 box(pigment,Vector2(114,114),Vector2.ZERO,6)
 var characters=name+"山河"
 for j in 4:
  text(characters.substr(j,1),Vector2(27.-floori(j*.5)*54.,-27.+(j%2)*54.)*fit,52,paper,true)
 for i in 46:
  var x=fposmod(52.3*i*i+11.5,122.)-61.
  var y=fposmod(i*17.6+i*i*2.4,121.)-60.
  circ(Vector2(x,y)*fit,1.+fposmod(i*2.4,1.2),Color(paper,.48))
 draw_set_transform(Vector2.ZERO)
 if age<.51 and not host.quiet_motion:
  var life=age/.51
  for j in 13:
   var v=Vector2.RIGHT.rotated(j*TAU/13.+tilt)
   var end=at+v*size*(.56+life*.45)*fit
   ink_line(end-v*(1.-life)*19.*fit,end,Color(BRASS,1.-life),3.)
func result_page():
 var c=modal(1050,866+maxf(0.,touch_span-168.)*2.)
 var b=host.g.board
 var passed=host.t-host.won_time
 victory_confetti(c,passed)
 var leap=1. if host.quiet_motion else smoothstep(0.,.48,passed)
 var fish=c+Vector2(-457.+63.*leap,-16.-197.*leap+(0. if host.quiet_motion else 5.*sin(host.t*2.7)))*fit
 var words="双灯同明" if host.g.double_goal else ("一弹点灯" if host.g.turn==1 else "收珠入卷")
 heading(c,words,-328,82)
 if host.trial.is_empty():spirit(fish,198.+46.*sin(leap*PI),-.06+.34*leap+(0. if host.quiet_motion else .04*sin(host.t*2.)),false,.98)
 else:button("end_trial","退出试关",c+Vector2(-357,-222)*fit,238,89,true)
 text("%s · %d 弹"%[b.name,host.g.turn],c-Vector2(0,241)*fit,legible(31.),FADE)
 var stars=3 if host.g.turn<=b.par else (2 if host.g.turn<=b.par+2 else 1)
 for i in 3:
  var a=c+Vector2((i-1)*114.,-152.+abs(i-1)*12.)*fit
  var size=37.*(1.+.42*exp(-6.*maxf(0.,passed-i*.1))*sin(maxf(0.,passed-i*.1)*19.))
  glint(a,size+6.,Color("814720") if i<stars else SAND)
  glint(a,size,Color("f1a536") if i<stars else PARCH)
  if i<stars:glint(a,size*.53,Color("fff3a8"))
 var gain=" · 金币 +%d"%host.shop.last_gain if host.shop.last_gain>0 and host.trial.is_empty() else ""
 text(("最佳%d弹 · 三星%d弹"%[host.best[host.level],b.par])+gain,c-Vector2(0,64)*fit,legible(30.),INK,false,0,INK,637.)
 var complete=true
 for item in Trails.marks(host.level):
  if (host.awards[host.level]&item.bit)!=item.bit:complete=false
 var marks=host.new_marks
 var total=Trails.count_marks(host.awards)
 var note="刷新个人最佳" if host.record_changed else "慢慢来，再试一条新路线"
 if not marks.is_empty():
  note="新印记 · "+"、".join(marks)+"    已集 %d / %d"%( [total,Trails.total_marks()] )
  for i in marks.size():
   var offset=Vector2(350. if marks.size()==1 else 282.+i*126.,-156.+i*17.)
   red_stamp(c+offset*fit,marks[i],1. if host.quiet_motion else passed-.10-.09*i,141. if marks.size()==1 else 104.,-.12 if i==0 else .12)
 elif complete:
  note="本幅灯印已集齐" if not host.record_changed else "新纪录 · 本幅灯印已集齐"
 elif not host.tracking.is_empty():
  note="再试「"+host.tracking.name+"」 · "+host.tracking.hint
 if not host.trial.is_empty():note="试关结束 · 不计成绩"
 text(note,c+Vector2(0,6)*fit,legible(35.),RED,true,0,INK,911.)
 var ending=host.level+1>=host.boards.size() or host.best.find(0)<0
 var pending=host.next_badge
 var track=ending and not pending.is_empty()
 var next_label="拾遗 · "+pending.name+" · "+pending.mark if track else "集齐灯印 · 赏卷" if ending else (("挑战残局 · " if host.level==7 else "下一幅 · ")+host.boards[host.level+1].name)
 button("pursue" if ending else "next",next_label,c+Vector2(0,116)*fit,638,100,true)
 var keys=["replay","retry","map","seals"] if not ending or track else ["replay","retry","map"]
 if host.unlocked>0:
  keys=["replay","retry","map","cabinet"]
 var labels={"replay":"回看本局","retry":"再弹一次","map":"图卷","seals":"印记册","cabinet":"新珠 · "+host.INLAYS[host.unlocked]}
 for i in keys.size():
  button(keys[i],labels[keys[i]],c+Vector2((i-(keys.size()-1)*.5)*237,maxf(295.,129.+touch_span))*fit,213,86,keys[i]=="cabinet")
func guard_page():
 var c=modal(903,591)
 var same=host.queued_level==host.level
 heading(c,"重新开局？" if same else "换一幅？",-190,66)
 text("「%s」第 %d 弹"%[host.g.board.name,host.g.turn],c-Vector2(0,98)*fit,legible(35.),INK,false,0,INK,810.)
 var caption="重置球位，保留成绩和印记"
 if not same:caption="放弃本局，前往「%s」"%host.boards[host.queued_level].name
 text(caption,c-Vector2(0,12)*fit,legible(29.),FADE,false,0,INK,794.)
 button("keep","不换，继续玩" if not same else "继续本局",c+Vector2(-192,142)*fit,325,105)
 button("abandon","确认重来" if same else "确认换关",c+Vector2(192,142)*fit,325,105,true)
func options():
 var c=modal(1190,912*tall)
 if not host.trial.is_empty():button("end_trial","退出试关",c+Vector2(-393,-365*tall)*fit,261,92,true)
 elif not host.g.in_motion and not host.g.won and not host.has_draft():button("duel","AI 对战",c+Vector2(-393,-365*tall)*fit,261,92,true)
 heading(c,"随手调",-360*tall,64)
 button("reading","大字·开" if large_print else "大字·关",c+Vector2(393,-365*tall)*fit,261,92,large_print)
 text("想瞄得更准？试试「松手微调」",c-Vector2(0,290*tall)*fit,legible(27.),FADE)
 var btns=[["precision","松手微调" if host.precise else "松手即弹",host.precise],["travel","拉距 · "+host.PRESS_LABEL[host.travel],true],["hand","左手力度表" if host.left_hand else "右手力度表",host.left_hand],["assist","辅瞄 · "+("开" if host.assist else "关"),host.assist],["guide","球路 · "+("开" if host.guide else "关"),host.guide],["reduce","动效 · "+("轻柔" if host.quiet_motion else "完整"),host.quiet_motion],["music","配乐 · "+("开" if host.music_on else "关"),host.music_on],["sound","音效 · "+("开" if host.sound_on else "关"),host.sound_on],["buzz","振动 · "+("开" if host.vibration else "关"),host.vibration]]
 for i in btns.size():
  var b=btns[i]
  button(b[0],b[1],c+Vector2((i%3-1.)*352,(-182+floori(i/3.)*170.)*tall)*fit,326,102,b[2])
 button("help","玩法与示范",c+Vector2(-192,338*tall)*fit,351,83)
 button("resume","返回棋盘",c+Vector2(192,338*tall)*fit,351,83,true)
func atlas():
 var c=modal(1232,908*tall)
 var lo=8 if host.encore else 0
 var hi=host.boards.size() if host.encore else 8
 var archive=host.panel=="scores"
 var caption="我的最佳" if archive else ("四景残局" if host.encore else "山河图卷")
 heading(c,caption,-359*tall,66)
 if not archive:button("cabinet","藏珠阁",c+Vector2(431,-350*tall)*fit,260,82,host.unlocked>0)
 else:text("残局" if host.encore else "正篇",c+Vector2(431,-350*tall)*fit,38,RED,true)
 var solved=0
 if archive:spirit(c+Vector2(-448.,-340.*tall+4.*sin(host.t*2.2))*fit,151.,.02)
 else:
  button("postcards","赏景",c+Vector2(-404.,-350*tall)*fit,225.,82.)
  spirit(c+Vector2(-516.,-344.*tall+4.*sin(host.t*2.2))*fit,112.,.02)
 for i in range(lo,hi):
  if host.best[i]>0:solved+=1
 var subtitle="已点亮 %d / %d 幅    ·    "%[solved,hi-lo]+("先看局面，再选收灯顺序" if host.encore else "随心选关，途中换关会提醒")
 if archive:subtitle="回看自己的最佳路线，不影响本局。旧成绩可在追平或刷新后收录。"
 if legible()>38.:
  subtitle="已点亮 %d / %d 幅，随心选关"%[solved,hi-lo] if not archive else "追平或刷新成绩后可回看"
 text(subtitle,c-Vector2(0,284*tall)*fit,legible(27.),FADE,false,0,INK,1090)
 for i in range(lo,hi):
  var j=i-lo
  var at=c+Vector2((j%4-1.5)*279.,(-139.+floori(j*.25)*239.)*tall)*fit
  var rect=hit_rect(at,255.,217.)
  var available=host.saved_films.has(i)
  var card=("best_%d"%i if available else "disabled:best_%d"%i) if archive else "level%d"%i
  hitmap[card]=rect
  var painted=host.backdrop(i)
  var completed=host.best[i]>0
  shape(at,258,221,9,BRASS,Color("623f2a"))
  shape(at,252,215,7,FADE,DEEP)
  var tex=painted.get_size()
  var crop_h=tex.x*(103./240.)
  draw_texture_rect_region(painted,rect_for(at-Vector2(0,50.)*fit,240,103),Rect2(0,(tex.y-crop_h)*.53,tex.x,crop_h))
  show_mini(at+Vector2(24,-50)*fit,host.boards[i])
  seal(at-Vector2(86,53)*fit,LETTERS[i],55,completed)
  text(host.boards[i].name,at+Vector2(0,26)*fit,minf(legible(39.),49.),WHITE,true,false,INK,238.)
  var current=host.level==i and not host.g.won
  var record="继续本局" if current else ("最佳 %d 弹"%host.best[i]) if completed else "点击游玩"
  if archive:
   current=false
   record=("回看 · %d 弹"%host.best[i] if available else "仅成绩 · %d 弹"%host.best[i]) if completed else "尚未通关"
  if legible()>40.:
   if record=="点击游玩":record="游玩"
   if record=="继续本局":record="继续"
   if record=="尚未通关":record="未过"
   if record.begins_with("最佳"):record="%d弹"%host.best[i]
  text(record,at+Vector2(0,77)*fit,minf(legible(),43.),GOLD if not archive or available else Color("bfd2c9"),false,0,INK,230.)
  if current:glint(at+Vector2(98,-75)*fit,12.,GOLD)
  if host.encore:
   hitmap[card]=rect_for(at+Vector2(0.,106.)*fit,254.,428.)
   var note=at+Vector2(0,212)*fit
   box(Color("ebd4a5"),Vector2(254.,186.),note,11.)
   box(Color("fff3cf"),Vector2(246.,178.),note,10.)
   var label=host.boards[i].subtitle.split("，")
   text(label[0],note-Vector2(0,51)*fit,minf(legible(28.),42.),INK,false,0,INK,220)
   if label.size()>1:text(label[1],note,minf(legible(27.),42.),INK,false,0,INK,224)
   text("三星 %d弹"%host.boards[i].par,note+Vector2(0,51)*fit,minf(legible(24.),42.),RED,false,0,INK,215.)
   if not archive:
    var available_seals=Trails.marks(i)
    var left=host.next_mark(i)
    var line=available_seals[0].name+" / "+available_seals[1].name
    var tint=FADE
    if completed:
     line="灯印已集齐" if left.is_empty() else "待寻·"+left.name
     tint=TEAL if left.is_empty() else RED
    if current:line="回到本局"
    var start=note.y+96.*fit
    var stop=c.y+(332.*tall-maxf(touch_span,95.)*.5-4.)*fit
    var target=Vector2(at.x,(start+stop)*.5)
    var thickness=minf((stop-start)/fit-8.,84.)
    if thickness>=49.:
     box(Color("f4e0af") if not completed else Color("ffedbd"),Vector2(243,thickness),target,15)
     text(line,target,minf(legible(30.),minf(45.,thickness*.75)),tint,false,0,INK,228.)
     var hit=hitmap[card]
     hit.size.y=target.y+thickness*.5*fit-hit.position.y
     hitmap[card]=hit
 var switch_name="正篇八幅" if host.encore else "四景残局"
 if archive:
  button("switchtab",switch_name,c+Vector2(-205,332*tall)*fit,349,89)
  button("map","返回图卷",c+Vector2(205,332*tall)*fit,349,89,true)
 else:
  button("switchtab",switch_name,c+Vector2(-423,332*tall)*fit,260,95)
  button("seals","印记册 %d/%d"%[Trails.count_marks(host.awards),Trails.total_marks()],c+Vector2(-141,332*tall)*fit,260,95)
  button("scores","我的最佳",c+Vector2(141,332*tall)*fit,260,95)
  button("resume","返回",c+Vector2(423,332*tall)*fit,260,95,true)
func seal_book():
 var c=modal(1242,923*tall)
 var lo=8 if host.encore else 0
 var hi=host.boards.size() if host.encore else 8
 text("残局印记" if host.encore else "灯游印记",c+Vector2(-451,-376*tall)*fit,49,INK,true)
 text("%d / %d 枚"%[Trails.count_marks(host.awards,lo,hi),Trails.total_marks(lo,hi)],c+Vector2(-451,-314*tall)*fit,legible(26.),FADE,false,0,INK,275)
 button("switchtab","看正篇" if host.encore else "看残局",c+Vector2(-182,-355*tall)*fit,191,82)
 button("map","选关",c+Vector2(294,-355*tall)*fit,191,82)
 button("cabinet","藏珠阁",c+Vector2(56,-355*tall)*fit,191,82)
 button("resume","返回",c+Vector2(532,-355*tall)*fit,171,84,true)
 for i in range(lo,hi):
  var j=i-lo
  var at=c+Vector2((floori(j*.25)-.5)*575 if not host.encore else 0.,(-183.+(j%4)*170)*tall)*fit
  var w=555. if not host.encore else 1115.
  hitmap["level%d"%i]=hit_rect(at,w,147.)
  box(Color("dcb989"),Vector2(w,146.*tall),at,12.)
  box(Color("fff3d0"),Vector2(w-5,140.*tall),at,10.)
  seal(at-Vector2(w*.5-55,0)*fit,LETTERS[i],62.,host.best[i]>0)
  var marks=Trails.marks(i)
  if host.encore:text(host.boards[i].name,at+Vector2(-303.,0.)*fit,43,INK,true)
  for k in marks.size():
   var item=marks[k]
   var done=(host.awards[i]&item.bit)==item.bit
   var q=at+Vector2(144 if host.encore else 44,(k-(marks.size()-1)*.5)*54)*fit
   var title=item.name+" · "+item.hint
   if i==3 and not done and host.awards[i]!=0:title="双灯 · 再试"+("先收青珠" if host.awards[i]&8 else "先收朱珠")
   if legible()>32.:
    var clue={"初灯":"一弹收朱","渡桥":"金珠过桥","南岸":"不开桥","双响":"白传青","亲送":"不用白珠","双灯":"交换先后","借桥":"金珠过桥","绕渡":"不开桥","檐响":"借岸入灯","传灯":"白传青","双明":"一弹双收","会桥":"双珠过桥","逆潮":"先青后朱","摘金":"先金，五弹内","藏金":"最后收金","回渡":"先朱，青珠过桥","先行":"先青过桥，再朱","连璧":"白传青，先亮青","檐影":"先朱，借岸入槽","灯河":"金先亮，三珠过桥","归市":"金最后，九弹内"}
    title=item.name+"·"+clue.get(item.name,item.hint)
    if i==3 and not done and host.awards[i]!=0:title="双灯·"+("先收青珠" if host.awards[i]&8 else "先收朱珠")
    q.y=at.y+(k-(marks.size()-1)*.5)*58.*tall*fit
   text(title,q,legible(28.),RED if done else INK,false,0,INK,665 if host.encore else 417)
   if done:glint(q-Vector2(347 if host.encore else 212,0)*fit,8.,RED)

func cabinet():
 var c=modal(1242,920)
 var current=host.inspected
 var marks=Trails.count_marks(host.awards)
 var earned=host.last_available()
 var needed=host.COST[current]-marks
 heading(c,"藏珠阁",-358,64)
 if host.trial.is_empty():
  button("shop","灯市 · %d 金币"%host.shop.balance(),c+Vector2(-405,-371)*fit,329,83,true)
  if host.equipped>=5:text("正戴 · "+host.shop.TITLES[host.equipped-5],c+Vector2(399,-366)*fit,legible(33.),TEAL,false,0,INK,314.)
 text("灯印 %d/%d · 只换花纹，不改弹力"%[marks,host.Trails.total_marks()],c+Vector2(0,-284)*fit,legible(29.),FADE)
 for i in host.INLAYS.size():
  var p=c+Vector2((i-2)*238,-85)*fit
  hitmap["skin%d"%i]=hit_rect(p,223,329)
  var active=i==current
  var got=i<=earned
  shape(p,223,329,13,GOLD if active else SAND,RED if active else BRASS)
  shape(p,212,318,12,Color("34675d") if active else Color("2b4f55"),Color("0f2d37") if got else Color("263940"))
  var center=p-Vector2(0,54)*fit
  circ(center,80,Color("0c2c36"))
  arc(center,79.,0.,TAU,GOLD if active else Color(BRASS,.8),2.8)
  var scale=153. if active else 139.
  if pearls[i]!=null:draw_texture_rect(pearls[i],rect_for(center,scale,scale),false,WHITE if got else Color(.75,.84,.85,.72))
  else:bead(center,scale*.42,BLUE,TEAL)
  if active:
   glint(center+Vector2(62,-53)*fit,10,GOLD)
   glint(center+Vector2(-57,51)*fit,7,GOLD)
  text(host.INLAYS[i],p+Vector2(0,59)*fit,minf(legible(42.),50.),WHITE,true)
  var note="正在戴" if i==host.equipped else "已收集" if got else "%d 枚灯印"%host.COST[i]
  if legible()>34. and not got:note="%d 印"%host.COST[i]
  text(note,p+Vector2(0,117)*fit,minf(legible(),43.),GOLD,false,0,INK,151.)
 var hint=host.STORY_LINE[current] if needed<=0 else "还差 %d 枚灯印，试着按印记册里的新路线再弹一局。"%needed
 if needed>0:hint="还差 %d 枚印记，去试试别的路线"%needed
 text(hint,c+Vector2(0,139)*fit,legible(32.),INK,false,0,INK,1050)
 var label="去寻印" if needed>0 else ("带它回去" if current==host.equipped else "戴上「"+host.INLAYS[current]+"」")
 button("inspect_back","返回",c+Vector2(-216,309)*fit,356,102)
 button("inlay",label,c+Vector2(216,309)*fit,396,102,true)

func how_to():
 var c=modal(1160,830*tall)
 heading(c,"弹珠小课",-330*tall,68)
 spirit(c+Vector2(446.,-312.*tall+4.*sin(host.t*2.2))*fit,177.,-.06,true)
 var tips=[["弹","按住空处，向出珠反方向拉","拉得越远越重，拉回起点取消"],["瞄","蓝珠撞花珠，按纹样入灯槽","白珠能传力，停稳才压钮"],["看","双指旋转、缩放或挪动画面","双指不会发射，点归位复原"],["试","示范只演开局，不动本局","撤回后点重瞄，调角度和力度"]]
 for i in tips.size():
  var p=c+Vector2(0,(-218+i*133)*tall)*fit
  seal(p-Vector2(450,0)*fit,tips[i][0],85.)
  text(tips[i][1],p+Vector2(53,-31*tall)*fit,legible(31.),INK,false,0,INK,868)
  text(tips[i][2],p+Vector2(53,23*tall)*fit,legible(26.),FADE,false,0,INK,868)
 if host.opening_allowed():
  button("options","设置",c+Vector2(-272,320*tall)*fit,216,89)
  button("watch","看开局一弹",c+Vector2(0,320*tall)*fit,282,89,true)
  button("resume","回到棋盘",c+Vector2(272,320*tall)*fit,216,89)
 else:
  button("options","设置",c+Vector2(-188,320*tall)*fit,334,88)
  button("resume","知道了",c+Vector2(188,320*tall)*fit,334,88,true)
func poem_wash(center):
 # Two transparent brush passes frame the poem only while controls are shown.
 for pass_id in 2:
  var w=538.-pass_id*14.
  var h=93.-pass_id*11.
  var last=Vector2.ZERO
  var low=Vector2.ZERO
  var old=Color.TRANSPARENT
  for j in 48:
   var u=j/47.
   var x=(u*2.-1.)*w
   var y=sin(j*.29+pass_id)*3.+cos(j*1.8)*1.8
   var tip=smoothstep(.0,.14,u)*smoothstep(.0,.14,1.-u)
   var col=Color("0a2730",tip*(.35 if pass_id==0 else .80))
   var a=center+Vector2(x,y-h-sin(3.7*j+pass_id)*3.)*fit
   var b=center+Vector2(x,y+h+cos(2.6*j+pass_id)*3.)*fit
   if j>0:draw_polygon(PackedVector2Array([last,a,b,low]),PackedColorArray([old,col,col,old]))
   last=a
   low=b
   old=col
 for side in [-1.,1.]:
  glint(center+Vector2(387.*side,34.)*fit,7.,GOLD)
  ink_line(center+Vector2(303.*side,34.)*fit,center+Vector2(368.*side,34.)*fit,Color(GOLD,.72),1.6)
func postcard_page():
 var theme=host.landscape
 var granted=host.painted(theme)
 var texture=host.backdrop(host.THEME.find(theme))
 var dimensions=texture.get_size()
 var factor=minf(view.size.x/dimensions.x,view.size.y/dimensions.y)
 var rect=Rect2(view.get_center()-dimensions*factor*.5,dimensions*factor)
 # Show the complete, undistorted original painting. No user images, file
 # permissions, screenshot APIs, sharing, or progress mutations.
 draw_rect(view,Color("103035"))
 for sign_y in [-1.,1.]:
  var edge=rect.get_center()+Vector2(0.,rect.size.y*.5*sign_y)
  var center=Vector2(view.get_center().x,edge.y+(view.size.y-rect.size.y)*sign_y*.25)
  for i in range(-12,13):
   var q=center+Vector2(i*141.,28.*cos(float(i)*1.6))*fit
   cloud(q,-1.,17.,Color("1d4244"))
  ink_line(edge-Vector2(view.size.x*.5,0.),edge+Vector2(view.size.x*.5,0.),GOLD,8.)
 draw_texture_rect(texture,rect,false)
 if host.pristine:
  hitmap["reveal"]=safe
  return
 if not granted:draw_rect(view,Color("09292f",.71))
 var top=safe.position.y+(touch_span*.5+13.)*fit
 var left=Vector2(safe.position.x+225.*fit,top)
 plaque(left,395.,100.)
 seal(left-Vector2(140,0)*fit,"赏",63.,true)
 text(host.PAINTINGS[theme],left+Vector2(41,-16)*fit,41,WHITE,true)
 var clears=0
 for i in host.PAINTINGS.size():
  if host.painted(i):clears+=1
 var all_done=Trails.count_marks(host.awards)==Trails.total_marks()
 var line="已齐二十一印   ·   山河长明" if all_done else "已解锁 %d / 4 幅"%clears
 text(line,left+Vector2(42,24)*fit,23,GOLD,false,0,INK,258)
 var b=Vector2(safe.end.x-147.*fit,top)
 button("album_back","返回图卷",b,236,88,true)
 if granted:
  button("clean","只看画",b-Vector2(259,0)*fit,227,88)
  var below=safe.get_center()+Vector2(0,61.)*fit
  poem_wash(below)
  var ink=Color("0f3138")
  var poem=host.POEMS[theme]
  text(poem,below-Vector2(0,27.)*fit,52,WHITE,true,1,ink,706.)
  text("净画后，轻点恢复",below+Vector2(0,40.)*fit,minf(legible(),47.),GOLD,false,0,ink,578.)
  if all_done:red_stamp(below+Vector2(419,-38)*fit,"灯游",1.,95.,-.07)
 else:
  var at=safe.get_center()
  var need=[]
  for i in host.boards.size():
   if host.THEME[i]==theme:need.append(host.boards[i].name)
  text("还差一盏灯",at-Vector2(0,82.)*fit,65,GOLD,true,3,DEEP)
  text("过以下任一幅，解锁画卷与配乐",at+Vector2(0,9.)*fit,legible(31.),WHITE,false,3,DEEP)
  text(" · ".join(need),at+Vector2(0,88.)*fit,legible(38.),GOLD,true,3,DEEP,1190.)
 for i in 4:
  var tag=host.PAINTINGS[i] if host.painted(i) else host.PAINTINGS[i]+" · 锁"
  var at=Vector2(safe.get_center().x+(i-1.5)*288.*fit,safe.end.y-(touch_span*.5+12.)*fit)
  button("painting_%d"%i,tag,at,268,87,i==theme)
func best_page():
 var reel=host.archive
 if reel==null:return
 var y=safe.position.y+(touch_span*.5+6.)*fit
 var at=Vector2(safe.position.x+184.*fit,y)
 var compact_reel=legible()>40.
 plaque(at,333.,135. if compact_reel else 100.)
 text(("" if compact_reel else "最佳 · ")+host.boards[reel.level].name,at-Vector2(0,30 if compact_reel else 16)*fit,minf(legible(37.),53.),WHITE,true,0,INK,293)
 text(("%d / %d 弹" if compact_reel else "第 %d / %d 弹")%[reel.current+1,reel.shots.size()],at+Vector2(0,29 if compact_reel else 26)*fit,minf(legible(),50.),GOLD,false,0,INK,296.)
 var top=Vector2(safe.end.x-134.*fit,y)
 button("album","退出回看",top,215,88,true)
 button("pausefilm","再看一次" if reel.done else "暂停" if reel.playing else "继续",top-Vector2(245,0)*fit,209,85)
 if reel.current+1<reel.shots.size():button("nextshot","下一弹",top-Vector2(490,0)*fit,206,85)
 if reel.current>0:button("prevshot","上一弹",top-Vector2(735,0)*fit,209,85)
 var foot=Vector2(safe.get_center().x,safe.end.y-65.*fit)
 var pull=reel.shots[reel.current]
 if reel.waiting_to_launch():cue(reel.game.p[0],pull,0.)
 var sub="已看完   ·   返回后继续原来的球局" if reel.done else "力度 %d%%   ·   "%roundi(P.power(pull.length())*100.)+("回看中，不影响本局" if reel.playing else "已暂停，可逐弹查看")
 readout(sub,GOLD,28.)
func lesson_page():
 var op=host.opening
 if op==null:return
 var top=safe.position+Vector2(199.,touch_span*.5+6.)*fit
 var c=safe.get_center()
 var top_right=Vector2(safe.end.x-144.*fit,top.y)
 var foot=Vector2(c.x,safe.end.y-65.*fit)
 plaque(top,362.,maxf(96.,legible()*2.66))
 text("开局示范",top-Vector2(0,legible()*.55)*fit,legible(36.),WHITE,true)
 text("本局不变",top+Vector2(0,legible()*.59)*fit,legible(),GOLD)
 button("my_turn","我来试试",top_right,228.,88.,true)
 if op.shot or op.finished:button("watch","再看一次",top_right-Vector2(247,0)*fit,201.,88.)
 var line=op.AFTER[op.level] if op.finished else op.LEAD[op.level]
 readout(line,GOLD if op.finished else WHITE)
 if op.finished:
  var hit=host.land.on_screen(op.last_mark,.10)
  var radius=host.land.upward_size(op.last_mark)/fit+8.
  var step=fposmod(op.elapsed*.79,.999)
  arc(hit,radius+21.*step,0.,TAU,Color(DEEP,.69*(1.-step)),6.)
  arc(hit,radius+21.*step,0.,TAU,Color(GOLD,.99*(1.-step)),3.)
  return
 var amount=op.amount()
 var anchors=[Vector2(2.15,.38),Vector2(2.32,1.26),Vector2(3.33,.14),Vector2(.97,1.63),Vector2(3.55,1.94),Vector2(3.18,1.02),Vector2(-3.38,-.08),Vector2(3.42,1.35)]
 anchors.append_array(op.EXTRA_ANCHORS)
 var a=host.land.on_screen(anchors[op.level])
 var vector=op.pull
 var pixels=Vector2(vector.x,vector.y*host.sw).normalized()*(vector.length()/P.LIMIT)*host.safe_short*host.TRAVELS[host.travel]
 var marker=a+pixels*amount
 var time=op.t
 var force=P.power(vector.length()*amount)
 if not op.shot:
  var show_pull=vector*amount
  if show_pull.length()>P.DEAD:cue(op.state.p[0],show_pull,0.)
  arc(a,15.,0.,TAU,Color(DEEP,.89),6.)
  arc(a,15.,0.,TAU,Color(WHITE,.97),2.)
  ink_line(a,marker,Color(DEEP,.69),6.)
  ink_line(a,marker,Color(WHITE,.99),2.)
  circ(marker,20.,Color(DEEP,.8))
  circ(marker,16.,Color(WHITE,.99))
  circ(marker,10.,Color("ffba49"))
  var radius=22.+6.*sin(time*4.5)
  arc(marker,radius,0.,TAU,Color(RED,.78),3.)
  var release="确认" if host.precise else "松手"
  var tag="按住" if amount<.01 else (release if time>op.DRAW_END+.19 else "回拉")
  var msg=tag+("  %d%%"%roundi(force*100.) if amount>=.01 else "")
  var pos=a-Vector2(0,68.)*fit
  var z=minf(legible(),37.)
  plaque(pos,212.,maxf(54.,z*1.35+16.))
  text(msg,pos,z,WHITE,false,0,INK,195.)
 elif op.t-op.RELEASE<.13:
  cue(host.boards[op.level].start,op.pull,(op.t-op.RELEASE)/.13)
func _draw():
 if host==null or host.g==null:return
 hitmap={}
 visible_tags={}
 gesture_box=Rect2()
 if host.duel!=null or host.panel.begins_with("duel_"):
  match host.panel:
   "play":duel_table()
   "duel_lobby":duel_lobby()
   "duel_help":duel_pause()
   "duel_score":duel_finish()
   "duel_leave","duel_leave_score":duel_exit()
   "duel_lab":duel_lab()
   "duel_jump":duel_jump()
  if host.store_time>0.:
   var err_at=Vector2(safe.get_center().x,safe.end.y-54.*fit)
   box(Color("592329"),Vector2(804.,65.),err_at,17.)
   text(host.store_note,err_at,legible(29.),GOLD,false,0,DEEP,755.)
  return
 if host.panel=="play":
  draw_read()
  scene_wind()
  actors()
  MarketPaint.aids(self)
  trail_preview()
  mark_witness()
  effects()
  toolbar()
  pad()
  hint()
  duel_entry()

 else:
  match host.panel:
   "win":result_page()
   "options":options()
   "map","scores":atlas()
   "film":best_page()
   "postcards":postcard_page()
   "seals":seal_book()
   "cabinet":cabinet()
   "shop":MarketPaint.shop(self)
   "help":how_to()
   "lesson":lesson_page()
   "guard":guard_page()
 if host.store_time>0. and not host.pristine:
  var stamp=Vector2(safe.get_center().x,safe.end.y-65.*fit) if host.panel=="play" else Vector2(safe.get_center().x,safe.position.y+31.*fit)
  box(Color("592329"),Vector2(778.,70.),stamp,17.)
  text(host.store_note,stamp,29,GOLD,false,0,DEEP,739.)

func show_mini(at,board):
 var scale=11.25
 shape(at+Vector2(0,3)*fit,125,92,9,DEEP,Color("6f3729"))
 shape(at,124,91,9,GOLD,Color("bd7843"))
 shape(at,119,86,8,Color("47605a"),INK)
 for water in board.water:
  box(Color("44b7c5"),water.size*scale,at+water.get_center()*scale*fit,1)
 if board.has("bridge"):box(BRASS,board.bridge.size*scale,at+board.bridge.get_center()*scale*fit,1)
 for obs in board.bumpers:circ(at+obs.at*scale*fit,obs.r*scale,Color("94b9a0"))
 for cup in board.goals:
  var pos=at+cup.at*scale*fit
  circ(pos,cup.r*scale,DEEP)
  arc(pos,cup.r*scale,0.,TAU,BEADS[cup.get("color",1)],1.2)
 for b in board.beads:bead(at+b.at*scale*fit,3.45,BEADS[b.color],BEADS[b.color].darkened(.21))
 bead(at+board.start*scale*fit,3.45,BLUE,Color("3e83c6"))



# 争月 · lacquer tally cards and blue/red enamel circles.
const Moon=preload("res://MoonMatch.gd")
const PLAYER=Color("a9f4fa")
const RIVAL=Color("ffb999")
func duel_entry():
 if host.g.in_motion or host.replaying or host.has_draft() or host.g.won or host.aim.armed or host.aim.locked:return
 var at=Vector2(safe.position.x+(maxf(128.,touch_span*.5+12.))*fit if not host.left_hand else safe.end.x-(maxf(128.,touch_span*.5+12.))*fit,safe.end.y-187.*fit)
 if near_ball(hit_rect(at,221.,90.),true):return
 var practice=not host.trial.is_empty()
 button("end_trial" if practice else "duel","退出试关" if practice else "AI 对战",at,213.,87.,true)
 if practice:
  # A solid caption keeps the trial warning legible over the lion and lanterns.
  var z=minf(legible(34.),46.)
  var size=Vector2(z*3.+26.,z*1.4)
  var tag=at-Vector2(0.,49.+size.y*.5)*fit
  if near_ball(rect_for(tag,size.x,size.y),true):return
  box(DEEP,size,tag,16.)
  text("不存档",tag,z,GOLD,false,0,INK,size.x-14.)
 if not practice and host.g.turn==0:
  tassel(at+Vector2(-76,42)*fit,.70)
  glint(at+Vector2(84,-36)*fit,9.,GOLD)
func moon_chart(at,r):
 for j in 3:
  var radius=r*[1.,.68,.36][j]
  circ(at,radius+3.,GOLD)
  circ(at,radius,[Color("15515d"),Color("288b82"),Color("e99e3a")][j])
  arc(at,radius-6.,.26,2.72,Color(PARCH,.57),1.8)
 glint(at,r*.19,WHITE)
func lunar_rules(c,y):
 text("月心 3 分    ·    内圈 2 分    ·    外圈 1 分    ·    圈外 0 分",c+Vector2(0,y*tall)*fit,legible(37.),RED,false,0,INK,1100)
func rival_buttons(c,y):
 for i in 3:
  button("duel"+str(i),Moon.SKILLS[i]+" · "+Moon.RIVALS[i],c+Vector2((i-1)*365.,y*tall)*fit,341,98,i==host.rival)
func duel_lobby():
 var c=modal(1238,901*tall)
 heading(c,"争月",-346*tall,89.)
 button("shop","灯市 · %d 金币"%host.shop.balance(),c+Vector2(-398,-337*tall)*fit,344,95)
 moon_chart(c+Vector2(405,-332*tall)*fit,75.)
 text("离线 AI 对战   ·   我执蓝珠，对手执红珠",c+Vector2(0,-247*tall)*fit,legible(36.),FADE,false,0,INK,1010)
 lunar_rules(c,-170)
 text("每景各弹两次，停稳一起算分。可把对手撞出去！",c+Vector2(0,-101*tall)*fit,legible(35.),INK,false,0,INK,1105)
 text("四景轮流先手，总分高者胜。同分比月心次数，再同分算和。",c+Vector2(0,-41*tall)*fit,legible(30.),FADE,false,0,INK,1107)
 rival_buttons(c,85)
 text(Moon.STYLES[host.rival],c+Vector2(0,205*tall)*fit,legible(34.),TEAL,false,0,INK,976)
 button("duel_back","返回闯关",c+Vector2(-385,330*tall)*fit,305,96)
 if host.lab_enabled():button("duel_lab","私测工具",c+Vector2(-40,330*tall)*fit,310,96)
 button("duel_play","开局 · 你先手",c+Vector2(343,330*tall)*fit,372,108,true)
func duel_pause():
 var c=modal(1224,890*tall)
 heading(c,"暂歇",-347*tall,70)
 text("争月  ·  "+host.g.board.name+"    /    对手："+Moon.RIVALS[host.rival],c+Vector2(0,-250*tall)*fit,legible(38.),TEAL,false,0,INK,1090)
 lunar_rules(c,-155)
 text("拉向反方向蓄力，松手弹蓝珠。可撞开红珠，也可借岸反弹。",c+Vector2(0,-74*tall)*fit,legible(34.),INK,false,0,INK,1098)
 text("各弹两次，只看最终珠心，压线算内圈。中途的分数不入账。",c+Vector2(0,-7*tall)*fit,legible(34.),INK,false,0,INK,1098)
 text("四景总分相同，比较月心次数；再相同则平局。",c+Vector2(0,56*tall)*fit,legible(32.),FADE,false,0,INK,1098)
 button("precision","松手微调" if host.precise else "松手即弹",c+Vector2(-359,161*tall)*fit,330,91,host.precise)
 button("guide","球路 · 开" if host.guide else "球路 · 关",c+Vector2(0,161*tall)*fit,330,91,host.guide)
 button("reduce","动效 · 轻柔" if host.quiet_motion else "动效 · 完整",c+Vector2(359,161*tall)*fit,330,91,host.quiet_motion)
 button("duel_home","退出对战",c+Vector2(-205,332*tall)*fit,357,97)
 button("duel_back","继续对战",c+Vector2(205,332*tall)*fit,357,97,true)
func duel_exit():
 var c=modal(962,584*tall)
 heading(c,"退出对战",-178*tall,68)
 text("本场分数不保留，闯关进度不受影响。",c-Vector2(0,26*tall)*fit,legible(37.),FADE,false,0,INK,838)
 button("duel_quit","退出",c+Vector2(-188,150*tall)*fit,311,96)
 button("duel_back","留在对战",c+Vector2(188,150*tall)*fit,311,96,true)
func duel_finish():
 var d=host.duel
 var c=modal(1220,902*tall)
 var final=d.round_no==3
 var now=d.ledger[-1].score
 var title=("你赢了" if d.victor()==0 else ("对手获胜" if d.victor()==1 else "平分秋色")) if final else Moon.ARENAS[d.round_no]
 if final and d.victor()==0:victory_confetti(c,host.t-host.won_time)
 heading(c,title,-350*tall,76)
 if d.sandbox:text("私测 · 不存档",c+Vector2(-424,-341*tall)*fit,32.,RED,false,0,INK,269)
 else:spirit(c+Vector2(-433,-318*tall)*fit,174.,.11)
 var reward="  ·  金币 +%d"%host.shop.last_gain if host.shop.last_gain>0 and not d.sandbox else ""
 text("四景结算"+reward if final else "第 %d / 4 景 · 已结算"%(d.round_no+1),c+Vector2(0,-260*tall)*fit,legible(32.),FADE,false,0,INK,755)
 for i in 2:
  var at=c+Vector2((i*2-1)*263,-122*tall)*fit
  plaque(at,477,186*tall,i==1)
  bead(at+Vector2(-157,-41*tall)*fit,19,BEADS[i],GOLD)
  text("我 · 蓝珠" if i==0 else Moon.RIVALS[d.strength]+" · 红",at+Vector2(33,-44*tall)*fit,legible(37.),WHITE,false,0,INK,341)
  text("总分 %d   本景 +%d"%[d.sums[i],now[i]],at+Vector2(0,35*tall)*fit,legible(43.),GOLD,false,0,INK,425)
 var rows=[]
 for i in d.ledger.size():
  var s=d.ledger[i].score
  rows.append("%s   %d : %d"%[LETTERS[d.offset+i],s[0],s[1]])
 text("     ".join(rows),c+Vector2(0,41*tall)*fit,legible(34.),INK,false,0,INK,1095)
 var note="月心次数    %d : %d"%[d.hearts[0],d.hearts[1]]
 if d.sandbox:note+="    ·    预置分 %d : %d"%[d.seeds[0],d.seeds[1]]
 text(note,c+Vector2(0,114*tall)*fit,legible(32.),FADE,false,0,INK,1085)
 var verdict="下一景 · "+Moon.ARENAS[mini(d.round_no+1,3)]+"    /    "+("你先弹" if (d.first+d.round_no+1)%2==0 else "对手先弹")
 if final:verdict="总分相同，月心次数定胜负" if d.sums[0]==d.sums[1] and d.victor()>=0 else ("总分、月心次数都相同" if d.victor()<0 else "四景合计，总分高者胜")
 text(verdict,c+Vector2(0,212*tall)*fit,legible(38.),RED,false,0,INK,1055)
 if final:
  button("duel_home","返回闯关",c+Vector2(-377,335*tall)*fit,308,93)
  button("duel_choose","换对手",c+Vector2(-45,335*tall)*fit,308,93)
  button("duel_again","换先手再战",c+Vector2(333,335*tall)*fit,391,104,true)
 else:
  button("duel_home","退出",c+Vector2(-206,335*tall)*fit,342,93)
  button("duel_next","下一景",c+Vector2(206,335*tall)*fit,350,104,true)
func duel_lab():
 var c=modal(1230,915*tall)
 heading(c,"私测工具",-354*tall,67)
 button("duel_jump","十二关任选",c+Vector2(402,-348*tall)*fit,287,90,true)
 text("练习不存档 · 选择起始景，再预设此前累计分",c+Vector2(0,-255*tall)*fit,legible(32.),RED,false,0,INK,1050)
 for i in 4:
  button("arena%d"%i,Moon.ARENAS[i],c+Vector2((i-1.5)*277,-159*tall)*fit,258,91,host.lab_at==i)
 for i in 2:
  var p=c+Vector2((i*2-1)*298,11*tall)*fit
  var key="blue" if i==0 else "red"
  var cap=host.lab_at*3
  button(key+"_less","−",p-Vector2(167,0)*fit,145,93)
  button(key+"_more","+",p+Vector2(167,0)*fit,145,93)
  text(("蓝 " if i==0 else "红 ")+str(host.lab_score[i])+"/"+str(cap),p,legible(36.),TEAL if i==0 else RED,false,0,INK,181)
 rival_buttons(c,181)
 text("预置分按最少月心次数模拟",c+Vector2(0,260*tall)*fit,legible(27.),FADE,false,0,INK,1027)
 button("duel_back","返回",c+Vector2(-216,355*tall)*fit,366,91)
 button("lab_play","开始练习",c+Vector2(216,355*tall)*fit,366,94,true)
func duel_jump():
 var c=modal(1230,915*tall)
 heading(c,"试关",-355*tall,63)
 text("试关中不会写入成绩、印记或续局",c+Vector2(0,-280*tall)*fit,legible(34.),RED,false,0,INK,1060)
 for i in 12:
  var p=c+Vector2((i%4-1.5)*278,(-172+floori(i/4.)*171)*tall)*fit
  button("jump_%d"%i,host.boards[i].name,p,252,97,i>=8)
 button("duel_back","返回私测工具",c+Vector2(0,343*tall)*fit,352,93)

func duel_table():
 var d=host.duel
 var g=host.g
 var top=safe.position.y+(touch_span*.5+4.)*fit
 var left=safe.position.x
 var right=safe.end.x
 var active=d.shooter
 var busy=host.aim.armed or host.has_draft()
 var score=d.standings()
 scene_wind()
 if not g.in_motion and not busy and not host.moved_view() and d.stage!="reveal":
  # Tiny inlaid numerals sit on the scoring rings and yield to either bead.
  for i in 3:
   var offset=Vector2([.0,.768,1.375][i],0)
   if d.round_no==1:offset=offset.rotated(PI*.5)
   var p=host.land.on_screen(offset,.019)
   if near_ball(rect_for(p,39.,39.),true):continue
   circ(p,18.,Color(DEEP,.92))
   text(str(3-i),p,28.,GOLD)
 if not g.in_motion and not host.viewing:
  for i in 2:
   var pos=host.land.on_screen(g.p[i],P.R)
   var rad0=host.land.upward_size(g.p[i])/fit+1.6
   arc(pos,rad0,0.,TAU,Color(DEEP,.88),4.)
   arc(pos,rad0,0.,TAU,PLAYER if i==0 else RIVAL,1.9)
 if d.stage in ["aim","think","show"] and not host.viewing:
  var world=g.p[active]
  var q=host.land.on_screen(world,P.R)
  var rad=host.land.upward_size(world)/fit+8.
  arc(q,rad,0.,TAU,DEEP,5.)
  arc(q,rad,0.,TAU,PLAYER if active==0 else RIVAL,2.45)
  var a=host.t*1.44 if not host.quiet_motion else -.8
  arc(q,rad+5.,a,a+1.55,GOLD,3.)
  if d.stage=="show":cue(world,d.pull,0.)
 if d.stage=="reveal":
  for i in 2:
   var color=PLAYER if i==0 else RIVAL
   var tip=host.land.on_screen(g.p[i],P.R)
   var outward=Vector2(-1. if i==0 else 1.,-.62)
   if (tip.x-safe.get_center().x)*outward.x>safe.size.x*.38:outward.x*=-1.
   if tip.y<safe.position.y+252.*fit:outward.y=.62
   if not safe.has_point(tip):continue
   var rise=1. if host.quiet_motion else smoothstep(0.,.26,d.elapsed)
   var pos=tip+outward*fit*(93.+13.*rise)
   var unit=(pos-tip).normalized()
   var edge=tip+unit*(host.land.upward_size(g.p[i])+6.*fit)
   ink_line(edge,pos,DEEP,4.)
   ink_line(edge,pos,color,2.)
   circ(pos,33.,DEEP)
   arc(pos,31.,0.,TAU,color,3.)
   text("+%d"%score[i],pos,33.,color)
 if d.stage!="show":trail_preview()
 effects()
 var actions=[["duel_help","暂停"],["center","归位"] if host.moved_view() else ["guide","球路"]]
 if host.has_draft():actions=[["confirm","出珠"],["withdraw","收杆"]]
 var size=maxf(183.,touch_span+6.)
 for i in 2:
  var key=actions[i][0]
  button(key,actions[i][1],Vector2(right-(size*(i+.5)+6.)*fit,top),178,84,key in ["confirm","center"] or (key=="guide" and host.guide))
 var span=minf(1141.,safe.size.x/fit-2.*size-33.)
 var mid=Vector2(left+(span*.5+14.)*fit,top)
 var bar=span*.313
 var name="练习" if d.sandbox else g.board.name
 var header="%s  %d / 4"%[name,d.round_no+1]
 var caption="停稳结算" if d.stage=="reveal" else (("你" if active==0 else "AI")+" · 第 %d 弹"%(1+floori((g.turn-int(g.in_motion))*.5)))
 var lines=clampf(legible(32.)/42.,1.,1.39)
 plaque(mid,span,122.*lines)
 text(header,mid+Vector2(0,-25*lines)*fit,legible(31.),GOLD,false,0,INK,span-2*bar-32.)
 text(caption,mid+Vector2(0,27*lines)*fit,legible(36.),WHITE,false,0,INK,span-2*bar-32.)
 for i in 2:
  var sign_i=i*2-1
  var at=mid+Vector2(sign_i*(span-bar)*.5,0.)*fit
  var side=at-Vector2(sign_i*bar*.5,0.)*fit
  ink_line(side-Vector2(0,43*lines)*fit,side+Vector2(0,43*lines)*fit,Color(GOLD,.68),1.5)
  var who="蓝 · 我" if i==0 else "红 · AI"
  if i==1 and bar>295.:who="红 · "+Moon.RIVALS[d.strength]
  var color=PLAYER if i==0 else RIVAL
  text(who+"   "+str(d.sums[i]),at+Vector2(0,-25*lines)*fit,legible(36.),color,false,0,INK,bar-37.)
  var status=("本景 +%d" if d.stage=="reveal" else "暂计 %d 分")%score[i]
  text(status,at+Vector2(0,26*lines)*fit,legible(30.),WHITE,false,0,INK,bar-32.)
  if active==i and d.stage!="reveal":glint(at+Vector2(sign_i*(bar*.5-21.),0)*fit,9.,GOLD)
 var msg=""
 if d.stage=="aim":
  pad()
  msg="朝月心反向拉，松手弹蓝珠" if not host.precise else "反向拉，松手微调，再点出珠"
  if g.turn==0 and d.round_no==0 and not host.moved_view():msg="空处下拉约 30%，把蓝珠送到月心"
  elif g.turn==2:msg="你还剩一弹，对手随后收尾"
  elif g.turn==3:msg="本景最后一弹，试试把红珠撞开"
  elif d.round_no==3 and not host.moved_view():msg="向右借上方石柱，把蓝珠弹回月心"
  elif d.round_no>0:msg="先从两侧绕开石柱，再抢月心"
  if host.notice_t>0.:msg=host.brief
  if busy:
   msg="拉回起点收杆" if host.current_pull().length()<=P.DEAD else ("松手微调" if host.precise else "松手出珠")
   if host.has_draft():msg="横滑调角，竖滑调力，点出珠"
   if host.guide and not host.prediction.is_empty():
    var paths=host.prediction.paths
    msg+="  ·  预计蓝 %d 红 %d"%[Moon.points(paths[0][-1]),Moon.points(paths[1][-1])]
 elif d.stage=="think":msg=Moon.RIVALS[d.strength]+"正在选路"
 elif d.stage=="show":msg="对手瞄准  ·  力度 %d%%"%roundi(P.power(d.pull.length())*100.)
 elif d.stage=="reveal":msg="两珠停稳，本景分数入账"
 elif d.stage=="rolling":msg="暂计落点  ·  这景还没结算"
 if host.aim.locked:msg="双指看棋盘，松手不会出珠"
 if msg!="":readout(msg,GOLD if d.stage=="show" else WHITE,32.)


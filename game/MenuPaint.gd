extends RefCounted
## 《夜航》 A full-bleed title scene and four-volume album, not a gameplay overlay.
## Coordinates here are design units in the physical SAFE rectangle; atlas tiles
## reserve their full tappable area instead of extending invisible hit margins.
const MOON=preload("res://art/moon.png")
const NAVY=Color("0b2733")
const INK=Color("102b33")
const DEEP=Color("081d26")
const SEA=Color("143c43")
const MINT=Color("a3e8dc")
const PAPER=Color("fff0cc")
const PALE=Color("f0d79e")
const GOLD=Color("ffdc88")
const TIDE=Color("49827e")
const RED=Color("9a3025")
const TITLES=["山河初见","四时有信","月下传书","长灯归江"]
const ICON={"map":"book","duel":"play","shop":"lantern","lan":"near","trials":"reset","help":"help","options":"tune","cabinet":"play","scores":"reset","postcards":"scenery","seals":"book"}
var h
var u
var f=1.
var w=0.
var v=0.
var z=0.
var t=0.
var hit=0.
var gap=0.
var edge=0.
func _init(canvas):
 h=canvas
 u=h.host
 f=h.fit
 w=h.safe.size.x/f
 v=h.safe.size.y/f
 z=h.safe_dp
 t=0. if u.quiet_motion else u.t
 hit=maxf(104.,ceilf(minf(w,v)*48./maxf(220.,z)))
 gap=clampf(ceilf(minf(w,v)*8./maxf(220.,z)),15.,40.)
 edge=maxf(0.,minf(v*.046,(v-hit*5.-gap*4.)*.5))
func at(x,y):
 return h.safe.position+Vector2(x,y)*f
func r(x,y,width,height):
 return h.rect_for(at(x,y),width,height)
func label(words,x,y,size,color=PAPER,brush=false,limit=0.,edge_px=0):
 h.text(words,at(x,y),size,color,brush,edge_px,DEEP,limit)
func line(a,b,color,weight=2.):
 h.ink_line(h.safe.position+a*f,h.safe.position+b*f,color,weight)
func halo(center,rad,col):
 for i in range(8,0,-1):
  h.circ(center,rad*float(i)/8.,Color(col,col.a*(9.-i)*.034))
func wash(rect,colors):
 h.draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray(colors))
func painting(extra=0.):
 # A dedicated camera on the moonlit scroll. Keep the cat boat and crescent
 # inside the left pane, and never distort circular illustrations on a fold.
 var view=h.view
 var dims=MOON.get_size()
 var crop=minf(1.,view.size.aspect()/dims.aspect())*dims.x
 var ht=crop/view.size.aspect()
 var src=Rect2(dims.x-crop,(dims.y-ht)*.42,crop,ht)
 h.draw_set_transform(Vector2(view.end.x,0.),0.,Vector2(-1,1))
 h.draw_texture_rect_region(MOON,view,src)
 h.draw_set_transform(Vector2.ZERO)
 wash(view,[Color("041932",.12),Color("052931",.34),Color("0c2630",.41),Color("082537",.035)])
 if extra>0.:h.draw_rect(view,Color(DEEP,extra))
func icon(where,name,size,color):
 var center=h.safe.position+where*f
 var old=h.fit
 h.fit*=size/52.
 var unit=h.fit
 var width=3.35
 match name:
  "book":
   for sign_i in [-1.,1.]:
    var q=Vector2(sign_i,0)
    var d=Vector2.DOWN
    for k in [-1.,1.]:
     var p=center+d*(16.*k+4.)*unit
     var line_pts=PackedVector2Array()
     for j in 13:
      var s=j/12.
      line_pts.append(p+(q*24.*s-d*(s*4.+sin(s*PI)*3.))*unit)
     h.draw_polyline(line_pts,color,maxf(1.3,width*unit),true)
    h.ink_line(center+(q*24.-d*16.)*unit,center+(q*24.+d*16.)*unit,color,width)
    h.ink_line(center+(q*7.-d*5.)*unit,center+(q*16.-d*7.)*unit,color,width*.7)
   h.ink_line(center+Vector2(0,-12)*unit,center+Vector2(0,20)*unit,color,width)
  "lantern":
   for direction in [-1.,1.]:
    var sub=center+Vector2(0,19.*direction-2.)*unit
    h.ink_line(sub-Vector2(13,0)*unit,sub+Vector2(13,0)*unit,color,width)
   for scale in [1.,.46]:
    var pts=PackedVector2Array()
    for j in 56:
     var a=float(j)/55.*TAU
     pts.append(center+Vector2(21.*scale*cos(a),15.*sin(a)-2.)*unit)
    h.draw_polyline(pts,color,maxf(1.2,width*unit),true)
   h.ink_line(center+Vector2(0,17)*unit,center+Vector2(0,26)*unit,color,width)
  "tune":
   for k in 3:
    var q=center+Vector2(17.*(k-1.),0.)*unit
    var bias=[6.,-8.,4.][k]
    h.ink_line(q-Vector2(0,21)*unit,q+Vector2(0,bias-6.)*unit,color,width)
    h.ink_line(q+Vector2(0,bias+6.)*unit,q+Vector2(0,21)*unit,color,width)
    h.arc(q+Vector2(0,bias)*unit,5.8,0,TAU,color,width)
  "play":
   h.arc(center+Vector2(-9,-6)*unit,13.,0,TAU,color,width)
   h.circ(center+Vector2(-13,-8)*unit,3.3,color)
   h.arc(center+Vector2(10,10)*unit,12.,0,TAU,color,width)
   h.glint(center+Vector2(13,-15)*unit,10.,color)
  "near":
   for radius in [16.,26.]:h.arc(center+Vector2(0,7)*unit,radius,PI*1.19,PI*1.81,color,width)
   for sign_i in [-1,1]:h.arc(center+Vector2(15.*sign_i,14)*unit,7.,0,TAU,color,width)
   h.ink_line(center-Vector2(8,-14)*unit,center+Vector2(8,14)*unit,color,width)
  "reset":
   h.arc(center,20.,-2.38,PI*1.04,color,width)
   h.ink_line(center+Vector2(-18,-24)*unit,center+Vector2(-18,-11)*unit,color,width)
   h.ink_line(center+Vector2(-18,-11)*unit,center+Vector2(-6,-11)*unit,color,width)
   h.draw_colored_polygon(PackedVector2Array([center+Vector2(-5,-9)*unit,center+Vector2(10,0)*unit,center+Vector2(-5,9)*unit]),color)
  "help":
   h.arc(center,21.,0.,TAU,color,width)
   h.arc(center+Vector2(0,-6)*unit,7.,-PI,.5*PI,color,width)
   h.ink_line(center+Vector2(0,0)*unit,center+Vector2(0,6)*unit,color,width)
   h.circ(center+Vector2(0,12)*unit,2.2,color)
  "scenery":
   h.arc(center,22.,0.,TAU,color,width)
   h.circ(center+Vector2(9,-9)*unit,4.4,color)
   var pts=PackedVector2Array()
   for p in [Vector2(-20,8),Vector2(-7,-8),Vector2(4,7),Vector2(10,1),Vector2(18,11)]:pts.append(center+p*unit)
   h.draw_polyline(pts,color,maxf(1.1,width*unit),true)
  "back","next":
   var k=1 if name=="next" else -1
   h.ink_line(center-Vector2(8.*k,16.)*unit,center+Vector2(8.*k,0.)*unit,color,4.)
   h.ink_line(center-Vector2(8.*k,-16.)*unit,center+Vector2(8.*k,0.)*unit,color,4.)
 h.fit=old
func panel_face(pos,width,height,highlight=false,active=false):
 var cut=minf(22.,height*.16)
 var outline=GOLD if highlight else (MINT if active else Color("608881"))
 var inner=Color("ffe9a7") if highlight else (Color("24575a") if active else Color("173f46"))
 var low=Color("efb765") if highlight else (Color("16474e") if active else Color("0c303a"))
 h.shape(pos+Vector2(0,5.)*f,width,height,cut,Color(DEEP,.54),Color(DEEP,.73))
 h.shape(pos,width,height,cut,outline,PALE if highlight else outline.darkened(.15))
 h.shape(pos,width-4.,height-4.,cut-1.,inner,low)
 if highlight:
  h.shape(pos,width-19.,height-19.,cut*.71,Color("a97348"),Color("936642"))
  h.shape(pos,width-22.,height-22.,cut*.64,inner,low)
func btn(key,words,x,y,width,height,chosen=false,flat=false,sz=39.,symbol=""):
 h.hitmap[key]=r(x,y,width,height)
 var pressed=u.armed_button==key
 var dy=3. if pressed else 0.
 if not flat or pressed:panel_face(at(x,y+dy),width,height*.934,chosen,pressed)
 var tint=INK if chosen else GOLD if flat else PAPER
 var icon_size=minf(height*.41,52.)
 var show=symbol!="" and width>maxf(210.,float(words.length())*minf(42.,h.legible(sz))+icon_size+45.)
 var pad=icon_size+14. if show else 0.
 var font_size=minf(maxf(sz,h.legible(sz)),height*.445)
 var body=minf(width-24.-pad,h.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(font_size*f)).x/f)
 if show:icon(Vector2(x-body*.5-7.,y+dy),symbol,icon_size,INK if chosen else GOLD)
 label(words,x+pad*.5,y+dy,font_size,tint,false,width-24.-pad)
func little_lantern(x,y,scale,phase):
 var center=at(x,y+3.3*sin(t*1.12+phase)*scale)
 var s=f*scale
 halo(center,58.*scale,Color("ecad60",.34))
 h.shape(center,25.*scale,29.*scale,5.*scale,Color("fff3af"),Color("ee6027"))
 h.shape(center,16.*scale,26.*scale,3.*scale,Color("f58337"),Color("fee783"))
 h.ink_line(center-Vector2(17,-15)*s,center+Vector2(17,15)*s,Color("ffdc73"),2.5)
 for j in 4:
  var ext=(12.-2.*j+sin(t*1.51+phase+float(j)*.67)*3.)*s
  var q=center+Vector2(3.*sin(t+phase+j),22.+5.*j)*s
  h.ink_line(q-Vector2(ext,0.),q+Vector2(ext,0.),Color(GOLD,.67-.11*j),2.)
func home():
 painting()
 var side=clampf(w*.432,748.,1096.)
 var split=w-side
 if w<1580:split=w*.462
 var outer=h.safe.position.x+split*f
 var panel=Rect2(outer,0.,h.view.end.x-outer,h.view.end.y)
 wash(panel,[Color("06252f",.948),Color("0b2330",.995),Color("0b2530",1.),Color("062831",.968)])
 var fade=Rect2(outer-85.*f,0.,85.*f,h.view.size.y)
 wash(fade,[Color("06232a",.0),Color("06242d",.38),Color("06242d",.36),Color("06232a",.0)])
 var center=split*.62
 var wide=split>950.
 var font_h=minf(split*.171,157.)
 if not wide:font_h=minf(split*.198,136.)
 var title_y=v*(.336 if wide else .40)
 # Ink wash behind glyphs borrows the shape of the distant ridges.
 var dark=Rect2(0.,at(0,title_y).y-font_h*1.22*f,outer,2.70*font_h*f)
 var deep=Color("041c2b",.54)
 wash(Rect2(dark.position,Vector2(outer,dark.size.y*.44)),[Color(DEEP,0.),Color(DEEP,0.),deep,Color(DEEP,.10)])
 wash(Rect2(dark.position+Vector2(0.,dark.size.y*.44),Vector2(outer,dark.size.y*.56)),[Color(DEEP,.10),deep,Color(DEEP,0.),Color(DEEP,0.)])
 center=minf(center,split*.96-font_h*2.11)
 center=maxf(center,split*.50)
 var inset=split*.035
 var title_w=minf(font_h*4.08,split-2.*inset)
 label("珠落山河",center,title_y+6.,font_h,Color("041b26",.8),true,title_w,9.)
 label("珠落山河",center,title_y,font_h,Color("fff3cc"),true,title_w,2.)
 var by=title_y+font_h*.90
 var st=font_h*.52
 label("灯 游 记",center-9.,by,st,GOLD,true,split*.42,4.)
 for sign_i in [-1,1]:
  var span=font_h*1.13
  var q=Vector2(center-9.+span*sign_i,by)
  line(q,q+Vector2(sign_i*font_h*.38,0.),GOLD,2.3)
  h.glint(h.safe.position+(q+Vector2(sign_i*font_h*.40,0.))*f,5.8,GOLD)
 var seal_x=minf(split-33.,center+font_h*1.89)
 h.seal(at(seal_x,by),"夜航",clampf(font_h*.35,37.,59.))
 # Home reflects the actual equipped skin. No fake score, currency or button.
 for i in 18:
  var x=fposmod((i+.18)*.618033+sin(t*.21+i)*.02,1.)*split
  var y=(.08+fposmod(.26154*i+.053*sin(i*2.36+t*.29),.85))*v
  if absf(y-title_y)<font_h*.8:continue
  h.glint(at(x,y),2.5+2.1*sin(t*1.45+i),Color(GOLD,.52+.23*sin(t*1.7+i)))
 var extent=minf(split,v)
 var orb=at(split*.657,v*.755+sin(t*1.35)*4.)
 var radius=clampf(extent*.084,48.,104.)
 for i in 3:
  var ring=PackedVector2Array()
  var phase=fposmod(t*.19+i/3.,1.)
  var size=radius*(1.05+phase*.9)
  for j in 61:
   var a=TAU*j/60.
   ring.append(orb+Vector2(cos(a)*size,sin(a)*size*.197+radius*.835)*f)
  h.draw_polyline(ring,Color("92fff4",.72-.65*phase),maxf(1.,2.2*f),true)
 halo(orb,radius*1.47,Color("7bddeb",.49))
 h.draw_texture_rect(h.pearls[clampi(u.equipped,0,7)],h.rect_for(orb,radius*2.03,radius*2.03),false)
 h.glint(orb+Vector2(-.41,-.72)*radius*f,10.+1.35*sin(t*2.),Color("fffde9"))
 if wide:little_lantern(split*.489,v*.848,.94,.2)
 little_lantern(split*.857,v*.672,.78,2.)
 little_lantern(split*.805,v*.893,1.17,3.)
 line(Vector2(split,v*.055),Vector2(split,v*.945),Color(GOLD,.53),1.6)
 for m in [.055,.945]:h.glint(at(split,v*m),8.,GOLD)
 var pad=clampf((w-split)*.065,31.,73.)
 var span=w-split-2.*pad
 var mid=split+pad+span*.5
 var small=span<650.
 var y0=maxf(0.,minf(v*.051,(v-hit*5.-gap*4.)*.5))
 var height=v-2.*y0-4.*gap
 var tile=maxf(hit,height*.178)
 var main=height-tile*4.
 var top=y0+tile*.5
 var complete=u.boards.size()-u.best.count(0)
 var opt=maxf(hit,span*.326)
 var capx=mid+(span-opt)*.5
 btn("options","设置",capx,top,opt,tile,false,true,39.,"tune")
 icon(Vector2(mid-span*.5+29.,top),"lantern",49.,GOLD)
 label("%d / 32 关"%complete if small else "已点亮 %d / 32 关"%complete,mid-span*.222,top,h.legible(36.),Color("d6ede6"),false,span*.427)
 var main_y=y0+tile+gap+main*.5
 h.hitmap["start"]=r(mid,main_y,span,main)
 var lift=4. if u.armed_button=="start" else 0.
 var at_y=main_y+lift
 panel_face(at(mid,at_y),span,main,true)
 var next=u.nav.next_board()
 var fresh=not u.nav.started()
 var slogan="开始游历" if fresh else ("再游山河" if complete==32 and (u.g.won or u.g.turn==0) else "继续游历")
 var body="第 %d 关 · %s"%[next+1,u.boards[next].name]
 if u.g.turn>0 and not u.g.won and not small:body+=" · %d 弹"%u.g.turn
 var sub=minf(main*.222,maxf(36.,h.legible(39.)))
 var headline=minf(main*.408,74.)
 var left=mid-span*.5+43.
 h.left_text(slogan,at(left,at_y-main*.115),headline,INK,true,span*.70)
 h.left_text(body,at(left+3.,at_y+main*.221),sub,INK,false,span*.74)
 var right=mid+span*.384
 h.circ(at(right,at_y),minf(43.,main*.245),INK)
 icon(Vector2(right+2.5*sin(t*2.1),at_y),"next",minf(52.,main*.28),GOLD)
 var col=(span-gap)*.5
 for i in 4:
  var key=["map","shop","duel","lan"][i]
  var name=["图卷选关","灯市","AI 对战","同网对战"][i]
  if small:name=["选关","灯市","AI 对战","同网对战"][i]
  var x=mid+(float(i%2)-.5)*(col+gap)
  var y=main_y+main*.5+gap+tile*.5+floori(i*.5)*(tile+gap)
  btn(key,name,x,y,col,tile,false,false,42.,ICON[key])
 var foot=v-y0-tile*.5
 if u.lab_enabled():
  var span_l=maxf(hit,span*.338)
  var span_r=span-gap-span_l
  btn("help","玩法",mid-(span-span_l)*.5,foot,span_l,tile,false,true,36.,"help")
  btn("trials","试关 · 不记成绩",mid+(span-span_r)*.5,foot,span_r,tile,false,true,36.,"reset")
 else:btn("help","玩法与示范",mid,foot,span,tile,false,true,36.,"help")
func album():
 painting(.897)
 var archive=u.panel=="scores"
 var journal=u.panel=="seals"
 var sandbox=u.panel=="duel_jump" or not u.trial.is_empty()
 var page=u.nav.page
 var lo=page*8
 var pad=maxf(w*.037,25.)
 var top=edge
 var wide=w>1580.
 var room=v-2.*edge-4.*gap
 var band=maxf(hit,room*.155)
 var card_height=(room-band*3.)*.5
 var col=(w-pad*2.-gap*3.)*.25
 var heading="我的最佳" if archive else ("印记册" if journal else ("试关 · 不记成绩" if sandbox else "山河图卷"))
 var ret="duel_back" if u.panel=="duel_jump" else ("resume" if u.panel=="map" else "map")
 var ret_width=maxf(hit,col*.76)
 btn(ret,"返回",pad+ret_width*.5,top+band*.5,ret_width,band,false,true,42.,"back")
 label(heading,w*.5,top+band*.5,minf(76.,band*.50),PAPER,true,w*.412)
 var solved=0
 for k in range(lo,lo+8):solved+=int(u.best[k]>0)
 var tally="本卷 %d / 8"%solved
 if journal:tally="%d / %d 印"%[u.Trails.count_marks(u.awards,lo,lo+8),u.Trails.total_marks(lo,lo+8)]
 if archive:tally="%d 段回看"%u.saved_films.size()
 if sandbox:tally="不限进度"
 label(tally,w-pad-col*.5,top+band*.5,h.legible(37.),MINT,false,col)
 var tab_y=top+band+gap+band*.5
 for j in 4:
  var number="卷"+["一","二","三","四"][j]
  var caption=number+"  %02d - %02d"%[j*8+1,j*8+8]
  if col<365. and h.legible(34.)>42.:caption="%02d - %02d"%[j*8+1,j*8+8]
  btn("page_%d"%j,caption,pad+col*.5+(col+gap)*j,tab_y,col,band,j==page,false,37.)
 var start=top+2.*(band+gap)
 for j in 8:
  var i=lo+j
  var x=pad+col*.5+(j%4)*(col+gap)
  var y=start+card_height*.5+floori(j*.25)*(card_height+gap)
  var b=u.boards[i]
  var available=u.saved_films.has(i)
  var active=u.level==i and not u.g.won and not archive and not journal and u.panel!="duel_jump" and u.g.turn>0
  var completed=u.best[i]>0
  var key=("best_%d"%i if available else "disabled:best_%d"%i) if archive else ("jump_%d"%i if u.panel=="duel_jump" else "level%d"%i)
  if journal:key="detail_%d"%i
  h.hitmap[key]=r(x,y,col,card_height)
  var pressed=key==u.armed_button
  var pos=at(x,y+(3. if pressed else 0.))
  var cold=archive and not available
  var pale=not active and not cold
  var tint=INK if pale else PAPER
  var sub=Color("6d5142") if pale else Color("c6dfce")
  var head=RED if pale else GOLD
  var ready=GOLD if active else (TIDE if cold else Color("d39a58"))
  h.shape(pos,col,card_height,22.,ready,ready)
  h.shape(pos,col-5.,card_height-5.,20.,INK if not pale else (PALE if pressed else Color("fff0cf")),SEA if not pale else Color("f0d8a6"))
  h.shape(pos,col-18.,card_height-18.,16.,Color("328379") if not pale else Color("c4995e"),Color("568f83") if not pale else Color("af743c"))
  h.shape(pos,col-21.,card_height-21.,15.,Color("224d51") if not pale else (PALE if pressed else Color("fff2d2")),SEA if not pale else Color("f8e5bd"))
  var line_y=card_height*.245
  var name_sz=minf(61.,card_height*.245)
  var tight=card_height<190. or col<295.
  var z0=minf(41.,card_height*.202)
  var badge="%02d"%(i+1)
  var line1="%d 弹内三星"%b.par
  var line2=b.name
  var units=h.legible(28.)
  if completed:line1="最佳 %d 弹"%u.best[i]
  if active:line1="续局 %d 弹"%u.g.turn
  if archive:line1=("回看 %d 弹"%u.best[i] if available else ("待收录" if completed else "未点亮"))
  if sandbox:line1="试关"
  if journal:
   var marks=u.Trails.marks(i)
   var amount=u.Trails.count_marks(u.awards,i,i+1)
   line1="集齐" if amount==marks.size() else "%d / %d 印"%[amount,marks.size()]
  if not tight:
   label(badge,x-col*.316,y-line_y*1.08,z0,head,false,col*.259)
   label(line1,x+col*.111,y-line_y*1.08,minf(units,z0),sub,false,col*.57)
   label(line2,x,y,minf(name_sz,col*.181),tint,true,col-39.)
  else:
   label(badge+" "+line2,x,y-card_height*.145,minf(48.,card_height*.30),tint,false,col-30.)
  var foot=y+card_height*(.265 if not tight else .187)
  if journal:
   var names=[]
   for m in u.Trails.marks(i):names.append(m.name)
   label(" · ".join(names),x,foot,minf(z0,units),head,false,col-36.)
  elif active or archive or tight:
   label("继续本局" if active and not tight else line1 if tight else ("播放" if available else "暂无回看"),x,foot,minf(z0,units),head if not cold else sub,false,col-38.)
  elif completed and not sandbox:
   var stars=3 if u.best[i]<=b.par else (2 if u.best[i]<=b.par+2 else 1)
   for k in 3:
    var at_pos=at(x+(k-1.)*42.,foot)
    var rad=minf(16.,card_height*.064)
    var pts=PackedVector2Array()
    for j2 in 4:pts.append(at_pos+Vector2.RIGHT.rotated(j2*PI*.5)*rad*f)
    h.draw_colored_polygon(pts,RED if k<stars else Color("dab882"))
  else:
   var tag=b.subtitle.split("，")[0]
   label(tag if tag.length()<10 else "点此试关" if sandbox else "点此游玩",x,foot,minf(z0,h.legible(30.)),sub,false,col-36.)
 var fy=v-edge-band*.5
 if u.panel=="duel_jump":
  label("试关不改存档、金币或印记",pad+(col+gap)*1.11,fy,h.legible(33.),MINT,false,col*2.21)
  btn("lab_from_jump","调难度与比分",w-pad-col*.78,fy,col*1.56,band,true,false,39.)
 elif not u.trial.is_empty():
  label("试关内换关仍不计成绩",pad+col*1.28,fy,h.legible(34.),MINT,false,col*2.45)
  btn("end_trial","退出试关",w-pad-col*.69,fy,col*1.38,band,true)
 elif journal or archive:
  var msg="点卡片看条件，再选关寻印" if journal else "追平或刷新成绩后收录回看"
  label(msg,pad+col*1.28,fy,h.legible(34.),MINT,false,col*2.51)
  btn("map_tail","返回图卷",w-pad-col*.65,fy,col*1.30,band,true)
 else:
  for j in 4:
   var key=["seals","scores","postcards","cabinet"][j]
   var name=["印记册","我的最佳","赏景","藏珠阁"][j]
   btn(key,name,pad+col*.5+j*(col+gap),fy,col,band,false,false,38.,ICON[key])
func detail():
 painting(.84)
 var b=u.boards[u.nav.focus]
 var c=h.modal(1190,862.*h.tall)
 h.heading(c,"第 %d 关 · "%(b.id+1)+b.name,-325.*h.tall,66)
 h.text(b.hint,c-Vector2(0,205.*h.tall)*f,h.legible(36.),INK,false,0,INK,1090.)
 var awards=u.Trails.marks(b.id)
 for i in awards.size():
  var mark=awards[i]
  var done=mark.bit&u.awards[b.id]==mark.bit
  var row=c+Vector2(0,(-103.+i*160.)*h.tall)*f
  h.box(Color("f3dab0"),Vector2(1030.,135.*h.tall),row,22.)
  var desc=mark.hint
  if b.id==3 and not done and u.awards[3]!=0:desc="还要"+("先青后朱" if u.awards[3]&8 else "先朱后青")
  h.text(mark.name,row-Vector2(358.,0.)*f,60.,RED,true,0,INK,220.)
  h.text(desc,row+Vector2(101.,0.)*f,h.legible(39.),INK,false,0,INK,653.)
  if done:h.glint(row+Vector2(468.,0.)*f,18.,RED)
 h.text("三星目标 %d 弹 · 慢慢解也能过关"%b.par,c+Vector2(0,182.*h.tall)*f,h.legible(32.),INK,false,0,INK,1040.)
 h.button("detail_back","返回印记册",c+Vector2(-215,304.*h.tall)*f,364,94)
 h.button("level%d"%b.id,"前往这关",c+Vector2(215,304.*h.tall)*f,364,94,true)
func confirm_quit():
 painting(.82)
 var c=h.modal(901,560*h.tall)
 h.heading(c,"收起图卷？",-154.*h.tall,72)
 h.text("下次回来，可以接着上一局玩。",c-Vector2(0,30.*h.tall)*f,h.legible(36.),INK,false,0,INK,805.)
 h.button("return_title","留在首页",c+Vector2(-183,140*h.tall)*f,311,97,true)
 h.button("close_app","退出游戏",c+Vector2(183,140*h.tall)*f,311,97)


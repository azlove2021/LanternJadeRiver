extends "res://MenuPaint.gd"
## A room on the same night river. The numeric keypad is in-game: every
## Android IME can supply a dot, leading zeroes are retained for room codes.
var left=0.
var span=0.
var mid=0.
var unit=0.
var top=0.
var l
func paint():
 l=u.lan
 painting(.836)
 mid=w*.5
 span=minf(1570.,w*.925)
 left=mid-span*.5
 unit=(v-edge*2.-4.*gap)*.2
 top=edge+unit*.5
 for i in 8:
  var x=w*(.05+.92*fposmod(.61803*i,1.))
  var y=v*(.14+.70*fposmod(.38197*i+.31,1.))
  little_lantern(x,y,.45+(i%3)*.128,i*2.1)
 h.shape(at(mid,v*.5),span+42.,v-maxf(8.,edge*.95),35.,Color(DEEP,.62),Color(DEEP,.71))
 match u.panel:
  "lan_lobby":lobby()
  "lan_host":host_sheet()
  "lan_join":keyboard()
  "lan_room":room()
  "lan_wait":waiting()
  "lan_error":interrupted()
  "lan_cancel":cancel()
func y(i):
 return top+(unit+gap)*i
func fsize(sz):
 return minf(unit*.32,h.legible(sz))
func nameplate(title,corner="",action=""):
 var side=maxf(hit,span*.208)
 btn("lan_back","返回",left+side*.5,y(0),side,unit,false,true,40.,"back")
 label(title,mid,y(0),minf(87.,unit*.56),PAPER,true,span*.486)
 if corner!="":
  if action=="":label(corner,left+span-side*.5,y(0),fsize(34.),MINT,false,side)
  else:btn(action,corner,left+span-side*.5,y(0),side,unit,false,true,37.,"reset")
 for i in [-1.,1.]:
  var start=mid+i*span*.125
  var stop=mid+i*span*.36
  line(Vector2(start,y(.57)),Vector2(stop,y(.57)),Color(GOLD,.42),1.6)
  h.glint(at(start,y(.57)),7.,GOLD)
 icon(Vector2(mid,y(.56)),"near",minf(43.,unit*.276),GOLD)
func orb_pair(x,y0,r0,show_ring,connected=true):
 var pts=PackedVector2Array()
 var p=at(x,y0)
 if show_ring:
  for k in [1.,.68,.34]:
   h.circ(p,r0*k,Color("59c8ac",.055))
   h.arc(p,r0*k,0,TAU,Color(GOLD,.6),2.1)
  h.glint(p,18.,GOLD)
 for i in 2:
  var sign0=float(2*i-1)
  var tint=Color("68f3fc") if i==0 else Color("ff8560")
  var d=Vector2(sign0*r0*(.67 if show_ring else .89),-sign0*r0*.2+sin(t*1.8+i*PI)*4.)
  var q=p+d*f
  var rad=r0*(.242 if show_ring else .29)
  if i==1 and not connected:
   h.arc(q,rad,0,TAU,Color(tint,.7),3.)
   label("?",x+d.x,y0+d.y,rad,tint)
   continue
  halo(q,rad*1.56,Color(tint,.65))
  h.circ(q,rad*1.076,Color(DEEP))
  h.circ(q,rad,tint)
  h.circ(q,rad*.946,tint.darkened(.55))
  for j in 13:
   var amount=j/13.
   h.circ(q+Vector2(-rad*.14,-rad*.27)*amount*f,rad*(.92-.53*amount),tint.darkened(.47-.45*amount))
  h.circ(q-Vector2(.295,.36)*rad*f,rad*.18,PAPER)
  h.arc(q,rad*.82,.24*PI,.61*PI,Color(GOLD,.97),3.)
 if not show_ring:
  var rad=r0*.29
  for k in 3:h.glint(p+Vector2((k-1)*r0*.295,0.)*f,rad*(.18+.105*sin(t*2.+k)),GOLD)
func lobby():
 nameplate("同网争月","双人")
 var wide=w/v>1.56
 var column=mid+span*.18 if wide else mid
 var body=span*(.607 if wide else .969)
 if wide:
  orb_pair(mid-span*.30,y(2.18),minf(span*.15,unit*1.25),true)
  label("同一热点或 Wi-Fi",mid-span*.30,y(3.7),fsize(37.),GOLD,false,span*.327)
 label("房主先开系统热点，同伴连上再入房",column,y(1.10),fsize(43.),PAPER,false,body)
 label("也可连同一 Wi-Fi · 一人建房，一人加入",column,y(1.63),fsize(35.),MINT,false,body)
 var col=(body-gap)*.5
 btn("lan_host","创建房间",column-(col+gap)*.5,y(2.55),col,unit,true,false,49.,"near")
 btn("lan_join","加入房间",column+(col+gap)*.5,y(2.55),col,unit,false,false,49.,"play")
 label("四景轮流先手 · 每方两弹 · 停稳看落点",column,y(3.4),fsize(36.),GOLD,false,body)
 label("月心 3 · 内圈 2 · 外圈 1 · 不发金币",column,y(3.85),fsize(32.),PAPER,false,body)
 label("只与同伴共享房间码，切到后台会断开",column,y(4.27),fsize(30.),MINT,false,body)
func host_sheet():
 nameplate("创建房间","刷新","lan_refresh")
 var n=l.addresses.size()
 var caption="本机地址" if n<2 else "本机地址 %d / %d · 点地址切换"%( [l.addresses.find(l.addr)+1,n] )
 label(caption,mid,y(1.),fsize(37.),GOLD,false,span*.92)
 if n>1:btn("lan_next",l.addr+"  >",mid,y(1.82),span*.79,unit,false,false,63.)
 else:label("未找到内网 IP" if l.addr=="" else l.addr,mid,y(1.82),minf(89.,unit*.57),PAPER,false,span*.90)
 label("热点地址不明？看同伴 Wi-Fi 详情的「网关」",mid,y(2.63),fsize(34.),MINT,false,span*.98)
 label(l.note if l.note!="" else "连路由器时，请用房主手机自己的 Wi-Fi IP",mid,y(3.14),fsize(32.),GOLD if l.note!="" else PAPER,false,span*.96)
 var col=(span*.913-gap)*.5
 btn("lan_addr","手填本机 IP",mid-(col+gap)*.5,y(4.),col,unit,false,false,43.)
 btn("lan_open","开房等候",mid+(col+gap)*.5,y(4.),col,unit,true,false,45.,"near")
func keyboard():
 var is_code=l.mode=="code"
 var entry=l.code if is_code else l.addr
 var title="房间码 · "+l.addr if is_code else ("本机 IP · 房主" if l.mode=="bind" else "房主 IP · 加入")
 var sub=l.note if l.note!="" else title
 var clear=maxf(hit,span*.165)
 var middle=mid-(clear+gap)*.5
 var field=span-clear-gap
 label(sub,middle,top-unit*.246,minf(fsize(32.),unit*.251),GOLD if l.note!="" else MINT,false,field*.97)
 var digits=entry
 if is_code:
  digits+="—".repeat(6-entry.length())
  digits=digits.substr(0,3)+"  "+digits.substr(3)
 elif digits=="":digits="输入四组数字和点号"
 label(digits,middle,top+unit*.144,unit*.40 if entry!="" or is_code else unit*.295,PAPER,false,field*.945)
 btn("num_clear","清空",left+span-clear*.5,y(0),clear,unit,false,true,41.,"reset")
 var col=(span-3.*gap)*.25
 var keys=["1","2","3","del","4","5","6","dot","7","8","9","0"]
 for i in 12:
  var x=left+col*.5+float(i%4)*(col+gap)
  var y0=y(1.+floorf(i/4.))
  var k=keys[i]
  if k=="dot" and is_code:
   label("%d / 6"%entry.length(),x,y0,fsize(37.),MINT,false,col*.9)
   continue
  var words="退格" if k=="del" else ("." if k=="dot" else k)
  btn("num_"+k,words,x,y0,col,unit,false,false,41. if k=="del" else 65.)
 var size=(span-gap)*.5
 btn("lan_back","修改地址" if is_code else "返回",mid-(size+gap)*.5,y(4.),size,unit,false,false,42.,"back")
 var action="连接房间" if is_code else ("用这个 IP" if l.mode=="bind" else "下一步 · 房间码")
 btn("lan_connect" if is_code else "lan_code",action,mid+(size+gap)*.5,y(4.),size,unit,true,false,42.,"next")
func room():
 nameplate("双人就位" if l.paired else "等候同伴","房主" if l.hosting else "加入方")
 if not l.paired:
  label("让同伴依次填写下方地址和房间码",mid,y(1.06),fsize(37.),PAPER,false,span*.95)
  label(l.addr,mid,y(1.76),minf(92.,unit*.55),MINT,false,span*.89)
  label("房间码",mid,y(2.35),fsize(37.),GOLD)
  label(l.code.substr(0,3)+"  "+l.code.substr(3),mid,y(2.99),minf(107.,unit*.67),PAPER,false,span*.85)
  var info="等同伴连入，再一起点准备" if l.note=="" else l.note
  label(info,mid,y(3.73),fsize(36.),GOLD,false,span*.96)
  label("同伴连不上？返回后换一个热点地址",mid,y(4.2),fsize(32.),MINT,false,span*.96)
  return
 var is_blue=l.hosting
 label("蓝珠先手 · 每景交替 · 同分比月心",mid,y(1.),fsize(36.),PAPER,false,span*.95)
 orb_pair(mid,y(1.95),minf(unit*1.05,span*.168),false)
 for i in 2:
  var mine=(i==0)==is_blue
  var ready=l.own_ready if mine else l.remote_ready
  var name=("我" if mine else "同伴")+(" · 蓝珠" if i==0 else " · 红珠")
  var x=mid+(i*2-1)*span*.283
  label(name,x,y(2.69),fsize(42.),MINT if i==0 else Color("ffb590"),false,span*.396)
  label("已准备" if ready else "准备中",x,y(3.15),fsize(34.),GOLD if ready else PAPER,false,span*.40)
 if not l.own_ready:btn("lan_ready","我准备好了",mid,y(4.),span*.622,unit,true,false,47.,"near")
 else:label("等同伴准备，自动开局",mid,y(4.),fsize(43.),GOLD,false,span*.92)
func waiting():
 nameplate("正在连接","加入方")
 orb_pair(mid,y(1.8),unit*1.2,false,false)
 label(l.addr,mid,y(2.78),minf(80.,unit*.516),PAPER,false,span*.92)
 label("请保持在同一热点或 Wi-Fi",mid,y(3.48),fsize(36.),MINT,false,span*.97)
 label("点返回可取消",mid,y(4.),fsize(32.),GOLD,false,span*.92)
func interrupted():
 nameplate("联机中断","不计成绩")
 label(l.notice,mid,y(1.34),fsize(48.),GOLD,false,span*.91)
 label("请检查热点、房主地址和六位房间码",mid,y(2.09),fsize(38.),PAPER,false,span*.97)
 label("若网络隔离了设备，请换普通 Wi-Fi",mid,y(2.67),fsize(35.),PAPER,false,span*.97)
 label("不续上个房间 · 闯关进度不受影响",mid,y(3.18),fsize(31.),MINT,false,span*.97)
 var col=(span*.92-gap)*.5
 btn("lan_home","回首页",mid-(col+gap)*.5,y(4.),col,unit,false,false,40.)
 btn("lan_retry","重新建房" if l.hosting else "重新加入",mid+(col+gap)*.5,y(4.),col,unit,true,false,42.)
func cancel():
 label("离开房间？",mid,y(.85),minf(86.,unit*.52),PAPER,true,span*.76)
 label("离开后双方都将断开",mid,y(1.95),fsize(42.),GOLD,false,span*.93)
 label("本次对战不计成绩，不会改变闯关进度",mid,y(2.57),fsize(33.),MINT,false,span*.97)
 var col=(span*.873-gap)*.5
 btn("lan_exit","退出房间",mid-(col+gap)*.5,y(3.7),col,unit,false,false,45.)
 btn("lan_back","留在房间",mid+(col+gap)*.5,y(3.7),col,unit,true,false,45.)


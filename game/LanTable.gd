extends RefCounted
## Single table, two seats. Every frame is validated against phase, scene epoch,
## and turn. The host owns launches, rolling results, scoring and round changes.
## No settings, saves, names, contacts, identifiers or discovered rooms go out.
const Wire=preload("res://LanWire.gd")
const P=preload("res://RiverPhysics.gd")
const net_errors=["版本不同，请用相同游戏包","房间码不对，请核对六位数字","未能识别加入请求"]
var h
var wire=Wire.new()
var phase="off"
var hosting=false
var addr=""
var code=""
var addresses=[]
var mode="ip"
var note=""
var notice=""
var wrong=0
var own_ready=false
var remote_ready=false
var paired=false
var epoch=0
var barrier=false
var incoming_rest=[]
var sent_hello=false
var return_screen="lan_lobby"
var join_addr=""
func _init(game):h=game
func route(p):
 h.reset_input()
 h.panel=p
 h.hud.hitmap.clear()
 h.hud.queue_redraw()
func open():
 if h.panel!="home" or h.duel!=null or not h.trial.is_empty():return
 h.nav.push("lan_lobby")
 mode="ip"
 note=""
 notice=""
 addr=""
 join_addr=""
 code=""
func reset_session():
 wire.shutdown()
 wrong=0
 paired=false
 own_ready=false
 remote_ready=false
 epoch=0
 barrier=false
 incoming_rest=[]
 phase="off"
 sent_hello=false
 code=""
func stop_user(dest="home"):
 if paired:wire.send(["BYE"])
 reset_session()
 if h.duel!=null and h.duel.network:h.leave_duel()
 if dest=="home":h.nav.title()
 else:route(dest)
func error(message):
 # Do not allow an unsolicited peer to switch the story, write a profile, or
 # keep a room listening after the host dismisses a disconnect.
 reset_session()
 if h.duel!=null and h.duel.network:h.leave_duel()
 notice=message
 route("lan_error")
func at_menu():
 return h.panel.begins_with("lan_")
func background():
 if phase!="off":error("游戏已转到后台，本次联机结束")
func refresh():
 var old=addr
 addresses=Wire.addresses()
 addr=old if old in addresses else ("" if addresses.is_empty() else addresses[0])
 note="" if addr!="" else "没有读到热点地址，可手填本机 IP"
func pick_host():
 hosting=true
 addr=""
 refresh()
 route("lan_host")
func keypad(field):
 mode=field
 note=""
 route("lan_join")
func choose_guest():
 hosting=false
 addr=join_addr
 code=""
 keypad("ip")
func roll_code():
 # Short, random room check, not a credential or transport encryption.
 var bytes=Crypto.new().generate_random_bytes(4)
 if bytes.size()!=4:return false
 code="%06d"%[bytes.decode_u32(0)%1000000]
 return true
func open_room():
 if phase!="off" or not hosting or h.panel!="lan_host":return
 if not Wire.ipv4(addr):
  note="请先选择或手填本机的局域网 IP"
  return
 reset_session()
 if not roll_code() or not wire.listen(addr):
  note="地址不属于本机或端口被占，请换一个"
  return
 phase="listen"
 note=""
 route("lan_room")
func connect_room():
 if phase!="off" or hosting or h.panel!="lan_join":return
 if not Wire.ipv4(addr):
  mode="ip"
  note="请输入房主显示的内网 IPv4 地址"
  return
 if code.length()!=6 or not Wire.digits(code,6):
  note="需要六位房间码"
  return
 join_addr=addr
 if not wire.join(addr):
  error("无法连接，请核对热点及地址")
  return
 sent_hello=false
 phase="connecting"
 note=""
 route("lan_wait")
func enter_key(k):
 note=""
 var c=code if mode=="code" else addr
 var cap=6 if mode=="code" else 15
 if k=="del":c=c.left(maxi(0,c.length()-1))
 elif k=="clear":c=""
 elif c.length()<cap:
  if k=="dot":
   if mode!="code" and c!="" and not c.ends_with(".") and c.count(".")<3:c+="."
  elif Wire.digits(k,1):c+=k
 if mode=="code":code=c
 else:addr=c
 h.hud.queue_redraw()
func room_back():
 if paired:
  return_screen=h.panel
  route("lan_cancel")
 else:stop_user("lan_host" if hosting else "lan_lobby")
func back():
 if not at_menu():return false
 match h.panel:
  "lan_lobby":stop_user()
  "lan_host","lan_error":stop_user("lan_lobby")
  "lan_join":
   if mode=="code":keypad("ip")
   elif mode=="bind":
    addr=addresses[0] if not addresses.is_empty() else ""
    note=""
    route("lan_host")
   else:
    join_addr=addr
    route("lan_lobby")
  "lan_room","lan_wait":room_back()
  "lan_cancel":route(return_screen)
 return true
func click(k):
 if not at_menu():return false
 match h.panel:
  "lan_lobby":
   if k=="lan_host":pick_host()
   elif k=="lan_join":choose_guest()
   elif k=="lan_back":back()
  "lan_host":
   if k=="lan_open":open_room()
   elif k=="lan_addr":keypad("bind")
   elif k=="lan_refresh":refresh()
   elif k=="lan_next" and not addresses.is_empty():
    addr=addresses[(addresses.find(addr)+1)%addresses.size()]
    note=""
   elif k=="lan_back":back()
  "lan_join":
   if k.begins_with("num_"):enter_key(k.substr(4))
   elif k=="lan_back":back()
   elif k=="lan_connect" and mode=="code":connect_room()
   elif k=="lan_code" and mode!="code":
    if not Wire.ipv4(addr):
     note="内部地址应为四组数字，用小数点隔开"
    elif mode=="bind":
     if not addr in addresses:addresses.insert(0,addr)
     note=""
     route("lan_host")
    else:
     join_addr=addr
     keypad("code")
  "lan_room":
   if k=="lan_ready":ready()
   elif k=="lan_back":back()
  "lan_wait":
   if k=="lan_back":back()
  "lan_error":
   if k=="lan_back":back()
   elif k=="lan_home":stop_user()
   elif k=="lan_retry":
    if hosting:pick_host()
    else:choose_guest()
  "lan_cancel":
   if k=="lan_back":back()
   elif k=="lan_exit":stop_user()
 return true
func reject(reason):
 wire.send(["NO",reason])
 wrong+=1
 note="有同伴版本不同" if reason==0 else "有人输错房间码，仍可重新加入"
 if wrong>=5:
  wrong=0
  if not roll_code():error("无法更新房间码");return
  note="尝试过多，房间码已换新"
 phase="reject"
 wire.skip_until=Time.get_ticks_msec()+650
func poll():
 if phase=="off":return
 if phase=="listen":
  if wire.accept():phase="hello"
  else:return
 if phase=="reject":
  wire.flush()
  if Time.get_ticks_msec()>=wire.skip_until:
   wire.drop()
   phase="listen"
  return
 var lines=wire.read_lines(paired)
 if not wire.fault.is_empty():
  if phase=="hello":
   wire.drop()
   phase="listen"
   return
  error(wire.fault)
  return
 if phase=="connecting" and wire.live and not sent_hello:
  sent_hello=true
  wire.send(["HELLO",code])
 for parts in lines:
  if phase=="off" or phase=="reject":break
  if phase=="hello":
   if parts[0]!=Wire.VERSION:reject(0)
   elif parts.size()!=3 or parts[1]!="HELLO":reject(2)
   elif parts[2]!=code:reject(1)
   else:
    paired=true
    phase="room"
    wire.close_listener()
    note=""
    wire.send(["WELCOME"])
   continue
  if parts[0]!=Wire.VERSION:
   error(net_errors[0])
   break
  if phase=="connecting":
   if parts.size()==3 and parts[1]=="NO" and parts[2] in ["0","1","2"]:
    error(net_errors[int(parts[2])])
   elif parts.size()==2 and parts[1]=="WELCOME" and sent_hello:
    paired=true
    phase="room"
    route("lan_room")
   else:error("对方没有返回可用的房间")
   continue
  if not message(parts):
   error("双方球局未同步，请重新建房")
   break
func message(parts):
 if parts.size()<2 or not paired:return false
 var op=parts[1]
 if op=="PING":return parts.size()==2
 if op=="BYE" and parts.size()==2:
  error("对方已离开房间")
  return true
 var n=[]
 for i in range(2,parts.size()):
  var raw=parts[i]
  if not Wire.digits(raw) or (raw.length()>1 and raw[0]=="0") or int(raw)>4294967295:return false
  n.append(int(raw))
 var d=h.duel
 if op=="READY":
  if n.size()!=1 or n[0]!=epoch or remote_ready:return false
  if phase!="room" and (d==null or d.stage not in ["score","reveal"]):return false
  remote_ready=true
  progress()
  return true
 if op=="START":
  if hosting or not own_ready or not remote_ready or n.size()!=3 or n[0]!=epoch+1:return false
  if not next_scene(n[0],n[1],n[2]):return false
  wire.send(["ACK",epoch,0])
  return true
 if d==null or phase!="match" or n.size()<2 or n[0]!=epoch:return false
 var g=h.g
 if op=="ACK" or op=="GO":
  if n.size()!=2 or n[1]!=g.turn or not barrier or g.in_motion:return false
  if (op=="ACK")!=hosting or d.stage not in ["sync","reveal"]:return false
  if hosting:wire.send(["GO",epoch,g.turn])
  barrier=false
  d.unlock()
  if d.can_shoot():h.burst_audio("clear",1.18,-10.)
  return true
 if op=="ASK" or op=="FIRE":
  if n.size()!=5 or n[1]!=g.turn or n[2]!=d.shooter or g.in_motion or barrier:return false
  var stroke=Vector2(Wire.decimal(n[3]),Wire.decimal(n[4]))
  if not valid_pull(stroke):return false
  if op=="ASK":
   if not hosting or d.shooter!=1 or d.stage!="wait":return false
   return authorise(stroke)
  if hosting or d.stage!=("pending" if d.shooter==1 else "wait"):return false
  return place_shot(stroke)
 if op=="REST":
  if hosting or n.size()!=12 or n[1]!=g.turn or n[2]!=d.round_no or not incoming_rest.is_empty():return false
  if d.stage not in ["rolling","hold"] or barrier:return false
  for i in 2:
   var q=Vector2(Wire.decimal(n[3+i*2]),Wire.decimal(n[4+i*2]))
   if not q.is_finite() or absf(q.x)>P.HALF.x-P.R+.005 or absf(q.y)>P.HALF.y-P.R+.005:return false
  incoming_rest=n
  if not g.in_motion:return restore_rest()
  return true
 return false
func ready():
 if not paired or own_ready or barrier:return
 if phase!="room" and (phase!="match" or h.duel==null or h.duel.stage!="score"):return
 own_ready=true
 wire.send(["READY",epoch])
 progress()
func progress():
 if not hosting or not (own_ready and remote_ready):return
 var which=0
 var starter=0
 if h.duel!=null:
  which=(h.duel.round_no+1)%4
  starter=h.duel.first if which!=0 else 1-h.duel.first
 if not next_scene(epoch+1,which,starter):
  error("双方没有准备好")
  return
 wire.send(["START",epoch,which,starter])
func next_scene(serial,which,starter):
 if serial!=epoch+1 or not (paired and own_ready and remote_ready):return false
 if which<0 or which>=4 or starter not in [0,1]:return false
 var d=h.duel
 if d==null:
  if which!=0 or starter!=0 or phase!="room":return false
 elif d.stage!="score" or which!=(d.round_no+1)%4 or starter!=(d.first if which>0 else 1-d.first):return false
 phase="match"
 own_ready=false
 remote_ready=false
 barrier=true
 epoch=serial
 incoming_rest=[]
 if which==0:h.begin_duel(starter,false,0 if hosting else 1)
 else:
  if not d.advance():return false
  h.duel_board()
 return true
static func valid_pull(v):
 return v.is_finite() and v.length()>P.DEAD and v.length()<=P.LIMIT+.0001
func submit(stroke):
 if phase!="match" or barrier or not paired or not h.duel.can_shoot() or h.panel!="play" or not valid_pull(stroke):return
 if hosting:
  if not authorise(stroke):error("未能同步这一弹")
 else:
  h.duel.stage="pending"
  wire.send(["ASK",epoch,h.g.turn,1,Wire.number(stroke.x),Wire.number(stroke.y)])
func authorise(stroke):
 if not hosting or barrier or not valid_pull(stroke) or not paired:return false
 var side=h.duel.shooter
 if not wire.send(["FIRE",epoch,h.g.turn,side,Wire.number(stroke.x),Wire.number(stroke.y)]):return false
 return place_shot(stroke)
func place_shot(stroke):
 # A pending touch on the watching side is invalidated before changing state.
 h.reset_input()
 var before=h.g.turn
 h.start_shot(stroke,h.duel.shooter==1,true)
 return h.g.turn==before+1 and h.g.in_motion
func ended_shot():
 var d=h.duel
 if hosting:
  d.settle()
  var q=h.g.p
  barrier=true
  wire.send(["REST",epoch,h.g.turn,d.round_no,Wire.number(q[0].x),Wire.number(q[0].y),Wire.number(q[1].x),Wire.number(q[1].y),d.shooter,d.sums[0],d.sums[1],d.hearts[0],d.hearts[1]])
  h.duel_feedback()
 else:
  d.stage="hold"
  if not incoming_rest.is_empty() and not restore_rest():error("球位无法核对，请重新建房")
func restore_rest():
 var n=incoming_rest
 var g=h.g
 var d=h.duel
 if n.size()!=12 or g.in_motion or d.stage!="hold":return false
 var positions=[]
 for i in 2:positions.append(Vector2(Wire.decimal(n[3+i*2]),Wire.decimal(n[4+i*2])))
 if positions[0].distance_to(positions[1])<P.R*2.-.01:return false
 for i in 2:
  g.p[i]=positions[i]
  g.prev[i]=g.p[i]
  g.vel[i]=Vector2.ZERO
 d.stage="rolling"
 d.settle()
 if n.slice(7)!=[d.shooter,d.sums[0],d.sums[1],d.hearts[0],d.hearts[1]]:return false
 incoming_rest=[]
 barrier=true
 h.duel_feedback()
 wire.send(["ACK",epoch,g.turn])
 return true


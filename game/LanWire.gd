extends RefCounted
## Optional peer-to-peer transport. Never listen on all interfaces and never
## resolve hostnames. The sender supplies no paths, object types or RPC names.
const PORT=40532
const VERSION="JR230A"
const FRAME=212
const QUEUE=2048
const PULSE_MSEC=3000
const JOIN_MSEC=20000
const TIMEOUT_MSEC=65000
const CONTROL_LIMIT=12
# A slow device can be busy compiling a new 3D shader for several heartbeats.
# Absorb a whole timeout window (22 pulses) plus headroom. Control messages
# still have a separate tight cap; neither byte limit is relaxed.
const PING_LIMIT=30
var server=null
var peer=null
var outgoing=PackedByteArray()
var incoming=PackedByteArray()
var fault=""
var opened=0
var last_rx=0
var last_tx=0
var live=false
var skip_until=0
static func test_loop():
 return OS.has_feature("editor") and not OS.has_feature("android") and OS.get_environment("JADERIVER_TEST_PROFILE")=="isolated"
static func digits(s,limit=10):
 if s.is_empty() or s.length()>limit:return false
 for i in s.length():
  var c=s.unicode_at(i)
  if c<48 or c>57:return false
 return true
static func ipv4(s:String):
 if s.length()>15 or s.length()<7:return false
 if s=="127.0.0.1":return test_loop()
 var slots=s.split(".",true,4)
 if slots.size()!=4:return false
 for x in slots:
  if not digits(x,3) or (x.length()>1 and x[0]=="0") or int(x)>255:return false
 var a=int(slots[0])
 var b=int(slots[1])
 return int(slots[3])<255 and (a==10 or a==192 and b==168 or a==172 and b>=16 and b<=31)
static func addresses():
 # Android may suppress interfaces or omit the tethering adapter. Manual
 # host input still goes through a single-interface bind (cannot bind a peer).
 var seen=[]
 var fallback=[]
 for iface in IP.get_local_interfaces():
  var name=str(iface.get("name","")).to_lower()
  var wifi=name.begins_with("ap") or name.contains("wlan") or name.contains("softap") or name.contains("wifi")
  for raw in iface.get("addresses",[]):
   var s=str(raw)
   if not ipv4(s) or s=="127.0.0.1" or seen.has(s) or fallback.has(s):continue
   if wifi:seen.append(s)
   else:fallback.append(s)
 seen.append_array(fallback)
 return seen
static func number(v):
 var bytes=PackedByteArray()
 bytes.resize(4)
 bytes.encode_float(0,v)
 return bytes.decode_u32(0)
static func decimal(bits):
 if bits<0 or bits>4294967295:return NAN
 var bytes=PackedByteArray()
 bytes.resize(4)
 bytes.encode_u32(0,bits)
 return bytes.decode_float(0)
func listen(addr):
 if not ipv4(addr):return false
 shutdown()
 server=TCPServer.new()
 if server.listen(PORT,addr)!=OK:
  server=null
  return false
 return true
func init_peer(sock):
 peer=sock
 opened=Time.get_ticks_msec()
 last_rx=opened
 last_tx=opened
 live=false
 fault=""
 outgoing.clear()
 incoming.clear()
func join(addr):
 if not ipv4(addr):return false
 shutdown()
 init_peer(StreamPeerTCP.new())
 if peer.connect_to_host(addr,PORT)!=OK:
  drop()
  return false
 return true
func close_listener():
 if server!=null:
  server.stop()
  server=null
func drop():
 if peer!=null:peer.disconnect_from_host()
 peer=null
 outgoing.clear()
 incoming.clear()
 fault=""
 live=false
func shutdown():
 drop()
 close_listener()
 skip_until=0
func accept():
 if server==null or peer!=null or Time.get_ticks_msec()<skip_until or not server.is_connection_available():return false
 var sock=server.take_connection()
 if sock==null:return false
 if not ipv4(sock.get_connected_host()):
  sock.disconnect_from_host()
  return false
 init_peer(sock)
 return true
func send(parts):
 if peer==null or not fault.is_empty():return false
 var data=VERSION
 for part in parts:data+="|"+str(part)
 if data.length()>FRAME or outgoing.size()+data.length()+1>QUEUE:
  fault="联机消息超出限制"
  return false
 outgoing.append_array((data+"\n").to_ascii_buffer())
 flush()
 return fault.is_empty()
func flush():
 if peer==null or outgoing.is_empty() or not live:return
 var sent=peer.put_partial_data(outgoing)
 if sent[0]==OK and sent[1]>0:
  outgoing=outgoing.slice(sent[1])
  last_tx=Time.get_ticks_msec()
 elif sent[0]!=OK and sent[0]!=ERR_BUSY:fault="无法发送，请检查热点"
func read_lines(paired):
 var lines=[]
 var pulses=0
 if peer==null:return lines
 var now=Time.get_ticks_msec()
 var error=peer.poll()
 var status=peer.get_status()
 if not paired and now-opened>JOIN_MSEC:
  fault="连接超时，请核对热点和地址"
  return lines
 if status==StreamPeerTCP.STATUS_CONNECTING:return lines
 if error!=OK or status!=StreamPeerTCP.STATUS_CONNECTED:
  fault="与对方断开了" if paired else "未连上房主，请核对地址"
  return lines
 if not live:
  peer.set_no_delay(true)
  live=true
 flush()
 var waiting=peer.get_available_bytes()
 if waiting>QUEUE:
  fault="联机消息超出限制"
  return lines
 if waiting>0:
  var packet=peer.get_partial_data(waiting)
  if packet[0]!=OK and packet[0]!=ERR_BUSY:
   fault="网络中断了"
   return lines
  for byte in packet[1]:
   if byte==10:
    if incoming.is_empty():
     fault="房间数据格式不符"
     return []
    var line=incoming.get_string_from_ascii()
    incoming.clear()
    if paired and line==VERSION+"|PING":
     pulses+=1
     if pulses>PING_LIMIT:
      fault="网络堆积过久，请重新加入"
      return []
     continue
    if lines.size()>=CONTROL_LIMIT:
     fault="一次收到过多操作，请重新加入"
     return []
    lines.append(line.split("|",true,18))
   elif byte<33 or byte>126 or incoming.size()>=FRAME:
    fault="房间数据格式不符"
    return []
   else:incoming.append(byte)
 if not lines.is_empty() or pulses>0:last_rx=now
 if paired:
  if now-last_rx>TIMEOUT_MSEC:fault="对方很久没有响应"
  elif now-last_tx>=PULSE_MSEC:send(["PING"])
 return lines


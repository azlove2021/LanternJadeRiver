extends SceneTree
## Self-contained lower-level framing tests. Only two in-process loopback sockets,
## isolated editor profile; no connection to networks or external services.
const Wire=preload("res://LanWire.gd")
const PING=Wire.VERSION+"|PING\n"
const GO=Wire.VERSION+"|GO|1|0\n"
var tests=0
var bad=0
func _initialize():call_deferred("run")
func ck(ok,reason):
 tests+=1
 if not ok:bad+=1;printerr("FAIL ",reason)
func examine(name,tokens,amount,reason="",paired=true,partial=false):
 var a=Wire.new()
 var b=Wire.new()
 if not a.listen("127.0.0.1") or not b.join("127.0.0.1"):
  ck(false,"bind only loopback")
  return
 for i in 100:
  a.accept()
  a.read_lines(false)
  b.read_lines(false)
  if a.live and b.live:break
  await process_frame
 if not a.live or not b.live:
  ck(false,"local link")
  return
 var head=1
 if partial:
  b.peer.put_data(tokens.left(head).to_ascii_buffer())
  for i in 10:
   await process_frame
   if a.peer.get_available_bytes()>0:break
  ck(a.read_lines(paired).is_empty() and a.incoming.size()==head,"partial retained")
 else:head=0
 var bytes=tokens.substr(head).to_ascii_buffer()
 ck(b.peer.put_data(bytes)==OK,"test sender")
 for i in 100:
  if a.peer.get_available_bytes()>=bytes.size():break
  await process_frame
 ck(a.peer.get_available_bytes()==bytes.size(),"one read "+name)
 var lines=a.read_lines(paired)
 var good=lines.size()==amount and a.fault==reason
 ck(good,name+" lines "+str(lines.size())+" diagnosis "+a.fault)
 print("CASE ",name," bytes=",bytes.size()," actions=",lines.size()," fault=",a.fault," ok=",good)
 b.shutdown()
 a.shutdown()
func run():
 if not Wire.test_loop() or not preload("res://checks/Fresh.gd").ready():quit(3);return
 ck(Wire.FRAME==212 and Wire.QUEUE==2048 and Wire.CONTROL_LIMIT==12,"same frame, byte and action limits")
 ck(Wire.PING_LIMIT>ceili(float(Wire.TIMEOUT_MSEC)/Wire.PULSE_MSEC) and Wire.TIMEOUT_MSEC==65000,"heartbeat budget")
 await examine("slow start 43s",GO+PING.repeat(14)+GO.repeat(2),3)
 await examine("whole timeout",PING.repeat(22)+GO.repeat(3),3)
 await examine("split stream",PING.repeat(23)+GO,1,"",true,true)
 await examine("max heartbeats",PING.repeat(30),0)
 await examine("excess heartbeats",PING.repeat(31),0,"网络堆积过久，请重新加入")
 await examine("12 controls",GO.repeat(12)+PING.repeat(23),12)
 await examine("13 controls",PING.repeat(23)+GO.repeat(13),0,"一次收到过多操作，请重新加入")
 await examine("do not absorb unpaired pings",PING.repeat(13),0,"一次收到过多操作，请重新加入",false)
 await examine("do not absorb malformed pings",(Wire.VERSION+"|PING|1\n").repeat(13),0,"一次收到过多操作，请重新加入")
 await examine("other version",("JR229A|PING\n").repeat(13),0,"一次收到过多操作，请重新加入")
 await examine("single frame limit","7".repeat(212)+"\n",1)
 await examine("oversize frame","7".repeat(213)+"\n",0,"房间数据格式不符")
 await examine("oversize queue","7".repeat(2049),0,"联机消息超出限制")
 await examine("invalid character",Wire.VERSION+"|\t\n",0,"房间数据格式不符")
 print("LAN_BOUNDS tests=",tests," failures=",bad)
 quit(int(bad>0))


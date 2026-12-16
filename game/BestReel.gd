extends RefCounted
## A private highlight is a bounded list of two float32 values per shot.
## Never deserialize nodes, script objects, arbitrary resources or contact data.
const Store=preload("res://LocalTrail.gd")
const P=preload("res://RiverPhysics.gd")
const MAGIC=0x4a52464c
const MAX_STROKES=256
var level=0
var game
var shots=[]
var frames=[]
var playing=true
var done=false
var invalid=false
var current=0
var elapsed=0.
var hold=.81
var carry=0.
var pulses=[]
var preview_time=0.
static func path(index):
 return "user://pearl-%02d.bin"%index
static func digest(data):
 var h=HashingContext.new()
 h.start(HashingContext.HASH_SHA256)
 h.update(data)
 return h.finish()
static func save(index,rules,sequence):
 var n=sequence.size()
 if n==0 or n>MAX_STROKES:return false
 var b=PackedByteArray()
 b.resize(12+8*n)
 b.encode_u32(0,MAGIC)
 b.encode_u32(4,rules)
 b.encode_u16(8,index)
 b.encode_u16(10,n)
 for i in n:
  b.encode_float(12+i*8,sequence[i].x)
  b.encode_float(16+i*8,sequence[i].y)
 b.append_array(digest(b))
 return Store.write_blob(path(index),b)
static func read(index,rules,score):
 if score<1 or score>MAX_STROKES or not FileAccess.file_exists(path(index)):return []
 var f=FileAccess.open(path(index),FileAccess.READ)
 if f==null or f.get_length()!=44+score*8:return []
 var payload=f.get_buffer(f.get_length()-32)
 var checksum=f.get_buffer(32)
 f.close()
 if payload.size()!=12+score*8 or digest(payload)!=checksum:return []
 if payload.decode_u32(0)!=MAGIC or payload.decode_u32(4)!=rules:return []
 if payload.decode_u16(8)!=index or payload.decode_u16(10)!=score:return []
 var commands=[]
 for i in score:
  var pull=Vector2(payload.decode_float(12+8*i),payload.decode_float(16+8*i))
  if not pull.is_finite() or pull.length()<=P.DEAD or pull.length()>P.LIMIT+.001:return []
  commands.append(pull)
 return commands
func _init(board,film):
 level=board.id
 game=P.new(board)
 shots=film.duplicate()
 frames.append(game.snapshot())
func go(i):
 if invalid or i<0 or i>=shots.size() or i>=frames.size():return
 current=i
 game.restore(frames[i])
 done=false
 elapsed=0.
 carry=0.
 hold=.81
 pulses.clear()
func toggle():
 if invalid:return
 if done:
  go(0)
  playing=true
 else:playing=not playing
func remember():
 if game.won!=(current+1==shots.size()):
  invalid=true
  done=true
  playing=false
  return
 if frames.size()==current+1:frames.append(game.snapshot())
 if game.won:
  done=true
  playing=false
 else:hold=.70
func step(direction):
 # At most one bounded stroke is fast-forwarded per tap. No long, synchronous
 # whole-game search; pause before the next stroke so the angle can be studied.
 var target=current+direction
 if invalid or target<0 or target>=shots.size():return
 if target>=frames.size():
  if not game.in_motion and not game.launch(shots[current]):return
  while game.in_motion:game.tick()
  remember()
 if not invalid:
  playing=false
  go(target)
func waiting_to_launch():
 return not done and not game.in_motion and game.turn==current
func advance(dt):
 pulses.clear()
 if not playing or done:return
 dt=minf(dt,.083)
 elapsed+=dt
 if not game.in_motion:
  hold-=dt
  if hold>0.:return
  if waiting_to_launch():
   if not game.launch(shots[current]):
    invalid=true
    done=true
    playing=false
    return
   pulses.append(["launch"])
  else:
   go(current+1)
   return
 carry+=dt*.82
 while game.in_motion and carry>=P.STEP:
  carry-=P.STEP
  game.tick()
  pulses.append_array(game.pulses)
 if not game.in_motion:remember()

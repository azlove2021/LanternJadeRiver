extends SceneTree
## Pure in-memory checks for legacy and current record shape. There is no file
## access to user:// and no invocation of LocalTrail.save(). The profiles here
## are constructed fixtures, not observations from a player's installation.
const Book=preload("res://LocalTrail.gd")
const Shop=preload("res://Shop.gd")
const T=preload("res://TrailLevels.gd")
const P=preload("res://RiverPhysics.gd")
var boards=[P.FIRST]+T.levels()+T.challenges()
var checks=0
var rejected=0
var failures=0
var data=[]
func ck(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<=15:printerr("FAIL ",label)
 return ok
func reject(c,label):
 if ck(not Book.valid(c),label):rejected+=1
func fixture(n,market):
 var conf=ConfigFile.new()
 for row in data:
  if int(row.id)>=n:break
  conf.set_value("result",str(int(row.id)),int(row.best_witness))
  conf.set_value("awards",str(int(row.id)),int(row.mark_mask))
 var prefs={"left":false,"guide":true,"precise":false,"assist":true,"travel":1}
 if n>=12:
  prefs.merge({"pearl":7 if market else 0,"quiet_motion":false,"reading":true})
 for k in prefs:conf.set_value("touch",k,prefs[k])
 for key in ["vibration","on","music"]:conf.set_value("sound",key,true)
 conf.set_value("trail","resume",1)
 if n==32:
  conf.set_value("trail","size",n)
  conf.set_value("trail","begun",true)
 if market:
  var bank={"version":1,"owned":31,"tools":3,"tours":0,"wins":0}
  for k in bank:conf.set_value("market",k,bank[k])
 return conf
func copy(source):
 var c=ConfigFile.new()
 if c.parse(source.encode_to_text())!=OK:failures+=1
 return c
func variants(n,market):
 var first=rejected
 var original=fixture(n,market)
 ck(Book.valid(original),"valid "+str(n))
 var serialized=original.encode_to_text()
 ck(serialized.begins_with("[result]") and serialized.length()+80<Book.MAX_BYTES,"profile budget")
 ck(Book.valid(copy(original)),"round trip")
 var best=[]
 var award=[]
 for i in 32:
  best.append(original.get_value("result",str(i),0))
  award.append(original.get_value("awards",str(i),0))
 var income=Shop.story_income(boards,best,award)
 var marks=T.count_marks(award)
 ck(income=={8:305,12:465,32:1190}[n],"legacy income")
 ck(marks=={8:13,12:21,32:46}[n],"legacy marks")
 ck(best.count(0)==32-n and award.count(0)==32-n,"zero padding")
 if market:
  ck(income-Shop.spent(31)==(165 if n==12 else 890),"all purchased")
  for pair in [["wins",1],["tours",8],["owned",2],["tools",4],["version",0]]:
   var c=copy(original)
   c.set_value("market",pair[0],pair[1])
   reject(c,"invalid ledger "+str(pair))
 var pad=copy(original)
 pad.set_value("trail","size",32)
 if n!=32:reject(pad,"premature expansion")
 for i in 32:
  pad.set_value("result",str(i),best[i])
  pad.set_value("awards",str(i),award[i])
 pad.set_value("touch","pearl",0)
 pad.set_value("touch","quiet_motion",false)
 ck(Book.valid(pad),"explicit padded migration")
 if n==32:
  var old=copy(original)
  old.erase_section_key("trail","size")
  reject(old,"untagged 32")
 for section in ["result","awards"]:
  for j in n:
   var key=str(j)
   var lost=copy(original)
   lost.erase_section_key(section,key)
   reject(lost,"missing "+section+key)
   lost.set_value(section,str(n+2),0)
   reject(lost,"gap with replacement "+section+key)
   for val in [-1,"1",true,1.0]:
    var invalid=copy(original)
    invalid.set_value(section,key,val)
    reject(invalid,"wrong type or negative "+section+key)
  for j in range(n,34):
   var extra=copy(original)
   extra.set_value(section,str(j),0)
   reject(extra,"surplus "+section+" "+str(j))
  for bad in ["33x","-1","00"]:
   var extra=copy(original)
   extra.set_value(section,bad,0)
   reject(extra,"noncanonical key "+section+" "+bad)
 print("SCHEMA size=",n," market=",market," marks=",marks," income=",income," invalid_variants_rejected=",rejected-first)
func _initialize():
 var args=OS.get_cmdline_user_args()
 var path=args[0] if args.size() else "res://docs/ROUTE-WITNESSES-v2.3.0.json"
 var r=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not ck(r is Dictionary and r.get("chapters",[]).size()==32,"witness header"):quit(2);return
 data=r.chapters
 variants(8,false)
 variants(12,false)
 variants(12,true)
 variants(32,true)
 print("PROFILE_MATRIX checks=",checks," rejected=",rejected," failures=",failures)
 quit(int(failures>0))

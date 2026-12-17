extends SceneTree
## Engine-level economic journey. Every coin in the shop comes through a real
## normal story settlement. Use a fresh XDG_DATA_HOME; never test on user data.
const Routes=preload("res://checks/levels_and_routes.gd")
const Encore=preload("res://checks/encore_routes.gd")
var h
var n=0
var errors=0
var folder=OS.get_environment("OUT_PATH")
var layout=OS.get_environment("LAYOUT")
var dp=float(OS.get_environment("DP_SHORT"))
func _initialize():call_deferred("run")
func test(ok,name):
 n+=1
 if not ok:
  errors+=1
  if errors<30:printerr("FAIL: ",name)
func open_game():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false
 h.sound_on=false
 h.vibration=false
 h.music.stop()
 h.menu_melody.stop()
 h.hud.measure_override=dp if dp!=0 else 320.
 h.resize()
func frame(name=""):
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 for key in h.hud.hitmap:
  var bounds=h.hud.hitmap[key]
  test(h.hud.safe.encloses(bounds),"contained "+key+" "+str(bounds))
  for other in h.hud.hitmap:
   if key!=other:test(not h.hud.hitmap[other].intersects(bounds),"separated "+key+" / "+other)
 if folder!="" and name!="" and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  test(root.get_texture().get_image().save_png(folder+"/"+layout+"-"+name+".png")==OK,"saved "+name)
func hit(key):
 test(h.hud.hitmap.has(key),key+" on "+h.panel+" "+str(h.hud.hitmap.keys()))
 if not h.hud.hitmap.has(key):return
 var pt=h.hud.hitmap[key].get_center()
 h.finger(1,pt,true)
 h.finger(1,pt,false)
func roll(shot):
 h.start_shot(shot)
 for frame_index in 360:
  h._process(.05)
  if not h.g.in_motion and (not h.g.won or h.panel=="win"):break
func run():
 if not preload("res://checks/Fresh.gd").ready():
  printerr("REFUSE non-isolated data")
  quit(3)
  return
 open_game()
 var m=h.shop
 await frame()
 hit("duel")
 await frame("01-Lobby")
 hit("shop")
 await frame("02-Empty")
 test(m.balance()==0 and not h.hud.hitmap.has("shop_buy"),"no credit")
 for bad in [-1,0,1,4,10,11,101,999,5.,true,"5",{},null]:
  test(not m.buy(bad) and not m.owns(bad) and not m.equip(bad),"invalid id "+str(bad))
 h.click("shop_buy")
 h.click("shop_confirm")
 test(m.owned==0 and m.pending==-1,"unaffordable")
 await frame()
 hit("shop_info")
 await frame("03-Details")
 hit("shop_back")
 await frame()
 hit("shop_back")
 await frame()
 hit("duel_back")
 var rows=Routes.RUNS+Encore.CASES
 for row in rows:
  h.load_chapter(row[1])
  var before=m.earned()
  for shot in row[3]:roll(shot)
  test(h.g.won,row[0]+" cleared")
  test(m.last_gain==m.earned()-before,row[0]+" gain")
  if row[1]==0:
   test(m.balance()==35,"first settlement")
   await frame("04-First")
   h.load_chapter(0)
   roll(row[3][0])
   test(m.last_gain==0 and m.balance()==35,"replay no double")
 print("ROUTES ",rows.size()," earned ",m.earned()," marks ",h.Trails.count_marks(h.awards))
 test(m.earned()==465,"full story")
 h.load_chapter(0)
 await frame()
 hit("map")
 await frame()
 hit("cabinet")
 await frame("05-Cabinet")
 hit("shop")
 await frame("06-Shelf")
 for i in [5,6,7,8,9]:
  hit("shop_pick"+str(i))
  await frame("07-Preview"+str(i) if i in [7,8,9] else "")
  var before=m.balance()
  hit("shop_buy")
  await frame("08-Buy" if i==7 else "")
  test(m.pending==i and not m.owns(i) and m.balance()==before,"hold before buy")
  hit("shop_back")
  await frame()
  test(m.pending==-1 and m.balance()==before and not m.owns(i),"cancel")
  hit("shop_buy")
  await frame()
  hit("shop_confirm")
  await frame("09-Owned" if i==7 else "")
  test(m.balance()==before-m.PRICES[i-5] and m.owns(i) and not m.active(i),"purchase "+str(i))
  h.click("shop_confirm")
  h.click("shop_buy")
  test(m.pending==-1 and m.balance()==before-m.PRICES[i-5],"duplicate buy "+str(i))
  await frame()
  hit("shop_equip")
  test(m.active(i),"equip "+str(i))
  await frame("10-Equipped" if i==9 else "")
  if i>=8:
   hit("shop_equip")
   test(not m.active(i),"disable "+str(i))
   await frame()
   hit("shop_equip")
   test(m.active(i),"enable "+str(i))
   await frame()
 test(m.balance()==165 and m.owned==31 and m.tools==3 and h.equipped==7,"full collection")
 hit("shop_back")
 await frame("11-Wearing")
 h.queue_free()
 for _i in 5:await process_frame
 open_game()
 m=h.shop
 test(m.balance()==165 and m.owned==31 and m.tools==3 and h.equipped==7,"reboot")
 h.load_chapter(0)
 await frame("12-Board")
 roll(Vector2(.216,.806))
 h.click("undo")
 h.click("reaim")
 test(m.old_line().size()>=2,"trace")
 h.draft=Vector2(.025,.834)
 h.prediction=h.Lens.preview(h.g,h.draft)
 test(not m.star().is_empty(),"range")
 var before=h.g.snapshot()
 await frame("13-Aids")
 test(before==h.g.snapshot(),"no motion from aids")
 h.guide=false
 test(m.old_line().is_empty() and m.star().is_empty(),"guide off")
 h.guide=true
 h.reset_input()
 h.duel_menu()
 h.click("duel_play")
 h.draft=Vector2(.09,.81)
 h.prediction=h.Lens.preview(h.g,h.draft)
 test(not m.allow_tools() and m.old_line().is_empty() and m.star().is_empty(),"AI ban")
 await frame("14-Versus")
 h.leave_duel()
 h.load_chapter(0)
 h.start_trial(0)
 var profile=FileAccess.get_file_as_bytes("user://lantern.cfg")
 roll(Vector2(0.,1.18))
 h.click("map")
 h.click("cabinet")
 h.click("shop")
 test(h.panel=="cabinet" and m.balance()==165 and m.last_gain==0,"no trial shop")
 h.end_trial()
 test(FileAccess.get_file_as_bytes("user://lantern.cfg")==profile,"trial profile exact")
 h.queue_free()
 for _i in 3:await process_frame
 print("MARKET layout=",layout," dp=",dp," checks=",n," failures=",errors)
 quit(1 if errors else 0)

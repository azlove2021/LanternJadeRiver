extends SceneTree
var h
var n=0
var failures=0
func _initialize():call_deferred("go")
func expect(ok,label):
 n+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
func create():
 h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.sound_on=false
 h.vibration=false
 h.music_on=false
 h.music.stop()
 expect(h.panel=="home","resume waits for user")
 h.click("start")
func destroy():
 root.remove_child(h)
 h.free()
func fresh():
 destroy()
 create()
func rest():
 for i in 99:
  h._process(.055)
  if not h.g.in_motion:break
func go():
 if not preload("res://checks/Fresh.gd").ready():
  printerr("Set an isolated XDG_DATA_HOME and JADERIVER_TEST_PROFILE=isolated first.")
  quit(2)
  return
 create()
 h.click("map")
 h.click("level1")
 h.precise=true
 h.guide=false
 h.travel=2
 h.write_progress()
 h.start_shot(Vector2(0,.413723))
 rest()
 expect(h.g.bridge_open,"opening plate")
 var from=h.g.snapshot()
 h.start_shot(Vector2(-1.28,0))
 h._process(.012)
 expect(h.g.in_motion,"second shot rolling")
 fresh()
 expect(h.g.snapshot()==from and h.level==1 and h.film.size()==1,"in-flight restored previous settled frame")
 expect(h.precise and h.travel==2 and not h.guide,"prefs independent")
 h.click("undo")
 fresh()
 expect(h.g.turn==0 and h.level==1 and not h.g.bridge_open and h.film.is_empty(),"undo erased uncommitted shot")
 h.start_shot(Vector2(0,.413723))
 rest()
 h.start_shot(Vector2(-1.28,0))
 rest()
 expect(h.g.won,"bridge route solved")
 fresh()
 expect(h.g.turn==0 and h.best[1]==2 and h.level==2,"won run removed, trophy kept")
 h.start_shot(Vector2(0,.3))
 rest()
 fresh()
 expect(h.level==2 and h.g.turn==1,"new chapter checkpoint")
 h.click("map")
 h.click("level0")
 expect(h.panel=="guard","switch requires confirmation")
 h.click("abandon")
 fresh()
 expect(h.level==0 and h.g.turn==0,"changing chapter never replays previous")
 h.click("map")
 h.click("level1")
 h.start_shot(Vector2(-1.55,0))
 rest()
 fresh()
 expect(h.g.turn==1 and h.g.foul,"foul and shot tally")
 h.click("retry")
 expect(h.panel=="guard","reset requires confirmation")
 h.click("abandon")
 fresh()
 expect(h.g.turn==0 and not h.g.foul,"retry discards water")
 h.start_shot(Vector2(0,.413723))
 rest()
 var f=FileAccess.open(h.RUNFILE,FileAccess.READ_WRITE)
 f.seek(4)
 f.store_32(0x01020304)
 f.close()
 fresh()
 expect(h.g.turn==0 and not h.g.bridge_open,"ruleset mismatch ignored")
 expect(h.best[1]==2 and h.precise,"stale run preserves all rewards and prefs")
 destroy()
 print("CHECKPOINTS ",n," checks, ",failures," failures")
 quit(int(failures>0))

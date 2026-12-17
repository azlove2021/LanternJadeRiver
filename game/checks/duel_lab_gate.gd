extends SceneTree
# Run either on exported APK resources (--main-pack) or on a fresh project
# with no custom feature. Strict negative: no launch path in normal build.
func _initialize():call_deferred("run")
func run():
 var h=load("res://River.tscn").instantiate()
 root.add_child(h)
 h.set_process(false)
 h.music_on=false
 h.sound_on=false
 h.music.stop()
 h.menu_melody.stop()
 var enabled=OS.has_feature("duel_lab")
 var expected=OS.get_environment("EXPECT_DUEL_LAB")=="1"
 var n=0
 if enabled!=expected:n+=1
 if h.lab_enabled()!=expected:n+=1
 h.click("duel")
 h.hud.queue_redraw()
 await process_frame
 await process_frame
 if h.hud.hitmap.has("duel_lab")!=expected:n+=1
 h.click("duel_lab")
 if (h.panel=="duel_lab")!=expected:n+=1
 h.click("duel_jump")
 h.click("jump_11")
 if (h.level==11)!=expected:n+=1
 if not expected:
  h.start_trial(9)
  if h.level!=0 or not h.trial.is_empty():n+=1
  h.begin_duel(0,true)
  if h.duel.sandbox:n+=1
 h.queue_free()
 for i in 12:await process_frame
 print("DUEL_GATE exported=",enabled," expected=",expected," errors=",n)
 quit(int(n>0))


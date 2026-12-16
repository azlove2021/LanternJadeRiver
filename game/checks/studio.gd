extends SceneTree
var host
var folder=OS.get_environment("OUT_PATH")
var failures=0
var cases=0
func _initialize():call_deferred("begin")
func check(v,note):
 cases+=1
 if not v:
  failures+=1
  printerr("FAIL ",note)
func wait_draw():
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
func picture(label):
 host.hud.queue_redraw()
 await wait_draw()
 var pic=root.get_texture().get_image()
 check(pic.save_png(folder+"/"+label+".png")==OK,"write "+label)
 print("PIC ",label," ",pic.get_size()," level=",host.level," inlay=",host.equipped)
func boot():
 host=load("res://River.tscn").instantiate()
 root.add_child(host)
 host.set_process(false)
 host.vibration=false
 host.hud.measure_override=360.
 host.resize()
func is_playing():
 return int(host.music.playing)+int(host.menu_melody.playing)
func test_sounds():
 for name in host.sounds:
  var snd=host.sounds[name]
  check(snd!=null and snd.get_length()>.01 and snd.loop_mode==0,"one-shot "+name)
  print("SFX ",name," ",snd.mix_rate," ",snd.get_length())
 for i in 4:
  var title=host.SONGS[i]
  var sound=load("res://art/"+title+".wav")
  check(sound!=null and sound.loop_mode==AudioStreamWAV.LOOP_FORWARD and sound.loop_begin==0 and absf(float(sound.loop_end)/sound.mix_rate-sound.get_length())<.001,title+" full loop")
  check(sound.stereo and sound.mix_rate==32000,"mix format")
  print("CUE ",title," len=",sound.get_length()," mode=",sound.loop_mode," compressed=",sound.data.size())
 check(host.music_on and host.sound_on,"clean test ambience")
 check(is_playing()==1,"one stream at entry")
 host.click("sound")
 check(not host.sound_on and is_playing()==1,"SFX off independent")
 for node in host.voices:check(not node.playing,"muted")
 var voice=host.voice
 host.burst_audio("flick")
 check(voice==host.voice,"audio command ignored")
 host.click("music")
 check(not host.music_on and is_playing()==0,"music mute")
 host.load_chapter(1)
 check(is_playing()==0,"mute stays on board change")
 host.click("music")
 await wait_draw()
 check(is_playing()==1 and host.intended_stream.stream.resource_path.ends_with("/mist.wav"),"resume current theme")
 host.click("sound")
 check(host.sound_on,"SFX back on")
 var intended=host.intended_stream
 host.theme_music(1)
 check(intended==host.intended_stream,"no restart on retry")
 for i in [2,3,0,1,3,1,0,2]:
  host.theme_music(i)
  check(host.intended_stream.stream.resource_path.ends_with("/"+host.SONGS[i]+".wav"),"next track after burst")
 await create_timer(.8).timeout
 await wait_draw()
 check(is_playing()==1,"no residual player after crossfade")
 host.theme_music(3)
 host.click("music")
 await wait_draw()
 check(is_playing()==0,"mute during crossfade")
 host.click("music")
 host._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 print("SOLO PAUSE tag=",host.music_tag," intended=",host.intended_stream.stream_paused," music=",host.music.stream_paused," alternate=",host.menu_melody.stream_paused)
 check(host.perf_pause and host.intended_stream.stream_paused,"paused intended stream")
 host._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not host.perf_pause and not host.music.stream_paused and not host.menu_melody.stream_paused,"resumed both players")
 host.theme_music(3)
 await process_frame
 check(is_playing()==2,"both players live during crossfade")
 host._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 print("CROSSFADE PAUSE music=",host.music.stream_paused," alternate=",host.menu_melody.stream_paused)
 check(host.perf_pause and host.music.stream_paused and host.menu_melody.stream_paused,"pause both when both playing")
 host._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not host.perf_pause and not host.music.stream_paused and not host.menu_melody.stream_paused,"resume both players")
 await create_timer(.78).timeout
 await wait_draw()
 check(is_playing()==1,"crossfade ended with one player")
 var tape=AudioEffectRecord.new()
 tape.format=AudioStreamWAV.FORMAT_16_BITS
 AudioServer.add_bus_effect(0,tape,0)
 await wait_draw()
 tape.set_recording_active(true)
 var origin=Vector2.ZERO
 for kind in ["flick","hit","bank","stone","bridge","splash","goal","seal"]:
  if kind=="flick":host.burst_audio("flick",1.,-4.)
  elif kind=="seal":host.burst_audio("seal",1.,-6.)
  else:
   host.sound_cool=0.
   host.announce_event([kind,origin,1,8.])
  await create_timer(.37 if kind in ["flick","hit","bank","stone"] else .73).timeout
 await create_timer(.74).timeout
 tape.set_recording_active(false)
 var take=tape.get_recording()
 check(take!=null and take.get_length()>3.,"dummy bus recording")
 if take!=null:
  print("MIXTURE ",take.get_length()," sec")
  check(take.save_to_wav(folder+"/actual_mixer.wav")==OK,"store mixed excerpt")
 AudioServer.remove_bus_effect(0,0)
func test_skins():
 host.load_chapter(0)
 var original=host.g.snapshot()
 check(host.equipped==0 and host.last_available()==0,"clean locked")
 host.set_inlay(4)
 check(host.equipped==0,"reject locked")
 var marked=0
 for i in host.boards.size():
  for stamp in host.Trails.marks(i):
   host.awards[i]|=stamp.bit
   marked+=1
   var best=0
   for j in host.COST.size():
    if marked>=host.COST[j]:best=j
   check(host.last_available()==best,"unlock at mark "+str(marked))
 print("Synthetic fixture: all ",marked," badges, no gameplay scores inferred.")
 check(marked==21 and host.last_available()==4,"full set")
 for i in host.INLAYS.size():
  host.set_inlay(i)
  check(host.equipped==i and host.land.player_skin==i,"equipped "+str(i))
  check(host.g.snapshot()==original,"no physics change")
  check(host.land.ball_nodes[0].material_override.get_shader_parameter("skin")==float(i),"skin="+str(i))
  check(load("res://art/skin"+str(i)+".png").get_size()==Vector2(320,320),"rendered preview")
 host.show_cabinet()
 await picture("fixture_cabinet")
 host.queue_free()
 await process_frame
 boot()
 check(host.equipped==4 and host.land.player_skin==4,"restart preserves inlay")
 for id in host.boards.size():
  host.load_chapter(id)
  check(host.land.player_skin==4,"rebuild")
  check(host.land.wells.size()==host.boards[id].goals.size(),"cup count")
  check(host.land.ball_nodes.size()==host.g.p.size(),"ball count")
  var tag=host.SONGS[host.THEME[id]]
  check(host.intended_stream.stream.resource_path.ends_with("/"+tag+".wav"),"theme")
  for i in host.g.p.size():
   var gem=host.land.ball_nodes[i]
   var sm=gem.material_override
   check(sm.get_shader_parameter("seal")==float(host.g.colors[i]),"all symbols")
   var value=sm.get_shader_parameter("skin")
   check((i==0 and value==4.) or (i>0 and (value==null or value==0.)),"only player")
  for i in host.g.board.goals.size():
   var cup=host.g.board.goals[i]
   check(host.land.wells[i].art.get_shader_parameter("seal")==float(cup.get("color",1)),"goal symbol")
  if id in [0,1,2,4,8,9,10,11]:
   for j in 30:host._process(1./30.)
   await picture("fixture_%02d"%(id+1))
 print("Twelve chapter scene rebuilds verified.")
func begin():
 if not preload("res://checks/Fresh.gd").ready():quit(2);return
 boot()
 await wait_draw()
 await test_sounds()
 await test_skins()
 print("STUDIO ",cases," checks ",failures," failures.")
 host.queue_free()
 await process_frame
 quit(int(failures!=0))

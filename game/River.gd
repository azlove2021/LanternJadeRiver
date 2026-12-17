extends Node3D
## Input orchestrator. No physics in UI, no velocity sampled from a release.
const BestReel=preload("res://BestReel.gd")
var archive=null
var lan=preload("res://LanTable.gd").new(self)
const LanMatch=preload("res://LanDuel.gd")
var nav=preload("res://RiverNav.gd").new(self)
var shop=preload("res://Shop.gd").new(self)
var landscape=0
var pristine=false
var postcard_return="map"
const PAINTINGS=["春江寻锦","檐下听雨","花灯过巷","枕月泊舟"]
const POEMS=["一尾金鳞来，惊醒十里荷。","一声珠落，半桥烟雨。","灯火绕长街，归来仍是少年。","江心有月，一船好梦。"]
func painted(theme):
 if theme==0:return true
 for i in THEME.size():
  if THEME[i]==theme and best[i]>0:return true
 return false
func show_painting(i):
 if i<0 or i>=PAINTINGS.size():return
 if panel!="postcards":
  if panel not in ["map","win"]:return
  postcard_return=panel
  panel="postcards"
 pristine=false
 landscape=i
 if painted(landscape):theme_music(landscape)
 hud.hitmap.clear()
 hud.queue_redraw()
func open_paintings():
 show_painting(THEME[level] if painted(THEME[level]) else 0)
func toggle_clean():
 if not painted(landscape):return
 pristine=not pristine
 hud.hitmap.clear()
 hud.queue_redraw()
func turn_page(step):
 for n in range(1,5):
  var i=posmod(landscape+step*n,4)
  if painted(i):
   show_painting(i)
   return
func close_painting():
 reset_input()
 if pristine:
  toggle_clean()
  return
 panel=postcard_return
 theme_music(THEME[level])
var saved_films={}
const LocalTrail=preload("res://LocalTrail.gd")
const P=preload("res://RiverPhysics.gd")
const Palm=preload("res://Palm.gd")
const Lens=preload("res://ShotLens.gd")
const Lesson=preload("res://Opening.gd")
var opening=null
const Land=preload("res://Diorama.gd")
const HUD=preload("res://RiverHUD.gd")
const Trails=preload("res://TrailLevels.gd")
const BACK=preload("res://art/riverland.png")
const SCENES=["res://art/riverland.png","res://art/rainfall.png","res://art/lanterns.png","res://art/moon.png"]
const THEME=[0,1,2,0,3,1,3,2,0,1,3,2,0,3,2,1,1,0,3,2,3,1,0,2,0,1,3,2,1,2,3,2]
const TRAVELS=[.147,Palm.TRAVEL,.23]
const PRESS_LABEL=["短拉","标准","精细"]
const TONES=[1.,1.12246,1.25992,1.4983,1.68179,2.]
var g
var land
var hud
var bg:TextureRect
var loaded_panorama={0:BACK}
var rolling=[]
var roll_delay=0.
var boards=[]
var targets=0
var level=0
var best=[]
var awards=[]
var new_marks=[]
var record_changed=false
var config=ConfigFile.new()
var store_note=""
var store_time=0.
var aim=Palm.new()
var prediction={}
var logbook=[]
var film=[]
var panel="play":
 set(value):
  if panel!=value and hud!=null:
   hud.hitmap.clear()
   hud.queue_redraw()
  panel=value
  if land!=null and nav!=null:
   land.visible=not nav.concealed(value)
   if bg!=null:bg.visible=land.visible
var returned_panel="play"
var t=0.
var carry=0.
var notice_t=0.
var brief=""
var glow_delay=0.
var safe_short=970.
var prediction_cool=0.
var lens_dirty=false
var left_hand=false
var guide=true
var assist=true
var precise=false
var draft=Vector2.ZERO
var recalled=Vector2.ZERO
var editing_last=false
var travel=1
var vibration=true
var sound_on=true
var music_on=true
var haptic_cool=0.
var sound_cool=0.
var sounds={}
var voices=[]
var music
var voice=0
var ripples=[]
var fragments=[]
var callouts=[]
var left_ui={}
var armed_button=""
var effects_rng=RandomNumberGenerator.new()
var entered=false
var perf_pause=false
var sw=.779
var zoom=1.
var yaw=0.
var pivot=Vector2.ZERO
var camera_start={}
var viewing=false
var assist_active=false
var release_pos=Vector2.ZERO
var release_vec=Vector2.ZERO
var release_time=-99.
var cue_wait=0.
var tone_cool=0.
var won_time=0.
var replaying=false
var reel=[]
var replay_final={}
var reel_wait=0.
var last_shot=Vector2.ZERO
var open_at=0.
var bad_taps=0
var wait_for_stop=false
var encore=false
var queued_level=-1
var guard_origin="play"
var watch_guide=false
var tracking={}
var quiet_motion=false
var missed_openings=0
var long_silence=0.
var viewed_demo=false
var focus_mix=0.
var music_tag=-1
var music_blend
var menu_melody
var intended_stream
var next_badge={}
var pending_art_requests={}
var button_blocked=false
var last_touch=Vector2.ZERO
const SONGS=["lantern","mist","fair","nocturne"]
const STORY=8
# Awarded solely for the local, deterministic badges. No currency or timers.
const INLAYS=["澄蓝","风荷","江月","游龙","锦鲤"]
const STORY_LINE=["初见江南，掌心一滴晴空。","风起荷塘，碧叶借你一道清凉。","小桥横月，银辉荡开一池秋水。","金鳞入云，顺江而下万里。","一路繁花，锦鲤陪你走遍山河。"]
const COST=[0,3,8,15,21]
var equipped=0
var inspected=0
var unlocked=-1
var cabinet_return="map"
func last_available():
 var marks=Trails.count_marks(awards)
 for i in range(COST.size()-1,0,-1):
  if marks>=COST[i]:return i
 return 0
func show_cabinet():
 if panel=="win":returned_panel="win"
 cabinet_return=panel
 inspected=unlocked if panel=="win" and unlocked>=0 else (equipped if equipped<INLAYS.size() else 0)
 panel="cabinet"
func set_inlay(i):
 if i<0 or i>last_available():return
 var former=equipped
 equipped=i
 if trial.is_empty() and not write_progress():
  equipped=former
  return false
 if land.has_method("set_skin"):land.set_skin(equipped)
 return true
func act_on_inlay():
 if inspected<0 or inspected>=INLAYS.size():return
 if inspected>last_available():
  var task=Trails.pending(awards,best,level)
  if not task.is_empty():
   encore=int(task.id)>=STORY
   nav.set_page(floori(int(task.id)/8.))
  panel="seals"
  return
 if not set_inlay(inspected):return
 if sound_on:burst_audio("clear",1.02+equipped*.06,-12.)
 panel=cabinet_return
 if panel=="play":present("已戴上「"+INLAYS[equipped]+"」 · 只换花纹，手感不变",1.6)
func _ready():
 if OS.get_name()=="Android":DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
 boards=[P.FIRST]
 boards.append_array(Trails.levels())
 boards.append_array(Trails.challenges())
 best.resize(boards.size())
 awards.resize(boards.size())
 best.fill(0)
 awards.fill(0)
 read_prefs()
 for id in boards.size():
  var strokes=BestReel.read(id,RULESET,best[id])
  if not strokes.is_empty():saved_films[id]=strokes
 var bg_layer=CanvasLayer.new()
 bg_layer.layer=-4
 add_child(bg_layer)
 bg=TextureRect.new()
 bg.texture=BACK
 bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 bg.stretch_mode=TextureRect.STRETCH_SCALE
 var scene_material=ShaderMaterial.new()
 scene_material.shader=preload("res://art/panorama.gdshader")
 bg.material=scene_material
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 bg_layer.add_child(bg)
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 land=Land.new()
 add_child(land)
 var layer=CanvasLayer.new()
 layer.layer=2
 add_child(layer)
 hud=HUD.new()
 hud.host=self
 layer.add_child(hud)
 for key in ["flick","clack","stone","wall","dock","water","bridge","quiet","seal","touch","pluck","click","clear"]:
  sounds[key]=load("res://art/"+key+".wav")
 for i in 10:
  var b=AudioStreamPlayer.new()
  add_child(b)
  voices.append(b)
 music=AudioStreamPlayer.new()
 add_child(music)
 music.volume_db=-15.
 music.finished.connect(loop_music)
 menu_melody=AudioStreamPlayer.new()
 add_child(menu_melody)
 menu_melody.volume_db=-68.
 menu_melody.finished.connect(loop_alternate)
 effects_rng.randomize()
 get_viewport().size_changed.connect(resize)
 var next=clampi(int(config.get_value("trail","resume",0)),0,boards.size()-1)
 if not resume_run():load_chapter(next)
 nav.title()
 if DisplayServer.get_name()!="headless":call_deferred("preload_art")
func _exit_tree():
 lan.reset_session()
 collect_art()
 if music_blend and music_blend.is_valid():music_blend.kill()
 if menu_melody!=null:
  menu_melody.stop()
  menu_melody.stream=null
 if music!=null:
  music.stop()
  music.stream=null
 for source in voices:
  source.stop()
  source.stream=null
func loop_music():
 if music_on and not perf_pause and intended_stream==music:music.play()
func loop_alternate():
 if music_on and not perf_pause and intended_stream==menu_melody:menu_melody.play()
func theme_music(theme,reset=false):
 # Keep the melody across retries. Two players let scene changes crossfade
 # without a silence or a long background overlap, even when tapping quickly.
 if music==null:return
 var track="res://art/"+SONGS[theme]+".wav"
 if not ResourceLoader.exists(track):track="res://art/lantern.wav"
 if not reset and intended_stream!=null and intended_stream.stream!=null and intended_stream.stream.resource_path==track:return
 if music_blend and music_blend.is_valid():music_blend.kill()
 var prev=intended_stream
 var active=music if prev!=music else menu_melody
 active.stop()
 active.stream=load(track)
 active.volume_db=-15.
 music_tag=theme
 intended_stream=active
 if not music_on or perf_pause or DisplayServer.get_name()=="headless":
  if prev!=null:prev.stop()
  return
 if not reset and prev!=null and prev.playing:
  active.volume_db=-47.
  music_blend=create_tween().set_parallel(true)
  music_blend.tween_property(active,"volume_db",-15.,.54).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
  music_blend.tween_property(prev,"volume_db",-57.,.52)
  music_blend.chain().tween_callback(prev.stop)
 elif prev!=null:prev.stop()
 active.play()
func preload_art():
 # A test/reload or a quick Android close can queue this scene for deletion
 # in the same frame as ready(). Do not start work nobody can consume.
 if is_queued_for_deletion() or not is_inside_tree():return
 for path in SCENES:
  if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
   if ResourceLoader.load_threaded_request(path,"Texture2D",false)==OK:pending_art_requests[path]=SCENES.find(path)
func collect_art():
 # Reap only completed requests we own. Never wait for a still-busy loader
 # on the main thread when exiting, and never consume a different owner's job.
 for path in pending_art_requests.keys():
  var status=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_LOADED:
   var img=ResourceLoader.load_threaded_get(path)
   if img!=null:loaded_panorama[pending_art_requests[path]]=img
   pending_art_requests.erase(path)
  elif status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   pending_art_requests.erase(path)
func backdrop(i):
 var theme=THEME[i]
 if not loaded_panorama.has(theme):
  var path=SCENES[theme]
  if not ResourceLoader.exists(path):return BACK
  var owns_request=pending_art_requests.has(path)
  var stage=ResourceLoader.load_threaded_get_status(path) if owns_request else ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
  loaded_panorama[theme]=ResourceLoader.load_threaded_get(path) if owns_request and stage in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED] else load(path)
  pending_art_requests.erase(path)
 return loaded_panorama.get(theme,BACK)
func store_warning(message):
 store_note=message
 store_time=4.
func read_prefs():
 var source=LocalTrail.load_checked(LocalTrail.PRIMARY)
 if source==null:
  source=LocalTrail.load_checked(LocalTrail.BACKUP)
  if source!=null:store_warning("主存档异常，已从备份恢复")
  elif FileAccess.file_exists(LocalTrail.PRIMARY) or FileAccess.file_exists(LocalTrail.BACKUP):
   store_warning("存档无法读取，暂用初始设置")
 if source==null:return
 config=source
 for i in boards.size():
  best[i]=maxi(0,int(config.get_value("result",str(i),0)))
  awards[i]=maxi(0,int(config.get_value("awards",str(i),0)))
 left_hand=bool(config.get_value("touch","left",false))
 guide=bool(config.get_value("touch","guide",true))
 precise=bool(config.get_value("touch","precise",false))
 assist=bool(config.get_value("touch","assist",true))
 travel=clampi(int(config.get_value("touch","travel",1)),0,2)
 vibration=bool(config.get_value("sound","vibration",true))
 sound_on=bool(config.get_value("sound","on",true))
 music_on=bool(config.get_value("sound","music",true))
 quiet_motion=bool(config.get_value("touch","quiet_motion",false))
 var liked=int(config.get_value("touch","pearl",0))
 shop.restore(config)
 equipped=liked if (liked>=0 and liked<=last_available()) or (liked<8 and shop.owns(liked)) else 0
# The checkpoint stores controls, not executable objects or an untrusted live state.
# Replay fixed-size float32 pairs to recreate exact undo history and medal evidence.
const SAVE_MAGIC=0x4a525632
const RULESET=2026121602
const RUNFILE="user://lantern-run.bin"
const MAX_SAVED_SHOTS=256
func checkpoint_run():
 if duel!=null or not trial.is_empty():return false
 if replaying or g.in_motion:return
 var n=0 if g.won or film.size()>MAX_SAVED_SHOTS else film.size()
 var data=PackedByteArray()
 data.resize(12+n*8)
 data.encode_u32(0,SAVE_MAGIC)
 data.encode_u32(4,RULESET)
 data.encode_u16(8,level)
 data.encode_u16(10,n)
 for i in n:
  data.encode_float(12+8*i,film[i].x)
  data.encode_float(16+8*i,film[i].y)
 if not LocalTrail.write_blob(RUNFILE,data):
  store_warning("本局暂未保存，请检查储存空间")
  return false
 if not g.won and film.size()==MAX_SAVED_SHOTS+1:store_warning("本局超过 256 弹，退出后将从开局重来")
 return true
func resume_run():
 if not FileAccess.file_exists(RUNFILE):return false
 var f=FileAccess.open(RUNFILE,FileAccess.READ)
 if f==null or f.get_length()<12 or f.get_length()>12+MAX_SAVED_SHOTS*8:return false
 var data=f.get_buffer(f.get_length())
 f.close()
 if data.size()<12 or data.decode_u32(0)!=SAVE_MAGIC or data.decode_u32(4)!=RULESET:return false
 var idx=data.decode_u16(8)
 var n=data.decode_u16(10)
 if idx>=boards.size() or n==0 or n>MAX_SAVED_SHOTS or data.size()!=12+n*8:return false
 var restored=P.new(boards[idx])
 var commands=[]
 var history=[]
 for i in n:
  var pull=Vector2(data.decode_float(12+8*i),data.decode_float(16+8*i))
  if not pull.is_finite() or pull.length()<=P.DEAD or pull.length()>P.LIMIT+.001:return false
  commands.append(pull)
  history.append(restored.snapshot())
  if not restored.launch(pull):return false
  while restored.in_motion:restored.tick()
  if restored.won:return false
 load_chapter(idx)
 g=restored
 film=commands
 logbook=history
 land.show_frame(g,1.,1.)
 present("已续上上局，继续弹或撤回都行",2.1)
 return true
func write_progress(for_duel=false):
 if not trial.is_empty():return false
 if for_duel:
  if duel==null or duel.network or duel.sandbox or duel.stage!="reveal" or duel.round_no!=3 or duel.ledger.size()!=4 or duel.strikes.size()!=16:return false
 elif duel!=null:return false
 var next_profile=ConfigFile.new()
 if not config.get_sections().is_empty():
  if next_profile.parse(config.encode_to_text())!=OK:return false
 # A first duel can precede the first story save. Never serialize its active
 # game or temporary controls. For a prior 12-chapter save only update market.
 if not for_duel or not next_profile.has_section_key("touch","pearl"):
  for i in best.size():
   next_profile.set_value("result",str(i),best[i])
   next_profile.set_value("awards",str(i),awards[i])
  next_profile.set_value("trail","size",boards.size())
  next_profile.set_value("trail","begun",nav.visited or config.get_value("trail","begun",false) or best.max()>0)
  next_profile.set_value("touch","left",left_hand)
  next_profile.set_value("touch","pearl",equipped)
  next_profile.set_value("touch","quiet_motion",parked.get("quiet",quiet_motion) if for_duel else quiet_motion)
  next_profile.set_value("touch","reading",hud.large_print)
  next_profile.set_value("touch","guide",parked.get("guide",guide) if for_duel else guide)
  next_profile.set_value("touch","assist",assist)
  next_profile.set_value("touch","precise",parked.get("precise",precise) if for_duel else precise)
  next_profile.set_value("touch","travel",travel)
  next_profile.set_value("sound","vibration",vibration)
  next_profile.set_value("sound","on",sound_on)
  next_profile.set_value("sound","music",music_on)
  next_profile.set_value("trail","resume",nav.next_board() if not for_duel else int(next_profile.get_value("trail","resume",level)))
 shop.store(next_profile)
 var status=LocalTrail.save(next_profile)
 if status==FAILED:
  store_warning("进度暂未保存，请检查储存空间")
  return false
 config=next_profile
 if status!=OK:store_warning("进度已保存，备份暂时不可用")
 return true
func resize():
 if hud==null or land==null or g==null:return
 var v=get_viewport().get_visible_rect().size
 if v.x<2. or v.y<2.:return
 var safe=Rect2(Vector2.ZERO,v)
 if OS.get_name()=="Android":
  var phys=Vector2(DisplayServer.screen_get_size())
  if phys.x>0. and phys.y>0. and (phys.x>phys.y)==(v.x>v.y):
   var rect=Rect2(DisplayServer.get_display_safe_area())
   if rect.size.x>phys.x*.55 and rect.size.y>phys.y*.55:
    safe=safe.intersection(Rect2(rect.position*v/phys,rect.size*v/phys))
 if safe.size.x<560 or safe.size.y<220:safe=Rect2(Vector2.ZERO,v)
 safe_short=minf(safe.size.x,safe.size.y)
 land.frame(v.aspect(),(safe.get_center().x-v.x*.5)*-.008)
 var a=land.on_screen(Vector2(0,.6))-land.on_screen(Vector2(0,-.6))
 var b=land.on_screen(Vector2(.6,0))-land.on_screen(Vector2(-.6,0))
 sw=clampf(a.length()/maxf(1.,b.length()),.55,1.)
 aim.configure(1000./(safe_short*TRAVELS[travel]),sw,safe_short*.018)
 reset_input()
 update_view()
 hud.measure(v,safe)
func update_view():
 if opening!=null or archive!=null:land.view(0.,1.)
 elif land.has_method("view"):land.view(yaw,zoom,pivot)
 aim.yaw=yaw
func center_view():
 yaw=0.
 zoom=1.
 pivot=Vector2.ZERO
 update_view()
func moved_view():
 return absf(yaw)>.003 or absf(zoom-1.)>.004 or pivot.length()>.005
func load_chapter(which):
 opening=null
 level=clampi(which,0,boards.size()-1)
 queued_level=-1
 tracking={}
 encore=level>=STORY
 viewed_demo=false
 missed_openings=0
 long_silence=0.
 theme_music(THEME[level])
 bg.material.set_shader_parameter("chapter",float(THEME[level]))
 bg.texture=backdrop(level)
 land.backdrop_texture=bg.texture
 g=P.new(boards[level])
 targets=g.get_left()
 unlocked=-1
 land.make(boards[level],g)
 if land.has_method("set_skin"):land.set_skin(equipped)
 land.show_frame(g,1.,1.)
 zoom=1.
 yaw=0.
 pivot=Vector2.ZERO
 notice_t=0.
 glow_delay=0.
 entered=false
 logbook.clear()
 film.clear()
 reel.clear()
 replaying=false
 bad_taps=0
 last_shot=Vector2.ZERO
 recalled=Vector2.ZERO
 clear_fx()
 reset_input()
 panel="play"
 returned_panel="play"
 open_at=t
 resize()
 hud.queue_redraw()
func clear_fx():
 wait_for_stop=false
 carry=0.
 release_time=-99.
 ripples.clear()
 fragments.clear()
 callouts.clear()
 rolling.clear()
func present(msg,secs=1.72):
 brief=msg
 notice_t=secs
func can_recapture():
 return not recalled.is_zero_approx() and not g.in_motion and not g.won and not replaying
func recapture():
 # Only available immediately after a real undo. Hold the exact legal vector
 # (including any old aim correction); do not apply the magnet a second time.
 if not can_recapture() or panel!="play":return
 reset_input()
 draft=recalled
 editing_last=true
 entered=true
 if guide:prediction=Lens.preview(g,draft,aim_side())
 notice_t=0.
 buzz(5)
func has_draft():
 return not draft.is_zero_approx()
func current_pull():
 return aim.pulling if aim.armed else draft
func reset_input():
 draft=Vector2.ZERO
 editing_last=false
 aim.clear()
 left_ui.clear()
 armed_button=""
 prediction={}
 lens_dirty=false
 prediction_cool=0.
 assist_active=false
 camera_start={}
 viewing=false
func burst_audio(key,pitch=1.,db=-6.):
 if not sound_on or voices.is_empty():return
 var speaker=voices[voice]
 voice=(voice+1)%voices.size()
 speaker.stream=sounds[key]
 speaker.pitch_scale=pitch
 speaker.volume_db=db
 speaker.play()
func buzz(ms):
 if OS.get_name()=="Android" and vibration and haptic_cool<=0.:
  haptic_cool=.078
  Input.vibrate_handheld(ms)
func select_archive(which):
 if not saved_films.has(which) or archive!=null or panel!="scores":return
 reset_input()
 archive=BestReel.new(boards[which],saved_films[which])
 panel="film"
 show_archive_scene(which,archive.game)
func show_archive_scene(which,state):
 theme_music(THEME[which])
 bg.material.set_shader_parameter("chapter",float(THEME[which]))
 bg.texture=backdrop(which)
 land.backdrop_texture=bg.texture
 land.make(boards[which],state)
 update_view()
 land.show_frame(state,1.,1.)
func leave_archive():
 if archive==null:return
 archive=null
 reset_input()
 panel="scores"
 show_archive_scene(level,g)
func update_archive(dt):
 archive.advance(dt)
 for event in archive.pulses:
  match event[0]:
   "launch":burst_audio("flick",1.,-8.)
   "hit":burst_audio("clack",1.,-11.)
   "bridge":burst_audio("bridge",1.,-8.)
   "splash":burst_audio("water",1.,-9.)
   "goal":burst_audio("dock",1.,-5.)
   "bank":burst_audio("wall",1.,-16.)
  if event.size()>1 and not quiet_motion:land.visual_event(event)
 if archive.invalid:
  saved_films.erase(archive.level)
  leave_archive()
  store_warning("回看记录与本版不一致，已保留原有成绩")
 else:
  land.show_frame(archive.game,clampf(archive.carry/P.STEP,0.,1.),dt if archive.playing else 0.)
 hud.queue_redraw()
func back():
 if lan.back():return
 if nav.back():return
 if panel=="shop":
  shop.back()
  return
 if duel!=null or panel.begins_with("duel_"):
  duel_back()
  return
 if panel=="postcards":
  close_painting()
  return
 if panel=="film":
  leave_archive()
  return
 if panel=="scores":
  reset_input()
  panel="map"
  return
 if panel=="cabinet":
  reset_input()
  panel=cabinet_return
  return
 if panel=="guard":
  reset_input()
  queued_level=-1
  panel=guard_origin
  return
 if opening!=null:
  end_opening()
  return
 if aim.armed or armed_button!="" or aim.locked or has_draft():
  reset_input()
  present("已取消，不算一弹",.8)
 elif replaying:finish_replay()
 elif panel in ["map","options","help","seals"]:panel=returned_panel
 elif panel=="win":
  returned_panel="win"
  panel="map"
 elif moved_view():center_view()
 else:
  returned_panel="play"
  panel="options"
func _notification(what):
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():back()
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  reset_input()
  if duel!=null and panel=="play":panel="duel_help"
 if what==NOTIFICATION_APPLICATION_PAUSED:
  lan.background()
  perf_pause=true
  if music!=null:music.stream_paused=true
  if menu_melody!=null:menu_melody.stream_paused=true
 if what==NOTIFICATION_APPLICATION_RESUMED:
  perf_pause=false
  if music!=null and music_on:music.stream_paused=false
  if menu_melody!=null and music_on:menu_melody.stream_paused=false
func opening_allowed():
 return not replaying and not g.won and not g.in_motion and returned_panel=="play"
func watch_opening():
 if not opening_allowed():return
 reset_input()
 viewed_demo=true
 opening=Lesson.new(boards[level])
 panel="lesson"
 update_view()
 land.show_frame(opening.state,1.,1.)
func end_opening():
 if opening==null:return
 opening=null
 reset_input()
 nav.path.clear()
 panel="play"
 update_view()
 land.show_frame(g,1.,1.)
 present("回到你刚才的球位，示范不算一弹",1.50)
func should_offer_lesson():
 if viewed_demo or moved_view() or has_draft() or replaying or g.in_motion or g.won or aim.armed or aim.locked:return false
 return bad_taps>=2 or missed_openings>=2 or (g.turn==0 and best[level]==0 and long_silence>=8.)
func ask_board(index,look_for_mark=false):
 if index<0 or index>=boards.size():return
 if index==level and not g.won and panel in ["map","seal_detail"]:
  nav.path.clear()
  panel="play"
  returned_panel="play"
  theme_music(THEME[level])
  open_at=t
  if look_for_mark:tracking=next_mark(index)
  if trial.is_empty():
   nav.visited=true
   write_progress()
  return
 if not g.won and (g.turn>0 or g.in_motion or has_draft()):
  guard_origin=panel
  watch_guide=look_for_mark
  queued_level=index
  panel="guard"
  return
 enter_board(index,look_for_mark)
func next_mark(index):
 for item in Trails.marks(index):
  if (awards[index]&item.bit)!=item.bit:return item
 return {}
func enter_board(index,look_for_mark=false):
 nav.path.clear()
 if trial.is_empty():nav.visited=true
 load_chapter(index)
 if level>=12 and not look_for_mark:present(boards[level].hint,3.8)
 if look_for_mark:
  for item in Trails.marks(index):
   if (awards[index]&item.bit)!=item.bit:
    tracking=item.duplicate()
    if index==3 and (awards[index]&24)!=0:tracking.hint="先收青珠" if (awards[index]&8)!=0 else "先收朱珠"
    present("寻印 · "+tracking.name+"    "+tracking.hint,4.)
    break
 checkpoint_run()
 write_progress()
func click(key):
 if lan.click(key):return
 if nav.click(key):return
 if shop.click(key):return
 if key.begins_with("disabled:") or key=="":return
 if duel!=null or panel.begins_with("duel_"):
  burst_audio("quiet",1.,-10.)
  duel_click(key)
  return
 if key=="duel" and panel in ["play","options","home"] and trial.is_empty():
  duel_menu()
  return
 if key=="end_trial" and not trial.is_empty() and panel in ["play","options","win"] and not replaying:
  end_trial()
  return
 if panel=="postcards":
  if key=="clean" or key=="reveal":toggle_clean()
  elif key=="album_back":close_painting()
  elif key.begins_with("painting_"):show_painting(int(key.substr(9)))
  return
 if panel=="film":
  match key:
   "album":leave_archive()
   "prevshot":archive.step(-1)
   "nextshot":archive.step(1)
   "pausefilm":archive.toggle()
  return
 if panel=="guard":
  if key=="keep":
   back()
  elif key=="abandon" and queued_level>=0:
   enter_board(queued_level,watch_guide)
  return
 if opening!=null:
  if key=="watch":watch_opening()
  if key=="my_turn":end_opening()
  return
 if replaying:
  if key=="stop":finish_replay()
  return
 if key!="sound":burst_audio("quiet",1.,-8.)
 match key:
  "postcards":open_paintings()
  "scores":panel="scores"
  "cabinet":show_cabinet()
  "inspect_back":back()
  "inlay":act_on_inlay()
  "watch":watch_opening()
  "retry":ask_board(level,not tracking.is_empty())
  "reaim":recapture()
  "undo":
   if logbook.is_empty():return
   g.restore(logbook.pop_back())
   recalled=film.pop_back() if not film.is_empty() else Vector2.ZERO
   reset_input()
   clear_fx()
   glow_delay=0.
   land.show_frame(g,1.,1.)
   panel="play"
   checkpoint_run()
   present("已撤回，点「重瞄」可以微调刚才那一弹",2.37)
   if g.turn==0:missed_openings+=1
  "center":center_view()
  "options","map","help","seals":
   if panel in ["play","win"]:returned_panel=panel
   panel=key
  "switchtab":
   encore=not encore
   hud.hitmap.clear()
  "pursue":
   var prompt=Trails.pending(awards,best,level+1)
   if not prompt.is_empty():ask_board(int(prompt.id),true)
   else:
    returned_panel="win"
    panel="seals"
  "resume":
   panel=returned_panel
  "reading":
   hud.large_print=not hud.large_print
   write_progress()
   hud.queue_redraw()
  "reduce":
   quiet_motion=not quiet_motion
   if quiet_motion:
    rolling.clear()
    fragments.clear()
    callouts.clear()
   write_progress()
  "hand":
   left_hand=not left_hand
   resize()
   write_progress()
  "travel":
   travel=(travel+1)%3
   resize()
   write_progress()
  "guide":
   guide=not guide
   write_progress()
   if panel=="play":present("球路提示已开" if guide else "球路提示已关",1.1)
  "precision":
   precise=not precise
   reset_input()
   write_progress()
  "withdraw":
   reset_input()
   present("已收杆，重新瞄准",1.05)
  "confirm":
   if not has_draft() or panel!="play" or g.in_motion or g.won:return
   var pending=draft
   reset_input()
   start_shot(pending)
  "assist":
   assist=not assist
   write_progress()
  "sound":
   sound_on=not sound_on
   if sound_on:burst_audio("quiet",1.,-8.)
   else:
    for source in voices:source.stop()
   write_progress()
  "music":
   music_on=not music_on
   if music_on:theme_music(THEME[level],true)
   else:
    if music_blend and music_blend.is_valid():music_blend.kill()
    music.stop()
    menu_melody.stop()
   write_progress()
  "buzz":
   vibration=not vibration
   if vibration:buzz(9)
   write_progress()
  "replay":begin_replay()
  "next":
   if level+1<boards.size():
    enter_board(level+1)
   else:
    returned_panel="win"
    panel="map"
  _:
   if key.begins_with("best_"):select_archive(int(key.substr(5)))
   if key.begins_with("skin") and panel=="cabinet":
    var chosen=int(key.substr(4))
    if chosen>=0 and chosen<INLAYS.size():inspected=chosen
   if key.begins_with("level"):
    var index=int(key.substr(5))
    if index>=0 and index<boards.size():
     var seeking=panel=="map" and index>=STORY and best[index]>0 and not next_mark(index).is_empty()
     ask_board(index,panel in ["seals","seal_detail"] or seeking)
func begin_replay():
 if film.is_empty() or not g.won:return
 replay_final=g.snapshot()
 reel=film.duplicate()
 g=P.new(boards[level])
 reset_input()
 clear_fx()
 center_view()
 replaying=true
 panel="play"
 glow_delay=0.
 notice_t=0.
 reel_wait=.43
 land.show_frame(g,1.,1.)
func finish_replay():
 g.restore(replay_final)
 land.show_frame(g,1.,1.)
 reel.clear()
 clear_fx()
 reset_input()
 replaying=false
 panel="win"
 won_time=t-.7
func advance_replay(dt):
 if g.in_motion:return
 reel_wait-=dt
 if reel_wait>0.:return
 if reel.is_empty():
  finish_replay()
  return
 start_shot(reel.pop_front())
func start_camera():
 var coords=aim.fingers.values()
 if coords.size()!=2:return
 var span=coords[1]-coords[0]
 if span.length()<16.:return
 var mid=(coords[0]+coords[1])*.5
 camera_start={"span":span,"mid":mid,"zoom":zoom,"yaw":yaw,"pivot":pivot,"unit":land.cam.size/get_viewport().get_visible_rect().size.y}
func adjust_camera():
 if aim.fingers.size()!=2:return
 if camera_start.is_empty():
  start_camera()
  return
 var points=aim.fingers.values()
 var span=points[1]-points[0]
 if span.length()<16.:return
 var center=(points[0]+points[1])*.5
 var delta=camera_start.span.angle_to(span)
 var ratio=span.length()/camera_start.span.length()
 if not viewing and absf(delta)<.03 and absf(ratio-1.)<.028 and center.distance_to(camera_start.mid)<safe_short*.01:return
 viewing=true
 notice_t=0.
 yaw=wrapf(camera_start.yaw+delta,-PI,PI)
 zoom=clampf(camera_start.zoom*ratio,.77,2.10)
 var screen=land.on_screen(camera_start.pivot) if not moved_view() else get_viewport().get_visible_rect().get_center()
 var old_offset=camera_start.mid-screen
 var new_offset=center-screen
 var before=Vector2(old_offset.x,old_offset.y/sw).rotated(-camera_start.yaw)*camera_start.unit
 var after=Vector2(new_offset.x,new_offset.y/sw).rotated(-yaw)*camera_start.unit*camera_start.zoom/zoom
 pivot=(camera_start.pivot+before-after).clamp(Vector2(-3.9,-2.8),Vector2(3.9,2.8))
 update_view()
func finger(which,p,down,cancel=false):
 var ms=Time.get_ticks_usec()/1000000.
 if cancel:
  if aim.armed:present("手势中断，未出珠",.83)
  reset_input()
  return
 if down:
  if not aim.fingers.is_empty():
   aim.down(which,p,false,ms)
   if aim.locked:
    draft=Vector2.ZERO
    editing_last=false
    left_ui.clear()
    armed_button=""
    prediction={}
    lens_dirty=false
    if panel=="play" and not replaying:
     if aim.fingers.size()==2:start_camera()
     else:camera_start={}
   return
  if not left_ui.is_empty():
   left_ui.clear()
   armed_button=""
   return
  var key=hud.hovered(p)
  if key!="":
   aim.down(which,p,false,ms)
   armed_button=key
   left_ui[which]=key
   button_blocked=false
   last_touch=p
   return
  var allow=panel=="play" and (duel==null or duel.can_shoot()) and not replaying and not g.in_motion and not g.won and glow_delay<=0. and hud.safe.has_point(p)
  aim.down(which,p,allow,ms)
  if panel=="play" and g.in_motion and not replaying and hud.safe.has_point(p):wait_for_stop=true
  if allow:
   entered=true
   if has_draft():aim.pulling=draft
   notice_t=0.
   cue_wait=0.
   burst_audio("touch",.95,-16.)
   assist_active=false
  return
 if left_ui.has(which):
  var key=left_ui[which]
  left_ui.erase(which)
  aim.up(which,false,ms)
  armed_button=""
  if not button_blocked and key==hud.hovered(p):click(key)
  button_blocked=false
  return
 var was_locked=aim.locked
 var mine=aim.id==which and aim.armed
 var cancel_shot=mine and (hud.hovered(p)!="" or not hud.view.has_point(p))
 if mine and not cancel_shot:
  # Many Android panels coalesce the final move into the UP event.
  # Apply that sample, but ignore a few pixels of lift jitter after a deliberate hold.
  if aim.accepts_endpoint(p,safe_short,has_draft()):
   motion(which,p)
 var shot=aim.up(which,cancel_shot,ms)
 if was_locked:
  if aim.fingers.is_empty():
   if not viewing and panel=="play" and not replaying:present("双指已取消，可捏合或旋转棋盘",1.35)
   viewing=false
   camera_start={}
  return
 if cancel_shot:present("已收杆，未出珠",.83)
 prediction={}
 lens_dirty=false
 assist_active=false
 if shot.is_zero_approx():
  if has_draft() and guide:prediction=Lens.preview(g,draft,aim_side())
  if mine and not cancel_shot:
   bad_taps+=1
   present("松手未出珠，再多拉一点" if bad_taps==1 else "从任意空处往后拉，松手弹出",1.25)
  return
 if panel!="play" or g.in_motion or g.won or replaying:return
 if precise or has_draft():
  if not has_draft():buzz(6)
  draft=shot
  if guide:prediction=Lens.preview(g,draft,aim_side())
  return
 start_shot(shot)
func aim_side():
 return duel.local_side if duel!=null else 0
func start_shot(shot,bot=false,approved=false):
 if panel!="play" and not (approved and duel!=null and duel.network):return
 if duel!=null and duel.network and not approved:
  lan.submit(shot)
  return
 wait_for_stop=false
 var before=g.snapshot()
 if duel!=null:
  if not duel.shoot(int(bot),shot):return
 elif bot or not g.launch(shot):return
 if not replaying and duel==null:
  recalled=Vector2.ZERO
  logbook.append(before)
  film.append(shot)
 release_pos=g.p[int(bot)]
 release_vec=shot
 release_time=t
 last_shot=shot
 var force=P.power(shot.length())
 burst_audio("flick",lerpf(.87,1.12,force),lerpf(-13.,-3.5,force))
 if not replaying and int(bot)==aim_side():buzz(roundi(5.+8.*force))
 carry=0.
 notice_t=0.
 bad_taps=0
 ripples.append([release_pos,.25,.25,Color("ffc694") if bot else Color("a5ede8"),.50])
func motion(which,p):
 if left_ui.has(which):
  var cell=hud.hitmap.get(left_ui[which],Rect2())
  if not cell.grow(8.*hud.fit).has_point(p):button_blocked=true
  return
 if aim.locked:
  aim.move(which,p,0.)
  if panel=="play" and not replaying:adjust_camera()
  return
 if not aim.armed or which!=aim.id:return
 aim.move(which,p,Time.get_ticks_usec()/1000000.)
 if has_draft():
  # Precision pass: a long swipe adjusts a few degrees, without a time threshold.
  var offset=(p-aim.anchor)/safe_short
  var ratio=clampf(P.power(draft.length())-offset.y*1.72,.005,1.)
  aim.pulling=draft.normalized().rotated(offset.x*.80)*lerpf(P.DEAD,P.LIMIT,ratio)
  assist_active=false
 else:
  aim.pulling=Lens.attract(g,aim.unassisted,assist)
  assist_active=absf(aim.pulling.angle_to(aim.unassisted))>.0005
 var force=P.power(aim.pulling.length())
 var step=clampi(int(force*5.01),0,5)
 if step>aim.step and force>.03 and tone_cool<=0.:
  burst_audio("pluck",TONES[step],-17.)
  tone_cool=.081
  if step==5:buzz(5)
 aim.step=step
 lens_dirty=guide and aim.pulling.length()>P.DEAD
 if lens_dirty:
  if prediction_cool<=0.:refresh_lens()
 else:prediction={}
func refresh_lens():
 if aim.armed and not aim.locked:prediction=Lens.preview(g,aim.pulling,aim_side())
 lens_dirty=false
 prediction_cool=.025
func _input(event):
 if hud==null or g==null or perf_pause:return
 if event is InputEventScreenTouch:
  finger(event.index,event.position,event.pressed,event.canceled)
 elif event is InputEventScreenDrag:
  motion(event.index,event.position)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  finger(-1,event.position,event.pressed,event.canceled)
 elif event is InputEventMouseMotion and aim.id==-1:
  motion(-1,event.position)
 elif event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_ESCAPE:back()
  elif panel=="postcards":
   match event.keycode:
    KEY_RIGHT:turn_page(1)
    KEY_LEFT:turn_page(-1)
    KEY_SPACE,KEY_ENTER:toggle_clean()
   return
  if event.keycode==KEY_R and panel=="play":click("retry")
  if event.keycode==KEY_Z and panel=="play":click("undo")
func spray(q,amt,col,pow):
 if quiet_motion:return
 for i in amt:
  if fragments.size()>=64:break
  var ang=effects_rng.randf()*TAU
  var drift=Vector2.RIGHT.rotated(ang)*effects_rng.randf_range(.3,pow)
  fragments.append([q,drift,effects_rng.randf_range(.20,.47),effects_rng.randf_range(2.,4.8),effects_rng.randf_range(.00,.15),col])
func announce_event(e):
 if land.has_method("visual_event") and not quiet_motion:land.visual_event(e)
 var which=e[0]
 var q=e[1]
 var f=clampf(float(e[3])/10.,.05,1.)
 var col=Color("fff5c9")
 match which:
  "hit":
   if sound_cool<=0.:
    burst_audio("clack",lerpf(1.18,.93,f),lerpf(-18.,-2.,f))
    sound_cool=.056
   if f>.29 and not replaying:buzz(roundi(7.+10.*f))
   spray(q,3+floori(f*9.),col,1.1+f*2.9)
   ripples.append([q,.23,.23,col,f])
   if f>.47:callouts.append([q,0.,col,"叮",f])
  "stone","bank":
   if sound_cool<=0.:
    burst_audio("stone" if which=="stone" else "wall",lerpf(1.09,.91,f),lerpf(-17.,-6.,f))
    sound_cool=.067
   if f>.32:callouts.append([q,0.,Color("f6dbc0"),"嗒",f*.7])
   spray(q,2+floori(f*6.),Color("c7ad8c"),1.5+f)
  "star":
   burst_audio("seal",1.33,-9.)
   spray(q,8,Color("ffe899"),2.1)
   ripples.append([q,.52,.52,Color("ffedb2"),.86])
   callouts.append([q,0.,Color("fff0a8"),"摘 星",.57])
  "locked":
   burst_audio("wall",.82,-13.)
   present("这盏灯还未解锁。"+Trails.advice(g),2.3)
  "bridge":
   burst_audio("bridge",.95,-3.)
   present(("白珠" if e[2]!=0 else "蓝珠")+"压稳铜钮，木桥落下了",2.)
   burst_audio("clear",.78,-12.)
   ripples.append([q,.42,.42,Color("ffe5ab"),.73])
  "water":
   pass
  "splash":
   burst_audio("water",1.,-4.)
   if not replaying:buzz(13)
   spray(q,15,Color("9bdad7"),2.9)
   ripples.append([q,.68,.68,Color("c6fbf4"),1.1])
   present("落水了 · 球回到弹出前的位置",2.2)
  "skip":
   present("擦过灯槽了 · 轻一点更稳",1.55)
   burst_audio("wall",1.11,-14.)
  "blue_cup":
   present("蓝珠是借力用的 · 不收进槽",1.65)
  "wrong_switch":
   present("这里要用白珠压住" if g.board.get("switch_kind","player")=="relay" else "这里要用蓝珠压住",1.7)
  "wrong_cup":
   present("找同样的花纹：朱梅、青月、金菱",1.7)
  "goal":
   burst_audio("dock",1.,-1.)
   if not replaying:buzz(16)
   burst_audio("clear",1. if g.get_left()>0 else 1.26,-10.)
   spray(q,18,Color("ffe397"),3.9)
   ripples.append([q,.66,.66,Color("fff1aa"),1.25])
   callouts.append([q,0.,Color("fff1bd"),"入 槽",.72])
func settle():
 wait_for_stop=false
 if duel!=null:
  duel_settle()
  return
 if replaying:
  reel_wait=1.05 if reel.is_empty() else .52
  return
 if not g.won:checkpoint_run()
 if g.shot_cups==0 and not g.switch_used:missed_openings+=1
 else:missed_openings=0
 long_silence=0.
 if g.won and not trial.is_empty():
  record_changed=false
  next_badge={}
  new_marks=[]
  unlocked=-1
  glow_delay=.72 if quiet_motion else .98
  return
 if g.won:
  var gold_before=shop.earned()
  shop.last_gain=0
  record_changed=best[level]==0 or g.turn<best[level]
  if record_changed:best[level]=g.turn
  var former=awards[level]
  var before_tier=last_available()
  awards[level]=Trails.earned(g,former)
  unlocked=last_available() if last_available()>before_tier else -1
  new_marks=[]
  for item in Trails.marks(level):
   if (former & item.bit)!=item.bit and (awards[level] & item.bit)==item.bit:new_marks.append(item.name)
  if write_progress():
   shop.last_gain=shop.earned()-gold_before
   checkpoint_run()
   if record_changed or (best[level]==film.size() and not saved_films.has(level)):
    if BestReel.save(level,RULESET,film):saved_films[level]=film.duplicate()
    else:
     saved_films.erase(level)
     store_warning("成绩已保存，超长场次不收录回看" if film.size()>BestReel.MAX_STROKES else "成绩已保存，本次回看未收录")
  next_badge=Trails.pending(awards,best,level+1)
  glow_delay=.72 if quiet_motion else .98
 elif notice_t<=0.:
  var line=Trails.coach(g)
  if line!="":present(line,1.85)
func _process(dt):
 if g==null or perf_pause:return
 if lan.phase!="off":lan.poll()
 t+=dt
 store_time=maxf(0.,store_time-dt)
 if not pending_art_requests.is_empty():collect_art()
 var look=1. if aim.armed or has_draft() or g.in_motion or opening!=null else 0.
 focus_mix=look if quiet_motion else lerpf(focus_mix,look,1.-exp(-dt*9.))
 bg.material.set_shader_parameter("focus",focus_mix)
 if nav.concealed(panel):
  hud.queue_redraw()
  return
 if panel=="play" and not g.in_motion and not aim.armed and not aim.locked:long_silence+=dt
 if panel=="postcards":
  hud.queue_redraw()
  return
 if archive!=null:
  update_archive(dt)
  return
 if opening!=null:
  opening.advance(dt)
  for tone in opening.cues:burst_audio(tone,1.,-8.)
  land.show_frame(opening.state,1.,dt)
  hud.queue_redraw()
  return
 tone_cool=maxf(0.,tone_cool-dt)
 cue_wait+=dt
 prediction_cool=maxf(0.,prediction_cool-dt)
 if prediction_cool<=0. and lens_dirty:refresh_lens()
 notice_t=maxf(0.,notice_t-dt)
 haptic_cool=maxf(0.,haptic_cool-dt)
 sound_cool=maxf(0.,sound_cool-dt)
 for i in range(fragments.size()-1,-1,-1):
  var a=fragments[i]
  a[0]+=a[1]*dt
  a[1]*=exp(-dt*5.05)
  a[2]-=dt
  a[4]=maxf(0.,a[4]+.11*dt-a[4]*dt*.92)
  if a[2]<=0.:fragments.remove_at(i)
 for i in range(rolling.size()-1,-1,-1):
  rolling[i][1]-=dt
  if rolling[i][1]<=0.:rolling.remove_at(i)
 roll_delay-=dt
 if g.in_motion and roll_delay<=0. and not quiet_motion:
  roll_delay=.036
  var color_set=[Color("9edce3"),Color("ffd9b3"),Color("b8e3c0"),Color("e8c7ec"),Color("ffe0a8"),Color("dcf0e7")]
  for i in g.p.size():
   if not g.sunk[i] and g.vel[i].length_squared()>13.2 and rolling.size()<36:
    rolling.append([g.p[i],.22,color_set[g.colors[i]],g.vel[i]])
 for i in range(ripples.size()-1,-1,-1):
  ripples[i][1]-=dt
  if ripples[i][1]<=0.:ripples.remove_at(i)
 for i in range(callouts.size()-1,-1,-1):
  callouts[i][1]+=dt*1.48
  if callouts[i][1]>=1.:callouts.remove_at(i)
 if panel=="play" or (duel!=null and duel.network and panel in ["duel_help","duel_leave"]):
  if duel!=null:duel_update(dt)
  if replaying:advance_replay(dt)
  if g.in_motion:
   carry+=minf(dt,.078)
   while carry>=P.STEP and g.in_motion:
    carry-=P.STEP
    g.tick()
    for a in g.pulses:announce_event(a)
    if not g.in_motion:settle()
  if glow_delay>0.:
   glow_delay-=dt
   if glow_delay<=0. and g.won:
    panel="win"
    won_time=t
    reset_input()
    burst_audio("seal",1.,-6.)
 land.show_frame(g,clampf(carry/P.STEP,0.,1.),dt)
 hud.queue_redraw()



# 争月 is a session, not a thirteenth story level. The underlying story
# instance, its film, score + undo stack are never serialized by this mode.
const Moon=preload("res://MoonMatch.gd")
var duel=null
var rival=0
var parked={}
var duel_return="play"
var duel_starter=0
func duel_menu():
 if duel!=null or g.in_motion or (g.won and panel!="home") or replaying or has_draft():return
 duel_return=panel
 reset_input()
 panel="duel_lobby"
func begin_duel(lead=0,test_mode=false,lan_side=-1):
 if duel==null:
  parked={"game":g,"yaw":yaw,"zoom":zoom,"pivot":pivot,"last":last_shot,"bad":bad_taps,"entered":entered,
   "guide":guide,"precise":precise,"long":long_silence,"quiet":quiet_motion,"clock":t-open_at,"gain":shop.last_gain}
 if lan_side>=0 or test_mode:shop.last_gain=0
 duel_starter=lead
 if lan_side>=0:
  duel_return="home"
  duel=LanMatch.new(lan_side,lead)
 else:duel=Moon.new(rival,lead)
 if lan_side<0 and test_mode and lab_enabled():duel.preset(lab_at,lab_score)
 duel_board()
func duel_board():
 reset_input()
 clear_fx()
 notice_t=0.
 bad_taps=0
 entered=false
 g=duel.game
 var which=Moon.THEMES[duel.round_no]
 theme_music(THEME[which])
 bg.material.set_shader_parameter("chapter",float(THEME[which]))
 bg.texture=backdrop(which)
 land.backdrop_texture=bg.texture
 land.make(g.board,g)
 land.set_skin(0 if duel.network else equipped)
 land.show_frame(g,1.,1.)
 center_view()
 resize()
 panel="play"
 hud.queue_redraw()
func leave_duel():
 if duel==null:return
 if duel.network and lan.phase!="off":lan.reset_session()
 if duel.network or duel.sandbox:shop.last_gain=parked.get("gain",0)
 reset_input()
 clear_fx()
 duel=null
 g=parked.game
 yaw=parked.yaw
 zoom=parked.zoom
 pivot=parked.pivot
 last_shot=parked.last
 bad_taps=parked.bad
 entered=parked.entered
 guide=parked.guide
 precise=parked.precise
 long_silence=parked.long
 quiet_motion=parked.quiet
 open_at=t-parked.clock
 notice_t=0.
 parked={}
 theme_music(THEME[level])
 bg.material.set_shader_parameter("chapter",float(THEME[level]))
 bg.texture=backdrop(level)
 land.backdrop_texture=bg.texture
 land.make(g.board,g)
 land.set_skin(equipped)
 land.show_frame(g,1.,1.)
 resize()
 if duel_return=="home":nav.title()
 else:
  panel="play" if duel_return!="options" else "options"
  returned_panel="play"
 hud.queue_redraw()
func duel_back():
 if panel in ["duel_lab","duel_jump"]:
  panel="duel_lobby" if panel=="duel_lab" else "duel_lab"
 elif panel=="duel_lobby":
  reset_input()
  panel=duel_return
 elif panel=="duel_help":
  reset_input()
  panel="play"
 elif panel=="duel_leave":
  panel="duel_help"
 elif panel=="duel_score":
  if duel.round_no==3 and not duel.network:leave_duel()
  else:panel="duel_leave_score"
 elif panel=="duel_leave_score":panel="duel_score"
 elif aim.armed or aim.locked or has_draft() or armed_button!="":reset_input()
 elif moved_view():center_view()
 else:
  reset_input()
  panel="duel_help"
func duel_click(key):
 if panel in ["duel_lab","duel_jump"]:
  lab_click(key)
  return
 if panel=="duel_lobby":
  match key:
   "duel0","duel1","duel2":rival=int(key.right(1))
   "duel_play":begin_duel()
   "duel_lab":
    if lab_enabled():panel="duel_lab"
   "duel_back":duel_back()
  return
 if duel==null:return
 if panel=="duel_help":
  match key:
   "duel_back":duel_back()
   "duel_home":panel="duel_leave"
   "precision":precise=not precise
   "guide":guide=not guide
   "reduce":quiet_motion=not quiet_motion
  return
 if panel in ["duel_leave","duel_leave_score"]:
  if key=="duel_quit":
   if duel.network:lan.stop_user()
   else:leave_duel()
  elif key=="duel_back":panel="duel_score" if panel=="duel_leave_score" else "play"
  return
 if panel=="duel_score":
  if duel.network:
   if key=="duel_home":duel_back()
   if key==("duel_again" if duel.round_no==3 else "duel_next"):lan.ready()
   return
  match key:
   "duel_next":
    if duel.advance():duel_board()
   "duel_again":
    if duel.round_no==3:begin_duel(1-duel_starter,duel.sandbox)
   "duel_choose":
    if duel.round_no==3:
     leave_duel()
     duel_menu()
   "duel_home":duel_back()
  return
 if panel!="play":return
 match key:
  "duel_help":
   reset_input()
   panel="duel_help"
  "center":center_view()
  "guide":
   guide=not guide
   present("球路提示已开" if guide else "球路提示已关",1.)
  "confirm":
   if duel.can_shoot() and has_draft():
    var pending=draft
    reset_input()
    start_shot(pending)
  "withdraw":reset_input()
func duel_update(dt):
 if duel.network and lan.barrier:return
 match duel.tick(dt):
  "aim":burst_audio("pluck",.91,-17.)
  "fire":start_shot(duel.pull,true)
  "score":
   reset_input()
   won_time=t
   panel="duel_leave_score" if duel.network and panel=="duel_leave" else "duel_score"
   burst_audio("seal",1.,-6.)
func duel_settle():
 if duel.network:
  lan.ended_shot()
  return
 duel.settle()
 shop.last_gain=shop.finish_duel()
 duel_feedback()
func duel_feedback():
 notice_t=0.
 if duel.stage=="reveal":
  var result=duel.ledger[-1].score
  for i in 2:
   var color=Color("aaffff") if i==0 else Color("ffd09b")
   if result[i]>0:
    # HUD places its tally on separate sides, including a zero score.
    ripples.append([g.p[i],.65,.65,color,.94])
    spray(g.p[i],8+result[i]*3,color,1.84)
  burst_audio("dock",1. if result[0]>=result[1] else .81,-6.)
 elif duel.can_shoot():burst_audio("clear",1.18,-10.)

# Only the private export grants access. A normal Android build has no
# duel_lab feature. Automated desktop checks use isolated profiles.
var trial={}
var lab_score=[3,4]
var lab_at=3
func lab_enabled():
 return OS.has_feature("duel_lab") or (OS.has_feature("editor") and OS.get_environment("JADERIVER_TEST_PROFILE")=="isolated")
func lab_click(key):
 if not lab_enabled():return
 if key=="duel_back":
  duel_back()
  return
 if panel=="duel_jump":
  if key.begins_with("jump_") and key.substr(5).is_valid_int():
   var id=int(key.substr(5))
   if id>=0 and id<boards.size():start_trial(id)
  return
 if panel!="duel_lab":return
 match key:
  "duel_jump":panel="duel_jump"
  "lab_play":begin_duel(0,true)
  "duel0","duel1","duel2":rival=int(key.right(1))
  "arena0","arena1","arena2","arena3":lab_at=int(key.right(1))
  "blue_more":lab_score[0]+=1
  "blue_less":lab_score[0]-=1
  "red_more":lab_score[1]+=1
  "red_less":lab_score[1]-=1
 for i in 2:lab_score[i]=clampi(lab_score[i],0,3*lab_at)
func start_trial(id):
 if not trial.is_empty() or not lab_enabled() or duel!=null or id<0 or id>=boards.size():return
 nav.trial_parent=panel
 nav.case_page=nav.page
 nav.path.clear()
 for key in ["g","level","targets","best","awards","new_marks","next_badge","unlocked","record_changed","equipped","inspected","encore","film","reel","logbook","saved_films","bad_taps","missed_openings","entered","viewed_demo","tracking","last_shot","recalled","long_silence","yaw","zoom","pivot","guide","precise","assist","travel","left_hand","quiet_motion","sound_on","music_on","vibration"]:
  trial[key]=get(key)
 trial.clock=t-open_at
 trial.gain=shop.last_gain
 shop.last_gain=0
 trial.reading=hud.large_print
 best=best.duplicate()
 awards=awards.duplicate()
 saved_films={}
 film=[]
 reel=[]
 logbook=[]
 load_chapter(id)
func end_trial():
 if trial.is_empty():return
 reset_input()
 clear_fx()
 for key in trial:
  if key not in ["clock","reading","gain"]:set(key,trial[key])
 shop.last_gain=trial.gain
 hud.large_print=trial.reading
 open_at=t-trial.clock
 trial={}
 panel="play"
 returned_panel="play"
 queued_level=-1
 glow_delay=0.
 notice_t=0.
 theme_music(THEME[level],true)
 bg.material.set_shader_parameter("chapter",float(THEME[level]))
 bg.texture=backdrop(level)
 land.backdrop_texture=bg.texture
 land.make(g.board,g)
 land.set_skin(equipped)
 land.show_frame(g,1.,1.)
 resize()
 hud.queue_redraw()
 if nav.trial_parent=="duel_jump":
  nav.set_page(nav.case_page)
  panel="duel_jump"
  returned_panel=duel_return


func open_network():
 lan.open()

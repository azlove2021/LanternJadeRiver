extends RefCounted
## One navigation stack. Match sessions and the trial sandbox park gameplay
## separately; they are never a continuation target for the title button.
var h
var path=[]
var page=0
var focus=0
var jump_parent="home"
var lab_parent="duel_lobby"
var visited=false
var trial_parent="home"
var case_page=0
func _init(host):
 h=host
func started():
 return visited or h.level!=0 or h.g.turn>0 or h.best.max()>0 or h.config.get_value("trail","begun",false)
func next_board():
 if not h.g.won:return h.level
 for k in h.boards.size():
  var idx=(h.level+k+1)%h.boards.size()
  if h.best[idx]==0:return idx
 return 0
func set_page(index):
 page=clampi(index,0,3)
 h.hud.hitmap.clear()
 h.hud.queue_redraw()
func push(dest):
 if h.panel==dest:return
 if h.panel in ["home","play","win"]:
  path.clear()
  h.returned_panel=h.panel
  set_page(floori(next_board()*.125))
 path.append(h.panel)
 h.reset_input()
 h.panel=dest
func pop():
 h.reset_input()
 var dest=path.pop_back() if not path.is_empty() else h.returned_panel
 if dest=="home":title()
 else:h.panel=dest
func title():
 # Never overwrite an active campaign or skip a shot to leave the board.
 if not h.trial.is_empty() or h.duel!=null or h.g.in_motion or h.replaying:return false
 h.reset_input()
 h.clear_fx()
 path.clear()
 h.tracking={}
 h.queued_level=-1
 h.glow_delay=0.
 h.notice_t=0.
 h.panel="home"
 h.returned_panel="home"
 h.theme_music(3)
 set_page(floori(next_board()*.125))
 return true
func journey():
 if h.panel!="home":return
 h.reset_input()
 var next=next_board()
 visited=true
 path.clear()
 if h.g.won or next!=h.level:
  h.enter_board(next)
  return
 h.panel="play"
 h.returned_panel="play"
 h.theme_music(h.THEME[h.level])
 h.open_at=h.t
 h.long_silence=0.
 if h.g.turn>0:h.present("第 %d 关 · 已接上第 %d 弹后的球位"%[h.level+1,h.g.turn],1.95)
 # Entering a new chapter creates a resumable zero-shot position. Continuing
 # never replaces a good run file or records another stroke.
 elif not h.config.get_value("trail","begun",false):h.write_progress()
func concealed(panel):
 if panel in ["play","lesson","film","win","postcards"]:return false
 if h.duel!=null:return false
 return true
func back():
 var p=h.panel
 if p=="home":
  push("quit")
  return true
 if p=="duel_jump":
  h.panel=jump_parent
  return true
 if p=="duel_lab":
  h.panel=lab_parent
  return true
 if p in ["quit","options","help","map","scores","seals","seal_detail","night_help"]:
  pop()
  return true
 if p=="win":
  if not h.trial.is_empty():h.end_trial()
  else:title()
  return true
 if p=="play" and not h.replaying and h.duel==null and not h.aim.armed and not h.aim.locked and h.armed_button=="" and not h.has_draft() and not h.moved_view():
  push("options")
  return true
 return false
func click(key):
 var p=h.panel
 if p in ["map","scores","seals","duel_jump"] and key in ["page_0","page_1","page_2","page_3"]:
  set_page(int(key.right(1)))
  h.burst_audio("quiet",1.,-9.)
  return true
 if p=="home":
  if key not in ["start","map","duel","options","shop","lan","trials","help"]:return true
  h.burst_audio("quiet",1.,-9.)
  match key:
   "start":journey()
   "map","help","options":push(key)
   "duel":h.duel_menu()
   "shop":h.shop.click("shop")
   "trials":
    if h.lab_enabled():
     jump_parent="home"
     lab_parent="duel_jump"
     h.duel_return="home"
     set_page(floori(next_board()*.125))
     h.panel="duel_jump"
   "lan":h.open_network()
  return true
 if key=="night_help" and p=="help":
  push("night_help")
  return true
 if key=="night_back" and p=="night_help":
  pop()
  return true
 if key=="trial_next" and p=="win" and not h.trial.is_empty():
  h.end_trial()
  return true
 if p=="quit":
  if key=="close_app":h.get_tree().quit()
  if key=="return_title":pop()
  return true
 if p=="duel_jump":
  if key=="duel_back":back()
  elif key=="lab_from_jump" and h.lab_enabled():
   lab_parent="duel_jump"
   h.panel="duel_lab"
  else:return false
  return true
 if p=="duel_lab":
  if key=="duel_back":back()
  elif key=="duel_jump":
   if lab_parent=="duel_jump":h.panel="duel_jump"
   else:
    jump_parent="duel_lab"
    set_page(floori(next_board()*.125))
    h.panel="duel_jump"
  else:return false
  return true
 if p=="duel_lobby" and key=="duel_lab":lab_parent=p
 if p=="shop" or p.begins_with("duel_") or p.begins_with("lan_") or h.duel!=null:return false
 if key=="home" and p in ["play","options","win"] and h.trial.is_empty():
  title()
  return true
 if key=="resume" and p in ["map","options","seals","help"]:
  pop()
  return true
 if key in ["map","map_tail"] and p in ["scores","seals"]:
  if path.is_empty() or path[-1]!="map":h.panel="map"
  else:pop()
  return true
 if p=="seals" and key.begins_with("detail_"):
  focus=clampi(int(key.substr(7)),0,h.boards.size()-1)
  push("seal_detail")
  return true
 if p=="seal_detail" and key=="detail_back":
  pop()
  return true
 if key in ["options","help","map","seals","scores"] and p in ["win","play","map","options","help"]:
  if not path.is_empty() and path[-1]==key:pop()
  else:push(key)
  return true
 if key=="end_trial" and not h.trial.is_empty() and p in ["map","play","win","options"]:
  h.end_trial()
  return true
 return false


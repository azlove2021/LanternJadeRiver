extends SceneTree
# Render the same in-game character, lacquer and calligraphy to native loading artwork.
class Title:
 extends "res://RiverHUD.gd"
 var icon=false
 func _draw():
  fit=1.
  var center=get_viewport_rect().get_center()
  var at=center if icon else center-Vector2(293.,0.)
  draw_rect(get_viewport_rect(),Color("0d272d"))
  var size=2.32 if icon else 1.0
  draw_set_transform(at,0.,Vector2.ONE*size)
  if icon:
   draw_rect(Rect2(-240,-240,480,480),DEEP)
  for j in range(48,-1,-1):circ(Vector2.ZERO,29.+3.28*j,Color("267f70").lerp(Color("123238"),float(j)/48.))
  for i in [0.,1.]:
   arc(Vector2.ZERO,169.+7.*i,0.,TAU,GOLD,3.-i)
  for j in 30:
   var v=Vector2.RIGHT.rotated(j*TAU/30.)
   if j%3==0:glint(v*159.,4.8,GOLD)
   else:circ(v*159.,1.8,GOLD)
  for j in 3:
   arc(Vector2(-12,56),34.+j*15.,.7,PI*1.16,Color(BLUE,.5-j*.1),3.)
   arc(Vector2(68,83),30.+j*13.,-.37,1.34,Color(BLUE,.6-j*.12),3.)
  cloud(Vector2(-89,-91),1.,27.,Color(GOLD,.79))
  cloud(Vector2(72,71),-1.,24.,Color(GOLD,.70))
  glint(Vector2(-61,-80),10,GOLD)
  glint(Vector2(88,104),9,GOLD)
  draw_set_transform(Vector2.ZERO)
  spirit(at+Vector2(1,0)*size,319.*size,-.05)
  if not icon:
   var word=center+Vector2(154,-35.)
   text("珠落山河",word,119,WHITE,true,4,DEEP)
   var line=word+Vector2(0.,98.)
   text("灯  游  记",line,52,GOLD,true)
   for side in [-1.,1.]:
    var p=line+Vector2(side*133.,0.)
    glint(p,7.,GOLD)
    ink_line(p+Vector2(16*side,0),p+Vector2(98*side,0),GOLD,1.8)
   seal(word+Vector2(258.,14.),"灯",44.)
func _initialize():call_deferred("boot")
func boot():
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.content_scale_size=Vector2i.ZERO
 var panel=Title.new()
 root.add_child(panel)
 for mode in [false,true]:
  root.size=Vector2i(1024,1024) if mode else Vector2i(1600,900)
  panel.icon=mode
  panel.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var pic=root.get_texture().get_image()
  var dst=OS.get_environment("OUT_PATH")+"/lantern_"+("crest" if mode else "boot")+".png"
  print("TITLE ",pic.get_size()," ",pic.save_png(dst))
 panel.queue_free()
 await process_frame
 quit()

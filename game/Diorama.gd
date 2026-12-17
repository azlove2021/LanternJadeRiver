extends Node3D
## Game geometry is drawn at the same coordinates used by RiverPhysics.
const P=preload("res://RiverPhysics.gd")
const STONE=preload("res://art/stone.gdshader")
const OAK=preload("res://art/bridgewood.gdshader")
const MARBLE=preload("res://art/marble.gdshader")
const CONTACT=preload("res://art/contact.gdshader")
const WATER=preload("res://art/water.gdshader")
const LIMESTONE=preload("res://art/limestone.png")
const COLORS=[Color("0d97fa"),Color("ff3224"),Color("1ecd7a"),Color("b785e5"),Color("ffad18"),Color("d5e5e5")]
const INNER=[Color("d5f8ee"),Color("ffc486"),Color("c6ecd7"),Color("ffe0ef"),Color("fff3bf"),Color("fafff4")]
const DARK=[Color("08496b"),Color("6e2234"),Color("145c4a"),Color("583267"),Color("8c421e"),Color("64847c")]
var room:Node3D
var cam:Camera3D
const WELL=preload("res://art/cup.gdshader")
const SHIMMER=preload("res://art/glint.gdshader")
const RUNE=preload("res://art/path_star.gdshader")
var etched=[]
var wells=[]
var glints=[]
var flashes=[]
var art_index=0
var encore_trim=false
var lights:Node3D
var sun:DirectionalLight3D
var environment:Environment
var backdrop_texture:Texture2D
var lantern_points=[]
var bronze_switch:MeshInstance3D
var details_clock=0.
var board={}
var ball_nodes=[]
var player_skin=0
func set_skin(index:int):
 player_skin=clampi(index,0,7)
 if not ball_nodes.is_empty() and is_instance_valid(ball_nodes[0]):
  ball_nodes[0].material_override.set_shader_parameter("skin",float(player_skin))

var shadow_nodes=[]
var sink=[]
var appearance={}
var boards_made=0
var gate:Node3D
var ring_parts=[]
var bridge_ratio=0.
var lens=Vector2.ZERO
func _ready():
 lights=Node3D.new()
 add_child(lights)
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_CANVAS
 env.background_canvas_max_layer=-1
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d2e5e3")
 env.ambient_light_energy=.75
 world.environment=env
 add_child(world)
 environment=env
 sun=DirectionalLight3D.new()
 lights.add_child(sun)
 sun.position=Vector3(-7,12,8)
 sun.rotation_degrees=Vector3(-52.,-31.,0.)
 sun.light_energy=1.14
 sun.light_color=Color("ffe3bc")
 sun.shadow_enabled=true
 sun.shadow_bias=.092
 sun.directional_shadow_max_distance=32.
 sun.directional_shadow_blend_splits=true
 var skylight=DirectionalLight3D.new()
 lights.add_child(skylight)
 skylight.rotation_degrees=Vector3(-48.,150.,0.)
 skylight.light_energy=.237
 skylight.light_color=Color("9bd5dc")
 cam=Camera3D.new()
 add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.far=70.
 cam.near=.08
 cam.position=Vector3(0,12.2,14.6)
 cam.current=true
 cam.look_at(Vector3(0,0,0))
var base_zoom=8.64
var camera_bias=0.
func frame(aspect,safe_bias):
 base_zoom=maxf(8.64,13.69/maxf(1.,aspect))
 camera_bias=safe_bias
 view(0.,1.)
func view(yaw,zoom,pivot=Vector2.ZERO):
 var at=field(pivot)
 cam.position=at+Vector3(0.,15.57,12.50).rotated(Vector3.UP,yaw)
 cam.look_at(at)
 cam.size=base_zoom/zoom
 cam.h_offset=camera_bias
 cam.v_offset=0.
 lens=Vector2(cam.size*get_viewport().get_visible_rect().size.aspect(),cam.size)
func field(p,y=0.):
 return Vector3(p.x,y,p.y)
func on_screen(p,y=0.):
 return cam.unproject_position(field(p,y))
func upward_size(p):
 return on_screen(p+Vector2(RIVER_R(),0),.21).distance_to(on_screen(p,.21))
func RIVER_R():return P.R
const CEL=preload("res://art/ceramic.gdshader")
func shade(c,rough=.76,metal=0.,em=false):
 var key=[c,rough,metal,em,board.id]
 if appearance.has(key):return appearance[key]
 if em:
  var lit=StandardMaterial3D.new()
  lit.albedo_color=c
  lit.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  appearance[key]=lit
  return lit
 var a=ShaderMaterial.new()
 a.shader=CEL
 a.set_meta("batchable_stone",true)
 a.set_shader_parameter("dye",c)
 a.set_shader_parameter("dusk",float(board.id==2))
 a.set_shader_parameter("gilded",minf(1.,metal*2.))
 appearance[key]=a
 return a
func mesh(parent,shape,loc,mat):
 var node=MeshInstance3D.new()
 node.mesh=shape
 node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 node.position=loc
 return node
func block(parent,loc,size,mat):
 var b=BoxMesh.new()
 b.size=size
 return mesh(parent,b,loc,mat)
func column(parent,loc,bottom,top,height,mat,sides=28):
 var c=CylinderMesh.new()
 c.bottom_radius=bottom
 c.top_radius=top
 c.height=height
 c.radial_segments=sides
 c.rings=1
 return mesh(parent,c,loc,mat)
func plane(parent,loc,size,mat):
 var m=PlaneMesh.new()
 m.size=size
 return mesh(parent,m,loc,mat)
func disc(parent,at,rad,thick,mat):
 return column(parent,at,rad,rad,thick,mat,48)
func rings(parent,at,inner,outer,low,high,mat):
 var seg=64
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in seg:
  var a=j*TAU/seg
  var b=(j+1)*TAU/seg
  var u=Vector3(cos(a),0,sin(a))
  var v=Vector3(cos(b),0,sin(b))
  var aa=at+u*outer+Vector3.UP*high
  var bb=at+v*outer+Vector3.UP*high
  var cc=at+v*inner+Vector3.UP*low
  var dd=at+u*inner+Vector3.UP*low
  for k in [aa,bb,cc,cc,dd,aa]:st.add_vertex(k)
 st.generate_normals()
 return mesh(parent,st.commit(),Vector3.ZERO,mat)
func pill(parent,at,material,rad=.13):
 var sphere=SphereMesh.new()
 sphere.radius=rad
 sphere.height=2.*rad
 sphere.radial_segments=12
 sphere.rings=8
 return mesh(parent,sphere,at,material)
func lotus_mark(at,r,h,petals,col):
 for i in petals:
  var dir=Vector2.UP.rotated(TAU*i/petals)
  var n=pill(room,field(at+dir*r*.5,h),col,r*.258)
  n.scale=Vector3(1.66,.19,.84)
  n.rotation.y=-dir.angle()
func add_goal(cup,style):
 var p=cup.at
 var r=cup.r
 var gold=shade(Color("e7a245"),.29,.55)
 var light=shade(Color("ffe9ac"),.3,.15,true)
 var ink=shade(Color("27162a") if style!=2 else Color("112934"))
 var glossy=shade(COLORS[style],.33,.39)
 var a=field(p)
 # The lacquered lip is raised outside, with a diffuse sink and a warm ember inside.
 disc(room,field(p,.002),r+.198,.019,ink)
 disc(room,field(p,.018),r+.169,.018,gold)
 disc(room,field(p,.028),r+.141,.012,glossy)
 disc(room,field(p,.041),r+.037,.012,light)
 disc(room,field(p,.052),r-.007,.013,shade(DARK[style]))
 disc(room,field(p,.061),r-.056,.008,ink)
 var glow=ShaderMaterial.new()
 glow.shader=BELL
 glow.set_shader_parameter("tone",INNER[style].lerp(Color("ffbe5e"),.61))
 var flare=rings(room,a,r-.157,r-.144,.079,.080,glow)
 ring_parts.append([flare,flare.scale,style])
 # Screen-upright enamel motifs remain legible at every zoom and yaw.
 var well=ShaderMaterial.new()
 well.shader=WELL
 var radius=r-.024
 well.set_shader_parameter("radius",radius)
 well.set_shader_parameter("tint",COLORS[style])
 well.set_shader_parameter("ink",DARK[style])
 well.set_shader_parameter("seal",float(style))
 well.set_shader_parameter("phase",float(style)*1.141)
 plane(room,field(p,.078),Vector2.ONE*radius*2.,well)
 for i in 12:
  var dir=Vector2.RIGHT.rotated(i*TAU/12.)
  if i%3==0:
   var gem=column(room,field(p+dir*(r+.099),.076),.099,.075,.068,gold,4)
   gem.rotation.y=-dir.angle()
   column(room,field(p+dir*(r+.099),.11),.039,.033,.022,light,4)
  else:disc(room,field(p+dir*(r+.082),.061),.020,.015,light)
 var window=ShaderMaterial.new()
 window.shader=GLOW
 window.set_shader_parameter("fire",INNER[style].lerp(Color("ffd489"),.49))
 window.set_shader_parameter("brightness",.16 if board.id<2 else .30)
 plane(room,field(p,.119),Vector2((r+.49)*2.,(r+.49)*2.),window)
 wells.append({"art":well,"light":window,"kind":cup.kind,"level":0.,"at":p,"style":style})
func add_pier(at,scale_factor=1.0):
 var n=Node3D.new()
 room.add_child(n)
 n.position=at
 n.scale=Vector3.ONE*scale_factor
 var wood=shade(Color("4b2624"))
 var ink=shade(Color("103132"))
 var brass=shade(Color("e89936"),.43,.39)
 var red=shade(Color("b4381b"))
 var gold=shade(Color("ffce67"),.39,0,true)
 var light=shade(Color("ffec9c"),.26,0,true)
 column(n,Vector3(0,.051,0),.31,.26,.125,ink,8)
 column(n,Vector3(0,.126,0),.249,.23,.056,brass,8)
 column(n,Vector3(0,.193,0),.129,.122,.134,wood,8)
 column(n,Vector3(0,.264,0),.21,.211,.043,red,8)
 column(n,Vector3(0,.301,0),.208,.218,.049,gold,8)
 column(n,Vector3(0,.434,0),.218,.218,.227,light,8)
 column(n,Vector3(0,.572,0),.211,.202,.048,gold,8)
 for i in 8:
  var d=Vector3.FORWARD.rotated(Vector3.UP,i*.25*PI)
  column(n,Vector3(0,.432,0)+d*.22,.014,.014,.321,wood,6)
 column(n,Vector3(0,.621,0),.244,.253,.068,red,8)
 column(n,Vector3(0,.679,0),.328,.322,.065,brass,8)
 column(n,Vector3(0,.75,0),.34,.161,.113,ink,8)
 column(n,Vector3(0,.812,0),.174,.134,.043,brass,8)
 column(n,Vector3(0,.852,0),.144,.063,.062,ink,8)
 pill(n,Vector3(0,.92,0),brass,.055)
 return n
func add_stone(at,r,index):
 var body=shade(Color("137264") if index%2==0 else Color("38786b"))
 var dark=shade(Color("123036"))
 var gold=shade(Color("efa74c"),.36,.47)
 var highlight=shade(Color("f9d483"),.31,.24)
 var plum=shade(Color("ffcb87") if index%2==0 else Color("b1e2c0"))
 column(room,field(at,.007),r+.036,r+.018,.072,dark,24)
 column(room,field(at,.057),r+.019,r+.008,.042,gold,24)
 column(room,field(at,.119),r,r*.962,.084,dark,24)
 column(room,field(at,.164),r,r*.89,.054,body,24)
 column(room,field(at,.201),r*.89,r*.84,.038,highlight,24)
 column(room,field(at,.228),r*.84,r*.819,.029,dark,24)
 column(room,field(at,.249),r*.738,r*.728,.017,body,24)
 # Brass studs and a coin slot distinguish obstacles from five-petal goals.
 var coin=shade(Color("cc9850") if index%2==0 else Color("72ab91"),.42,.23)
 disc(room,field(at,.267),r*.539,.025,coin)
 disc(room,field(at,.284),r*.433,.014,body)
 block(room,field(at,.299),Vector3(r*.465,.014,r*.465),plum)
 block(room,field(at,.308),Vector3(r*.312,.012,r*.312),dark)
func make(chapter,physics):
 if is_instance_valid(room):
  room.visible=false
  room.queue_free()
 room=Node3D.new()
 add_child(room)
 board=chapter.duplicate()
 encore_trim=chapter.id>=8 and not chapter.get("moon",false)
 art_index=posmod(int(chapter.get("art",chapter.id)),8)
 board.id=[0,1,2,0,2,1,2,2][art_index]
 wells.clear()
 glints.clear()
 flashes.clear()
 lantern_points.clear()
 sun.light_energy=[.56,.48,.58][board.id]
 sun.light_color=[Color("ffe3b3"),Color("e6f6ff"),Color("ffb17e")][board.id]
 sun.rotation_degrees=[Vector3(-52,-34,0),Vector3(-66,24,0),Vector3(-31,40,0)][board.id]
 environment.ambient_light_color=[Color("e0ece8"),Color("c0e1ee"),Color("9ebccd")][board.id]
 environment.ambient_light_energy=[.44,.42,.42][board.id]
 ball_nodes.clear()
 shadow_nodes.clear()
 sink.clear()
 ring_parts.clear()
 gate=null
 bronze_switch=null
 bridge_ratio=0.
 var brass=shade(Color("f4b845"),.37,.47)
 var chalk=shade(Color("ebb659"),.36,.36)
 var dark=shade(Color("174850"),.85)
 natural_foot()
 var floor_mat=ShaderMaterial.new()
 floor_mat.shader=STONE
 floor_mat.set_shader_parameter("limestone",LIMESTONE)
 floor_mat.set_shader_parameter("encore",encore_trim)
 if board.get("moon",false):
  var radii=preload("res://MoonMatch.gd").RINGS
  floor_mat.set_shader_parameter("moon_table",true)
  floor_mat.set_shader_parameter("moon_r",Vector3(radii[0],radii[1],radii[2]))
 elif not board.goals.is_empty():
  var main=board.goals[0]
  floor_mat.set_shader_parameter("opening",Vector3(main.at.x,main.at.y,main.r-.031))
 if chapter.goals.size()>1:
  var next=chapter.goals[1]
  floor_mat.set_shader_parameter("opening2",Vector3(next.at.x,next.at.y,next.r-.031))
 if chapter.goals.size()>2:
  var last=chapter.goals[2]
  floor_mat.set_shader_parameter("opening3",Vector3(last.at.x,last.at.y,last.r-.031))
 floor_mat.set_shader_parameter("dye",[Color("fbf2dc"),Color("e0eade"),Color("f2ddc4")][board.id])
 floor_mat.set_shader_parameter("scene_style",3. if art_index in [2,7] else float(board.id))
 for i in mini(5,board.bumpers.size()):
  var b=board.bumpers[i]
  floor_mat.set_shader_parameter("pillar"+str(i),Vector3(b.at.x,b.at.y,b.r))
 if board.water.is_empty():plane(room,Vector3.ZERO,Vector2(9.5,7.13),floor_mat)
 else:
  var sc=board.water[0]
  var a=absf(sc.position.x+4.75)
  var b=4.75-sc.end.x
  plane(room,Vector3(-4.75+a*.5,0,0),Vector2(a,7.13),floor_mat)
  plane(room,Vector3(sc.end.x+b*.5,0,0),Vector2(b,7.13),floor_mat)
  var depth=3.57-sc.end.y
  plane(room,Vector3(sc.get_center().x,0,sc.end.y+depth*.5),Vector2(sc.size.x+.01,depth),floor_mat)
  var water=ShaderMaterial.new()
  water.shader=WATER
  water.set_shader_parameter("centre",sc.get_center().x)
  water.set_shader_parameter("breadth",sc.size.x/1.08)
  water.set_shader_parameter("festival",1. if art_index in [2,7] else 0.)
  plane(room,field(sc.get_center(),-.023),sc.size,water)
  for s in [-1,1]:
   block(room,field(sc.get_center()+Vector2(s*sc.size.x*.5,0),-.052),Vector3(.094,.144,sc.size.y),dark)
   block(room,field(sc.get_center()+Vector2(s*(sc.size.x*.5+.045),0),.012),Vector3(.032,.026,sc.size.y),chalk)
  gate=Node3D.new()
  room.add_child(gate)
  var desc=board.bridge
  gate.position=field(Vector2(desc.position.x,desc.get_center().y),.025)
  var wood=[]
  for c in [Color("d48537"),Color("f3a756"),Color("bf602c")]:
   var oc=ShaderMaterial.new()
   oc.shader=OAK
   oc.set_shader_parameter("stain",c)
   wood.append(oc)
  for j in (13 if desc.size.y>2. else 7):
   var div=13. if desc.size.y>2. else 7.
   var z=desc.size.y*((j+.5)/div-.5)
   block(gate,Vector3(desc.size.x*.50,-.020,z),Vector3(desc.size.x,.075,desc.size.y/div-.019),wood[j%3])
   for side in [.20,.84]:
    disc(gate,Vector3(desc.size.x*side,.034,z),.039,.021,brass)
  for s in [.116,.882]:
   block(gate,Vector3(desc.size.x*s,.038,0.),Vector3(.057,.029,desc.size.y),shade(Color("942317")))
   block(gate,Vector3(desc.size.x*s,.053,0.),Vector3(.017,.006,desc.size.y),brass)
  for s in [-.47,.47]:
   block(gate,Vector3(desc.size.x*.50,.023,desc.size.y*s),Vector3(desc.size.x,.041,.039),shade(Color("3a211b")))
  gate.rotation.z=.96
  var at=field(board.switch_pos,.010)
  var r=board.get("switch_r",.42)
  var plate=shade(Color("28544f"))
  var jet=shade(Color("153235"))
  var creme=shade(Color("ffe7b0"))
  disc(room,at,r+.056,.023,jet)
  disc(room,at+Vector3.UP*.015,r+.037,.015,brass)
  disc(room,at+Vector3.UP*.025,r-.017,.015,plate)
  disc(room,at+Vector3.UP*.041,r*.82,.016,creme)
  bronze_switch=disc(room,at+Vector3.UP*.057,r*.744,.020,shade(Color("cb7632"),.48,.32))
  bronze_switch.set_meta("no_batch",true)
  var grade=shade(Color("f5eee2") if board.get("switch_kind","player")=="relay" else Color("4dc8ec"))
  var inset=block(room,at+Vector3.UP*.082,Vector3(.296,.021,.296),jet)
  var key=block(room,at+Vector3.UP*.096,Vector3(.209,.012,.209),grade)
  for i in 8:
   var axis=Vector2.RIGHT.rotated(TAU*i*.125)
   disc(room,field(board.switch_pos+axis*r*.925,.052),.022,.016,creme)
   var lead=block(room,field(board.switch_pos+axis*r*.556,.087),Vector3(.029,.014,.071),creme)
   lead.rotation.y=-axis.angle()-PI*.5
 for i in board.bumpers.size():
  var a=board.bumpers[i]
  add_stone(a.at,a.r,i)
 for cup in chapter.goals:add_goal(cup,cup.get("color",1))
 garden()
 batch_static()
 etched.clear()
 for seal in board.get("runes",[]):
  var glaze=ShaderMaterial.new()
  glaze.shader=RUNE
  var code=physics.colors[physics.kinds.find(seal.who)]
  glaze.set_shader_parameter("seal",float(code))
  glaze.set_shader_parameter("tint",COLORS[code])
  glaze.set_shader_parameter("ink",DARK[code])
  glaze.set_shader_parameter("radius",float(seal.r))
  var marker=plane(room,field(seal.at,.024),Vector2.ONE*seal.r*2.,glaze)
  marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  etched.append(glaze)
 var shape=SphereMesh.new()
 shape.radius=P.R*1.115
 shape.height=P.R*2.23
 shape.radial_segments=36
 shape.rings=19
 for i in physics.p.size():
  var c=physics.colors[i]
  var a=ShaderMaterial.new()
  a.shader=MARBLE
  a.set_shader_parameter("seal",float(c))
  if i==0:a.set_shader_parameter("skin",float(player_skin))
  flashes.append(0.)
  a.set_shader_parameter("tint",COLORS[c])
  a.set_shader_parameter("dark",DARK[c])
  a.set_shader_parameter("inclusion",INNER[c])
  a.set_shader_parameter("surround",backdrop_texture)
  a.set_shader_parameter("warm",[.36,.12,.87][board.id])
  a.set_shader_parameter("white_vein",1. if physics.kinds[i]=="relay" else 0.)
  var sphere=mesh(room,shape,field(physics.p[i],P.R*1.04),a)
  sphere.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  ball_nodes.append(sphere)
  var dust=ShaderMaterial.new()
  dust.shader=CONTACT
  dust.set_shader_parameter("opacity",.62)
  shadow_nodes.append(plane(room,field(physics.p[i]+Vector2(.09,.045),.006),Vector2(1.006,.718),dust))
  sink.append(0.)
 # Reuse the same few footprint meshes during a strand of collisions.
 for i in 5:
  var paint=ShaderMaterial.new()
  paint.shader=SHIMMER
  var impact=plane(room,Vector3(0,.131,0),Vector2.ONE,paint)
  impact.visible=false
  glints.append({"node":impact,"age":1.,"length":1.})
 boards_made+=1
func visual_event(e):
 if glints.is_empty() or not is_instance_valid(room):return
 var kind=e[0]
 if not kind in ["hit","stone","bank","bridge","goal","splash"]:return
 var q=e[1]
 var idx=int(e[2])
 var amp=clampf(float(e[3])*.137,.26,1.)
 var f=glints[0]
 for entry in glints:
  if entry.age>f.age:f=entry
 var size=1.28+amp*.65
 var span=.32
 var family=0.
 var colour=Color("ffbd69")
 if idx>=0 and idx<flashes.size():
  flashes[idx]=amp
 match kind:
  "goal":
   span=.68
   size=3.08
   family=2.
   amp=1.
   colour=Color("ffde86")
  "splash":
   size=2.3
   span=.56
   amp=1.
   colour=Color("8cf8ff")
  "bridge":
   span=.52
   size=2.10
   amp=.88
   colour=Color("9af6bb")
  "hit":
   span=.26
   size=1.13+amp*.38
   amp*=.82
   colour=Color("ffe9a4")
  _:
   size*=.85
   amp*=.56
 f.age=0.
 f.length=span
 f.node.position=field(q,.13)
 f.node.scale=Vector3(size,1.,size)
 f.node.visible=true
 f.node.material_override.set_shader_parameter("age",0.)
 f.node.material_override.set_shader_parameter("tint",colour)
 f.node.material_override.set_shader_parameter("pressure",amp)
 f.node.material_override.set_shader_parameter("style",family)
func animate_wells(state,dt):
 for item in wells:
  var lit=true
  for i in range(1,state.p.size()):
   if state.kinds[i]==item.kind and not state.sunk[i]:
    lit=false
    break
  var new_level=move_toward(float(item.level),1. if lit else 0.,dt*3.4)
  if new_level!=item.level:
   item.level=new_level
   item.art.set_shader_parameter("settled",new_level)
   item.light.set_shader_parameter("brightness",(.16 if board.id<2 else .30)+.40*new_level)
 for entry in glints:
  if entry.age>=1.:continue
  entry.age=minf(1.,entry.age+dt/entry.length)
  entry.node.material_override.set_shader_parameter("age",entry.age)
  entry.node.visible=entry.age<1.
func show_frame(state,alpha,dt):
 if not is_instance_valid(room):return
 details_clock+=dt
 animate_wells(state,dt)
 for k in etched.size():etched[k].set_shader_parameter("caught",float((state.lit_stars&(1<<k))!=0))
 if is_instance_valid(bronze_switch):
  bronze_switch.material_override=shade(Color("afd7ad"),.38,.13) if state.bridge_open else shade(Color("c96220"),.48,.32)
 for i in lantern_points.size():
  var f=clampf(.78+.18*sin(details_clock*3.02+i*1.43)+.10*sin(details_clock*6.13+i),.67,1.09)
  lantern_points[i].light_energy=[.31,.27,.65][board.id]*f
 for detail in ring_parts:
  detail[0].material_override.set_shader_parameter("pulse",1. if state.get_left()==0 else .27+.19*sin(details_clock*2.5))
 if gate!=null:
  bridge_ratio=move_toward(bridge_ratio,float(state.bridge_open),dt*3.1)
  gate.rotation.z=lerpf(.96,0.,smoothstep(0.,1.,bridge_ratio))
 for i in state.p.size():
  var actor=ball_nodes[i]
  if flashes[i]>0.:
   flashes[i]=move_toward(float(flashes[i]),0.,dt*4.)
   actor.material_override.set_shader_parameter("pulse",flashes[i])
  var q=state.prev[i].lerp(state.p[i],alpha) if state.in_motion else state.p[i]
  if i==state.switch_index and state.switch_used and not state.in_motion:
   q=state.prev[i].lerp(state.p[i],smoothstep(0.,1.,bridge_ratio))
  var is_down=state.sunk[i]
  sink[i]=move_toward(sink[i],float(is_down),2.9*dt)
  var depth=sink[i]
  ball_nodes[i].visible=depth<.999
  ball_nodes[i].position=field(q,P.R*1.04-.515*smoothstep(0.,1.,depth))
  ball_nodes[i].scale=Vector3.ONE*(1.-depth*.43)
  shadow_nodes[i].visible=not is_down
  shadow_nodes[i].position=field(q+Vector2(.075,.039),.009)
  var roll=state.heading[i]
  var n=Vector3(roll.y,0.,-roll.x)
  actor.basis=Basis(n.normalized(),fmod(n.length(),TAU)).scaled(Vector3.ONE*(1.-depth*.43)) if n.length_squared()>.00001 else Basis.IDENTITY.scaled(Vector3.ONE*(1.-depth*.43))

const BELL=preload("res://art/bell_ring.gdshader")
const GLOW=preload("res://art/glow.gdshader")
func natural_foot():
 var ink=shade(Color("103139"))
 var wood=shade(Color("491e24"))
 var lacquer=shade(Color("90292a") if board.id==2 else Color("9e4425"))
 var red=shade(Color("bf4125"))
 var amber=shade(Color("d09143"),.35,.55)
 var gold=shade(Color("ffc360"),.37,.45)
 var jade_top=shade(Color("117168"))
 var jade_face=shade(Color("29544c"))
 var green=jade_face if board.id==0 else lacquer if board.id==1 else red
 if encore_trim:
  # In the encore the dark lip reads as an extension of the matching silk mat.
  var season=3 if art_index in [2,7] else board.id
  jade_top=shade([Color("238a74"),Color("19546b"),Color("3c527c"),Color("ad3e2f")][season])
  green=jade_top
  if season==2:gold=shade(Color("ffe8b4"),.37,.45)
 var a=ShaderMaterial.new()
 a.shader=CONTACT
 a.set_shader_parameter("ink",Color("183b3c"))
 a.set_shader_parameter("opacity",.98)
 plane(room,Vector3(.16,-.73,.4),Vector2(13.6,10.6),a)
 # Section: deep lacquer, an ivory line, a shadow gap, copper strip, jade inset.
 block(room,Vector3(0,-.454,0),Vector3(9.87,.10,7.49),ink)
 block(room,Vector3(0,-.394,0),Vector3(9.91,.036,7.52),amber)
 block(room,Vector3(0,-.29,0),Vector3(9.93,.179,7.54),wood)
 block(room,Vector3(0,-.236,0),Vector3(9.97,.146,7.57),green)
 block(room,Vector3(0,-.152,0),Vector3(10.,.021,7.58),gold)
 block(room,Vector3(0,-.11,0),Vector3(10.02,.078,7.60),ink)
 for side in [-1.,1.]:
  # Twin copper clouds guard each end of a red silk tie. Hand-modelled, no 2D overlay.
  for end in [-1.,1.]:
   var at=Vector2(side*4.953,end*2.924)
   for k in range(-3,4):
    var q=at+Vector2((.242-.043*abs(k))*side,k*.192)
    var r=.241 if k==0 else .181 if abs(k)==1 else .142 if abs(k)==2 else .082
    column(room,field(q,-.048),r+.065,r+.032,.146,ink,14)
    column(room,field(q,.043),r+.033,r,.041,amber,14)
    column(room,field(q,.069),r-.011,r-.033,.025,jade_top,14)
    if k==0:column(room,field(q,.090),r*.34,r*.25,.023,amber,6)
   var at2=at+Vector2(side*.251,0.)
   column(room,field(at2,-.21),.038,.038,.39,amber,8)
   pill(room,field(at2,-.384),red,.069)
   column(room,field(at2,-.507),.114,.042,.166,red,10)
   column(room,field(at2,-.543),.09,.081,.026,gold,10)
  var tying=Vector2(side*4.887,0.)
  for j in [-1.,1.]:
   for i in 5:
    var tie_at=tying+Vector2(.01*side,j*(.038+.101*i))
    var knot=block(room,field(tie_at,.121),Vector3(.19,.058,.035),red if i%2==0 else amber)
    knot.rotation.y=-.56*j*side
 for j in [-1.,1.]:
  var ledge=jade_top if board.id!=2 or encore_trim else lacquer
  for pair in [[0.,.275,.043,ink],[.018,.238,.087,ledge],[.088,.032,.096,gold],[-.079,.027,.11,amber]]:
   var offset=pair[0]
   var w=pair[1]
   var y=pair[2]
   block(room,Vector3(j*(4.846+offset),y-.092,0),Vector3(w,.184,7.59),pair[3])
   block(room,Vector3(0.,y-.092,j*(3.644+offset)),Vector3(9.93,.184,w),pair[3])
  for i in range(-8,9):
   var x=i*.50
   if i%8==0:
    var gold_node=column(room,Vector3(x,.112,j*3.638),.084,.058,.053,gold,4)
    gold_node.rotation.y=PI*.5
   else:
    block(room,Vector3(x,.096,j*3.642),Vector3(.192,.014,.018),amber)
   if abs(i)<=6:
    if i%6==0:column(room,Vector3(j*4.851,.112,x),.084,.058,.053,gold,4)
    else:block(room,Vector3(j*4.851,.096,x),Vector3(.018,.014,.192),amber)
  for s in [-1.,1.]:
   var at=Vector2(j*4.81,s*3.608)
   column(room,field(at,.073),.248,.21,.175,ink,8)
   column(room,field(at,.158),.219,.198,.063,amber,8)
   column(room,field(at,.213),.169,.153,.048,red,8)
   column(room,field(at,.246),.11,.078,.039,gold,6)
  if (board.has("bank_at") and j<0.) or (board.has("bank_edge") and j>0.):
   var spot=board.bank_at if j<0. else board.bank_edge
   for i in range(-4,5):
    var p=spot+Vector2(i*.133,j*.157)
    block(room,field(p,.137),Vector3(.126,.043,.215),light_gold() if i%2==0 else red)
   column(room,field(spot+Vector2(0,j*.172),.116),.247,.19,.112,wood,6)
   column(room,field(spot+Vector2(0,j*.172),.184),.161,.156,.079,gold,6)
   column(room,field(spot+Vector2(0,j*.172),.234),.107,.088,.059,red,4)
func light_gold():return shade(Color("ffe496"),.5,0,true)
func park_lantern(at,s=.90):
 var post=add_pier(at,s)
 var gl=ShaderMaterial.new()
 gl.shader=GLOW
 gl.set_shader_parameter("brightness",[.23,.31,.47][board.id])
 var ambience=OmniLight3D.new()
 post.add_child(ambience)
 ambience.position=Vector3(0,.636,.01)
 ambience.omni_range=2.37*s
 ambience.omni_attenuation=1.75
 ambience.light_color=Color("ffd192")
 ambience.light_energy=.8
 lantern_points.append(ambience)
 plane(room,at+Vector3(0,.014,.110),Vector2(1.56,1.43)*s,gl)
 return post
func leaf(parent,at,r,mat,turn=0.):
 var leaf=column(parent,at,r,r*.91,.028,mat,14)
 leaf.scale=Vector3(1.18,.61,.67)
 leaf.rotation.y=turn
 return leaf
func garden():
 for i in [-1,1]:
  park_lantern(Vector3(i*4.771,.019,-3.623),.629)
  if board.id==2:park_lantern(Vector3(i*4.781,.01,3.573),.80)
 for i in [-1,1]:
  for k in 3:
   var at=Vector2(i*(5.091+k*.17),3.38+.139*k)
   var mat=shade(Color("a4cbb6") if k%2 else Color("54a792"))
   var leaf_mat=shade(Color("245b4a"))
   leaf(room,field(at,-.451),.169+.019*k,leaf_mat,k*.832)
   leaf(room,field(at,-.431),.154+.019*k,mat,k*.832)
   if k==1:lotus_mark(at,.173,-.384,6,shade(Color("fed29d")))
var last_batch=[0,0]
func batch_static():
 var groups={}
 var count=0
 var base=room.global_transform.affine_inverse()
 for node in room.find_children("*","MeshInstance3D",true,false):
  if gate!=null and gate.is_ancestor_of(node):continue
  var mat=node.material_override
  if node.has_meta("no_batch"):continue
  if not mat is StandardMaterial3D and not (mat is ShaderMaterial and mat.has_meta("batchable_stone")):continue
  var key=mat.get_instance_id()
  if not groups.has(key):
   var tool=SurfaceTool.new()
   tool.begin(Mesh.PRIMITIVE_TRIANGLES)
   groups[key]=[tool,mat]
  var chunk=groups[key]
  var relative=base*node.global_transform
  for idx in node.mesh.get_surface_count():chunk[0].append_from(node.mesh,idx,relative)
  count+=1
  node.visible=false
  node.queue_free()
 for chunk in groups.values():
  var combo=mesh(room,chunk[0].commit(),Vector3.ZERO,chunk[1])
  if not chunk[1] is StandardMaterial3D or chunk[1].shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:
   combo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 last_batch=[count,groups.size()]


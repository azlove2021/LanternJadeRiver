extends SceneTree
## Generate actual material samples. No external art or postprocessing.
const Land=preload("res://Diorama.gd")
func _initialize():call_deferred("sample")
func sample():
 var view=SubViewport.new()
 view.size=Vector2i(384,384)
 view.transparent_bg=true
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.05
 camera.position=Vector3(0,0,4)
 view.add_child(camera)
 camera.current=true
 var sphere=MeshInstance3D.new()
 var shape=SphereMesh.new()
 shape.radius=1.
 shape.height=2.
 shape.radial_segments=96
 shape.rings=64
 sphere.mesh=shape
 var mat=ShaderMaterial.new()
 mat.shader=Land.MARBLE
 mat.set_shader_parameter("tint",Land.COLORS[0])
 mat.set_shader_parameter("dark",Land.DARK[0])
 mat.set_shader_parameter("inclusion",Land.INNER[0])
 mat.set_shader_parameter("surround",preload("res://art/riverland.png"))
 sphere.material_override=mat
 view.add_child(sphere)
 for id in [5,6,7]:
  mat.set_shader_parameter("skin",float(id))
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var img=view.get_texture().get_image()
  var rc=img.save_png("res://art/skin%d.png"%id)
  print("SAMPLE ",id," ",img.get_size()," save=",rc)
 view.queue_free()
 await process_frame
 quit()

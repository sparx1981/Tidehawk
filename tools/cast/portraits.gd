extends SceneTree
# Photographs the five leaders for the radio and the map, and the two stencils of tools/graffiti/paint.py.
# Needs a display:  godot --path . --resolution 512x512 -s tools/cast/portraits.gd -- OUTDIR/
const Cast=preload("res://cast.gd")
const Airframe=preload("res://airframe.gd")
# Turn of the body, height of the face, and the color behind them.
const SITTING=[[.34,1.40,"6e4a24"],[-.34,1.45,"21424e"],[.30,1.36,"2e3458"],[-.36,1.45,"382a48"],[.34,1.36,"4a2420"]]
var world:Node3D
var cam:Camera3D
var air:Environment

func _initialize(): call_deferred("go")

func lamp(turn:Vector3,power:float,tint:Color) -> DirectionalLight3D:
 var l=DirectionalLight3D.new()
 l.rotation=turn
 l.light_energy=power
 l.light_color=tint
 l.shadow_enabled=power>1.
 l.directional_shadow_max_distance=8.
 world.add_child(l)
 return l

func shoot(path:String):
 for i in 4: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path)

func go():
 var out:String=OS.get_cmdline_user_args()[0]
 world=Node3D.new()
 world.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 root.add_child(world)
 root.msaa_3d=Viewport.MSAA_4X
 cam=Camera3D.new()
 cam.fov=12.5
 world.add_child(cam)
 var sky=WorldEnvironment.new()
 air=Environment.new()
 air.background_mode=Environment.BG_COLOR
 air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 air.ambient_light_color=Color("b9c6d6")
 air.ambient_light_energy=.42
 air.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 sky.environment=air
 world.add_child(sky)
 var key=lamp(Vector3(-.50,-.72,0.),1.9,Color("ffe3c2"))
 var rim=lamp(Vector3(-.35,2.5,0.),1.5,Color("a9c8ff"))
 for i in 5:
  var who=Cast.person(world,"chief",i,0.)
  who.lod_bias=8.
  Cast.finer(who,load(Cast.face_path(Cast.card(who))))
  who.rotation.y=PI+SITTING[i][0]
  air.background_color=Color(SITTING[i][2])
  cam.position=Vector3(0.,SITTING[i][1],2.35)
  cam.look_at(Vector3(0.,SITTING[i][1]-.01,0.))
  Cast.step(who,0.,0.,0.,0.)
  await shoot(out+"leader%d.png"%i)
  if i==4:
   # One hard lamp from the side for the stencil.
   air.background_color=Color.WHITE
   air.ambient_light_energy=.10
   air.tonemap_mode=Environment.TONE_MAPPER_LINEAR
   rim.hide()
   key.rotation=Vector3(-.55,-.95,0.)
   key.light_color=Color.WHITE
   key.light_energy=2.6
   who.rotation.y=PI+.12
   cam.fov=15.
   await shoot(out+"stencil_general.png")
  who.queue_free()
 # The helicopter from the side, in black.
 world.queue_free()
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 g.state=""
 for c in g.find_children("*","CanvasLayer",true,false): c.hide()
 g.hud.hide()
 g.touch.hide()
 var ink=StandardMaterial3D.new()
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ink.albedo_color=Color.BLACK
 g.craft.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 g.craft.position=Vector3(0.,400.,0.)
 g.craft.rotation=Vector3.ZERO
 for n in g.craft.find_children("*","MeshInstance3D",true,false):
  n.material_override=ink
  n.layers=1<<18
 var eye=Camera3D.new()
 eye.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 root.add_child(eye)
 eye.cull_mask=1<<18
 eye.fov=19.5
 eye.environment=air
 eye.position=Vector3(-34.,400.3,1.6)
 eye.look_at(Vector3(0.,400.3,1.6))
 eye.current=true
 await shoot(out+"stencil_craft.png")
 g.queue_free()
 await process_frame
 print("DONE")
 quit()

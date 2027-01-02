extends SceneTree

func _initialize():
 call_deferred("simulate")

func simulate():
 var game=load("res://main.tscn").instantiate()
 game.preferences.path=""
 game.checkpoint_path=""
 game.camera_settings_path=""
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 var pad_count=0
 var rib_count=0
 for child in game.get_children():
  if not child is MultiMeshInstance3D: continue
  var batch=child.multimesh
  if batch.mesh is CylinderMesh and child.material_override==game.material("ffe1a2",true):
   assert(batch.instance_count==8)
   var pad_center=batch.get_instance_transform(0).origin-Vector3.RIGHT*2.68
   for i in batch.instance_count:
    assert(is_equal_approx(batch.get_instance_transform(i).origin.distance_to(pad_center),2.68))
   pad_count+=1
  elif batch.mesh is BoxMesh and child.material_override in [game.material("88462d"),game.material("395463"),game.material("997849")]:
   assert(batch.instance_count==9)
   rib_count+=1
 assert(pad_count==game.SITES.size()+1 and rib_count==pad_count*3)
 print("PASS eight pad lights and three cargo rib batches per starter island")
 # A static footprint should have a smooth falloff and leave distant soil alone.
 var contact=load("res://contact.gd").new()
 contact.stamp(Vector3.ZERO,Vector2.ONE,1.,.6)
 var mask_origin=Vector2i(contact.ORIGIN)
 var core=contact.mask.get_pixelv(mask_origin).r
 var edge=contact.mask.get_pixelv(mask_origin+Vector2i(15,0)).r
 assert(core<edge and edge<1. and contact.mask.get_pixelv(mask_origin+Vector2i(26,0)).r==1.)
 contact.stamp(Vector3.ZERO,Vector2.ONE,.4,.3,false)
 assert(contact.mask.get_pixelv(mask_origin).r==core)
 assert(game.sea_material.get_shader_parameter("swell").get_width()==512)
 var bank=Image.create(9,5,false,Image.FORMAT_R8)
 bank.fill(Color(.6,0.,0.))
 bank.fill_rect(Rect2i(0,0,4,5),Color(.9,0.,0.))
 var profile=load("res://shore_profile.gd").bake(bank,.57)
 assert(profile.get_pixel(3,2).g<0. and profile.get_pixel(4,2).g>0.)
 assert(is_equal_approx(profile.get_pixel(7,2).g,profile.get_pixel(7,1).g))
 assert(absf(profile.get_pixel(7,2).g-profile.get_pixel(6,2).g-.57)<.003)
 assert(profile.get_pixel(4,2).b>.99 and absf(profile.get_pixel(4,2).a)<.001)
 assert(game.sea_material.get_shader_parameter("shore_profile").get_size()==Vector2(game.WorldZones.GRID_SIZE))
 assert(game.sun.global_basis.z.y>0.)
 game.update_view(.016)
 assert(game.leaves.get_shader_parameter("wash_frame").is_equal_approx(game.atmosphere.wash_frame))
 assert(game.heat_haze.count==2 and game.heat_haze.copy.rect.has_area())
 assert(game.heat_haze.get_viewport_rect().encloses(game.heat_haze.copy.rect))
 print("PASS contact falloff, beach distance field, swell texture and palm downwash binding")
 assert(game.release_label(0).contains("VERSION") and game.release_history.size()>=2)
 var notes=InputEventScreenTouch.new()
 notes.pressed=true
 notes.position=game.changelog_button_rect().get_center()
 game._input(notes)
 assert(game.state=="TIDEHAWK" and game.changelog_open)
 notes.position=game.changelog_page_rect(1).get_center()
 game._input(notes)
 assert(game.changelog_page==1 and game.changelog_open)
 var newer=InputEventJoypadButton.new()
 newer.button_index=JOY_BUTTON_DPAD_LEFT
 newer.pressed=true
 game._input(newer)
 assert(game.changelog_page==0)
 var close_notes=InputEventJoypadButton.new()
 close_notes.button_index=JOY_BUTTON_B
 close_notes.pressed=true
 game._input(close_notes)
 assert(game.state=="TIDEHAWK" and not game.changelog_open)
 var start=InputEventJoypadButton.new()
 start.button_index=JOY_BUTTON_A
 start.pressed=true
 game._input(start)
 assert(game.state=="")
 var open_notes=InputEventKey.new()
 open_notes.keycode=KEY_C
 open_notes.pressed=true
 game.state="PAUSED"
 game._input(open_notes)
 assert(game.changelog_open)
 open_notes.keycode=KEY_ESCAPE
 game._input(open_notes)
 assert(game.state=="PAUSED" and not game.changelog_open)
 game.state=""
 print("PASS version label, changelog paging, touch, keyboard and controller menu input")
 var saved_view="user://tidehawk-test-flight-view.cfg"
 game.camera_settings_path=saved_view
 var original_position:Vector3=game.craft.position
 var original_yaw:float=game.craft.rotation.y
 var camera_port:Vector3=game.WorldZones.POSITIONS[game.WorldZones.PORT_SOVEREIGN]+Vector3(151.,6.,112.)
 game.craft.position=camera_port
 game.craft.rotation.y=PI*.5
 var camera_tap=InputEventScreenTouch.new()
 camera_tap.pressed=true
 camera_tap.position=game.camera_button_rect().get_center()
 game._input(camera_tap)
 assert(game.camera_mode==game.CameraMode.CHASE and game.state=="" and game.fingers.is_empty())
 var camera_drag=InputEventScreenDrag.new()
 camera_drag.position=Vector2(151.,580.)
 game._input(camera_drag)
 assert(game.fingers.is_empty())
 game.update_camera(.016)
 assert(game.cam.position.x>camera_port.x+8. and game.cam.position.y>camera_port.y)
 assert(game.reflected.fov==game.cam.fov and game.reflected.position==game.cam.position*Vector3(1.,-1.,1.))
 assert(game.sea.position==Vector3(camera_port.x,0.,camera_port.z))
 var camera_key=InputEventKey.new()
 camera_key.keycode=KEY_V
 camera_key.pressed=true
 game._input(camera_key)
 game.update_camera(.016)
 assert(game.camera_mode==game.CameraMode.NOSE and game.cam.position.x<camera_port.x-2.)
 assert(game.cam.fov>52. and game.cam.global_basis.z.x>.9)
 var edges=Rect2(50.,150.,1180.,500.)
 var behind:Vector2=game.guide_position(camera_port+Vector3(12.,0.,-15.),edges)
 assert(behind.y==edges.end.y and behind.x>edges.get_center().x)
 camera_key.echo=true
 game._input(camera_key)
 assert(game.camera_mode==game.CameraMode.NOSE)
 game.camera_mode=game.CameraMode.TACTICAL
 game.load_camera_mode()
 assert(game.camera_mode==game.CameraMode.NOSE)
 var camera_button=InputEventJoypadButton.new()
 camera_button.button_index=JOY_BUTTON_RIGHT_STICK
 camera_button.pressed=true
 game.state="WORLD MAP"
 game._input(camera_button)
 assert(game.camera_mode==game.CameraMode.NOSE and game.state=="WORLD MAP")
 game.state=""
 game._input(camera_button)
 assert(game.camera_mode==game.CameraMode.TACTICAL)
 DirAccess.remove_absolute(saved_view)
 game.camera_settings_path=""
 game.craft.position=original_position
 game.craft.rotation.y=original_yaw
 game.update_camera(.016)
 print("PASS three camera modes, touch capture, keyboard, R3, saved view, reflection and guide projection")
 # Project physical input against the screen axes, including chase lag.
 for mode in [game.CameraMode.TACTICAL,game.CameraMode.CHASE,game.CameraMode.NOSE]:
  game.camera_mode=mode
  game.craft.rotation.y=PI/2.
  game.camera_heading=-PI/4.
  game.update_camera(.016)
  for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2(.5,-.5)]:
   var projected:Vector3=game.cam.global_basis.x*axis.x+game.cam.global_basis.z.slide(Vector3.UP).normalized()*axis.y
   assert(game.view_axis(axis).distance_to(Vector2(projected.x,projected.z))<.001)
  if mode!=game.CameraMode.TACTICAL:
   game.capture_touch(28,game.stick_center(0)+Vector2.DOWN*game.THROW)
   for tick in 10: game.controls(1./60.)
   assert(is_equal_approx(game.craft.rotation.y,PI/2.))
   game.capture_touch(29,game.stick_center(1)+Vector2.RIGHT*game.THROW)
   game.controls(1./60.)
   assert(game.craft.rotation.y<PI/2.)
   game.fingers.clear()
   game.speed=Vector3.ZERO
   game.motion.vertical_speed=0.
   game.motion.turning=0.
 game.camera_mode=game.CameraMode.TACTICAL
 game.craft.position=original_position
 game.craft.rotation=Vector3(0.,original_yaw,0.)
 game.update_camera(.016)
 print("PASS view-relative movement, reverse without spinning and touch yaw")
 var weather=game.weather
 game.sky.reset(game.sky.AFTERNOON)
 game.update_view(.001)
 assert(weather.strength_at(Vector2(game.HOME.x,game.HOME.z))==0. and not weather.rain.visible)
 var front_center:Vector2=weather.center
 var leading_edge:float=weather.strength_at(front_center+Vector2(375.,0.))
 assert(leading_edge>0. and leading_edge<weather.strength_at(front_center))
 assert(weather.strength_at(front_center+Vector2(525.,0.))==0.)
 game.craft.position=Vector3(front_center.x,10.,front_center.y)
 game.update_view(.05)
 assert(weather.rain.visible and weather.intensity>.7 and weather.sun.light_energy<1.15)
 assert(weather.rain.multimesh.instance_count==weather.RAIN_COUNT)
 assert(weather.rain.position.is_equal_approx(game.cam.position) and game.atmosphere.weather_wind.length()>1.)
 var rain_time:float=weather.elapsed
 var rain_center:Vector2=weather.center
 game.state="WORLD MAP"
 game.update_view(.05)
 assert(weather.elapsed==rain_time and weather.center==rain_center)
 game.state=""
 game.craft.position=original_position
 game.update_view(.05)
 assert(weather.elapsed>rain_time and weather.center.distance_to(rain_center)>0.)
 assert(weather.intensity==0. and not weather.rain.visible and absf(weather.sun.light_energy-1.82)<.01)
 assert(game.atmosphere.weather_wind==Vector2.ZERO)
 print("PASS moving squall, spatial falloff, lighting, bounded rain, wind and map pause")
 assert(game.WorldZones.NAMES.size()==16 and game.WorldZones.TERRITORIES.size()==6)
 assert(game.starter_landmarks.size()==3)
 for landmark in game.starter_landmarks:
  assert(landmark.get_child(0).mesh.surface_get_arrays(0)[0].size()>900 and landmark.position.y>=.04)
 var map=InputEventKey.new()
 map.keycode=KEY_M
 map.pressed=true
 game._input(map)
 assert(game.state=="WORLD MAP" and game.fingers.is_empty())
 var goal_key=InputEventKey.new()
 goal_key.pressed=true
 goal_key.keycode=KEY_TAB
 game.atlas.select(game,game.WorldZones.FIRST_HIGHLAND)
 game._input(goal_key)
 assert(game.atlas.selection==game.goal_rank())
 game._input(map)
 assert(game.state=="")
 assert(not game.world_zones.discovered[1])
 game.world_zones.scan(game.SITES[0])
 assert(game.world_zones.discovered[1] and not game.world_zones.discovered[2])
 print("PASS world roster, map input and proximity discovery")
 var touch=InputEventScreenTouch.new()
 touch.pressed=true
 touch.position=Vector2(244,game.hud.size.y-143)
 game._input(touch)
 game.controls(.05)
 assert(game.speed.x>0)
 game.fingers.clear()
 game.speed=Vector3.ZERO
 game.craft.position=Vector3(0,5,0)
 game.craft.rotation.y=0.
 var grid=game.atmosphere.waves
 grid.advance(.05,game.craft.position,0.)
 # Calm water: the window only follows the helicopter once something stirs it.
 grid.splash(Vector3.ZERO,.8)
 var center=grid.index(Vector3.ZERO)
 assert(grid.current[center]<-.7)
 grid.advance(.045,game.craft.position,0.)
 assert(grid.current[center+1]!=0.)
 var amplitude=grid.current[center]
 grid.recenter(Vector3(7,5,0))
 assert(is_equal_approx(grid.current[grid.index(Vector3.ZERO)],amplitude))
 grid.recenter(game.HOME)
 grid.splash(game.HOME,.84)
 assert(grid.current[grid.index(game.HOME)]==0.)
 grid.recenter(game.craft.position)
 var time=Time.get_ticks_usec()
 for j in 36: grid.solve(grid.index(Vector3.ZERO),.9)
 print("Water solver ms per step: ",(Time.get_ticks_usec()-time)/36000.)
 # Calm rows may be skipped only when the dense and sparse solvers agree.
 var dense=load("res://waves.gd").new()
 dense.setup(game.sea_material.duplicate(),game.elevation,Vector3.ZERO,game.WorldZones.GRID_ORIGIN)
 var sparse=load("res://waves.gd").new()
 sparse.setup(game.sea_material.duplicate(),game.elevation,Vector3.ZERO,game.WorldZones.GRID_ORIGIN)
 for field in [dense,sparse]:
  field.splash(Vector3(-4,0,3),.83)
 for tick in 16:
  dense.left.fill(1)
  dense.right.fill(dense.SIDE-2)
  for field in [dense,sparse]:
   field.advance(.045,Vector3(6 if tick>8 else 0,5,0),.93,3.85,Vector2(.61,-.24))
  assert(dense.current==sparse.current)
 print("PASS sparse propagation matches dense reference across grid shifts")
 var arm=game.weapons
 game.craft.rotation.y=PI*.5
 game.capture_touch(1,game.weapon_center(game.TouchRole.ROCKET))
 game.controls(.05)
 assert(arm.missiles.size()==1 and game.rockets==7)
 assert(not game.locked and game.aim_point.y==0.)
 var strike=game.aim_point
 game.resolve_impacts(.05)
 assert(arm.missiles.size()==1 and arm.particles.size()>0)
 for t in 16: game.resolve_impacts(.05)
 assert(arm.missiles.is_empty() and grid.current[grid.index(strike)]<-.7)
 assert(arm.sheets.size()==1)
 assert(arm.particles.size()<=arm.LIMIT)
 game.reload_time=0
 game.controls(.05)
 assert(game.rockets==7)
 game.fingers.clear()
 game.controls(.05)
 arm.update_particles(2.)
 assert(arm.particles.is_empty() and arm.flashes.is_empty() and arm.sheets.is_empty())
 game.rockets=8
 game.craft.position=game.SITES[0]+Vector3(-10,5,-1)
 game.craft.rotation.y=-PI*.5
 game.cooldown=0
 game.capture_touch(1,game.weapon_center(game.TouchRole.GUN))
 game.controls(.05)
 var first=game.guns[0]
 assert(first.hp==6 and first.pending==1)
 game.resolve_impacts(.05)
 assert(first.hp==6)
 game.resolve_impacts(.1)
 assert(first.hp==5 and first.pending==0)
 game.fingers.clear()
 game.controls(.05)
 print("PASS wet/dry impacts, moving grid, held trigger, delayed cannon and rocket hits")
 for i in 3:
  game.craft.position=game.SITES[i]+Vector3.UP*5
  game.mission(2)
  assert(game.stage==i)
  game.capture_touch(1,game.weapon_center(game.TouchRole.ROCKET))
  for j in 2:
   game.reload_time=0
   for n in 12:
    game.controls(.05)
    if arm.missiles.size()>0: break
   assert(arm.missiles.size()==1)
   var launched=arm.missiles[0]
   assert(launched.heavy and launched.target.hp>0 and launched.target.pending==6)
   assert(not game.clear_zone())
   for t in 20:
    arm.update_particles(.05)
    game.resolve_impacts(.05)
   assert(launched.target.hp==0 and launched.target.pending==0)
  assert(game.clear_zone())
  game.mission(1.)
  assert(game.stage==i)
  game.mission(.7)
  assert(game.stage==i+1)
 assert(game.rockets==2 and game.world_zones.destroyed.size()==6)
 game.craft.position=game.SITES[0]+Vector3.UP*5
 game.hp=63.
 game.fuel=51.
 game.speed=Vector3(6.,0.,0.)
 game.mission(.1)
 assert(game.active_service==-1 and game.rockets==2)
 game.speed=Vector3.ZERO
 game.mission(.1)
 assert(game.active_service==1 and game.rockets==8 and game.hp>63. and game.fuel>51.)
 game.craft.position=game.HOME+Vector3.UP*5
 game.mission(2)
 assert(game.state=="CREW RECOVERED" and game.rockets==8)
 game.craft.position=Vector3.ZERO
 game.state=""
 game.hp=0
 game.mission(.05)
 go_down(game)
 assert(game.state=="AIRCRAFT LOST")
 game.mayday.reset(game)
 game.impacts.reset()
 var fx=game.atmosphere
 assert(fx.plumes.size()==6)
 game.craft.position=Vector3(0,5,0)
 game.craft.rotation=Vector3.ZERO
 fx.update_effects(.1,game.craft,Vector3.ZERO)
 var hover=fx.wash_frame
 assert(fx.trail[5].is_equal_approx(Vector4(hover.x,hover.y,hover.z,0.)))
 assert(hover.x > 0. and hover.w > .75)
 for i in 45:
  game.craft.position.x+=8./60.
  fx.update_effects(1./60.,game.craft,Vector3(8.,0,0))
 var moving=fx.wash_frame
 assert(moving.x<game.craft.position.x and moving.w<hover.w)
 assert(fx.trail[0].x>fx.trail[1].x and fx.trail[1].w>0.)
 var old_packet=fx.trail[1]
 var clock=fx.sample_clock
 var advected=fx.wash_advection
 fx.elapsed=95.
 fx.update_effects(.01,game.craft,Vector3.ZERO)
 assert(fx.wash_frame.x>moving.x and fx.wash_frame.x-moving.x<.18)
 assert(fx.sample_clock>clock and fx.trail[1]==old_packet)
 assert(absf(fx.wash_frame.x-game.craft.position.x)<=1.201)
 assert(fx.wash_advection.distance_to(advected)<.008)
 assert(game.sea_material.get_shader_parameter("wash_advection").is_equal_approx(fx.wash_advection))
 assert(game.sea_material.get_shader_parameter("wash_frame").is_equal_approx(fx.wash_frame))
 assert(fx.wash.material_override.get_shader_parameter("wash_frame").is_equal_approx(fx.wash_frame))
 fx.update_effects(.09,game.craft,Vector3.ZERO)
 assert(fx.trail[2]==old_packet)
 game.craft.rotation.z=.2
 fx.update_effects(.12,game.craft,Vector3(5.5,0,0))
 assert(fx.wash_frame.x>moving.x)
 game.craft.position.y=24.
 fx.update_effects(0.,game.craft,Vector3.ZERO)
 assert(is_zero_approx(fx.wash_frame.w))
 game.craft.position.y=5.
 fx.update_effects(0.,game.craft,Vector3.ZERO)
 assert(fx.beam.position.y<game.craft.position.y)
 assert(fx.plumes[0].light.light_energy<5.)
 var plume=fx.plumes[0]
 var source:Vector3=plume.source
 game.craft.position=source+Vector3(-2.,4.9,0.)
 for i in 26: game.update_view(1./60.)
 assert(plume.stir>.5 and plume.bend.length()>.95)
 assert(plume.volume.material_override.get_shader_parameter("plume_bend").is_equal_approx(plume.bend))
 var bend:Vector2=plume.bend
 game.craft.position=Vector3(0,5,0)
 fx.update_effects(.12,game.craft,Vector3.ZERO)
 assert(plume.bend.length()<bend.length() and plume.bend.length()>.1)
 var before=fx.plumes[0].age
 fx.update_effects(0.,game.craft,Vector3.ZERO)
 assert(fx.plumes[0].age==before)
 fx.update_effects(14.,game.craft,Vector3.ZERO)
 assert(fx.plumes.is_empty())
 print("PASS projected wake, moving trail, altitude fade, rotor-driven smoke and plume lifetime")
 # A fresh session reads only the versioned checkpoint and restores its completed sites.
 var fixture="user://checkpoint-test-%d.json"%Time.get_ticks_usec()
 var legacy=FileAccess.open(fixture,FileAccess.WRITE)
 legacy.store_string('{"version":1,"rescued":1,"completed":false,"discovered":[true,false,false,false]}')
 legacy.close()
 var migration=game.WorldZones.new()
 assert(migration.read_checkpoint(fixture)=={"rescued":1,"completed":false})
 assert(migration.destroyed.size()==2)
 game.world_zones.destroyed={game.guns[2].id:true}
 assert(game.world_zones.write_checkpoint(fixture,0,false)==OK)
 assert(game.world_zones.write_checkpoint(fixture,1,false)==OK)
 var reader=game.WorldZones.new()
 assert(reader.read_checkpoint(fixture)=={"rescued":1,"completed":false})
 assert(reader.discovered[1] and reader.service_pad_at(game.SITES[0],1)==1)
 assert(reader.service_pad_at(game.SITES[1],1)==-1)
 game.checkpoint_path=fixture
 game.stage=0
 game.guns[0].hp=6
 game.guns[0].node.show()
 game.guns[2].hp=6
 game.guns[2].node.show()
 game.guns[3].hp=6
 game.guns[3].node.show()
 game.survivors[0].show()
 game.restore_checkpoint()
 assert(game.stage==1 and game.guns[0].hp==0 and not game.survivors[0].visible)
 assert(game.guns[2].hp==0 and game.guns[2].wreck.visible and not game.guns[2].node.visible)
 assert(game.guns[3].hp==6 and game.guns[3].node.visible)
 game.guns[3].hp=0
 game.guns[3].node.hide()
 var invalid=FileAccess.open(fixture,FileAccess.WRITE)
 invalid.store_string('{"version":1,"rescued":-1}')
 invalid.close()
 assert(reader.read_checkpoint(fixture).is_empty())
 DirAccess.remove_absolute(fixture)
 print("PASS checkpoint migration, individual wreck restoration, invalid data recovery and pad services")
 game.checkpoint_path=""
 game.hp=80.
 game.fuel=80.
 game.craft.position=game.HOME+Vector3.UP*5.
 game.speed=Vector3.ZERO
 game.winch=0.
 game.state="WORLD MAP"
 assert(not game.travel_to(2))
 game.winch=.5
 assert(not game.travel_to(1))
 game.winch=0.
 game.shots.append([])
 assert(not game.travel_to(1))
 game.shots.clear()
 game.guns[0].hp=6
 assert(not game.travel_to(1))
 game.guns[0].hp=0
 game.speed=Vector3(4.,0,0)
 assert(not game.travel_to(1))
 game.speed=Vector3.ZERO
 assert(game.travel_blocker(1).is_empty())
 var select_pad=InputEventScreenTouch.new()
 select_pad.pressed=true
 game.atlas.visit(game,0)
 game.atlas.settle()
 select_pad.position=game.atlas.marker(game,1)
 game._input(select_pad)
 select_pad.pressed=false
 game._input(select_pad)
 assert(game.atlas.selection==1 and game.state=="WORLD MAP")
 var travel=InputEventJoypadButton.new()
 travel.pressed=true
 travel.button_index=JOY_BUTTON_A
 game._input(travel)
 assert(game.state=="" and game.craft.position.is_equal_approx(game.SITES[0]+Vector3.UP*5.))
 assert(game.active_service==1 and game.stage==1 and game.speed==Vector3.ZERO)
 assert(game.suppress_map_confirm)
 game.controls(.01)
 assert(not game.suppress_map_confirm)
 game.stage=2
 game.state="WORLD MAP"
 assert(not game.travel_to(2))
 assert(game.travel_to(0) and game.craft.position.is_equal_approx(game.HOME+Vector3.UP*5.))
 var pin_save="user://waypoint-test-%d.json"%Time.get_ticks_usec()
 game.checkpoint_path=pin_save
 game.atlas.open(game)
 game.atlas.glide(game,Vector2(-1800.,-4600.),.16)
 game.atlas.settle()
 var spot=Vector2(-2200.,-5050.)
 var ground_tap=InputEventScreenTouch.new()
 ground_tap.pressed=true
 ground_tap.index=3
 ground_tap.position=game.atlas.screen(game,spot)
 game._input(ground_tap)
 ground_tap.pressed=false
 game._input(ground_tap)
 assert(game.atlas.selection==-1 and game.atlas.cursor.distance_to(spot)<.05)
 var zoom_before:float=game.atlas.zoom
 var zoom=InputEventJoypadButton.new()
 zoom.pressed=true
 zoom.button_index=JOY_BUTTON_RIGHT_SHOULDER
 game._input(zoom)
 game.atlas.settle()
 assert(game.atlas.zoom>zoom_before and game.atlas.cursor.distance_to(spot)<.05)
 assert(game.atlas.world(game,game.atlas.screen(game,spot)).distance_to(spot)<.05)
 var mission_before=game.goal()
 var pin_key=InputEventJoypadButton.new()
 pin_key.pressed=true
 pin_key.button_index=JOY_BUTTON_X
 game._input(pin_key)
 assert(game.world_zones.waypoint.distance_to(spot)<.05 and game.goal()==mission_before)
 var pin_reader=game.WorldZones.new()
 assert(pin_reader.read_checkpoint(pin_save).rescued==2 and pin_reader.waypoint.distance_to(spot)<.05)
 var previous_pan:Vector2=game.atlas.focus
 ground_tap.position=game.hud.size*.5
 ground_tap.pressed=true
 game._input(ground_tap)
 var drag=InputEventScreenDrag.new()
 drag.index=3
 drag.position=ground_tap.position+Vector2(65.,50.)
 drag.relative=Vector2(65.,50.)
 game._input(drag)
 ground_tap.position=drag.position
 ground_tap.pressed=false
 game._input(ground_tap)
 assert(game.atlas.focus!=previous_pan and game.atlas.cursor.distance_to(spot)<.05)
 var clear_tap=InputEventScreenTouch.new()
 clear_tap.pressed=true
 clear_tap.position=game.atlas.pin_rect(game).get_center()
 game._input(clear_tap)
 assert(game.world_zones.waypoint==null and not pin_reader.read_checkpoint(pin_save).is_empty() and pin_reader.waypoint==null)
 assert(game.WorldZones.decode_waypoint([999999.,0.])==null)
 DirAccess.remove_absolute(pin_save)
 game.checkpoint_path=""
 print("PASS pan, zoom, touch positioning, controller waypoints, clear, and waypoint persistence")
 print("PASS selectable pads, safe HQ links, locked-zone and combat travel guards")
 # Survey progress is ordered, requires a steady hover and survives a reload.
 var zones=game.WorldZones
 var first_survey:int=zones.FIRST_SURVEY
 var western:Vector3=zones.POSITIONS[first_survey]
 var far_west:Vector3=zones.POSITIONS[zones.DUSTBOWL]
 for rank in range(first_survey,zones.POSITIONS.size()):
  var point:Vector3=zones.POSITIONS[rank]
  assert(game.height(point.x,point.z)>.8)
  game.atlas.visit(game,rank)
  game.atlas.settle()
  assert(Rect2(0.,game.atlas.BAR,game.hud.size.x,game.atlas.card_rect(game).position.y-game.atlas.BAR).has_point(game.atlas.marker(game,rank)))
 assert(game.travel_blocker(first_survey)=="Reach this survey beacon by flying.")
 game.craft.position=far_west+Vector3.UP*5.
 game.controls(.05)
 assert(game.craft.position.x==far_west.x)
 grid.recenter(Vector3(-224,0,5))
 var offshore=Vector3(-246,0,-11)
 var shoreline=far_west
 var dry=grid.index(shoreline)
 var wet=grid.index(offshore)
 assert(dry>=0 and grid.wet[dry]>=204 and wet>=0 and grid.wet[wet]<204)
 assert(fx.ground_at(Vector2(far_west.x,far_west.z))>.8)
 var route=game.Terrain.ROAD
 for dry_route in [route,game.Terrain.WETLAND_ROAD]:
  for i in range(1,dry_route.size()):
   for fraction in [0.,.25,.5,.75,1.]:
    var road_point:Vector2=dry_route[i-1].lerp(dry_route[i],fraction)
    assert(game.height(road_point.x,road_point.y)>.55)
 var tidal_x=-102.
 var tidal=Vector3(tidal_x,0.,game.Terrain.river_z(tidal_x))
 grid.recenter(tidal)
 assert(grid.wet[grid.index(tidal)]<204)
 grid.splash(tidal,.9)
 assert(grid.current[grid.index(tidal)]<-.8)
 grid.recenter(Vector3(-224,0,5))
 dry=grid.index(shoreline)
 wet=grid.index(offshore)
 var ridge=Vector2(-155,-39)
 assert(fx.ground_at(ridge)>8.)
 game.craft.position=Vector3(ridge.x,5.,ridge.y)
 game.motion.vertical_speed=0.
 game.advance_flight(Vector2.ZERO,1./60.)
 assert(game.craft.position.y>5. and game.craft.position.y<5.5)
 for i in 90: game.advance_flight(Vector2.ZERO,1./60.)
 game.controls(.05)
 assert(game.craft.position.y>=fx.ground_at(ridge)+2.89)
 game.craft.position=far_west+Vector3.UP*5.
 grid.splash(shoreline,1.)
 grid.splash(offshore,1.)
 assert(grid.current[dry]==0. and grid.current[wet]<-.8)
 var survey_save=FileAccess.open(fixture,FileAccess.WRITE)
 survey_save.store_string('{"version":2,"rescued":3,"completed":true,"discovered":[true,true,true,true],"destroyed":[]}')
 survey_save.close()
 game.checkpoint_path=fixture
 game.restore_checkpoint()
 assert(game.survey_rank()==first_survey and game.world_zones.discovered.size()==zones.POSITIONS.size())
 game.mission(2.)
 assert(game.world_zones.surveyed==0)
 game.craft.position=western+Vector3.UP*5.
 game.speed=Vector3(4,0,0)
 game.mission(2.)
 assert(game.survey_hold==0.)
 game.speed=Vector3.ZERO
 game.mission(1.)
 assert(game.world_zones.surveyed==0 and game.survey_hold>0.)
 game.craft.position+=Vector3.RIGHT*4.
 game.mission(.2)
 assert(game.survey_hold==0.)
 game.craft.position=western+Vector3.UP*5.
 game.mission(1.7)
 assert(game.survey_rank()==first_survey+1 and game.world_zones.discovered[first_survey])
 # The Dustbowl contract can be interrupted and completed alongside the survey route.
 assert(game.recorder.visible and game.recorder.position.y>.35)
 var old_v3=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 old_v3.version=3
 old_v3.erase("collected_black_boxes")
 old_v3.discovered.resize(zones.FIRST_WETLAND)
 var prior=FileAccess.open(fixture,FileAccess.WRITE)
 prior.store_string(JSON.stringify(old_v3))
 prior.close()
 game.restore_checkpoint()
 assert(game.world_zones.surveyed==1 and game.recorder.visible)
 game.craft.position=game.recorder.position+Vector3.UP*4.
 game.speed=Vector3(4,0,0)
 assert(game.tracking_recovery() and game.goal_rank()==zones.DUSTBOWL)
 game.mission(1.)
 assert(game.recovery_hold==0.)
 game.speed=Vector3.ZERO
 game.mission(.8)
 game.update_view(.016)
 assert(game.recovery_cable.visible and game.recovery_cable.scale.y>2.)
 game.craft.position+=Vector3.RIGHT*5.
 game.mission(.1)
 assert(game.recovery_hold==0. and game.recorder.visible)
 game.craft.position=game.recorder.position+Vector3.UP*4.
 game.mission(2.)
 assert(not game.tracking_recovery() and not game.recorder.visible and game.world_zones.surveyed==1)
 game.recorder.show()
 game.restore_checkpoint()
 assert(not game.recorder.visible and game.world_zones.collected_black_boxes.has(zones.DUSTBOWL_RECORDER))
 print("PASS Dustbowl contract, interrupted winch, and permanent flight recorder recovery")
 var logged=zones.new()
 assert(logged.read_checkpoint(fixture).completed and logged.surveyed==1)
 for rank in range(first_survey+1,zones.FIRST_WETLAND):
  game.craft.position=zones.POSITIONS[rank]+Vector3.UP*5.
  game.mission(1.7)
 var old_v4=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 old_v4.version=4
 old_v4.discovered.resize(zones.FIRST_WETLAND)
 var previous_release=FileAccess.open(fixture,FileAccess.WRITE)
 previous_release.store_string(JSON.stringify(old_v4))
 previous_release.close()
 game.restore_checkpoint()
 assert(game.survey_rank()==zones.FIRST_WETLAND)
 assert(game.world_zones.surveyed==zones.WESTERN_COUNT and not game.recorder.visible)
 for rank in range(zones.FIRST_WETLAND,zones.FIRST_HIGHLAND):
  game.craft.position=zones.POSITIONS[rank]+Vector3.UP*5.
  game.mission(1.7)
 var old_v5=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 old_v5.version=5
 old_v5.discovered.resize(zones.FIRST_HIGHLAND)
 var wetland_release=FileAccess.open(fixture,FileAccess.WRITE)
 wetland_release.store_string(JSON.stringify(old_v5))
 wetland_release.close()
 game.restore_checkpoint()
 assert(game.survey_rank()==zones.FIRST_HIGHLAND)
 assert(not game.world_zones.pad_unlocked(zones.FIRST_HIGHLAND,3))
 var crew:Vector3=game.mistfall_crew.position
 assert(game.mistfall_available() and game.mistfall_crew.visible)
 game.craft.position=crew+Vector3.UP*12.
 game.mission(.5)
 assert(game.tracking_mistfall() and game.mistfall_hold==0.)
 game.craft.position=crew+Vector3.UP*4.
 game.speed=Vector3(4.,0.,0.)
 game.mission(.5)
 assert(game.mistfall_hold==0.)
 game.speed=Vector3.ZERO
 game.mission(.8)
 game.update_view(.016)
 assert(game.recovery_cable.visible)
 game.craft.position+=Vector3.RIGHT*9.
 game.mission(.2)
 assert(game.mistfall_hold==0.)
 game.craft.position=crew+Vector3.UP*4.
 game.mission(2.)
 assert(game.mistfall_carrying and not game.mistfall_crew.visible)
 assert(game.travel_blocker(0)=="Deliver the Mistfall crew before travelling.")
 game.restore_checkpoint()
 assert(not game.mistfall_carrying and game.mistfall_crew.visible)
 game.mission(2.)
 assert(game.mistfall_carrying)
 var relay:Vector3=game.mistfall_target()
 assert(relay.x==zones.POSITIONS[zones.MISTFALL].x and relay.distance_to(crew)>30.)
 game.craft.position=relay+Vector3.UP*5.
 game.mission(1.5)
 assert(not game.mistfall_carrying and game.world_zones.mistfall_rescued)
 # The contract advances the survey. Only clearing the garrison opens the pad.
 assert(game.survey_rank()==zones.MISTFALL+1 and not game.world_zones.pad_unlocked(zones.MISTFALL,3))
 free_site(game,zones.MISTFALL)
 game.restore_checkpoint()
 assert(not game.mistfall_available() and not game.mistfall_crew.visible)
 print("PASS Mistfall winch clearance, interrupted pickup, crew delivery and permanent rescue")
 var cargo=game.supply
 assert(game.survey_rank()==zones.IRONCLAD and game.supply_available())
 assert(cargo.delivery.y>cargo.pickup.y+12.)
 game.state=""
 game.craft.position=cargo.pickup+Vector3.UP*8.4
 game.speed=Vector3.ZERO
 game.mission(.5)
 assert(cargo.hold==0.)
 game.craft.position=cargo.pickup+Vector3.UP*4.
 game.mission(.65)
 game.update_view(.016)
 assert(cargo.line.visible and not cargo.carrying)
 game.craft.position+=Vector3.RIGHT*7.
 game.mission(.25)
 assert(cargo.hold==0.)
 game.craft.position=cargo.pickup+Vector3.UP*4.
 game.mission(2.)
 assert(cargo.carrying and game.goal()==cargo.delivery)
 assert(game.travel_blocker(0)=="Deliver the Ironclad supplies before travelling.")
 game.speed=Vector3.RIGHT*16.
 game.update_view(.04)
 assert(cargo.line.visible and cargo.sway.x<0.)
 for tick in 12: game.update_view(.04)
 assert(cargo.sway.length()<=cargo.MAX_SWAY+.001)
 game.hp=0.
 game.mission(.016)
 go_down(game)
 assert(game.state=="AIRCRAFT LOST" and not cargo.carrying and cargo.crate.position==cargo.pickup)
 game.mayday.reset(game)
 game.impacts.reset()
 game.hp=100.
 game.craft.position=cargo.pickup+Vector3.UP*4.
 game.state=""
 game.speed=Vector3.ZERO
 game.mission(2.)
 assert(cargo.carrying and not game.world_zones.ironclad_supplied)
 game.craft.position=cargo.delivery+Vector3.UP*4.7
 cargo.sway=Vector2(1.,0.)
 game.mission(1.7)
 assert(cargo.carrying and cargo.hold==0.)
 cargo.sway=Vector2.ZERO
 game.mission(1.7)
 assert(not cargo.carrying and game.world_zones.ironclad_supplied and cargo.crate.position==cargo.delivery)
 assert(game.survey_rank()==zones.IRONCLAD+1 and not game.world_zones.pad_unlocked(zones.IRONCLAD,3))
 free_site(game,zones.IRONCLAD)
 cargo.crate.position=cargo.pickup
 game.restore_checkpoint()
 assert(cargo.crate.position==cargo.delivery and not game.supply_available())
 print("PASS Ironclad sling swing, stable delivery, retry recovery and persistent supplies")
 assert(game.survey_rank()==zones.CLOUDSPIRE and game.cloudspire_available())
 game.craft.position=game.cloudspire_gates[1].position
 game.speed=Vector3.RIGHT*12.
 game.mission(.05)
 assert(game.world_zones.cloudspire_links==0)
 game.craft.position=game.cloudspire_gates[0].position
 game.speed=Vector3.ZERO
 game.mission(.2)
 assert(game.world_zones.cloudspire_links==0)
 game.speed=Vector3.RIGHT*12.
 game.craft.position.y+=12.
 game.mission(.05)
 assert(game.world_zones.cloudspire_links==0)
 game.craft.position=game.cloudspire_gates[0].position
 game.mission(.05)
 assert(game.world_zones.cloudspire_links==1 and game.goal()==game.cloudspire_gates[1].position)
 game.world_zones.cloudspire_links=0
 game.restore_checkpoint()
 assert(game.world_zones.cloudspire_links==1 and game.survey_rank()==zones.CLOUDSPIRE)
 for rank in range(1,zones.CLOUDSPIRE_RELAY_COUNT):
  game.craft.position=game.cloudspire_gates[rank].position
  game.mission(.05)
 assert(game.world_zones.cloudspire_links==zones.CLOUDSPIRE_RELAY_COUNT)
 assert(not game.world_zones.pad_unlocked(zones.CLOUDSPIRE,3))
 game.speed=Vector3.ZERO
 var lifted_camera=false
 # The station now sits on a graded shelf. Also probe the northern caldera wall.
 for offset in [Vector3.ZERO,Vector3.LEFT*7.,Vector3.FORWARD*7.,Vector3(50.,0.,-420.)]:
  var point:Vector3=game.cloudspire_station+offset
  point.y=game.height(point.x,point.z)+3.8
  game.craft.position=point
  game.update_view(.016)
  var focus=point-Vector3.UP*2.3
  for sample in range(1,7):
   var sight=focus.lerp(game.cam.position,float(sample)/6.)
   assert(sight.y>=game.height(sight.x,sight.z)+.79)
  lifted_camera=lifted_camera or game.cam.position.y>focus.y+24.1
 assert(lifted_camera)
 game.craft.position=game.cloudspire_station+Vector3.UP*4.
 game.speed=Vector3.RIGHT*12.
 game.mission(.7)
 assert(game.cloudspire_hold==0.)
 game.speed=Vector3.ZERO
 game.mission(.7)
 assert(game.cloudspire_hold>0.)
 game.craft.position.x+=10.
 game.mission(.05)
 assert(game.cloudspire_hold==0.)
 game.craft.position=game.cloudspire_station+Vector3.UP*4.
 game.mission(1.55)
 assert(game.world_zones.cloudspire_links==zones.CLOUDSPIRE_ONLINE)
 assert(game.survey_rank()==zones.FIRST_URBAN and not game.world_zones.pad_unlocked(zones.CLOUDSPIRE,3))
 free_site(game,zones.CLOUDSPIRE)
 game.restore_checkpoint()
 assert(not game.cloudspire_available() and game.world_zones.cloudspire_links==zones.CLOUDSPIRE_ONLINE)
 print("PASS ordered Cloudspire fly-throughs, altitude gate, checkpoint resume and summit activation")
 var launch=game.harbor_launch
 assert(game.survey_rank()==zones.PORT_SOVEREIGN and game.port_available())
 for leg in zones.PORT_LEG_COUNT:
  for sample in range(11):
   var water:Vector3=launch.route[leg].lerp(launch.route[leg+1],float(sample)/10.)
   assert(game.height(water.x,water.z)<-3.)
 game.craft.position=launch.position+Vector3.UP*27.
 game.speed=Vector3.ZERO
 game.mission(.5)
 assert(launch.travelled==0. and game.goal_rank()==zones.PORT_SOVEREIGN)
 game.craft.position=launch.position+Vector3.UP*6.+Vector3.BACK*26.
 game.mission(.5)
 assert(launch.travelled==0.)
 game.craft.position=launch.position+Vector3.UP*6.
 game.mission(.5)
 game.update_view(.016)
 assert(launch.travelled>0. and launch.wake_strength>0.)
 assert(game.sea_material.get_shader_parameter("harbor_wake_strength")>0.)
 var launched_at:Vector3=launch.position
 game.craft.position=launched_at+Vector3.UP*6.+Vector3.BACK*30.
 game.mission(.5)
 game.update_view(.016)
 assert(launch.position==launched_at and not game.port_moving)
 for leg in zones.PORT_LEG_COUNT:
  for tick in 48:
   if launch.leg!=leg: break
   game.craft.position=launch.position+Vector3.UP*6.
   game.mission(.25)
  assert(game.world_zones.port_legs==leg+1 and launch.position==launch.route[leg+1])
  game.restore_checkpoint()
  assert(launch.leg==leg+1 and launch.travelled==0. and launch.position==launch.route[leg+1])
 assert(not game.port_available() and not game.world_zones.pad_unlocked(zones.PORT_SOVEREIGN,3))
 free_site(game,zones.PORT_SOVEREIGN)
 print("PASS launch formation, wake, water clearance, mooring resume and harbor survey")
 assert(game.survey_rank()==zones.CITADEL and game.citadel_available())
 var district=game.citadel
 var first_roof:Vector3=district.rooftops[0]
 assert(district.streets.mesh.get_surface_count()==1 and district.streets.roadways.size()==8)
 var approach:Vector2=game.FullWorld.FRONTIER_ROADS.back().back()
 var town_entry:Rect2=district.streets.roadways[3]
 assert(approach.x==town_entry.position.x and approach.y==town_entry.get_center().y)
 for block in district.buildings:
  var footprint=Rect2(Vector2(block.position.x,block.position.z),Vector2(block.size.x,block.size.z))
  for street in district.streets.roadways: assert(not footprint.intersects(street))
  assert(not footprint.intersects(district.streets.plaza))
 var previous_pin:Variant=game.world_zones.waypoint
 game.atlas.open(game)
 # The same chart zooms in until each roof has its own symbol.
 game.atlas.visit(game,zones.CITADEL)
 game.atlas.settle()
 assert(not game.atlas.symbols(game).any(func(item): return item.kind=="roof"))
 for i in 5: game.atlas.step_zoom(game,1)
 game.atlas.settle()
 assert(game.atlas.symbols(game).filter(func(item): return item.kind=="roof").size()==zones.CITADEL_ROOF_COUNT)
 var scale_before:float=game.atlas.zoom
 var roof_xy=Vector2(first_roof.x,first_roof.z)
 assert(game.atlas.world(game,game.atlas.screen(game,roof_xy)).distance_to(roof_xy)<.01)
 game.atlas.tap(game,game.atlas.screen(game,roof_xy)+Vector2(4.,3.))
 assert(game.atlas.cursor==roof_xy and game.atlas.selection==-1)
 game.atlas.step_zoom(game,1)
 game.atlas.settle()
 assert(game.atlas.zoom>scale_before or is_equal_approx(scale_before,game.atlas.MAX_ZOOM))
 game.atlas.pin(game)
 game.restore_checkpoint()
 assert(game.world_zones.waypoint==roof_xy)
 game.craft.position=game.HOME+Vector3.UP*5.
 var find_pad=InputEventJoypadButton.new()
 find_pad.button_index=JOY_BUTTON_RIGHT_STICK
 find_pad.pressed=true
 game._input(find_pad)
 game.atlas.settle()
 assert(game.hud.get_rect().grow(-60.).has_point(game.atlas.screen(game,Vector2(game.HOME.x,game.HOME.z))))
 game.world_zones.waypoint=previous_pin
 game.save_checkpoint()
 game.state=""
 print("PASS joined urban streets, city zoom, map centering and precise rooftop waypoints")
 game.speed=Vector3.ZERO
 game.craft.position=district.plaza+Vector3.UP*4.
 game.mission(1.9)
 assert(game.world_zones.citadel_stops==0 and game.goal()==first_roof)
 game.craft.position=first_roof+Vector3.UP*1.5
 game.mission(.5)
 assert(game.citadel_hold==0.)
 game.craft.position=first_roof+Vector3.UP*4.
 game.speed=Vector3.RIGHT*4.
 game.mission(.5)
 assert(game.citadel_hold==0.)
 game.speed=Vector3.ZERO
 game.mission(.5)
 assert(game.citadel_hold>0.)
 game.craft.position.x+=8.
 game.mission(.05)
 assert(game.citadel_hold==0.)
 game.craft.position=district.plaza+Vector3.UP*4.
 game.fingers.clear()
 for stop in zones.CITADEL_COMPLETE:
  var target:Vector3=game.citadel_target()
  game.atlas.select(game,zones.CITADEL)
  assert(game.atlas.cursor==Vector2(target.x,target.z))
  for tick in 300:
   if game.world_zones.citadel_stops!=stop: break
   var offset:Vector3=target-game.craft.position
   var movement=Vector2(offset.x,offset.z)
   if movement.length()>2.2:
    game.fingers.erase(99)
    game.capture_touch(99,game.stick_center(0)+movement.normalized()*minf(110.,game.THROW*pow(minf(42.,1.1*(movement.length()-2.))/42.,1./3.)))
   else:
    game.fingers.erase(99)
   game.controls(.05)
   game.mission(.05)
   var position:Vector3=game.craft.position
   var below:float=district.surface_y(Vector2(position.x,position.z),district.ROTOR_MARGIN)
   assert(position.y>=below+2.89)
  assert(game.world_zones.citadel_stops==stop+1)
  game.fingers.clear()
  if stop==0:
   game.update_view(.016)
   assert(game.atmosphere.wash.position.y>first_roof.y+2.)
   assert(is_equal_approx(game.atmosphere.wash.material_override.get_shader_parameter("wash_roof_height"),first_roof.y))
  game.restore_checkpoint()
  assert(game.world_zones.citadel_stops==stop+1 and game.citadel_hold==0.)
  assert(not game.world_zones.pad_unlocked(zones.CITADEL,3))
 assert(not game.citadel_available() and game.survey_rank()==-1)
 free_site(game,zones.CITADEL)
 print("PASS rooftop approach clearance, interrupted hover, roof wash, map target and Citadel checkpoint resume")
 assert(zones.FOOTPRINT.get_area()==88000000.)
 assert(game.height(2130.,-4270.)>200.)
 assert(game.height(-5300.,800.)<0.)
 var far_sea=Vector3(-5300.,0.,800.)
 grid.recenter(far_sea)
 assert(grid.wet[grid.index(far_sea)]<204)
 grid.splash(far_sea,.85)
 assert(grid.current[grid.index(far_sea)]<-.8)
 var highland=Vector3(2130.,0.,-4270.)
 grid.recenter(highland)
 assert(grid.wet[grid.index(highland)]>=204)
 assert(absf(game.height(-185.,-213.75)-game.height(-185.,-213.76))<.15)
 var port:Vector3=zones.POSITIONS[zones.FIRST_URBAN]
 assert(game.height(port.x+222.,port.z+114.)<0.)
 game.craft.position=port+Vector3.UP*10.
 game.full_world.refresh(port,25)
 assert(game.full_world.tiles.size()>=9 and game.full_world.tiles.size()<=25)
 game.state="WORLD MAP"
 assert(game.travel_to(0))
 game.state="WORLD MAP"
 assert(game.travel_to(zones.FIRST_URBAN))
 assert(game.craft.position.y>=game.height(port.x,port.z)+4.9)
 assert(logged.read_checkpoint(fixture).completed and logged.surveyed==zones.SURVEY_COUNT)
 assert(game.survey_rank()==-1 and game.goal_rank()==0 and game.survey_handover_ready())
 var previous_survey=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 previous_survey.erase("survey_delivered")
 var previous_checkpoint=FileAccess.open(fixture,FileAccess.WRITE)
 previous_checkpoint.store_string(JSON.stringify(previous_survey))
 previous_checkpoint.close()
 game.restore_checkpoint()
 assert(game.survey_handover_ready() and not game.world_zones.survey_delivered)
 game.state="WORLD MAP"
 assert(game.travel_to(0) and game.craft.position.distance_to(game.HOME)<5.1)
 game.craft.position=game.HOME+Vector3.UP*9.
 game.mission(.5)
 assert(game.survey_handover_hold==0.)
 game.craft.position=game.HOME+Vector3.UP*5.
 game.speed=Vector3.RIGHT*4.
 game.mission(.5)
 assert(game.survey_handover_hold==0.)
 game.speed=Vector3.ZERO
 game.mission(.8)
 assert(game.survey_handover_hold>0.)
 game.craft.position.x+=4.
 game.mission(.1)
 assert(game.survey_handover_hold==0.)
 game.craft.position=game.HOME+Vector3.UP*5.
 game.mission(1.7)
 assert(game.state=="SURVEY DELIVERED" and game.world_zones.survey_delivered and game.goal()==game.HOME)
 game._input(start)
 assert(game.state=="")
 game.world_zones.survey_delivered=false
 game.restore_checkpoint()
 assert(game.world_zones.survey_delivered and not game.survey_handover_ready())
 game.mission(2.)
 assert(game.state=="")
 print("PASS mainland handover on an older save, altitude and motion checks, and persistent debrief")
 DirAccess.remove_absolute(fixture)
 print("PASS regional saves, connected wetlands, full-scale terrain streaming and remote pad travel")
 game.set_process_input(false)
 game.engine.stop()
 for player in arm.sound_bank.values(): player.stop()
 await create_timer(.6).timeout
 game.queue_free()
 await process_frame
 print("PASS controls, combat, rescue gating, resupply, extraction, loss")
 quit()

# Stand in for a won fight. tools/hostiles/check.gd covers the combat itself.
func free_site(game,rank:int):
 assert(game.world_zones.contested(rank) and game.hostiles.remaining(rank,game)>0)
 game.world_zones.liberated[rank]=true
 assert(game.world_zones.pad_unlocked(rank,3))
 game.save_checkpoint()

# A lost aircraft falls and explodes before the screen appears.
func go_down(game):
 assert(game.state=="" and game.mayday.falling)
 for i in 400:
  if game.state!="": return
  game.mayday.fall(game,.05)

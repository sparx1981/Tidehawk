extends SceneTree

func _initialize():
 call_deferred("run")

func touch(g,n,p,held=true):
 var e=InputEventScreenTouch.new()
 e.pressed=held
 e.position=p
 e.index=n
 g._input(e)

func press(g,button):
 var e=InputEventJoypadButton.new()
 e.pressed=true
 e.button_index=button
 g._input(e)

func run():
 var g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 var menu=g.preferences
 menu.path="user://test-controls-%d.cfg"%Time.get_ticks_usec()
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 touch(g,0,menu.button(g).get_center())
 assert(menu.opened and g.state=="TIDEHAWK")
 touch(g,0,menu.arrow(g,0,-1).get_center())
 assert(is_equal_approx(g.get_viewport().scaling_3d_scale,.9))
 touch(g,0,menu.arrow(g,1,-1).get_center())
 assert(not g.sun.shadow_enabled)
 press(g,JOY_BUTTON_RIGHT_SHOULDER)
 press(g,JOY_BUTTON_DPAD_DOWN)
 press(g,JOY_BUTTON_DPAD_LEFT)
 assert(menu.tab==1 and g.engine.volume_db< -17.)
 touch(g,0,menu.section(g,2).get_center())
 touch(g,0,menu.arrow(g,1,1).get_center())
 assert(menu.values[2][1]==10 and not menu.save_failed)
 var saved=menu.values.duplicate(true)
 menu.values=menu.DEFAULTS.duplicate(true)
 menu.restore(g)
 assert(menu.values==saved)
 DirAccess.remove_absolute(menu.path)
 menu.path=""
 menu.values=menu.DEFAULTS.duplicate(true)
 menu.apply(g)
 press(g,JOY_BUTTON_B)
 assert(not menu.opened and g.state=="TIDEHAWK")
 print("PASS settings tabs, live graphics and audio, gamepad navigation, saved preferences")
 g.state=""
 g.craft.position=Vector3(0,5,0)
 g.craft.rotation=Vector3.ZERO
 var left=g.stick_center(0)+Vector2(88,0)
 var right=g.stick_center(1)+Vector2(0,-88)
 touch(g,2,left)
 touch(g,4,right)
 for i in 60: g.controls(1./60.)
 assert(g.speed.x>30. and is_zero_approx(g.craft.rotation.y))
 assert(is_equal_approx(g.altitude_trim,8.) and g.craft.position.y>9.)
 touch(g,4,right,false)
 for i in 12: g.controls(1./60.)
 assert(g.speed.x>32. and is_equal_approx(g.altitude_trim,8.))
 touch(g,2,left,false)
 touch(g,5,g.stick_center(1)+Vector2(0,88))
 var high=g.craft.position.y
 for i in 60: g.controls(1./60.)
 assert(absf(g.altitude_trim)<.001 and g.craft.position.y<high)
 touch(g,5,right,false)
 for i in 120: g.controls(1./60.)
 assert(absf(g.craft.position.y-5.)<.15)
 touch(g,5,g.stick_center(1))
 var drag=InputEventScreenDrag.new()
 drag.index=5
 drag.position=g.weapon_center(g.TouchRole.GUN)
 g._input(drag)
 g.controls(1./60.)
 assert(not g.cannon_held and g.craft.rotation.y>0.)
 print("PASS simultaneous tactical strafe, climb, hold, descend and yaw without firing")
 g.sync_controllers([7])
 assert(g.pad==7 and g.fingers.is_empty() and g.right_stick==Vector2.ZERO)
 touch(g,0,left)
 assert(g.fingers.is_empty())
 g.sync_controllers([7,9])
 g.sync_controllers([9])
 assert(g.pad==9)
 g.sync_controllers([])
 touch(g,0,left)
 assert(g.pad<0 and g.fingers.size()==1)
 print("PASS simulated controller connect, switchover, touch suppression and disconnect")
 quit()

extends SceneTree

func _initialize():
 call_deferred("simulate")

func simulate():
 var game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.set_process(false)
 var start=InputEventJoypadButton.new()
 start.button_index=JOY_BUTTON_A
 start.pressed=true
 game._input(start)
 assert(game.state=="")
 var touch=InputEventScreenTouch.new()
 touch.pressed=true
 touch.position=Vector2(244,game.hud.size.y-143)
 game._input(touch)
 game.controls(.05)
 assert(game.speed.x>0)
 game.fingers.clear()
 game.speed=Vector3.ZERO
 for i in 3:
  game.craft.position=game.SITES[i]+Vector3.UP*5
  game.mission(2)
  assert(game.stage==i)
  game.fingers[1]=game.hud.size-Vector2(272,106)
  for j in 2:
   game.reload_time=0
   game.controls(.05)
  assert(game.clear_zone())
  game.mission(1.)
  assert(game.stage==i)
  game.mission(.7)
  assert(game.stage==i+1)
 assert(game.rockets==2)
 game.craft.position=game.HOME+Vector3.UP*5
 game.mission(2)
 assert(game.state=="CREW RECOVERED" and game.rockets==8)
 game.craft.position=Vector3.ZERO
 game.hp=0
 game.mission(.05)
 assert(game.state=="AIRCRAFT LOST")
 var fx=game.atmosphere
 assert(fx.plumes.size()==6)
 game.craft.position=Vector3(0,5,0)
 fx.update_effects(.1,game.craft,Vector3.ZERO)
 assert(fx.trail[5]==Vector2.ZERO)
 for i in 6:
  game.craft.position.x+=1.
  fx.update_effects(.181,game.craft,Vector3(5.5,0,0))
 assert(fx.trail[0].x==6. and fx.trail[5].x==1.)
 assert(fx.beam.position.y<game.craft.position.y)
 assert(fx.plumes[0].light.light_energy<5.)
 var before=fx.plumes[0].age
 fx.update_effects(0.,game.craft,Vector3.ZERO)
 assert(fx.plumes[0].age==before)
 fx.update_effects(14.,game.craft,Vector3.ZERO)
 assert(fx.plumes.is_empty())
 print("PASS moving wake, teleport reset, lamp, plume lifetime and light decay")
 game.set_process_input(false)
 game.engine.stop()
 game.gun_sound.stop()
 game.blast.stop()
 await create_timer(.6).timeout
 game.queue_free()
 await process_frame
 print("PASS controls, combat, rescue gating, resupply, extraction, loss")
 quit()

extends "res://ops/op.gd"
# Four of our people sit on a walled rock in the sea. At night two roads lead in: past the gate with a loud gun,
# or up the smugglers' stair in the west, between the lights. Cutting the power takes lights and alarm away.
const CLEAR=190.
const CARRY=62.            # Metres a searchlight carries.
const CAUGHT=.7            # Seconds in the light until they are sure.
const YARD=Offshore.YARD
const PEOPLE=[["mate",0],["ranger",0],["mate",1],["man",1]]
var cells=[]
var lamps=[]
var box_at:Vector3
var dark=false             # The power is cut.
var seen=0.
var hunted=false

func furnish(g):
 radius=46.
 reach=190.
 stage=0.
 center.y=0.
 put(g,"prison",0.,0.)
 stage=YARD
 for r in [[54.,26.],[46.,36.],[32.,41.6]]: deck(g,0.,0.,r[0],r[1],YARD,true)
 for r in [[0.,15.05,44.,1.2,9.9],[0.,-16.05,44.,1.2,9.9],[21.55,-.5,1.2,31.,9.9],[-21.55,-.5,1.2,31.,9.9],[0.,15.,6.8,2.9,11.8],[-.2,-12.5,26.,6.5,8.2],[-16.5,-4.,4.4,6.4,8.3],[17.6,-2.,3.4,4.4,7.9]]: deck(g,r[0],r[1],r[2],r[3],r[4])
 for p in Offshore.TOWERS: deck(g,p[0],p[1],4.4,4.4,16.6)
 for i in 4:
  var hinge=at_height(Offshore.CELLS[i]-.55,YARD,-10.2)
  cells.append({"door":door("cage_door",hinge,turn,Vector3.ZERO,Vector3(0.,-1.9,0.)),"spot":at_height(Offshore.CELLS[i],YARD+1.1,-9.8),"open":false,"who":null})
 var box=Offshore.piece(root,"powerbox",at_height(15.86,YARD+.1,-2.),turn-PI*.5)
 box_at=box.position+Vector3.UP*1.1-frame.basis.x*.6
 for i in 4:
  var p=Offshore.TOWERS[i]
  var top=at_height(p[0]*.94,YARD+9.,p[1]*.94)
  var lamp={"node":part("searchlamp",top,turn),"light":SpotLight3D.new(),"cone":MeshInstance3D.new(),"from":top,"phase":i*1.7,"at":Vector3.ZERO,"yaw":0.}
  var light:SpotLight3D=lamp.light
  light.spot_range=CARRY
  light.spot_angle=5.5
  light.spot_attenuation=.6
  light.spot_angle_attenuation=.5
  light.light_color=Color("eef4ff")
  light.shadow_enabled=false
  light.distance_fade_enabled=true
  light.distance_fade_begin=240.
  light.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  root.add_child(light)
  var cone=CylinderMesh.new()
  cone.top_radius=.3
  cone.bottom_radius=3.4
  cone.height=34.
  cone.radial_segments=18
  cone.rings=1
  cone.cap_top=false
  cone.cap_bottom=false
  lamp.cone.mesh=cone
  lamp.cone.material_override=ShaderMaterial.new()
  lamp.cone.material_override.shader=preload("res://beam.gdshader")
  lamp.cone.material_override.render_priority=4
  lamp.cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  lamp.cone.layers=2
  lamp.cone.rotation.x=PI*.5
  lamp.cone.position.z=-17.
  light.add_child(lamp.cone)
  lamps.append(lamp)
 flag(g,-4.4,9.)
 # The guards: in the yard, on the towers, at the gate and the jetty.
 for p in [["rifleman",-7.,7.4],["gunner",8.,6.],["rifleman",0.,-5.],["skirmisher",11.5,-7.4],["elite",-10.,-6.6],["incendiary",13.6,9.6],["comms",-12.6,-1.]]: guard(p[0],p[1],p[2],{"deck":YARD,"roam":true,"core":false})
 for i in 4: guard(["spotter","rocketeer","rifleman","rocketeer"][i],Offshore.TOWERS[i][0],Offshore.TOWERS[i][1],{"deck":YARD+7.5,"core":false})
 guard("rifleman",-1.,31.,{"deck":1.,"core":false})
 guard("rifleman",.9,29.6,{"deck":1.,"core":false})
 guard("flak",4.6,-2.,{"deck":YARD,"core":false})

func prepare(g):
 dark=false
 seen=0.
 hunted=false
 for i in 4:
  var c=cells[i]
  c.open=done(g)
  set_door(g,c.door,done(g),true)
  c.who=null
  if done(g): continue
  c.who=guest(g,PEOPLE[i][0],PEOPLE[i][1],at_height(Offshore.CELLS[i]+.5*(i%2)-.2,YARD+.12,-13.))
  c.who.node.rotation.y=turn+PI

func arrive(g):
 site(g).flares=0
 once(g,"prison_in",o.name)

# The lamps turn day and night, but only shine after dark.
func idle(g,dt:float):
 if gap>420.: return
 move_doors(dt,1.6)
 var t:float=g.atmosphere.elapsed
 var on:bool=not dark and not done(g)
 var glow:float=g.sky.lamps if on else 0.
 var hunting:bool=site(g)!=null and site(g).alert
 var here:Vector3=feet(g)
 for i in 4:
  var l=lamps[i]
  if on:
   var want:Vector3
   # Two watch the sea and the jetty, two the yard. All of them follow whoever they have found.
   if hunting and apart(here,l.from)<CARRY: want=here
   else:
    var side=Offshore.TOWERS[i]
    var a=sin(t*.33+l.phase)
    if i<2: want=at_height(side[0]*(1.-.9*(.5+.5*a)),YARD,side[1]+13.+9.*sin(t*.21+l.phase))
    else: want=at_height(signf(side[0])*(27.+13.*sin(t*.23+l.phase)),0.,15.+17.*a)
   l.at=want if l.at==Vector3.ZERO else l.at.move_toward(want,dt*(9. if hunting else 7.))
  var d:Vector3=l.at-l.from
  var yaw=atan2(-d.x,-d.z)
  var rise=atan2(d.y,Vector2(d.x,d.z).length())
  l.node.rotation=Vector3(-rise,yaw+PI,0.)
  l.light.position=l.from+d.normalized()*.5
  l.light.rotation=Vector3(rise,yaw,0.)
  l.light.visible=glow>.05
  l.light.light_energy=30.*glow
  l.cone.material_override.set_shader_parameter("power",glow)

# Where the lights would have to point to find the player.
func feet(g) -> Vector3: return g.walker.feet if g.walker.active else g.player.position

func lit(g) -> bool:
 if dark or g.sky.lamps<.35: return false
 var p=feet(g)
 if p.y>YARD+12.: return false
 for l in lamps:
  if apart(p,l.at)<3.3 and (not g.walker.active or not g.walker.covered(g,l.from,p+Vector3.UP)): return true
 return false

func freed() -> int: return cells.filter(func(c): return c.open).size()

func run(g,dt:float):
 var s=site(g)
 if gap<radius+30.: trace(g)
 if not s.alert:
  seen=seen+dt if lit(g) else maxf(0.,seen-dt)
  if seen>CAUGHT: g.hostiles.sound_alarm(g,s)
 elif not hunted and not dark:
  hunted=true
  tell(g,"prison_alarm")
  boats(g)
 for who in guests:
  who.clock+=dt
  if who.free: escort(g,who,dt)
  else: gait(who,0.,dt)
 if aboard()==guests.size():
  once(g,"prison_up")
  if gap>CLEAR: finish(g,"ALL FOUR ARE OFF THE ROCK","prison_done")

# Two boats put out when the alarm goes, as long as there is power for it.
func boats(g):
 var ring=[]
 for i in 8:
  var p:Vector3=frame*Vector3(cos(TAU*i/8.)*66.,0.,4.+sin(TAU*i/8.)*62.)
  ring.append([p.x,p.z])
 var line:PackedVector3Array=g.hostiles.raids.water(g,ring)
 for i in 2:
  var u=g.hostiles.recruit(g,site(g),"boat","",line[0])
  g.hostiles.follow(site(g),u,{"track":line,"course":900+index,"lane":0.,"loop":true},fposmod(.75+i*.5,1.))
  u.way=1.
  u.pace=6.5
  u.core=false
 g.hostiles.say("THE ALARM IS OUT   /   TWO PATROL BOATS ARE COMING",5.)

func tasks(_g) -> Array:
 var list=cells.filter(func(c): return not c.open).map(func(c): return {"what":"OPEN THE CELL","spot":c.spot,"time":1.5,"id":c.spot,"thing":c,"open":true,"reach":1.9})
 if not dark: list.append({"what":"CUT THE POWER","spot":box_at,"time":2.2,"id":"power","open":true,"reach":2.})
 return list

func did(g,item:Dictionary):
 if item.what=="CUT THE POWER":
  dark=true
  g.ambience.play(g,"flare",box_at)
  for i in 8: g.weapons.puff(box_at,Vector3(randf_range(-2.,2.),randf_range(.5,3.),randf_range(-2.,2.)),Color(4.,5.,7.,1.),.4,.05,-.02,4.)
  tell(g,"prison_dark")
  g.hostiles.say("THE LIGHTS ARE OUT, AND SO IS THE ALARM",5.)
  return
 item.thing.open=true
 set_door(g,item.thing.door,true)
 untie(item.thing.who)
 item.thing.who.gate=item.thing.spot+frame.basis.z*.6
 g.walker.say(g,"step",-10.,.6)
 tell(g,"prison_all" if freed()==cells.size() else "prison_one")
 g.hostiles.say("THEY ARE ALL OUT   /   GET THEM INTO A BOAT OR THE HELICOPTER" if freed()==cells.size() else "ONE MORE FREE   /   %d CELLS LEFT"%(cells.size()-freed()),5.)

func rest(g):
 if not done(g) and aboard()==guests.size() and not guests.is_empty() and not g.mayday.falling:
  finish(g,"ALL FOUR ARE OFF THE ROCK","prison_done")
  if done(g): return
 super(g)

func after(_g): for who in guests: who.node.hide()

func goal(_g) -> Vector3: return center+Vector3.UP*(YARD+4.)

func dots(g) -> Array:
 if site(g)==null or gap>110.: return []
 var list=cells.filter(func(c): return not c.open).map(func(c): return [c.spot+Vector3.UP*1.4,AMBER])
 if not dark: list.append([box_at+Vector3.UP*1.2,TEAL])
 for who in guests: if who.free and not who.aboard and apart(who.node.position,g.player.position)>3.: list.append([who.node.position+Vector3.UP*2.2,FRIEND])
 return list

func bars(g) -> Array: return [["IN THE LIGHT",seen/CAUGHT,RED]] if site(g) and not site(g).alert and seen>.05 else []

func orders(_g) -> String:
 if aboard()==guests.size() and not guests.is_empty(): return "TAKE THEM AWAY FROM HERE"
 return "OPEN THE CELLS  %d / 4"%freed() if freed()<4 else "ABOARD  %d / 4"%aboard()
func brief() -> String: return "Four of ours are locked up on this rock. Slip in or go in loud, and bring them out."

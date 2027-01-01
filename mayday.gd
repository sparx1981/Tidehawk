extends RefCounted
# Fuel and hull warnings, and the fall when an aircraft is lost.
# No flight ends without notice: the tank warns three times and names the closest pad.
# Then the engine dies, the helicopter spins down and explodes where it lands.
const IDLE=.10           # Fuel used each second in a hover.
const CRUISE=.0028       # And for every metre flown. A full tank lasts about 7 minutes flat out.
const FUEL=[30.,15.,6.]  # Levels that warn.
const HULL=[40.,20.]
const SHOWN=6.5
const CUT=1.1            # Seconds from the first cough to a dead engine.
const SINK=17.           # Fastest fall, in m/s.
const AFTER=2.6          # Seconds the crash stays in view before the screen appears.
const COMPASS=["NORTH","NORTH-EAST","EAST","SOUTH-EAST","SOUTH","SOUTH-WEST","WEST","NORTH-WEST"]
var falling=false
var broken=false         # It has struck the ground.
var age=0.
var rest=0.
var sink=0.
var whirl=0.
var puffs=0.
var told=[0,0]           # Warnings given so far for fuel and hull.
var left=0.
var subject=0            # 0 for fuel, 1 for hull.
var beat=0.
var wreck:Node3D
var why=""               # What brought it down. Later hits and flames do not change it.

static func burn(pace:float) -> float: return IDLE+pace*CRUISE

func step(value:float,levels:Array) -> int: return levels.filter(func(level): return value<=level).size()

# ---- Warnings ----

func watch(g,dt:float):
 left=maxf(0.,left-dt)
 var now=[step(g.fuel,FUEL),step(g.hp,HULL)]
 for i in 2:
  if now[i]>told[i]:
   subject=i
   left=SHOWN
   beat=0.
   g.haptics.pulse(g,.7,.25)
  told[i]=now[i]
 if told[0]==FUEL.size():
  subject=0
  left=maxf(left,.5)
 if left<=0. or g.active_service>=0: return
 beat-=dt
 if beat>0.: return
 # Calm chimes at first, then hurried ones.
 beat=[1.6,1.6,1.,.55][told[0]] if subject==0 else 1.4
 var tone:AudioStreamPlayer=g.hostiles.skywatch.beep
 tone.pitch_scale=.62 if subject==0 else .5
 tone.volume_db=-13.+g.alarm_db
 tone.play()

func seconds(g) -> int: return ceili(g.fuel/maxf(.01,burn(g.speed.length())*g.preferences.thirst()))

# The closest open pad: its name, distance and direction.
func haven(g) -> String:
 var id=g.world_zones.nearest_pad(g.player.position,g.stage)
 var to:Vector3=g.world_zones.pad_point(id)-g.player.position
 var flat=Vector2(to.x,to.z)
 return "%s   %s %s"%[g.world_zones.pad_name(id).to_upper().trim_prefix("THE "),g.distance_text(flat.length()).to_upper(),COMPASS[posmod(roundi(flat.angle()/(TAU/8.))+2,8)]]

# A headline, and what to do about it.
func message(g) -> Array:
 if falling: return ["OUT OF FUEL" if why=="fuel" else "AIRCRAFT HIT","GOING DOWN"]
 if subject==1: return ["HULL AT %d%%"%maxi(1,ceili(g.hp)),"REPAIR AT "+haven(g)]
 var head="LOW FUEL   %d%%"%ceili(g.fuel)
 if told[0]==2: head="FUEL VERY LOW   %d%%"%ceili(g.fuel)
 if told[0]>=FUEL.size(): head="ENGINE STOPS IN %d SECONDS"%seconds(g)
 return [head,"REFUEL AT "+haven(g)]

func showing(g) -> bool: return not broken and g.flying() and (falling or (left>0. and g.active_service<0))

func draw(g):
 if not showing(g): return
 var words=message(g)
 var font=ThemeDB.fallback_font
 var wide=maxf(font.get_string_size(words[0],HORIZONTAL_ALIGNMENT_LEFT,-1,25).x,font.get_string_size(words[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+48.
 var box=Rect2((g.hud.size.x-wide)*.5,238.,wide,68.)
 var hot:bool=falling or subject==1 or told[0]>1
 var lit:bool=not hot or fmod(age if falling else g.timer,.7)<.48
 g.hud.draw_rect(box,Color(.52,.05,.02,.90) if hot else Color(.36,.21,.02,.90))
 g.hud.draw_rect(box,Color("ffcf5e") if lit else Color("ff6b3d"),false,2.)
 g.label(box.position+Vector2(wide*.5,32.),words[0],25,Color.WHITE if lit else Color(1.,1.,1.,.62),true)
 g.label(box.position+Vector2(wide*.5,56.),words[1],16,Color("ffe3b0"),true)

# ---- The fall ----

func begin(g,fuel:bool):
 if falling: return
 falling=true
 broken=false
 age=0.
 sink=0.
 puffs=0.
 left=0.
 if fuel: g.hostiles.last_by="fuel"
 why=g.hostiles.last_by
 var lean=g.motion.turning
 whirl=(signf(lean) if absf(lean)>.05 else (1. if randf()<.5 else -1.))*(1.3 if fuel else 3.)
 g.trial.reset()
 g.haptics.pulse(g,.8,.4)
 if not fuel: g.weapons.burst(g.craft.position,true,false,true)

func fall(g,dt:float):
 age+=dt
 if broken:
  rest-=dt
  if rest<=0.:
   falling=false
   g.hostiles.last_by=why
   g.lose()
  return
 var fade=smoothstep(0.,CUT,age)
 g.impacts.spin=lerpf(1.,.30,fade)
 g.motion.turning=0.
 g.speed*=exp(-dt*.30)
 var at:Vector3=g.craft.position+g.speed*dt
 var bounds:Rect2=g.hostiles.frontier.sea()
 at.x=clampf(at.x,bounds.position.x,bounds.end.x)
 at.z=clampf(at.z,bounds.position.y,bounds.end.y)
 sink=minf(SINK,sink+dt*lerpf(1.2,9.5,fade))
 at.y-=sink*dt
 g.craft.position=at
 g.craft.rotation.y+=whirl*fade*dt
 var ease=1.-exp(-dt*1.7)
 g.craft.rotation.x=lerpf(g.craft.rotation.x,-.34,ease*fade)
 g.craft.rotation.z=lerpf(g.craft.rotation.z,.30*signf(whirl),ease*fade)
 puffs+=dt*26.
 while puffs>=1.:
  puffs-=1.
  var back:Vector3=g.craft.global_transform*Vector3(randf_range(-.3,.3),.7,1.1)
  g.weapons.puff(back,Vector3(randf_range(-.4,.4),1.4,randf_range(-.4,.4)),Color(.10,.095,.09,.55),randf_range(1.1,1.9),.45,1.5)
 var here=Vector2(at.x,at.z)
 var floor=maxf(0.,g.impacts.surface(g,here,at.y+1.5))
 var roof:AABB=g.roof_at(here,.8)
 if roof.size.y>0.: floor=maxf(floor,roof.end.y)
 if at.y-g.impacts.gear(g)*.55<=floor: crash(g,floor)

func crash(g,floor:float):
 broken=true
 rest=AFTER
 var at=Vector3(g.craft.position.x,floor,g.craft.position.z)
 var wet:bool=floor<.05 and g.atmosphere.ground_at(Vector2(at.x,at.z))<.05
 g.craft.position.y=floor+1.2
 g.craft.visible=false
 g.impacts.spin=0.
 g.speed=Vector3.ZERO
 g.hp=0.
 g.weapons.burst(at+Vector3.UP,true,false,true)
 if wet: g.weapons.burst(at,true,true,true)
 else:
  g.blaze.detonate(g,at,4.5,4)
  g.blaze.cook(at)
  g.blaze.kindle(g,at,1.5,14.,g.blaze.LASTING)
  wreck=g.hostiles.kit.piece(g,"wreck_scout",at)
  wreck.rotation=Vector3(0.,g.craft.rotation.y,0.)
 g.speed=Vector3.ZERO
 g.haptics.pulse(g,1.,.6)

# Smoke and flames carry on behind the screen.
func smoulder(g,dt:float):
 g.weapons.update_particles(dt)
 g.blaze.advance(g,dt)

func reset(g):
 falling=false
 broken=false
 told=[0,0]
 left=0.
 g.craft.visible=true
 if is_instance_valid(wreck): wreck.queue_free()
 wreck=null

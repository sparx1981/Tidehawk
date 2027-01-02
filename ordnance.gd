extends Node3D

# One draw batch for exhaust, fire, sparks, spray, and drifting debris.
const Armory=preload("res://armory.gd")
const LIMIT := 704
const CHUNKS := 72
const FLAME := Color(7.,1.72,.22,.89)
const SPARK := Color(8.,4.,.75,1.)
const FOG := Color(.48,.46,.43,.29)
const WATER := Color(.61,.82,.94,.75)
const DUST := Color(.55,.31,.13,.56)
const SOUNDS = {
 "cannon":preload("res://cannon.wav"),
 "launch":preload("res://launch.wav"),
 "impact":preload("res://impact.wav"),
 "splash":preload("res://splash.wav"),
 "blast":preload("res://blast.wav")
}
var particles=[]
var missiles=[]
var flashes=[]
var sheets=[]
var batch:=MultiMesh.new()
var sound_bank={}
# Something loud here. Animals and villagers within reach get away from it.
signal bang(point:Vector3,reach:float)
var effects_db=0.
var most=LIMIT              # The SMOKE AND DEBRIS setting lowers these.
var lumps=CHUNKS
var lights=8
var random:=RandomNumberGenerator.new()
var side:=1
var carry=0.
var geometry={}
var paints={}

class Chunk:
 var p:Vector3
 var v:Vector3
 var axis:Vector3
 var angle:=0.
 var turn:float
 var size:Vector3
 var tint:Color
 var age:=0.
 var life:float
 var floor:float
 var hot:bool

var chunks=[]
var rubble=MultiMesh.new()
var rings=[]

class Puff:
 var p:Vector3
 var v:Vector3
 var tint:Color
 var life:float
 var age:=0.
 var size:float
 var expansion:float
 var gravity:float
 var stretch:float

func _ready():
 random.seed=818
 var node=MultiMeshInstance3D.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=QuadMesh.new()
 batch.instance_count=LIMIT
 batch.visible_instance_count=0
 # Cover the whole world. A box around HQ hid every effect on the mainland.
 batch.custom_aabb=AABB(Vector3(-6000.,-50.,-8000.),Vector3(12000.,900.,10000.))
 node.multimesh=batch
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://spray.gdshader")
 mat.set_shader_parameter("wear",preload("res://wear.png"))
 mat.render_priority=4
 node.material_override=mat
 add_child(node)
 rubble.transform_format=MultiMesh.TRANSFORM_3D
 rubble.use_colors=true
 rubble.mesh=BoxMesh.new()
 rubble.instance_count=CHUNKS
 rubble.visible_instance_count=0
 rubble.custom_aabb=batch.custom_aabb
 var pieces=MultiMeshInstance3D.new()
 pieces.multimesh=rubble
 pieces.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var grit=StandardMaterial3D.new()
 grit.vertex_color_use_as_albedo=true
 grit.roughness=.92
 pieces.material_override=grit
 add_child(pieces)
 for key in SOUNDS:
  var player=AudioStreamPlayer.new()
  player.stream=SOUNDS[key]
  player.max_polyphony=4
  add_child(player)
  sound_bank[key]=player

func sound(key,volume):
 var player=sound_bank[key]
 player.volume_db=volume+effects_db
 player.pitch_scale=random.randf_range(.93,1.07)
 player.play()

# wait holds a puff back, so smoke can follow the fire that makes it.
func puff(point,velocity,tint,life,size,growth,gravity=0.,stretch=0.,wait=0.):
 if particles.size()>=most: return
 var particle=Puff.new()
 particle.p=point
 particle.v=velocity
 particle.age=-wait
 particle.tint=tint
 particle.life=life
 particle.size=size
 particle.expansion=growth
 particle.gravity=gravity
 particle.stretch=stretch
 particles.append(particle)

# A glowing round on its way: three short streaks, one after another, between the muzzle and its mark.
func tracer(from:Vector3,to:Vector3,width:float,glow:float):
 var far=from.distance_to(to)
 var way=from.direction_to(to)
 var long=clampf(far*.2,.5,3.2)
 for i in 3:
  var along=clampf(far*(.10+.27*i),long*.6,maxf(long*.6,far-long*.6-4.5))
  puff(from+way*along,way*90.,Color(5.,3.2,1.3,glow),.05,width,0.,0.,long/90.,i*.012)

func flash(point,energy,radius,span,color=Color("ffb457"),mask=0xFFFFFFFF):
 if flashes.size()>=lights: return
 var light=OmniLight3D.new()
 light.light_energy=energy
 light.light_color=color
 light.omni_range=radius
 light.light_cull_mask=mask
 add_child(light)
 light.position=point
 flashes.append({"light":light,"age":0.,"span":span,"energy":energy})

func scatter(up:float,spread:float) -> Vector3:
 var dir=Vector3.RIGHT.rotated(Vector3.UP,random.randf()*TAU)
 return dir*random.randf_range(.16,1.)*spread+Vector3.UP*random.randf_range(.22,1.)*up

func muzzle(point,dir,heavy=false,hostile=false):
 bang.emit(point,75. if heavy else 50.)
 var light=Color("ff4919") if hostile else Color("ffbd56")
 flash(point,7. if heavy else 4.,3.8 if heavy else 2.6,.14 if heavy else .085,light)
 for j in 7:
  puff(point,dir*random.randf_range(2.,8.)+scatter(2.,3.),FLAME if j>1 else SPARK,.1,.35 if heavy else .24,.31)
 for j in 4:
  puff(point,dir*1.9+scatter(1.3,1.),FOG,.46,.25,.78)
 if hostile: sound("cannon",-17.)

func water_sheet(point,large):
 if not geometry.has("sheet"):
  var sheet=CylinderMesh.new()
  sheet.height=1.
  sheet.rings=6
  sheet.radial_segments=96
  sheet.cap_top=false
  sheet.cap_bottom=false
  geometry["sheet"]=sheet
 var jet=MeshInstance3D.new()
 jet.mesh=geometry["sheet"]
 jet.material_override=ShaderMaterial.new()
 jet.material_override.shader=preload("res://splash.gdshader")
 jet.material_override.set_shader_parameter("wear",preload("res://wear.png"))
 jet.material_override.render_priority=1
 jet.extra_cull_margin=3.
 jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(jet)
 jet.position=point
 jet.scale=Vector3.ONE*(1. if large else .31)
 sheets.append({"node":jet,"age":0.,"span":.67 if large else .34})

func burst(point:Vector3,large:bool,water:bool,metal:bool):
 bang.emit(point,95. if large else 32.)
 if water:
  water_sheet(point,large)
  sound("splash",-3. if large else -12.)
  # Fine droplets clear the crown, heavier jets fall back into the basin.
  for i in (108 if large else 23):
   var jet=scatter(10. if large else 5.,5.3 if large else 2.4)
   var size=random.randf_range(.032,.138) if large else random.randf_range(.025,.104)
   puff(point+jet*.018,jet,WATER,jet.y*.105+.11,size,.025,18.,.052)
  for i in (32 if large else 7):
   puff(point,scatter(4.6,3.3) if large else scatter(2.,1.6),Color(.64,.79,.86,.16),.76,.29,1.62 if large else .48,7.)
  if large: flash(point+Vector3.UP*.3,5.,4.,.13)
  return
 if large:
  sound("blast",-3.)
  flash(point+Vector3.UP*.9,46.,13.,.5)
  front(point)
  # A white core, a rolling fireball, then dirt and a dark column above it.
  for j in 4: puff(point+scatter(.5,.5),scatter(1.5,1.2),Color(9.,6.8,3.6,1.),.13,1.3,1.5)
  for j in 40:
   var d=scatter(7.6,6.)
   var tint=SPARK if j%6==0 else (FLAME if j%3 else Color(4.6,.82,.07,.92))
   puff(point+d*.06,d,tint,random.randf_range(.24,.74),.72,2.3,3.,.07)
  for j in 14:
   var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/14.+random.randf()*.3)*random.randf_range(6.,9.5)
   puff(point+d*.06,d+Vector3.UP*.7,DUST if not metal else FOG,random.randf_range(.45,.8),.5,1.7,1.2)
  for j in 15:
   puff(point+Vector3.UP*.5,scatter(5.2,2.4),FOG if metal else DUST,random.randf_range(.8,1.6),.6,1.9,1.)
  for j in 11:
   puff(point+Vector3.UP*random.randf_range(.5,1.7),Vector3(random.randf_range(.2,1.1),random.randf_range(2.2,4.4),random.randf_range(-.8,.1)),Color(.085,.076,.070,.60),random.randf_range(1.8,3.3),.9,3.,.3,0.,random.randf_range(.26,.62))
 elif metal:
  sound("impact",-12.)
  flash(point,3.4,2.,.11)
 if metal or large:
  for i in (43 if large else 12):
   puff(point,scatter(8.,9.),SPARK,random.randf_range(.17,.65),.067,.01,16.,.073)
 else:
  for i in 10: puff(point,scatter(3.,1.9),DUST,.48,.18,.43,6.)

# Solid fragments that arc, bounce once and settle.
func debris(point:Vector3,count:int,floor:float):
 for i in count:
  if chunks.size()>=lumps: return
  var chunk=Chunk.new()
  chunk.p=point
  chunk.v=scatter(9.5,6.6)+Vector3.UP*2.4
  chunk.axis=Vector3(random.randf_range(-1.,1.),random.randf_range(-1.,1.),.3).normalized()
  chunk.turn=random.randf_range(6.,17.)
  var size=random.randf_range(.07,.24)
  chunk.size=Vector3(size,size*random.randf_range(.3,.9),size*random.randf_range(.6,1.9))
  chunk.hot=i%3==0
  chunk.tint=[Color("2b2420"),Color("4a3a2a"),Color("38332e"),Color("5b4a35")][i%4].srgb_to_linear()
  chunk.life=random.randf_range(1.9,3.2)
  chunk.floor=floor
  chunks.append(chunk)

# A piece that came off a machine. It tumbles, lands and lies there for a while.
func part(point:Vector3,velocity:Vector3,size:Vector3,tint:Color,life:float,floor:float):
 if chunks.size()>=lumps: chunks.pop_front()
 var chunk=Chunk.new()
 chunk.p=point
 chunk.v=velocity
 chunk.axis=Vector3(random.randf_range(-.3,.3),1.,random.randf_range(-.3,.3)).normalized()
 chunk.turn=random.randf_range(3.,8.)
 chunk.size=size
 chunk.tint=tint
 chunk.life=life
 chunk.floor=floor
 chunks.append(chunk)

# The pressure front, drawn as one ring racing over the ground.
func front(point:Vector3):
 if rings.size()>=5: return
 if not geometry.has("ring"):
  var flat=PlaneMesh.new()
  flat.size=Vector2(2.,2.)
  geometry["ring"]=flat
 var node=MeshInstance3D.new()
 node.mesh=geometry["ring"]
 node.material_override=ShaderMaterial.new()
 node.material_override.shader=preload("res://blast_ring.gdshader")
 node.material_override.render_priority=3
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 node.position=point+Vector3.UP*.35
 rings.append({"node":node,"age":0.})

func update_chunks(dt:float):
 for ring in rings.duplicate():
  ring.age+=dt
  var t:float=ring.age/.42
  if t>=1.:
   ring.node.queue_free()
   rings.erase(ring)
   continue
  ring.node.scale=Vector3.ONE*lerpf(1.2,9.5,1.-pow(1.-t,2.2))
  ring.node.material_override.set_shader_parameter("progress",t)
 var n=0
 for chunk in chunks.duplicate():
  chunk.age+=dt
  if chunk.age>=chunk.life:
   chunks.erase(chunk)
   continue
  chunk.v.y-=dt*19.
  chunk.p+=chunk.v*dt
  chunk.angle+=chunk.turn*dt
  if chunk.p.y<chunk.floor+.06 and chunk.v.y<0.:
   chunk.p.y=chunk.floor+.06
   chunk.v=Vector3(chunk.v.x*.42,-chunk.v.y*.26 if chunk.v.y<-3. else 0.,chunk.v.z*.42)
   chunk.turn*=.35
  if chunk.hot and chunk.age<.8 and dt>0.: puff(chunk.p,Vector3.UP*.5,Color(.13,.12,.11,.42),.55,.16,.5)
  var shrink=1.-smoothstep(chunk.life-.4,chunk.life,chunk.age)
  rubble.set_instance_transform(n,Transform3D(Basis(chunk.axis,chunk.angle).scaled_local(chunk.size*shrink),chunk.p))
  rubble.set_instance_color(n,chunk.tint)
  n+=1
 rubble.visible_instance_count=n

func piece(parent,offset,size,code,glow=false,round_body=false):
 var obj=MeshInstance3D.new()
 if not geometry.has(round_body):
  var shape
  if round_body:
   shape=CylinderMesh.new()
   shape.radial_segments=8
   shape.height=1.
  else: shape=BoxMesh.new()
  geometry[round_body]=shape
 obj.mesh=geometry[round_body]
 var key=code+str(glow)
 if not paints.has(key):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(code)
  if glow:
   m.emission_enabled=true
   m.emission=Color(code)
   m.emission_energy_multiplier=5.
  paints[key]=m
 obj.material_override=paints[key]
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)
 obj.position=offset
 obj.scale=size
 if round_body: obj.rotation.x=PI/2
 return obj

# Where the aircraft in use carries its weapons. airframe.gd sets these.
var gun=Vector3(0.,-.61,-2.84)
var pod=Vector3(1.86,-.31,-.95)
var hand=1.                 # Guns on both sides take turns.
var warhead=6               # Damage of a direct rocket hit, set before firing.

func barrel(craft,heavy:bool) -> Vector3: return craft.to_global(pod*Vector3(side,1.,1.) if heavy else gun*Vector3(hand,1.,1.))

# power is the damage of one cannon round. Fractions carry over to later rounds.
# met tells what stands in the way of a round without a target. See demolition.gd.
func launch(craft,destination,target,heavy,power=1.,ammo="",grade=0,met={}):
 var start=barrel(craft,heavy)
 var dir=start.direction_to(destination)
 var body=Node3D.new()
 add_child(body)
 body.position=start
 var length=start.distance_to(destination)
 if heavy:
  side=-side
  piece(body,Vector3.ZERO,Vector3(.16,.98,.16),"61644f",false,true)
  piece(body,Vector3(0,0,-.42),Vector3(.17,.16,.17),"bc5c27",false,true)
  piece(body,Vector3(0,0,.33),Vector3(.41,.045,.24),"3e4437")
  piece(body,Vector3(0,0,.33),Vector3(.045,.41,.24),"3e4437")
  piece(body,Vector3(0,0,.61),Vector3(.133,.31,.133),"ffae31",true,true)
  var plume=piece(body,Vector3(0,0,1.09),Vector3(.174,1.24,.174),"ff9a20",true,true)
  plume.mesh=plume.mesh.duplicate()
  plume.mesh.top_radius=.02
  var motor=OmniLight3D.new()
  motor.light_color=Color("ff8f31")
  motor.light_energy=4.
  motor.omni_range=2.7
  motor.position.z=.55
  body.add_child(motor)
 else:
  hand=-hand
  var tint=Armory.ITEMS[ammo].tint if ammo!="" else ["ffc559","fff5d9"]
  piece(body,Vector3.ZERO,Vector3(.064,.064,minf(1.9,length*.42)),tint[0],true)
  piece(body,Vector3(0,0,-.5),Vector3(.092,.092,.29),tint[1],true)
 body.look_at(destination,Vector3.UP if absf(dir.y)<.98 else Vector3.FORWARD)
 muzzle(start,dir,heavy)
 sound("launch" if heavy else "cannon",-5. if heavy else -8.)
 var damage=warhead
 if not heavy:
  carry+=power
  damage=int(carry+.0001)
  carry-=damage
 if target!=null: target.pending+=damage
 missiles.append({"body":body,"start":start,"end":destination,"target":target,"damage":damage,
  "age":0.,"duration":maxf(.105,length/(25. if heavy else 76.)),"heavy":heavy,"met":met,
  "ammo":"" if heavy else ammo,"grade":grade,"trail":Color(4.,1.44,.32,.55) if ammo=="" else Color(tint_of(ammo)*3.4,.55)})

func tint_of(ammo:String) -> Color: return Color(Armory.ITEMS[ammo].tint[0])

func advance(dt):
 var impacts=[]
 for shot in missiles.duplicate():
  shot.age+=dt
  var t=minf(1.,shot.age/shot.duration)
  var fraction=t*(.58+.42*t) if shot.heavy else t
  var p=shot.start.lerp(shot.end,fraction)
  var old=shot.body.position
  if not shot.heavy and dt>0.:
   puff(p,(p-old).normalized()*2.,shot.trail,.055,.11,.06,0.,.39)
  if shot.heavy:
   p.y+=sin(PI*t)*.42
   var delta=p-old
   # look_at compares map coordinates, so a step under 4 cm fails 4 km out.
   if delta.length_squared()>.01:
    var dir=delta.normalized()
    shot.body.look_at(p,Vector3.UP if absf(dir.y)<.98 else Vector3.FORWARD)
    var count=maxi(1,ceili(delta.length()/.23))
    for i in count:
     var trail=old.lerp(p,float(i)/count)-dir*.52
     var eddy=sin((shot.start.distance_to(trail)+.45)*3.2)
     var drift=Vector3(.46,.39+.21*eddy,-.1+.23*eddy)
     puff(trail,scatter(.61,.58)+drift,Color(.54,.54,.52,.27+.058*eddy),random.randf_range(.69,1.04),.3,1.14+.34*eddy)
     puff(trail,-dir*4.2,Color(4.,.74,.14,.59),.076,.145,.04,0.,.16)
  shot.body.position=p
  if t>=1.:
   if shot.target!=null: shot.target.pending-=shot.damage
   shot.body.queue_free()
   missiles.erase(shot)
   impacts.append(shot)
 return impacts

func update_particles(dt):
 update_chunks(dt)
 for sheet in sheets.duplicate():
  sheet.age+=dt
  if sheet.age>=sheet.span:
   sheet.node.queue_free()
   sheets.erase(sheet)
  else:
   sheet.node.material_override.set_shader_parameter("lifetime",sheet.age/sheet.span)
 for f in flashes.duplicate():
  f.age+=dt
  if f.age>=f.span:
   f.light.queue_free()
   flashes.erase(f)
  else: f.light.light_energy=f.energy*pow(1.-f.age/f.span,2.)
 for i in range(particles.size()-1,-1,-1):
  var particle:Puff=particles[i]
  particle.age+=dt
  if particle.age>=particle.life:
   particles[i]=particles.back()
   particles.pop_back()
   continue
  if particle.age<0.: continue
  particle.v.y-=particle.gravity*dt
  particle.p+=particle.v*dt
 for i in particles.size():
  var particle:Puff=particles[i]
  var f=maxf(0.,particle.age/particle.life)
  var width=particle.size+f*particle.expansion
  var axis=particle.v*particle.stretch if particle.stretch>0. else Vector3.UP*width
  var orient=Basis(Vector3.RIGHT*width,axis,Vector3.BACK*width)
  var tint=particle.tint
  tint.a*=1.-f*f if particle.age>=0. else 0.
  batch.set_instance_transform(i,Transform3D(orient,particle.p))
  batch.set_instance_custom_data(i,tint)
 batch.visible_instance_count=particles.size()

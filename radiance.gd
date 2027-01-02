extends Node3D

# Light in the air and in the lens: sunbeams, rays between the trees, the glow around
# lamps and fires, lens flare, haze, and how the picture is graded through the day.
# The Mobile renderer has no volumetric light, so each effect is a small shader of its own.
const Forest=preload("res://flora/island_forest.gd")
const GRIDS=[Vector2i(144,14),Vector2i(256,22)] # Spokes and rings of the wheel of sunbeams.
const RAYS=[18,44]          # Rays between the trees, by setting.
const RANGE=46.             # How far away those rays show.
const HALOS=64
const POOLS=18
const AMBER=Color("ffc27a")
const PAD=Color("bfe6ff")
const LAMP=Color("ffd9a0")
const FIRE=Color("ff8a3a")
# Haze by landscape: density for each metre, height in metres at which it thins out, and tint.
const AIR={
 Forest.COAST:[.0006,16.,Vector3(1.,1.,1.)],
 Forest.DELTA:[.0036,7.,Vector3(.92,1.,.97)],
 Forest.FARM:[.0008,13.,Vector3(1.03,1.,.93)],
 Forest.DRY:[.0009,30.,Vector3(1.10,.98,.82)],
 Forest.RAINFOREST:[.0024,17.,Vector3(.88,1.,.93)],
 Forest.RIDGE:[.0015,26.,Vector3(.95,1.,1.05)],
 Forest.TOWN:[.0011,28.,Vector3(1.05,.98,.90)]}
# Shadow map splits in metres from the camera.
const SPLITS=[14.,36.,80.]

var shafts:=MeshInstance3D.new()
var flare:=MeshInstance3D.new()
var canopy:=MultiMeshInstance3D.new()
var halos:=MultiMeshInstance3D.new()
var rounds:=MultiMeshInstance3D.new()
var beams=2                 # Settings. See flight_settings.gd.
var flares=true
var glows=true
var hazy=true
var air=Vector3(.0006,16.,0.)
var hue=Vector3.ONE
var eye=1.                  # How far the eye has adjusted to the light.
var punch=0.                # A blast close by dazzles for a moment.
var clear=1.                # Sun that gets through the clouds.
var low_sun=0.              # 1 around sunrise and sunset.
var due=0.
var fixed=[]
var lit=[]                  # Patches of lit ground.
var searched=Vector3.INF
var reach=150.
var step=-1

func build(g):
 for node in [shafts,flare]:
  node.layers=2
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.extra_cull_margin=200.
  node.position.z=-1.
  g.cam.add_child(node)
 shafts.material_override=paint("shafts",6)
 flare.material_override=paint("flare",9)
 flare.mesh=lens()
 canopy.material_override=paint("treerays",3)
 halos.material_override=paint("halo",7)
 rounds.material_override=paint("pool",-50)
 var quad=QuadMesh.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 for item in [[canopy,quad,RAYS[1]],[halos,quad,HALOS],[rounds,plane,POOLS]]:
  var node=item[0]
  node.multimesh=MultiMesh.new()
  node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  node.multimesh.use_colors=true
  node.multimesh.use_custom_data=true
  node.multimesh.mesh=item[1]
  node.multimesh.instance_count=item[2]
  node.multimesh.visible_instance_count=0
  node.multimesh.custom_aabb=AABB(Vector3.ONE*-9000.,Vector3.ONE*18000.)
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  node.layers=2
  add_child(node)
 for node in [shafts,canopy]: node.material_override.set_shader_parameter("wear",g.WEAR)
 set_beams(beams)

func paint(shader:String,priority:int) -> ShaderMaterial:
 var mat=ShaderMaterial.new()
 mat.shader=load("res://%s.gdshader"%shader)
 mat.render_priority=priority
 return mat

func set_beams(value:int):
 beams=value
 if value==0: return
 shafts.mesh=plate(GRIDS[value-1])
 shafts.material_override.set_shader_parameter("steps",[18,30][value-1])
 shafts.material_override.set_shader_parameter("cell",TAU/GRIDS[value-1].x)
 searched=Vector3.INF

# The shader bends this sheet into a wheel.
static func plate(size:Vector2i) -> ArrayMesh:
 var points=PackedVector3Array()
 var index=PackedInt32Array()
 for y in size.y+1: for x in size.x+1: points.append(Vector3(float(x)/size.x,float(y)/size.y,0.))
 for y in size.y:
  for x in size.x:
   var a=y*(size.x+1)+x
   index.append_array([a,a+1,a+size.x+1,a+1,a+size.x+2,a+size.x+1])
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_INDEX]=index
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

# Place on the line from the sun (0) through the middle (1), size, kind and color.
static func lens() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for part in [[0.,.95,0,Color(1.,.86,.66)],[.58,.055,1,Color(.18,.12,.06)],[.80,.030,1,Color(.08,.16,.13)],[1.28,.085,1,Color(.06,.10,.15)],[1.46,.040,1,Color(.17,.09,.05)],[1.78,.17,1,Color(.03,.055,.07)],[2.05,.36,2,Color(.035,.022,.014)]]:
  var tint:Color=part[3]
  tint.a=part[2]*.25
  for c in [Vector2(0.,0.),Vector2(1.,0.),Vector2(0.,1.),Vector2(1.,0.),Vector2(1.,1.),Vector2(0.,1.)]:
   st.set_color(tint)
   st.set_uv(c)
   st.set_uv2(Vector2(part[0],part[1]))
   st.add_vertex(Vector3(c.x-.5,c.y-.5,0.))
 return st.commit()

func reset():
 punch=0.
 due=0.
 searched=Vector3.INF

# A blast dazzles more the closer it is.
func dazzle(g,point:Vector3,power:float):
 punch=minf(1.,punch+power*clampf(1.-g.cam.position.distance_to(point)/120.,0.,1.))

func advance(g,dt:float):
 var sky=g.sky
 var to:Vector3=sky.heading(sky.hour)
 var eye_at:Vector3=g.cam.global_position
 var look:Vector3=-g.cam.global_basis.z
 clear=(1.-smoothstep(.62,.95,sky.cover))*(1.-.5*sky.fog)*(1.-.8*sky.rain)
 low_sun=smoothstep(-.02,.06,to.y)*(1.-smoothstep(.30,.62,to.y))*sky.day
 var ground:float=g.height(eye_at.x,eye_at.z)
 fit_shadows(g,maxf(0.,eye_at.y-maxf(ground,0.)))
 mood(g,dt,eye_at,ground)
 # Sunbeams.
 var strength=(lerpf(.34,1.,low_sun) if sky.day>.2 else .20)*smoothstep(-.01,.06,to.y)*(.25+.75*clear)*(1.+.2*sky.fog)
 var sunny:Color=g.sun.light_color
 var ahead=look.dot(to)
 shafts.visible=beams>0 and ahead>-.1 and strength>.02 and g.sun.visible
 if shafts.visible: shafts.material_override.set_shader_parameter("tint",Vector3(sunny.r,sunny.g,sunny.b)*Vector3(1.05,.95,.78)*strength*.95)
 flare.visible=flares and ahead>.3 and g.sun.visible and clear>.05
 if flare.visible: flare.material_override.set_shader_parameter("tint",Vector3(sunny.r,sunny.g,sunny.b)*clear*(lerpf(.34,.72,low_sun) if sky.day>.2 else .10))
 due-=dt
 # Rays between the trees, near the ground only.
 canopy.visible=beams>0 and eye_at.y-ground<46. and sky.day>.3 and clear>.1
 if canopy.visible:
  if searched.distance_squared_to(eye_at)>36.:
   searched=eye_at
   plant(g,eye_at,to)
  canopy.material_override.set_shader_parameter("power",clear*lerpf(.045,.11,low_sun)*(1.+.8*sky.fog))
  canopy.material_override.set_shader_parameter("tint",Vector3(sunny.r,sunny.g,sunny.b))
  canopy.material_override.set_shader_parameter("reach",RANGE)
 halos.visible=glows
 rounds.visible=glows and sky.lamps>.05
 if glows: shine(g,eye_at,sky.lamps)

# The same gaps in the same crowns let the sun through each time you come by.
func plant(g,here:Vector3,to:Vector3):
 var flat=Vector2(here.x,here.z)
 var found=[]
 for item in g.forest.trees_near(flat,RANGE):
  var p:Vector3=item[0].origin
  var place:int=g.forest.biome(Vector2(p.x,p.z),p.y,0.)
  if place not in [Forest.RAINFOREST,Forest.DELTA,Forest.RIDGE,Forest.FARM]: continue
  var dice=fposmod(sin(p.x*12.9898+p.z*78.233)*43758.5453,1.)
  if dice>(.9 if place==Forest.RAINFOREST else .45): continue
  found.append([flat.distance_squared_to(Vector2(p.x,p.z)),item,dice])
 found.sort_custom(func(a,b): return a[0]<b[0])
 var many:MultiMesh=canopy.multimesh
 var n=mini(found.size(),RAYS[beams-1])
 for i in n:
  var item=found[i][1]
  var dice:float=found[i][2]
  var tall:float=g.forest.trunk(item).y
  var turn=dice*61.
  var foot:Vector3=item[0].origin+Vector3(cos(turn),0.,sin(turn))*(1.4+tall*.22*fposmod(dice*17.,1.))
  foot.y=g.height(foot.x,foot.z)-.2
  var long=minf(tall*1.15/maxf(to.y,.28),34.)
  many.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(.7+1.9*fposmod(dice*7.,1.),long,1.)),foot))
  many.set_instance_custom_data(i,Color(.45+.55*fposmod(dice*29.,1.),0.,0.,0.))
 many.visible_instance_count=n

# ---- Lamps ----

# Lamps that stay where they are, looked up now and then.
func lights(g,here:Vector3,dark:float):
 fixed.clear()
 if dark<.05: return
 for p in g.citadel.streetlights: if here.distance_squared_to(p)<62500.: fixed.append([p,LAMP,1.5,240.,true])
 for site in g.hostiles.sites.values():
  for u in site.units:
   if u.hp>0 and u.kind in g.lamps.GLOWS and here.distance_squared_to(u.node.position)<62500.: fixed.append([u.node.position+Vector3.UP*(u.aim+1.1),AMBER,1.25,240.,false])
 for rank in g.world_zones.decks():
  var p:Vector3=g.world_zones.pad_point(rank)
  if here.distance_squared_to(p)>40000. or not g.world_zones.pad_unlocked(rank,g.stage): continue
  for i in 4: fixed.append([p+Vector3(0.,.45,0.)+Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5+PI*.25)*2.68,PAD,.5,190.,false])
 for p in g.missions.glows(g)+g.operations.glows(g)+g.hamlets.glows(g): fixed.append([p,AMBER,1.9,200.,false])
 fixed.sort_custom(func(a,b): return here.distance_squared_to(a[0])<here.distance_squared_to(b[0]))

func shine(g,here:Vector3,dark:float):
 if due<=0.:
  due=.5
  lights(g,here,dark)
 lit.clear()
 var n=0
 var many:MultiMesh=halos.multimesh
 var eyes:Vector3=g.cam.global_position
 for l in moving(g,here,dark)+fixed:
  if n>=HALOS: break
  var power:float=l[5] if l.size()>5 else dark
  if l.size()>6: power*=smoothstep(-.02,.45,l[6].dot(l[0].direction_to(eyes)))
  if power<=.01: continue
  many.set_instance_transform(n,Transform3D(Basis.IDENTITY,l[0]))
  many.set_instance_color(n,l[1]*power)
  many.set_instance_custom_data(n,Color(l[2],l[3],0.,0.))
  n+=1
 many.visible_instance_count=n
 # Light on the ground: in front of cars, and under street lamps.
 for l in fixed: if l[4] and lit.size()<POOLS: lit.append([Transform3D(Basis.from_scale(Vector3(13.,1.,13.)),l[0]-Vector3.UP*3.44),.30])
 many=rounds.multimesh
 for i in mini(POOLS,lit.size()):
  many.set_instance_transform(i,lit[i][0])
  many.set_instance_color(i,LAMP*lit[i][1]*dark)
 many.visible_instance_count=mini(POOLS,lit.size())

# Headlights, searchlights, fires and blasts.
func moving(g,here:Vector3,dark:float) -> Array:
 var list=[]
 for f in g.weapons.flashes:
  if not is_instance_valid(f.light): continue
  var left=clampf(1.-f.age/f.span,0.,1.)
  list.append([f.light.global_position,f.light.light_color,clampf(f.light.omni_range*.42,.5,5.5),420.,false,minf(1.5,f.energy*.05+.15)*left*left])
 for fire in g.blaze.fires:
  if here.distance_squared_to(fire.p)<48400.: list.append([fire.p+Vector3.UP*(.8+fire.up),FIRE,1.6+fire.size*1.3,220.,false,(.14+.50*dark)*clampf(fire.life,0.,1.)])
 for spot in g.signals.lights(): list.append(spot)
 if dark<.1: return list
 if g.rover.lamp.visible:
  # The glow of a headlight is only seen from in front of it.
  for spot in g.rover.lenses(): list.append([spot,LAMP,.6,160.,false,dark,g.rover.facing()])
 for beam in g.lamps.beams: if beam.light.visible: list.append([beam.light.position,Color("dfeeff"),1.5,300.,false])
 for car in g.townsfolk.cars:
  if car.node==null or not is_instance_valid(car.node) or not car.node.visible or here.distance_squared_to(car.node.position)>32400.: continue
  for spot in headlights(car,dark): list.append(spot)
 return list

func headlights(car,dark=1.) -> Array:
 var list=[]
 var pose:Transform3D=car.node.global_transform
 var nose:float=car.size.long*.5
 var wide:float=car.size.wide*.37
 for i in 2:
  var side=wide*(i*2.-1.)
  if car.dents.lit(i): list.append([pose*Vector3(side,.78,-nose-.04),LAMP,.75,170.,false,dark,-pose.basis.z])
  if car.dents.lit(2+i): list.append([pose*Vector3(side,.82,nose+.04),Color("ff3a20"),.32,110.,false,dark,pose.basis.z])
 if car.dents.lamps()>0: lit.append([pose*Transform3D(Basis.from_scale(Vector3(5.2,1.,15.)),Vector3(0.,.10,-nose-7.)),.22])
 return list

# ---- The picture ----

# The camera and the eye: contrast and color by the hour, more light under trees, less toward the sun.
func mood(g,dt:float,here:Vector3,ground:float):
 var sky=g.sky
 var env:Environment=g.environment
 var ease=1.-exp(-dt*1.4)
 punch=move_toward(punch,0.,dt*2.6)
 var place:int=g.forest.biome(Vector2(here.x,here.z),ground,0.)
 var goal:Array=AIR.get(place,AIR[Forest.COAST])
 # Cool nights leave mist that the sun lifts. Midday is clear.
 var thick=lerpf(.55,1.9,maxf(low_sun,.45*(1.-sky.day)))*(1.+1.2*sky.rain)*(1.-.6*sky.fog)
 air=air.lerp(Vector3(goal[0]*thick,goal[1],0.),ease)
 hue=hue.lerp(goal[2],ease)
 g.mist_material.set_shader_parameter("veil",air if hazy else Vector3(0.,10.,0.))
 g.mist_material.set_shader_parameter("veil_tint",hue)
 var under=0.
 if here.y-ground<14.: under=canopy_over(g,here)
 elif g.camera_mode==g.CameraMode.TACTICAL and g.state=="":
  # From above, what counts is the shade around the player.
  var p:Vector3=g.player.position
  if p.y-g.height(p.x,p.z)<16.: under=canopy_over(g,p)*.6
 var glare=pow(maxf(0.,(-g.cam.global_basis.z).dot(sky.heading(sky.hour))),6.)*clear*sky.day
 eye=lerpf(eye,1.+(.42 if place in [Forest.RAINFOREST,Forest.DELTA] else .12)*under-(.10+.14*low_sun)*glare+.08*(1.-sky.day),ease)
 # Leaves pass light on, so shade under trees is not as deep as behind a wall.
 sky.relief=lerpf(sky.relief,.22*under,ease)
 env.tonemap_exposure=eye*(1.-.10*punch)
 var gloom=maxf(sky.rain,smoothstep(.7,1.,sky.cover))
 env.adjustment_enabled=true
 env.adjustment_contrast=1.02+.05*low_sun-.03*gloom-.03*sky.fog
 env.adjustment_saturation=lerpf(.90,1.05,sky.day)+.09*low_sun-.13*gloom
 env.glow_intensity=.80+.15*low_sun+.45*sky.fog+.35*(1.-sky.day)+1.1*punch
 env.glow_bloom=.004+.010*low_sun+.02*sky.fog+.012*(1.-sky.day)+.08*punch

# How much of the sky the crowns hide, from 0 to 1.
func canopy_over(g,here:Vector3) -> float:
 var sum=0.
 for item in g.forest.trees_near(Vector2(here.x,here.z),9.):
  var away=Vector2(item[0].origin.x-here.x,item[0].origin.z-here.z).length()
  sum+=1.-smoothstep(2.,9.,away)
 return minf(1.,sum*.45)

# ---- Shadows ----

# From high up nothing stands close to the camera, so the shadow map starts further out
# and reaches further. It moves in steps, or its edges would crawl.
func fit_shadows(g,above:float):
 var now=clampi(roundi(above/24.),0,8)
 if step>=0 and absf(above/24.-step)<.8: now=step
 if now==step: return
 step=now
 refit(g)

func refit(g):
 var extra=maxf(0.,step)*24.
 var end=minf(reach+extra*lerpf(.8,1.5,smoothstep(40.,110.,extra)),reach*2.6)
 g.sun.directional_shadow_max_distance=end
 var last=0.
 for i in 3:
  last=clampf((SPLITS[i]*clampf(reach/150.,.45,1.25)+extra*[.55,.75,.9][i])/end,last+.05,.85+i*.05)
  g.sun.set("directional_shadow_split_%d"%(i+1),last)
 for m in g.forest.ground_materials: m.set_shader_parameter("shadow_reach",end if g.sun.shadow_enabled else 0.)

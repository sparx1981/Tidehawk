extends MultiMeshInstance3D

# Wheel tracks. Mud and wet sand take deep ones, which fill with water in the rain.
# Hard ground only gets a stain. Old tracks fade, and the oldest make room for new ones.
const Soil=preload("res://land/soil.gd")
const COUNT=720
const STEP=.62              # Longest piece, in meters.
const BREAK=3.              # A longer gap starts a new track.
const MUD=[.56,1.,.70,.42,.95,.52,.40] # How soft the dry ground of each landscape is: coast, delta, farms, savanna, rainforest, ridge, town.
var next=0
var clock=0.
var soak=0.                 # Rain in the ground. It drains slowly.
var ends={}                 # Last point of each wheel's track, and the distance so far.
const REPEAT=TAU/26.*8.     # The tread repeats here, so the distance stays a small number.
var soft=0.                 # The ground under the vehicle.
var sandy=0.
var earth=Color.BROWN

func _ready():
 var piece=PlaneMesh.new()
 piece.size=Vector2.ONE
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.use_custom_data=true
 multimesh.use_colors=true
 multimesh.mesh=piece
 multimesh.instance_count=COUNT
 multimesh.visible_instance_count=0
 multimesh.custom_aabb=AABB(Vector3(-6000.,-50.,-8000.),Vector3(12000.,900.,10000.))
 var ink=ShaderMaterial.new()
 ink.shader=preload("res://ruts.gdshader")
 ink.render_priority=-1
 ink.set_shader_parameter("wear",preload("res://wear.png"))
 material_override=ink
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 top_level=true

func advance(g,dt:float):
 clock+=dt
 var rain:float=g.weather.intensity
 soak=move_toward(soak,smoothstep(.15,.5,rain),dt/(45. if rain>.15 else 260.))
 visible=multimesh.visible_instance_count>0
 if not visible: return
 material_override.set_shader_parameter("now",clock)
 material_override.set_shader_parameter("flood",soak)

# How deep a wheel sinks here, from 0 on rock to 1 in mud. Also sets how sandy it is.
func feel(g,p:Vector3) -> float:
 var flat=Vector2(p.x,p.z)
 sandy=clampf(g.full_world.beaches.sand(flat)*1.3-.2,0.,1.)
 var k:int=g.forest.biome(flat,p.y,0.)
 var wet=clampf(maxf(soak,1.-p.y/1.6),0.,1.)     # The sea soaks the lowest ground.
 var give=lerpf(MUD[k]*.62,minf(1.,MUD[k]+.45),wet)
 if k==1: give=maxf(give,.92)
 soft=lerpf(give,lerpf(.72,.90,wet),sandy)
 earth=(Color(Soil.SOILS[k][0]).srgb_to_linear()*Soil.LIGHT).lerp(Color(.50,.41,.27),sandy)
 return soft

func muddy() -> bool: return soft>.7 and sandy<.5

func lift(): ends.clear()

# Draw the track of one wheel up to this point.
func lay(wheel:int,p:Vector3,up:Vector3,wide:float,ground:float):
 if not wheel in ends or ends[wheel][0].distance_to(p)>BREAK:
  ends[wheel]=[p,0.]
  return
 var from:Vector3=ends[wheel][0]
 var length=from.distance_to(p)
 if length<STEP: return
 var way=(p-from)/length
 var side=way.cross(up).normalized()
 var far=ends[wheel][1]+length
 multimesh.set_instance_transform(next,Transform3D(Basis(side*wide*lerpf(2.,2.7,ground),side.cross(way),-way*(length+.03)),(from+p)*.5))
 multimesh.set_instance_custom_data(next,Color(ground,sandy,clock,fposmod(far,REPEAT)+1.))
 multimesh.set_instance_color(next,earth)
 next=(next+1)%COUNT
 multimesh.visible_instance_count=mini(COUNT,multimesh.visible_instance_count+1)
 ends[wheel]=[p,far]

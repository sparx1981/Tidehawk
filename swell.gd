extends RefCounted

# The height of the sea, exactly as tide.gdshader draws it. Everything that floats uses it.
# Each wave has a direction and length, a height in metres and a speed.
# tools/sky/check.gd compares these numbers with the shader.
const WAVES=[[Vector2(.43,.63),.083,2.74],[Vector2(.94,.45),.046,3.2],[Vector2(-.32,1.6),.023,4.],[Vector2(1.48,1.95),.013,4.9],[Vector2(-.65,-.42),.024,4.7]]
# Long rollers that only a strong wind builds.
const ROLLERS=[[Vector2(.17,.215),.46,1.64],[Vector2(.27,.10),.25,1.68]]
const SQUALL=2.3            # Sea strength under the local squall.

# 1 is an ordinary breezy day. Fog is almost flat and a storm is above 2.5.
static func strength(g,p:Vector3) -> float:
 var sea:float=g.sky.sea
 return lerpf(sea,maxf(sea,SQUALL),g.weather.front_at(Vector2(p.x,p.z)))

static func rollers(sea:float) -> float: return smoothstep(.95,2.6,sea)

static func height(g,p:Vector3) -> float:
 var flat=Vector2(p.x,p.z)
 var deep:float=-g.height(p.x,p.z)
 var calm=lerpf(1.,.24,1.-smoothstep(.7,4.4,deep))*(1.-.76*shelter(p))
 var sea=strength(g,p)
 var time:float=g.atmosphere.elapsed
 var size=[sea,sea,sqrt(sea),sqrt(sea),sea*g.weather.strength_at(flat)]
 var y=0.
 for i in WAVES.size(): y+=one(WAVES[i],flat,time)*size[i]
 var long=rollers(sea)
 if long>0.: for wave in ROLLERS: y+=one(wave,flat,time)*long
 return y*calm

static func one(wave:Array,p:Vector2,time:float) -> float:
 var a:float=wave[0].dot(p)-wave[2]*time
 return wave[1]*(sin(a)-.12*cos(a*2.))

# Marsh channels and the gorge lie still.
static func shelter(p:Vector3) -> float:
 var river=-117.+sin((p.x+184.)*.041)*12.+(p.x+151.)*.12
 var channel=(1.-smoothstep(12.,26.,absf(p.z-river)))*(1.-smoothstep(-90.,-44.,p.x))*smoothstep(-242.,-218.,p.x)
 var basin=1.-smoothstep(.7,1.25,Vector2((p.x+154.)/27.,(p.z+157.)/19.).length())
 var axis=-1370.-sin(p.z*.004)*136.
 var gorge=(1.-smoothstep(92.,156.,absf(p.x-axis)))*(1.-smoothstep(210.,675.,absf(p.z+1620.)))
 return maxf(maxf(channel,basin),gorge*.82)

# Height and tilt for a hull: metres from the middle to the bow and to each side.
static func ride(g,p:Vector3,forward:Vector3,long:float,wide:float) -> Array:
 var side=forward.cross(Vector3.UP)
 var bow=height(g,p+forward*long)
 var stern=height(g,p-forward*long)
 var port=height(g,p-side*wide)
 var star=height(g,p+side*wide)
 return [(bow+stern+port+star)*.25,atan2(bow-stern,long*2.),atan2(star-port,wide*2.)]

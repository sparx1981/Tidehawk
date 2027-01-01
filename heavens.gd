extends Node3D

# The clock, the sun and moon, clouds and island-wide weather. It drives every
# shader through the values in sky.gdshaderinc. coastal_weather.gd still runs the
# squall off Port Sovereign and draws the rain.
const HOUR=60.              # Real seconds in one game hour, so a day lasts 24 minutes.
const START=9.
const AFTERNOON=16.788      # The title screen and the original fixed light.
const RISE=5.
const SET=21.
const TILT=46.08            # Degrees the sun climbs at noon.
const MOON_TILT=52.
const STORM_LIGHT=Color("ccd9e5")
const BLEND=42.             # Seconds one kind of weather takes to become the next.
const TURN=.5               # The light turns in steps smaller than a shadow texel.
# Shader radiance is linear. Light colors are picked in sRGB.
# low: horizon. high: zenith. sun: light color. power: its energy. air: ambient
# color. lift: ambient energy. tone: sky lighting. lit: effects without lighting.
const KEYS=[
 {"at":0.,"low":Vector3(.036,.062,.116),"high":Vector3(.008,.018,.052),"sun":Color("a9c4ff"),"power":.74,"air":Color("6f95e6"),"lift":.95,"tone":Vector3(.20,.29,.49),"lit":Vector3(.20,.27,.42),"glow":Vector3(.05,.075,.13),"stars":1.,"lamps":1.,"day":0.},
 {"at":3.6,"low":Vector3(.036,.062,.116),"high":Vector3(.008,.018,.052),"sun":Color("a9c4ff"),"power":.70,"air":Color("6f95e6"),"lift":.95,"tone":Vector3(.20,.29,.49),"lit":Vector3(.20,.27,.42),"glow":Vector3(.05,.075,.13),"stars":1.,"lamps":1.,"day":0.},
 {"at":4.6,"low":Vector3(.30,.27,.34),"high":Vector3(.035,.075,.20),"sun":Color("b6c8f4"),"power":.06,"air":Color("8aa2de"),"lift":.92,"tone":Vector3(.34,.39,.58),"lit":Vector3(.27,.31,.44),"glow":Vector3(.10,.07,.09),"stars":.45,"lamps":1.,"day":.1},
 {"at":5.0,"low":Vector3(.42,.29,.31),"high":Vector3(.06,.13,.32),"sun":Color("ff9a62"),"power":0.,"air":Color("a4b2de"),"lift":.86,"tone":Vector3(.52,.50,.64),"lit":Vector3(.38,.38,.47),"glow":Vector3(.46,.18,.08),"stars":.15,"lamps":.9,"day":.3},
 {"at":5.8,"low":Vector3(.56,.42,.38),"high":Vector3(.10,.22,.48),"sun":Color("ffa468"),"power":.92,"air":Color("bcc6e4"),"lift":.66,"tone":Vector3(.78,.71,.74),"lit":Vector3(.68,.61,.62),"glow":Vector3(.95,.42,.13),"stars":0.,"lamps":.4,"day":.75},
 {"at":7.2,"low":Vector3(.70,.71,.72),"high":Vector3(.11,.33,.67),"sun":Color("ffd0a0"),"power":1.58,"air":Color("cfe0f4"),"lift":.54,"tone":Vector3(.88,.86,.87),"lit":Vector3(.92,.89,.87),"glow":Vector3(.55,.33,.14),"stars":0.,"lamps":0.,"day":1.},
 {"at":11.,"low":Vector3(.72,.89,.99),"high":Vector3(.095,.37,.79),"sun":Color("fff0dd"),"power":1.94,"air":Color("d5edff"),"lift":.56,"tone":Vector3(1.03,1.03,1.03),"lit":Vector3(1.02,1.02,1.02),"glow":Vector3(.22,.19,.13),"stars":0.,"lamps":0.,"day":1.},
 {"at":14.,"low":Vector3(.72,.89,.99),"high":Vector3(.097,.37,.79),"sun":Color("ffeed8"),"power":1.94,"air":Color("d5edff"),"lift":.56,"tone":Vector3(1.03,1.03,1.03),"lit":Vector3(1.02,1.02,1.02),"glow":Vector3(.22,.19,.13),"stars":0.,"lamps":0.,"day":1.},
 {"at":AFTERNOON,"low":Vector3(.73,.89,.98),"high":Vector3(.106,.38,.78),"sun":Color("ffe3c1"),"power":1.82,"air":Color("d5edff"),"lift":.54,"tone":Vector3(1.,1.,1.),"lit":Vector3(1.,1.,1.),"glow":Vector3(.30,.22,.12),"stars":0.,"lamps":0.,"day":1.},
 {"at":18.8,"low":Vector3(.72,.62,.53),"high":Vector3(.12,.31,.63),"sun":Color("ffc68c"),"power":1.58,"air":Color("d2dcf0"),"lift":.53,"tone":Vector3(.92,.85,.82),"lit":Vector3(.95,.87,.81),"glow":Vector3(.68,.36,.12),"stars":0.,"lamps":0.,"day":1.},
 {"at":20.1,"low":Vector3(.50,.31,.30),"high":Vector3(.11,.17,.41),"sun":Color("ff9450"),"power":1.06,"air":Color("c8c0de"),"lift":.66,"tone":Vector3(.88,.72,.70),"lit":Vector3(.77,.60,.54),"glow":Vector3(1.12,.41,.09),"stars":0.,"lamps":.35,"day":.8},
 {"at":21.,"low":Vector3(.40,.20,.24),"high":Vector3(.065,.095,.27),"sun":Color("ff7f48"),"power":0.,"air":Color("a6a8da"),"lift":.86,"tone":Vector3(.58,.49,.62),"lit":Vector3(.42,.37,.46),"glow":Vector3(.66,.19,.06),"stars":.12,"lamps":.9,"day":.3},
 {"at":21.5,"low":Vector3(.29,.21,.30),"high":Vector3(.038,.065,.18),"sun":Color("b6c8f4"),"power":.10,"air":Color("8aa0de"),"lift":.92,"tone":Vector3(.34,.37,.57),"lit":Vector3(.27,.30,.43),"glow":Vector3(.10,.08,.11),"stars":.5,"lamps":1.,"day":.1},
 {"at":22.6,"low":Vector3(.036,.062,.116),"high":Vector3(.008,.018,.052),"sun":Color("a9c4ff"),"power":.70,"air":Color("6f95e6"),"lift":.95,"tone":Vector3(.20,.29,.49),"lit":Vector3(.20,.27,.42),"glow":Vector3(.05,.075,.13),"stars":1.,"lamps":1.,"day":0.}
]
# next lists what may follow, and a kind listed twice is twice as likely.
const KINDS={
 "clear":{"name":"CLEAR","cover":.16,"rain":0.,"fog":0.,"wind":.5,"sea":.55,"next":["fair","fair","cloudy","mist"]},
 "fair":{"name":"FAIR","cover":.42,"rain":0.,"fog":0.,"wind":.6,"sea":.8,"next":["clear","clear","cloudy","cloudy"]},
 "cloudy":{"name":"CLOUDY","cover":.80,"rain":0.,"fog":.10,"wind":.9,"sea":1.2,"next":["fair","fair","rain","mist"]},
 "rain":{"name":"RAIN","cover":.93,"rain":.62,"fog":.28,"wind":1.1,"sea":1.7,"next":["cloudy","cloudy","storm"]},
 "storm":{"name":"STORM","cover":1.,"rain":1.,"fog":.38,"wind":2.,"sea":2.7,"next":["rain","cloudy"]},
 "mist":{"name":"FOG","cover":.66,"rain":0.,"fog":1.,"wind":.2,"sea":.3,"next":["fair","cloudy"]}
}
const QUIET=300.            # A new game opens with this many seconds of fair weather.

var relief=0.              # Shade is less deep under trees. Set by radiance.gd.
var hour=START
var kind="fair"
var past="fair"
var mix=1.                  # How far the sky has moved from past to kind.
var left=QUIET
var drift=0.
var flash=0.
var strike=9.
var cover=.42
var rain=0.
var fog=0.
var wind=.6
var sea=.8                  # Wave strength. 1 is an ordinary breezy day.
var day=1.
var lamps=0.
var gust:=Vector2.ZERO
var sun:DirectionalLight3D
var fill:DirectionalLight3D
var environment:Environment
var shown:=Vector3.ONE*-1.  # Sky lighting in use. It renders again only after a visible change.
var random=RandomNumberGenerator.new()
const MORNING=8.5           # The clock stays between these with ALWAYS DAY.
const EVENING=17.
var steady=false
var soft=false              # No lightning flashes.
var downpour:=AudioStreamPlayer.new()
var thunder:=AudioStreamPlayer.new()

func setup(light:DirectionalLight3D,second:DirectionalLight3D,env:Environment):
 random.randomize()
 sun=light
 fill=second
 environment=env
 for node in [sun,fill]: node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 downpour.stream=preload("res://rain.wav")
 downpour.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 downpour.stream.loop_end=int(downpour.stream.get_length()*downpour.stream.mix_rate)
 downpour.volume_db=-80.
 thunder.stream=preload("res://thunder.wav")
 add_child(downpour)
 add_child(thunder)
 apply(AFTERNOON,0.)

func reset(at=START,weather="fair"):
 hour=fposmod(at,24.)
 kind=weather
 past=weather
 mix=1.
 left=QUIET
 flash=0.
 blend()
 if sun: apply(hour,rain)

func change(to:String):
 past=kind
 kind=to
 mix=0.
 left=random.randf_range(150.,320.)*(.7 if to in ["storm","mist"] else 1.)

# Fog belongs to the early hours. At other times fair weather takes its place.
func forecast() -> String:
 var options=KINDS[kind].next
 var pick:String=options[random.randi()%options.size()]
 if pick=="mist" and not (hour>2. and hour<8.): pick="fair" if kind!="fair" else "clear"
 return pick

func blend():
 var t=smoothstep(0.,1.,mix)
 var a=KINDS[past]
 var b=KINDS[kind]
 cover=lerpf(a.cover,b.cover,t)
 rain=lerpf(a.rain,b.rain,t)
 fog=lerpf(a.fog,b.fog,t)
 wind=lerpf(a.wind,b.wind,t)
 sea=lerpf(a.sea,b.sea,t)

func advance(g,dt:float):
 hour=fposmod(hour+dt/HOUR,24.)
 if steady: hour=clampf(hour,MORNING,EVENING)
 drift+=dt*(.45+wind*.9)
 mix=minf(1.,mix+dt/BLEND)
 left-=dt
 if left<=0.: change(forecast())
 blend()
 # Gusts swing around the prevailing wind.
 var swing=sin(drift*.31)*.5+sin(drift*.13+1.7)*.4
 gust=Vector2(-.83,-.56).rotated(swing)*maxf(0.,wind-1.)*(.62+.38*sin(drift*.74))
 flash=maxf(0.,flash-dt*2.6)
 if rain>.8 and dt>0.:
  strike-=dt
  if strike<=0.:
   # One soft pulse at a time. The sky never strobes.
   strike=random.randf_range(8.,19.)
   flash=random.randf_range(.5,1.) if not soft else 0.
   thunder.pitch_scale=random.randf_range(.82,1.15)
   thunder.volume_db=-12.+g.weather_db
   thunder.play()
 var title=g.state=="TIDEHAWK"
 apply(AFTERNOON if title else hour,0. if title else g.weather.intensity)
 var loud=0. if g.state!="" else g.weather.intensity
 downpour.volume_db=lerpf(-46.,-19.,sqrt(loud))+g.weather_db
 if loud>.02 and not downpour.playing: downpour.play()
 elif loud<=.02 and downpour.playing: downpour.stop()

static func sample(at:float) -> Dictionary:
 var i=0
 while i+1<KEYS.size() and KEYS[i+1].at<=at: i+=1
 var a=KEYS[i]
 var b=KEYS[(i+1)%KEYS.size()]
 var span=fposmod(b.at-a.at,24.)
 var t=clampf((at-a.at)/span,0.,1.)
 var out={}
 for key in a: out[key]=lerp(a[key],b[key],t)
 return out

# The sun crosses by day and the moon by night. Their light is out when they swap.
static func heading(at:float) -> Vector3:
 var night=at<RISE or at>=SET
 var share=fposmod(at-SET,24.)/(24.-SET+RISE) if night else (at-RISE)/(SET-RISE)
 var tilt=deg_to_rad(MOON_TILT if night else TILT)
 var angle=PI*share
 return Vector3(cos(angle),sin(angle)*sin(tilt),sin(angle)*cos(tilt))

static func luminance(c:Vector3) -> float: return c.dot(Vector3(.2126,.7152,.0722))

func apply(at:float,storm:float):
 var k=sample(at)
 var t=maxf(storm,smoothstep(.5,1.,cover)*.55)
 var title=at==AFTERNOON and storm==0.
 if title: t=0.
 day=k.day
 lamps=k.lamps if title else maxf(k.lamps,smoothstep(.55,1.,t)*.55)
 var to:Vector3=heading(at)
 sun.light_energy=k.power*lerpf(1.,.401,t)
 sun.light_color=k.sun.lerp(STORM_LIGHT if k.day>.5 else k.sun,t)
 sun.shadow_opacity=lerpf(1.,.50,t)*(1.-relief)
 sun.visible=sun.light_energy>.002
 if sun.basis.z.angle_to(to)>deg_to_rad(.25*TURN) or title:
  # Light travels along -Z. The fill comes from the far side of the sky.
  var level=Vector3(maxf(absf(to.x),.001)*signf(to.x+.0001),maxf(to.y,.035),to.z).normalized()
  sun.basis=Basis.looking_at(-level)
  fill.basis=Basis.looking_at(-Vector3(-level.x*.87,.48,-level.z*.87-.15).normalized())
 fill.light_energy=lerpf(.13,.23,k.day)
 fill.light_color=Color("c4e4ff").lerp(Color("86a8f0"),1.-k.day)
 var tone:Vector3=k.tone*lerpf(1.,.74,t)
 var low:Vector3=k.low.lerp(Vector3(.60,.71,.80)*luminance(k.low)*.84,t*.86)
 var high:Vector3=k.high.lerp(Vector3(.50,.59,.68)*lerpf(luminance(k.high),luminance(k.low),.52),t*.92)
 var lit:Vector3=k.lit*lerpf(1.,.66,t)
 var glow:Vector3=k.glow*(1.-.88*t)
 environment.ambient_light_color=k.air
 environment.ambient_light_energy=k.lift*lerpf(1.,.86,t)*(1.+flash*.5)
 var yaw=-.84+atan2(to.x,to.z)-atan2(-.677,.510)
 environment.sky_rotation=Vector3(0.,yaw,0.)
 var gap=(tone-shown).abs()/tone.max(Vector3.ONE*.1)
 if maxf(gap.x,maxf(gap.y,gap.z))>.035:
  shown=tone
  environment.sky.sky_material.set_shader_parameter("tone",tone)
 var haze=0. if title else fog
 put("sky_sun",to,k.day)
 put("sky_low",low,.42 if title else cover)
 put("sky_high",high,haze)
 put("sky_light",lit,lamps)
 put("sky_glow",glow,k.stars)
 RenderingServer.global_shader_parameter_set("sky_mood",Vector4(0. if title else rain,flash*.55,yaw,drift))
 RenderingServer.global_shader_parameter_set("sea_state",.8 if title else sea)

func put(key:String,v:Vector3,w:float): RenderingServer.global_shader_parameter_set(key,Vector4(v.x,v.y,v.z,w))

# How far guards see compared with a clear day.
func sight(storm:float) -> float:
 return maxf(.45,lerpf(.60,1.,smoothstep(.1,.8,day))*lerpf(1.,.74,maxf(storm,rain))*lerpf(1.,.58,fog))

# Storm wind leans on the aircraft, mostly at speed. A hover needs little correction.
func push(speed:float) -> Vector3:
 var force=gust*1.7*(.22+.78*smoothstep(2.,16.,speed))
 return Vector3(force.x,0.,force.y)

func clock() -> String: return "%02d:%02d"%[int(hour),int(fmod(hour,1.)*60.)]

func label(storm:float) -> String:
 if storm>.28 and rain<.2: return "COASTAL SQUALL"
 var now:String=kind if mix>.5 else past
 return "NIGHT" if now in ["clear","fair"] and day<.2 else KINDS[now].name

func _exit_tree():
 for key in ["sky_mood"]: RenderingServer.global_shader_parameter_set(key,Vector4(0.,0.,-.84,0.))

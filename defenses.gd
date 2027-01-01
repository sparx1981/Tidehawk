extends RefCounted

# The defense button: flares, a smoke screen or a radar jammer. Reactive armor
# plates are counted here too. Missiles and garrisons ask this module what
# they can still see.
const Armory=preload("res://armory.gd")
const RADIUS=7.5            # Smoke cloud, in metres.
const BURN=2.6              # How long a flare can lead a missile away.
const REACH=60.             # Flares and the jammer work within this distance.
const DIM=Color("7e9098")
var wait=0.                 # Seconds until the button works again.
var span=1.                 # The whole wait, for the ring around the button.
var left=0.                 # Seconds of smoke or jamming left.
var kind=""                 # What was used last.
var cloud=Vector3.ZERO
var flares=[]
var plates=0
var puff=0.
var voices={}

func build(g):
 for id in ["flares","smoke","jammer","plate"]:
  var player=AudioStreamPlayer.new()
  player.stream=noise(id)
  g.add_child(player)
  voices[id]=player

# Short effects made here, like the missile warning in hostiles.gd.
func noise(id:String) -> AudioStreamWAV:
 var rate=22050
 var random=RandomNumberGenerator.new()
 random.seed=id.hash()
 var seconds={"flares":.9,"smoke":1.1,"jammer":.8,"plate":.35}[id]
 var samples=PackedByteArray()
 samples.resize(int(rate*seconds)*2)
 var hiss=0.
 for i in samples.size()/2:
  var t=float(i)/rate
  var fade=1.-t/seconds
  var wave=0.
  match id:
   "flares": # Four pops over a fizz.
    hiss=lerpf(hiss,random.randf_range(-1.,1.),.55)
    wave=hiss*(.25*fade+.9*exp(-fmod(t,.14)*38.)*float(t<.56))
   "smoke":
    hiss=lerpf(hiss,random.randf_range(-1.,1.),.16+.3*exp(-t*9.))
    wave=hiss*fade*minf(1.,t*40.)*1.3
   "jammer":
    wave=(signf(sin(TAU*(920.-760.*t)*t))*.35+sin(TAU*64.*t)*.5)*fade*(.6+.4*signf(sin(TAU*23.*t)))
   "plate": wave=(sin(TAU*310.*t)+.6*sin(TAU*847.*t)+random.randf_range(-.7,.7)*exp(-t*50.))*exp(-t*13.)*.7
  samples.encode_s16(i*2,int(clampf(wave,-1.,1.)*15000.))
 var tone=AudioStreamWAV.new()
 tone.format=AudioStreamWAV.FORMAT_16_BITS
 tone.mix_rate=rate
 tone.data=samples
 return tone

func say(g,id:String,volume:float):
 if not voices.has(id): return
 voices[id].volume_db=volume+g.weapons.effects_db
 voices[id].play()

func reset(g):
 wait=0.
 left=0.
 kind=""
 flares.clear()
 plates=Armory.plates(g.world_zones)

# Pads and camps reload the launcher and rebuild the armor.
func service(g):
 if left<=0.: wait=0.
 plates=Armory.plates(g.world_zones)

func fitted(g) -> String: return Armory.defense(g.world_zones)

func ready(g) -> bool: return fitted(g)!="" and wait<=0.

func use(g):
 if not ready(g): return
 var z=g.world_zones
 kind=fitted(g)
 var power=Armory.value(z,kind,0.)
 span=power if kind=="flares" else Armory.RECHARGE[kind]
 wait=span
 say(g,kind,-9.)
 match kind:
  "flares":
   left=BURN
   var back:Vector3=g.craft.global_basis.z.slide(Vector3.UP).normalized()
   for i in 6:
    var side=(i-2.5)*.42
    flares.append({"p":g.craft.position+back*1.6-Vector3.UP*.4,"v":(back.rotated(Vector3.UP,side)*9.+Vector3.UP*2.2)+g.speed*.35,"age":0.})
   g.weapons.flash(g.craft.position+back*3.,5.,22.,.5,Color("ffd9a0"))
   decoy(g)
  "smoke":
   left=power
   cloud=g.craft.position
   puff=0.
   for i in 46: billow(g,randf_range(.5,1.6))
   g.hostiles.say("SMOKE OUT   /   STAY INSIDE THE CLOUD",2.4)
  "jammer":
   left=power
   g.hostiles.say("JAMMER ON   /   ANTI-AIR AND RADIOS BLIND",2.4)

# Every guided round in the air turns for the nearest flare.
func decoy(g):
 for shot in g.hostiles.rounds:
  if shot.turn<=0. or shot.lure!=null or shot.p.distance_to(g.craft.position)>REACH: continue
  var best=null
  for flare in flares:
   if best==null or flare.p.distance_to(shot.p)<best.p.distance_to(shot.p): best=flare
  shot.lure=best

func advance(g,dt:float):
 wait=maxf(0.,wait-dt)
 left=maxf(0.,left-dt)
 for flare in flares.duplicate():
  flare.age+=dt
  flare.v=flare.v*maxf(0.,1.-dt*1.1)+Vector3.DOWN*dt*5.5
  flare.p+=flare.v*dt
  flare.p.y=maxf(flare.p.y,g.flight_surface(Vector2(flare.p.x,flare.p.z))-2.)
  if flare.age>BURN+.6:
   flares.erase(flare)
   continue
  g.weapons.puff(flare.p,Vector3.ZERO,Color(7.,5.2,2.6,1.),.07,.34,0.)
  if randf()<dt*22.: g.weapons.puff(flare.p,Vector3.UP*.5,Color(.72,.70,.67,.34),.9,.22,.9)
 if kind=="flares" and left>0.: decoy(g)
 if kind=="smoke" and left>0.:
  puff-=dt
  while puff<=0.:
   puff+=.036
   billow(g,1.7)

# Many thin layers read as one cloud, and the aircraft stays visible inside.
func billow(g,life:float):
 var out=Vector3.FORWARD.rotated(Vector3.UP,randf()*TAU)*RADIUS*sqrt(randf_range(.06,1.))*.92
 g.weapons.puff(cloud+out+Vector3.UP*randf_range(-3.2,1.2),out*.04+Vector3.UP*.3,Color(.78,.80,.82,.17),life,randf_range(3.,4.6),1.6)

# The glare throws every gunner's aim off.
func dazzling() -> bool: return kind=="flares" and left>0.

func jamming() -> bool: return kind=="jammer" and left>0.

# Inside a live cloud nothing can aim at the aircraft.
func hidden(g) -> bool:
 if kind!="smoke" or left<=0.: return false
 var d:Vector3=g.player.position-cloud
 return Vector2(d.x,d.z).length()<RADIUS and absf(d.y)<RADIUS*.8

# Anti-air guns, missile launchers and aircraft aim by radar.
func blinds(g,u) -> bool:
 return jamming() and (u.arm() in ["flak","sam"] or u.spec.has("air") or u.kind in ["radar","mast","comms"]) and u.node.position.distance_to(g.player.position)<REACH

# Reactive plates stop missiles, shells and blasts whole, one plate each.
func absorbs(g,damage:float) -> bool:
 if plates<=0 or damage<9.: return false
 plates-=1
 say(g,"plate",-7.)
 g.hostiles.say("PLATE HELD   /   %s"%("%d LEFT"%plates if plates>0 else "NONE LEFT, REBUILD AT A PAD"),2.)
 return true

func draw(g,p:Vector2):
 var id=fitted(g)
 var h=g.hud
 var hot=Color("5fe0bd")
 h.draw_circle(p,54.,Color(.018,.055,.074,.77))
 var live=left>0. and kind==id and id!="flares"
 g.ring(p,54.,Color(hot,.9) if wait<=0. else Color(DIM,.5))
 if live: h.draw_arc(p,54.,-PI*.5,-PI*.5+TAU*left/maxf(.01,Armory.value(g.world_zones,id,1.)),64,g.GOLD,6.,true)
 elif wait>0.: h.draw_arc(p,54.,-PI*.5,-PI*.5+TAU*(1.-wait/span),64,hot,5.,true)
 g.hangar.glyph(g,id,p-Vector2(0.,10.),.72,g.GOLD if live else (hot if wait<=0. else DIM))
 g.label(p+Vector2(0.,35.),"%d s"%ceili(left if live else wait) if wait>0. else Armory.ITEMS[id].tag,14,g.GOLD if live else Color.WHITE,true)

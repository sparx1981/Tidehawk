extends RefCounted
# Rocket teams around held sites. They only fire at an aircraft that chooses to fly high.
# The lock builds over a few seconds with faster and faster beeps, then one rocket comes.
# Flying low, leaving, smoke, a jammer, flares or a hill between you all break it.
const Armory=preload("res://armory.gd")
const HIGH=18.           # Metres above the ground or rooftops.
const CHOSEN=9.          # Height the pilot added. Climbing over hills on its own never counts.
const REACH=90.          # How far past a site's perimeter its teams can lock.
const LOCK=3.4           # Seconds of warning in clear daylight.
const REST=6.
const ROCKET={"speed":46.,"damage":22.,"turn":2.1,"life":4.8,"scale":1.7}
const TEAMS=["rocketeer","sam","elite","rifleman","skirmisher","gunner","checkpoint","tower","flak","bunker","technical"]
var lock=0.
var wait=0.
var look=0.
var beat=0.
var from=null            # The unit that is aiming.
var over=""              # The site that has you in range, for the display.
var taught=false
var beep:=AudioStreamPlayer.new()

func build(parent:Node):
 beep.stream=tone()
 parent.add_child(beep)

func tone() -> AudioStreamWAV:
 var wave=AudioStreamWAV.new()
 var bytes=PackedByteArray()
 var rate=22050
 bytes.resize(int(rate*.07)*2)
 for i in bytes.size()/2:
  var t=float(i)/rate
  var edge=minf(1.,minf(t,.07-t)*260.)
  bytes.encode_s16(i*2,int((sin(TAU*960.*t)+.22*sin(TAU*2880.*t))*9500.*edge))
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=rate
 wave.data=bytes
 return wave

func reset():
 lock=0.
 wait=0.
 look=0.
 from=null
 over=""

static func above(g) -> float:
 return g.player.position.y-g.flight_surface(Vector2(g.player.position.x,g.player.position.z))

static func high(g) -> bool: return g.altitude_trim>=CHOSEN and above(g)>=HIGH

# The closest team with a clear line to the aircraft.
func team(g,h):
 over=""
 if g.hp<=0. or g.walker.active or g.trial.index>0 or not high(g): return null
 var best=null
 var short=INF
 for site in h.sites.values():
  if site.rank>=h.Raids.KEY or not h.contested(site.rank,g): continue
  if h.flat(g.player.position,site.center)>site.radius+REACH: continue
  for u in site.units:
   if u.hp<=0 or u.stall>0. or not u.kind in TEAMS or g.defenses.blinds(g,u): continue
   var gap=u.node.position.distance_to(g.player.position)*(.5 if u.kind in ["rocketeer","sam"] else 1.)
   if gap>=short or not h.in_view(g,u): continue
   short=gap
   best=u
   over=site.title
 return best

func pace(g) -> float:
 return maxf(.5,g.sky.sight(g.weather.intensity))*Armory.frame(g.world_zones).lock

func advance(g,h,dt:float):
 wait=maxf(0.,wait-dt)
 look-=dt
 if look<=0. or (from!=null and (from.hp<=0 or not is_instance_valid(from.node))):
  look=.2
  from=team(g,h)
 var aimed:bool=from!=null and high(g) and not g.defenses.hidden(g) and not g.defenses.jamming()
 if aimed and wait<=0. and not flying(h): lock=minf(1.,lock+dt*pace(g)/LOCK)
 else: lock=maxf(0.,lock-dt*(1.6 if not aimed else 1.))
 if lock<=0.: return
 if not taught:
  taught=true
  h.say("ENEMY ROCKETS LOCK ON WHEN YOU FLY HIGH NEAR HELD SITES",4.5)
 beat-=dt
 if aimed and beat<=0.:
  beat=lerpf(.52,.10,lock)
  beep.pitch_scale=lerpf(.92,1.25,lock)
  beep.volume_db=-17.+g.weapons.effects_db
  beep.play()
 if lock>=1.: fire(g,h)

func flying(h) -> bool: return h.rounds.any(func(shot): return shot.by=="skywatch")

func fire(g,h):
 lock=0.
 wait=REST
 var mount:Vector3=from.node.position+Vector3.UP*maxf(1.4,from.aim+.9)
 var shot=h.Round.new()
 shot.p=mount
 shot.v=mount.direction_to(g.player.position)*ROCKET.speed
 shot.life=ROCKET.life
 shot.damage=ROCKET.damage
 shot.turn=ROCKET.turn*Armory.frame(g.world_zones).lock
 shot.by="skywatch"
 shot.node=h.kit.piece(h,"missile",mount)
 shot.node.scale=Vector3.ONE*ROCKET.scale
 h.orient(shot)
 h.rounds.append(shot)
 g.weapons.muzzle(mount,shot.v.normalized(),true,true)
 g.weapons.sound("launch",-7.)

# Low flying throws the rocket's seeker off in the clutter of the ground.
func steer(g,shot) -> float: return shot.turn*(1. if high(g) else .22)

func draw(g,h,radar:Vector2):
 if lock<=.02: return
 var hud=g.hud
 var hot=Color("ffcf5e").lerp(Color("ff4a32"),lock)
 if not g.cam.is_position_behind(g.player.position):
  var p:Vector2=g.cam.unproject_position(g.player.position)
  var r=lerpf(150.,74.,smoothstep(0.,1.,lock))
  var turn=(1.-lock)*1.1
  for i in 4:
   var a=turn+PI*.25+i*PI*.5
   hud.draw_arc(p,r,a-.28,a+.28,14,Color(0.,0.,0.,.45),8.,true)
   hud.draw_arc(p,r,a-.28,a+.28,14,hot,4.,true)
  hud.draw_arc(p,r+13.,-PI*.5,-PI*.5+TAU*lock,48,Color(hot,.85),3.,true)
 if from!=null and is_instance_valid(from.node):
  var gap:Vector3=from.node.position-g.player.position
  var way=Vector2(gap.x,gap.z).normalized()
  var tip=radar+way*78.
  var side=way.orthogonal()*8.
  hud.draw_line(radar+way*14.,radar+way*62.,Color(hot,.55),2.,true)
  hud.draw_colored_polygon(PackedVector2Array([tip,tip-way*15.+side,tip-way*15.-side]),hot)
 if h.incoming()>0: return
 var middle=hud.size.x*.5
 var wide=330.
 hud.draw_rect(Rect2(middle-wide*.5,196.,wide,38.),Color(.30,.10,.02,.9))
 hud.draw_rect(Rect2(middle-wide*.5,230.,wide*lock,4.),hot)
 g.label(Vector2(middle,219.),"ROCKET LOCK   /   DROP BELOW %d m"%HIGH,17,Color.WHITE,true)

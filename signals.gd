extends Node3D
# Flare pistols. A while after an alarm one soldier stops, raises a pistol and fires a red star.
# It lights up the ground, and help comes. Whoever stops the soldier in time stops the call.
const FIRST=9.           # Seconds from the alarm until somebody reaches for the pistol.
const RAISE=3.4          # The arm is up this long before the shot.
const AGAIN=10.          # Until the next soldier tries, after one was stopped.
const HIGH=36.
const LIFE=15.
const MOST=2             # Stars in the air.
const RED=Color("ff4a33")
const BURN=Color("ff1a0c")   # The star itself, which bright light bleaches toward white.

class Star:
 var p:Vector3
 var v:Vector3
 var age=0.
 var puff=0.
 var light:OmniLight3D

var stars:Array[Star]=[]
var stopped=0            # Calls that were cut short, counted for the tests.
var random=RandomNumberGenerator.new()

func _init(): random.seed=5519

func reset():
 for star in stars: star.light.queue_free()
 stars.clear()

# ---- The call ----

# Runs for every site while its alarm is on.
func watch(g,site,dt:float):
 if site.flares<=0 or site.waves>=g.hostiles.MAX_WAVES and site.signaller==null: return
 if not site.alert:
  site.signaller=null
  site.signal_wait=FIRST
  return
 var u=site.signaller
 if u!=null:
  if u.hp<=0 or not u in site.units or u.burn>0.:
   stopped+=1
   site.signaller=null
   site.flares-=1
   site.signal_wait=AGAIN
   g.hostiles.say("FLARE GUN STOPPED   /   "+("ANOTHER SOLDIER HAS ONE" if site.flares>0 and able(g,site)!=null else "NOBODY SAW IT"),3.)
   return
  site.raised+=dt
  u.goal=u.node.position
  u.phase=1.
  u.clock=maxf(u.clock,.6)
  if site.raised<RAISE: return
  site.signaller=null
  site.flares=0
  site.waves+=1
  fire(g,tip(g,u))
  g.hostiles.reinforce(g,site)
  g.hostiles.say("RED FLARE   /   MORE SOLDIERS ARE COMING",3.5)
  g.radio.tell("flare")
  return
 site.signal_wait-=dt
 if site.signal_wait>0.: return
 site.signal_wait=2.
 var who=able(g,site)
 if who==null: return
 site.signaller=who
 site.raised=0.
 g.hostiles.say("SOLDIER WITH A FLARE GUN   /   STOP THEM",RAISE)

# The one best placed: whoever is farthest from danger and has a weapon to put down.
func able(g,site):
 var best=null
 var most=-INF
 for u in site.units:
  if u.hp<=0 or u.figure==null or not u.spec.has("foot") or u.spec.has("rush") or u.stall>0. or u.burn>0. or not g.hostiles.Cast.card(u.figure).tips.has("ready"): continue
  var far=u.node.position.distance_to(g.player.position)
  if far>95.: continue
  var worth=minf(far,45.)-(25. if u.perch else 0.)
  if worth>most:
   most=worth
   best=u
 return best

func tip(g,u) -> Vector3: return u.node.to_global(g.hostiles.muzzle_of(u))+Vector3.UP*.15

func fire(g,from:Vector3):
 if stars.size()>=MOST:
  stars[0].light.queue_free()
  stars.pop_front()
 var star=Star.new()
 star.p=from
 star.v=Vector3(random.randf_range(-2.,2.),30.,random.randf_range(-2.,2.))
 star.light=OmniLight3D.new()
 star.light.light_color=Color("ff3320")
 star.light.omni_range=70.
 star.light.omni_attenuation=.7
 star.light.light_specular=.3
 star.light.shadow_enabled=false
 add_child(star.light)
 star.light.position=from
 stars.append(star)
 g.ambience.play(g,"flare",from)
 g.weapons.flash(from,3.,9.,.12,RED)
 for i in 8: g.weapons.puff(from,Vector3(random.randf_range(-.7,.7),random.randf_range(1.,5.),random.randf_range(-.7,.7)),Color(.62,.58,.56,.55),1.1,.12,.7)

func advance(g,dt:float):
 for star in stars.duplicate():
  star.age+=dt
  if star.age>=LIFE:
   star.light.queue_free()
   stars.erase(star)
   continue
  # Up fast, then down slowly under a small parachute.
  star.v.y=move_toward(star.v.y,-1.7,dt*(17. if star.v.y>0. else 5.))
  var wind:Vector2=(g.atmosphere.COAST_WIND+g.atmosphere.weather_wind)*1.4
  star.v.x=lerpf(star.v.x,wind.x,minf(1.,dt*.5))
  star.v.z=lerpf(star.v.z,wind.y,minf(1.,dt*.5))
  star.p+=star.v*dt
  star.light.position=star.p
  star.light.light_energy=glow(star)*lerpf(2.5,17.,1.-g.sky.day)
  star.puff-=dt
  if star.puff<=0.:
   star.puff=.05 if star.v.y>2. else .16
   g.weapons.puff(star.p,Vector3(.3,.25,0.),Color(.58,.42,.40,.34),2.6,.22,.55)
   g.weapons.puff(star.p,star.v*.3+Vector3(random.randf_range(-.8,.8),-1.4,random.randf_range(-.8,.8)),Color(7.,1.5,.7,1.),.30,.13,0.,2.)

# How bright it burns: a flicker, and fading at the end.
static func glow(star:Star) -> float: return smoothstep(0.,.25,star.age)*(1.-smoothstep(LIFE-2.5,LIFE,star.age))*(.90+.10*sin(star.age*31.)*sin(star.age*17.))

# Lights for radiance.gd.
func lights() -> Array: return stars.map(func(star): return [star.p,BURN,4.6,900.,false,1.5*glow(star)])

# ---- Display ----

func draw(g):
 for site in g.hostiles.sites.values():
  var u=site.signaller
  if u==null or u.hp<=0: continue
  var above:Vector3=u.node.position+Vector3.UP*2.7
  var limits=Rect2(70.,210.,g.hud.size.x-140.,g.hud.size.y-330.)
  var p:Vector2=g.guide_position(above,limits)
  var left=clampf(site.raised/RAISE,0.,1.)
  g.hud.draw_circle(p,19.,Color(.16,.02,.01,.82))
  g.ring(p,19.,Color(g.RED,.35))
  g.hud.draw_arc(p,19.,-PI*.5,-PI*.5+TAU*left,28,RED,4.,true)
  star_sign(g,p,1. if fmod(g.hostiles.clock,.5)<.3 else .7)

# A small rocket star with its trail.
static func star_sign(g,p:Vector2,power:float):
 var tint=Color(RED,power)
 g.hud.draw_line(p+Vector2(0.,11.),p+Vector2(0.,0.),tint,3.,true)
 for i in 5: g.hud.draw_line(p+Vector2(0.,-3.),p+Vector2(0.,-3.)+Vector2.UP.rotated((i-2)*PI*.28)*8.,tint,2.4,true)

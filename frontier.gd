extends RefCounted
# The edge of the map. Past it the blockade gives ten seconds to turn back, then fires one
# homing missile after another. Flares, hard turns and the way back inside all save you.
const Zones=preload("res://world_zones.gd")
const BEYOND=900.        # Metres of open sea before the world really stops.
const GRACE=10.
const FIRST=.6           # Seconds from the end of the countdown to the first missile.
const EVERY=4.6
const MOST=2             # In the air at once.
const AWAY=190.          # How far out they come from.
const MISSILE={"speed":60.,"damage":30.,"turn":1.5,"life":9.,"scale":2.}
const WARM=Color("ffb347")
const HOT=Color("ff4a32")
var left=GRACE
var wait=FIRST
var out=false
var ticked=0
var fired=0

static func sea() -> Rect2: return Zones.FOOTPRINT.grow(BEYOND)

# Metres past the edge, and zero anywhere inside.
static func past(p:Vector3) -> float:
 var at=Vector2(p.x,p.z)
 return at.distance_to(at.clamp(Zones.FOOTPRINT.position,Zones.FOOTPRINT.end))

# The shortest way home.
static func inward(p:Vector3) -> Vector3:
 var at=Vector2(p.x,p.z)
 var way=(at.clamp(Zones.FOOTPRINT.position,Zones.FOOTPRINT.end)-at).normalized()
 return Vector3(way.x,0.,way.y)

func reset():
 left=GRACE
 wait=FIRST
 out=false
 ticked=0
 fired=0

func advance(g,h,dt:float):
 var was=out
 out=past(g.player.position)>0. and g.hp>0. and not g.mayday.falling
 if not out:
  # Time comes back slowly, so nobody can hop in and out.
  left=minf(GRACE,left+dt*1.5)
  wait=FIRST
  ticked=0
  if was:
   # Missiles in the air give up on whoever gets back inside. They climb away and burst.
   for shot in h.rounds:
    if shot.by!="frontier" or shot.lure!=null: continue
    shot.lure={"p":shot.p-inward(shot.p)*60.+Vector3.UP*90.}
    shot.life=minf(shot.life,2.4)
   if fired>0 and g.hp>0. and not g.mayday.falling: g.radio.tell("edge_back")
   fired=0
  return
 if not was: g.radio.tell("edge")
 left=maxf(0.,left-dt)
 var second=ceili(left)
 if second!=ticked and left>0.:
  ticked=second
  var beep:AudioStreamPlayer=h.skywatch.beep
  beep.pitch_scale=1.3 if second<=3 else .8
  beep.volume_db=-15.+g.alarm_db
  beep.play()
 if left>0.: return
 wait-=dt
 if wait>0. or h.rounds.filter(func(shot): return shot.by=="frontier").size()>=MOST: return
 wait=EVERY
 fire(g,h)

func fire(g,h):
 fired+=1
 var me:Vector3=g.player.position
 # They rise from the sea further out, a little to one side each time.
 var way=(-inward(me)).rotated(Vector3.UP,(.55 if fired%2 else -.55))
 var mount=me+way*AWAY
 mount.y=maxf(2.,g.height(mount.x,mount.z)+2.)
 var shot=h.Round.new()
 shot.p=mount
 shot.v=(mount.direction_to(me)+Vector3.UP*.35).normalized()*maxf(MISSILE.speed,g.speed.length()*1.5)
 shot.life=MISSILE.life
 shot.damage=MISSILE.damage
 shot.turn=MISSILE.turn*h.Armory.frame(g.world_zones).lock
 shot.by="frontier"
 shot.node=h.kit.piece(h,"missile",mount)
 shot.node.scale=Vector3.ONE*MISSILE.scale
 h.orient(shot)
 h.rounds.append(shot)
 g.weapons.muzzle(mount,shot.v.normalized(),true,true)
 g.weapons.sound("launch",-5.)
 if fired==1: g.radio.tell("edge_fire")

func draw(g,h,radar:Vector2):
 if not out: return
 var hud=g.hud
 var middle=hud.size.x*.5
 var hot=HOT if left<=0. else WARM.lerp(HOT,1.-left/GRACE)
 # Which way is home.
 var way=inward(g.player.position)
 var to=Vector2(way.x,way.z)
 var tip=radar+to*82.
 var side=to.orthogonal()*10.
 hud.draw_line(radar+to*16.,radar+to*66.,Color(hot,.7),4.,true)
 hud.draw_colored_polygon(PackedVector2Array([tip,tip-to*18.+side,tip-to*18.-side]),hot)
 var box=Rect2(middle-215.,244.,430.,76.)
 hud.draw_rect(box,Color(.16,.03,.01,.88))
 hud.draw_rect(Rect2(box.position,Vector2(5.,box.size.y)),hot)
 g.label(Vector2(box.position.x+22.,box.position.y+30.),"YOU ARE LEAVING THE ISLANDS",18,Color.WHITE)
 g.label(Vector2(box.position.x+22.,box.position.y+56.),"TURN BACK, OR THE BLOCKADE FIRES" if left>0. else "THE BLOCKADE IS FIRING. TURN BACK",15,hot)
 if left>0.:
  g.label(Vector2(box.end.x-42.,box.position.y+50.),str(ceili(left)),38,Color.WHITE,true)
  hud.draw_rect(Rect2(box.position.x,box.end.y-4.,box.size.x*left/GRACE,4.),hot)

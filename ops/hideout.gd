extends "res://ops/op.gd"
# A small camp somewhere in a wide circle, with money and papers under a tree.
const WIDE=118.
var middle:Vector3
var chest:Vector3
var stash:MeshInstance3D
var beep=0.
var seen=false

func furnish(g):
 radius=20.
 reach=150.
 middle=center+Vector3(o.off[0],0.,o.off[1])
 clearing(g,Vector2(4.,4.),4.,3.)
 put(g,"tent",-4.,-3.6,.6)
 put(g,"awning",3.8,-4.,-.4,1.5)
 put(g,"table",3.8,-3.8,-.4)
 put(g,"hearth",0.,1.)
 put(g,"bedroll",-2.8,2.6,1.9)
 put(g,"bedroll",2.6,2.8,-2.)
 put(g,"crates",-5.4,.8,1.3)
 put(g,"gunrack",1.2,-5.6)
 stash=put(g,"stash",5.6,.6,-1.2)
 stash.hide()
 chest=stash.position+Vector3.UP*.7
 for p in [["rifleman",-1.8,-.6],["elite",1.8,-1.4],["skirmisher",-3.4,4.6],["gunner",4.4,4.2]]: guard(p[0],p[1],p[2])
 if o.level>=8: guard("spotter",-6.4,-5.)

func prepare(g):
 stash.visible=not done(g)
 seen=false

func run(g,dt:float):
 var s=site(g)
 var d=gap
 if not seen and (d<26. or s.alert or d<60. and g.flying() and g.hostiles.in_view(g,s.units[0])):
  seen=true
  tell(g,"hideout_found",o.name)
 if step==0 and left(g)==0:
  step=1
  tell(g,"hideout_clear")
  g.hostiles.say("HIDEOUT CLEAR   /   THE STASH IS YOURS",5.)
 if seen or apart(g.player.position,middle)>WIDE+20.: return
 beep-=dt
 if beep<=0.:
  beep=lerpf(1.8,.24,signal_now())
  g.walker.say(g,"click",-20.+7.*signal_now(),1.5+.5*signal_now())

func signal_now() -> float: return clampf(1.-(gap-14.)/115.,0.,1.)

func tasks(_g) -> Array: return [{"what":"TAKE STASH","spot":chest,"time":1.8,"id":"stash"}] if step==1 else []

func did(g,_item:Dictionary):
 stash.hide()
 finish(g,"")
 if not done(g): stash.show()

func after(g):
 var find:String=g.salvage.tip(g,center)
 if find!="": g.hostiles.say("THE PAPERS MARK A "+find,7.)

func sure(g) -> bool: return seen or g.world_zones.jobs.has(officer())

# A caught officer of the region has told where this is.
func officer() -> String:
 for other in Story.OPS: if other.kind=="officer" and other.region==o.region: return other.id
 return ""

func bars(g) -> Array: return [["SIGNAL",signal_now(),TEAL]] if site(g) and not seen and apart(g.player.position,middle)<WIDE+20. else []
func screened(_g,_u) -> bool: return not seen
func goal(g) -> Vector3: return center+Vector3.UP*2. if sure(g) else middle+Vector3.UP*5.
func area(g) -> Array: return [] if sure(g) else [middle,WIDE]
func dots(_g) -> Array: return [[chest+Vector3.UP*.8,TEAL]] if step==1 else []
func orders(g) -> String: return "TAKE THE STASH ON FOOT" if step==1 else ("GUARDS LEFT  %d"%left(g) if seen or sure(g) else "FOLLOW THE SIGNAL")
func brief() -> String: return "A camp is hidden somewhere in this circle. The signal gets stronger close to it."

extends RefCounted
# What crashes, rounds and blasts do to the look of a vehicle: broken lamps, cracked and knocked-out
# glass, bumpers that hang or fall off, folded metal, bullet holes and soot. machine.gdshader draws
# it from three sets of numbers, so every vehicle shares its model and its material.
const LAMP=1             # Nose left and right, then tail left and right.
const CRACK=16           # Windscreen, rear window, left and right side.
const LOOSE=256          # Front and rear bumper.
const LOST=1024
const OUT=4096           # Glass gone, in the order of CRACK.
const DEEPEST=.40        # Metres a nose can fold in.
enum {LEFT,RIGHT,NOSE,TAIL}

class State extends RefCounted:
 var bits=0
 var nose=0.
 var tail=0.
 var marks=[0.,0.,0.,0.]
 var strain=[0.,0.]      # What each bumper has taken so far.
 func whole() -> bool: return bits==0 and nose+tail<.001 and marks.max()<.001
 # Lamps 0 and 1 are at the nose.
 func lit(lamp:int) -> bool: return bits&(LAMP<<lamp)==0
 func lamps() -> int: return int(lit(0))+int(lit(1))

var random=RandomNumberGenerator.new()
var heard=0.             # No more than a few breaking sounds at once.
var broken=0             # Counted for the tests.

func _init(): random.seed=6301

func advance(dt:float): heard=maxf(0.,heard-dt)

# Puts the damage on the models. hull is what the vehicle has left, out of 100.
static func show(state:State,shape:Dictionary,hull:float,nodes:Array):
 var size:float=shape.get("scale",1.)
 for node in nodes:
  if not node is MeshInstance3D: continue
  node.set_instance_shader_parameter("harm",Vector4(state.bits,clampf((72.-hull)/72.,0.,1.) if not state.whole() else 0.,0.,0.))
  node.set_instance_shader_parameter("crush",Vector4(state.nose,state.tail,shape.long*.5/size,shape.wide*.5/size))
  node.set_instance_shader_parameter("marks",Vector4(state.marks[0],state.marks[1],state.marks[2],state.marks[3]))

static func side_of(local:Vector3,shape:Dictionary) -> int:
 if absf(local.x)/shape.wide>absf(local.z)/shape.long: return LEFT if local.x<0. else RIGHT
 return NOSE if local.z<0. else TAIL

static func soft(shape:Dictionary) -> bool: return not shape.has("pins") and not shape.has("helm")

# ---- What happened ----

# One round. pose is where the vehicle stands, without its size.
func pierce(g,state:State,pose:Transform3D,shape:Dictionary,point:Vector3,power:float):
 var at:Vector3=pose.affine_inverse()*point
 var side=side_of(at,shape)
 var tall:float=shape.get("belt",1.)
 state.marks[side]=minf(1.,state.marks[side]+.14*minf(2.,power)+.03)
 if at.y>tall*.98:
  if soft(shape): glass(g,state,pose,shape,side)
  return
 if side<NOSE: return
 var end=side-NOSE
 if at.y>tall*.45 and absf(at.x)>shape.wide*.20: lamp(g,state,pose,shape,end*2+(0 if at.x<0. else 1))
 elif at.y<tall*.62 and soft(shape): bumper(g,state,pose,shape,end,.34*power)

# Something solid, met at this many metres a second.
func knock(g,state:State,pose:Transform3D,shape:Dictionary,point:Vector3,into:float):
 if into<3.: return
 var at:Vector3=pose.affine_inverse()*point
 var side=side_of(at,shape)
 if into>6.: clang(g,point,into)
 if not soft(shape):
  if side>=NOSE and into>6.: lamp(g,state,pose,shape,(side-NOSE)*2+(0 if at.x<0. else 1))
  return
 if side<NOSE:
  state.marks[side]=minf(.35,state.marks[side]+into*.006)
  if into>9.: glass(g,state,pose,shape,side,into>15.)
  return
 var end=side-NOSE
 var near=0 if at.x<0. else 1
 if into>4.: lamp(g,state,pose,shape,end*2+near)
 if into>9. or absf(at.x)<shape.wide*.12 and into>6.: lamp(g,state,pose,shape,end*2+1-near)
 if into>5.: bumper(g,state,pose,shape,end,(into-3.)*.2)
 if into>9.: glass(g,state,pose,shape,side,into>16.)
 var deep=clampf((into-4.)*.022,0.,.30)
 if end==0: state.nose=minf(DEEPEST,state.nose+deep)
 else: state.tail=minf(DEEPEST,state.tail+deep)

# A blast this strong, from 0 to 1.
func blast(g,state:State,pose:Transform3D,shape:Dictionary,point:Vector3,force:float):
 if force<.05: return
 var side=side_of(pose.affine_inverse()*point,shape)
 state.marks[side]=minf(1.,state.marks[side]+.5*force)
 if not soft(shape): return
 for pane in 4:
  if pane==side or random.randf()<force: glass(g,state,pose,shape,pane,pane==side and force>.5)
 for i in 4: if random.randf()<force*(1. if i/2==side-NOSE else .5): lamp(g,state,pose,shape,i)
 for end in 2: if random.randf()<force*.7: bumper(g,state,pose,shape,end,1.+force)

# Rounds from somewhere. They land wherever they land.
func pepper(g,state:State,pose:Transform3D,shape:Dictionary,damage:float):
 var side=random.randi()%4
 var high=random.randf()
 var p=Vector3(shape.wide*.5*(-1. if side==LEFT else 1. if side==RIGHT else random.randf_range(-.9,.9)),shape.get("belt",1.)*lerpf(.3,1.35,high),shape.long*.5*(-1. if side==NOSE else 1. if side==TAIL else random.randf_range(-.6,.6)))
 pierce(g,state,pose,shape,pose*p,clampf(damage*.25,.3,1.6))

# ---- Parts ----

func lamp(g,state:State,pose:Transform3D,shape:Dictionary,which:int):
 if not state.lit(which): return
 state.bits|=LAMP<<which
 broken+=1
 var end=-1. if which<2 else 1.
 shards(g,pose*Vector3(shape.wide*.36*(-1. if which%2==0 else 1.),shape.get("belt",1.)*.8,end*shape.long*.5),pose.basis.z*end,4,Color(.9,.88,.8,.9) if which<2 else Color(.9,.12,.06,.9))
 tinkle(g,pose.origin,1.45)

func glass(g,state:State,pose:Transform3D,shape:Dictionary,side:int,hard=false):
 var pane=[2,3,0,1][side]
 if state.bits&(OUT<<pane): return
 var fresh=state.bits&(CRACK<<pane)==0
 state.bits|=CRACK<<pane
 broken+=1
 if fresh and not hard:
  tinkle(g,pose.origin,1.25)
  return
 state.bits|=OUT<<pane
 var out:Vector3=[-pose.basis.x,pose.basis.x,-pose.basis.z,pose.basis.z][side]
 var far:float=shape.wide*.45 if side<NOSE else shape.long*.16
 shards(g,pose*Vector3(0.,shape.get("belt",1.)*1.2,0.)+out*far,out,10,Color(.72,.84,.88,.85))
 tinkle(g,pose.origin,1.)

func bumper(g,state:State,pose:Transform3D,shape:Dictionary,end:int,force:float):
 if state.bits&(LOST<<end) or shape.has("fork"): return
 state.strain[end]+=force
 if state.strain[end]<1.: return
 broken+=int(state.bits&(LOOSE<<end)==0)
 state.bits|=LOOSE<<end
 if state.strain[end]<2.2: return
 state.bits|=LOST<<end
 var out=pose.basis.z*(-1. if end==0 else 1.)
 var p:Vector3=pose*Vector3(0.,.5,shape.long*.5*(-1. if end==0 else 1.))
 g.weapons.part(p,out*random.randf_range(1.5,4.)+Vector3.UP*random.randf_range(2.,4.5),Vector3(shape.wide*.86,.13,.09),Color(.07,.07,.065),9.,pose.origin.y)

func shards(g,p:Vector3,out:Vector3,count:int,tint:Color):
 for i in count: g.weapons.puff(p+g.weapons.scatter(.25,.25),out*random.randf_range(.4,2.6)+g.weapons.scatter(1.9,1.3),tint,random.randf_range(.45,.8),.030,-.01,10.)

func tinkle(g,p:Vector3,tone:float):
 if heard>.25: return
 heard+=.12
 g.ambience.play(g,"glass",p,tone*random.randf_range(.92,1.08))

func clang(g,p:Vector3,into:float):
 if heard>.25: return
 heard+=.12
 g.ambience.play(g,"crunch",p,clampf(1.35-into*.022,.8,1.3))

# ---- Smoke and fire ----

# Steam, then smoke, then flames from under the bonnet. Returns the wait until the next puff.
func fume(g,nose:Vector3,hull:float,alight:bool) -> float:
 var drift=Vector3(random.randf_range(-.2,.2),1.1,random.randf_range(-.2,.2))
 var dark=clampf((60.-hull)/60.,0.,1.)
 g.weapons.puff(nose,drift,Color(lerpf(.42,.07,dark),lerpf(.41,.065,dark),lerpf(.40,.06,dark),lerpf(.20,.46,dark)),1.5+dark*.6,.20+.06*dark,1.2+dark*.5,-.1)
 if not alight: return .22
 for i in 2: g.weapons.puff(nose+g.weapons.scatter(.18,.30),Vector3(random.randf_range(-.25,.25),random.randf_range(1.3,2.5),random.randf_range(-.25,.25)),Color(5.2,1.9,.35,.85),random.randf_range(.28,.45),.20,.22,-.6)
 return .07

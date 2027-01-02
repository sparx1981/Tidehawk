extends "res://ops/op.gd"
# An oil platform with three floors of soldiers. Land on top or come by boat, and clear it floor by floor.
# Afterwards it is ours: a pad far out at sea.
const LOW=[["rifleman",-15.2,8.8],["skirmisher",.4,9.8],["gunner",5.4,-10.4],["rifleman",16.4,5.4],["elite",0.,-6.]]
const MID=[["rocketeer",-3.,9.8],["elite",6.4,8.6],["gunner",10.4,1.6],["skirmisher",-1.4,-10.2],["rifleman",-17.3,-10.4],["comms",-4.2,2.4]]
const HIGH=[["spotter",6.6,-13.4],["rocketeer",9.4,-5.4]]
var mast:Vector3
var flame:MeshInstance3D
var fire:OmniLight3D
var helped=false

func furnish(g):
 radius=44.
 reach=200.
 stage=0.
 center.y=0.
 put(g,"rig",0.,0.)
 deck(g,0.,-.5,39.,25.,Offshore.MAIN)
 deck(g,Offshore.HELIDECK.x,Offshore.HELIDECK.z,14.4,14.4,Offshore.TOP)
 deck(g,9.5,-7.75,15.,7.5,Offshore.TOP)
 deck(g,-9.,-5.,6.,6.,Offshore.MAIN+19.)
 deck(g,15.,7.7,3.,3.4,Offshore.MAIN+7.2)
 deck(g,-.5,15.1,17.,5.,Offshore.STAGE)
 flame=part("flare_flame",at_height(-33.2,Offshore.MAIN+9.8,13.),turn)
 fire=bulb(at_height(-32.,Offshore.MAIN+11.,13.),2.,34.,Color("ffb060"))
 fire.distance_fade_begin=260.
 fire.distance_fade_length=60.
 for p in [[-12.,-5.],[-2.,6.],[12.,6.]]: bulb(at_height(p[0],Offshore.LOWER+3.6,p[1]),1.4,12.)
 # Our flag goes up beside the landing deck.
 stage=Offshore.TOP
 flag(g,13.4,-3.)
 mast=flags[0].foot
 stage=0.
 for p in LOW: guard(p[0],p[1],p[2],{"deck":Offshore.LOWER,"inside":true,"floor":0})
 for p in MID: guard(p[0],p[1],p[2],{"deck":Offshore.MAIN,"floor":1})
 for p in HIGH: guard(p[0],p[1],p[2],{"deck":Offshore.TOP,"floor":2})
 guard("flak",-16.8,10.1,{"deck":Offshore.MAIN,"floor":1,"core":false})
 guard("flak",10.4,10.,{"deck":Offshore.MAIN,"floor":1,"core":false})
 guard("sam",15.,-14.6,{"deck":Offshore.TOP,"floor":2,"core":false})
 var ring=[]
 for i in 8:
  var p:Vector3=frame*Vector3(cos(TAU*i/8.)*72.,0.,sin(TAU*i/8.)*64.)
  ring.append([p.x,p.z])
 guard("boat",0.,64.,{"core":false,"track":g.hostiles.raids.water(g,ring),"lane":0.,"loop":true,"at":.2,"pace":3.4})

func pad(_g) -> Vector3: return at_height(Offshore.HELIDECK.x,Offshore.TOP,Offshore.HELIDECK.z)

func prepare(g):
 helped=false
 hoist(done(g))
 if done(g): man(g)

func man(g): for p in [[16.2,-7.6,Offshore.TOP],[6.4,8.6,Offshore.MAIN],[-3.,9.8,Offshore.MAIN],[.4,9.8,Offshore.LOWER]]: g.operations.allies.post(g,self,at_height(p[0],p[2],p[1]))

func hire(g,post:Dictionary):
 var u=super(g,post)
 u.set_meta("floor",post.get("floor",-1))
 return u

func arrive(g):
 site(g).flares=0
 once(g,"rig_in",o.name)

func idle(g,_dt:float):
 if gap>600.: return
 var t:float=g.atmosphere.elapsed
 flame.scale=Vector3(1.+.12*sin(t*7.1),1.+.2*sin(t*5.3)+.1*sin(t*11.7),1.+.12*cos(t*6.3))
 flame.rotation.y=turn+.3*sin(t*.7)
 fire.light_energy=(2.+.6*sin(t*9.)+.4*sin(t*14.))*(.35+g.sky.lamps*2.)

func on_floor(g,n:int) -> int:
 var s=site(g)
 return 0 if s==null else s.units.filter(func(u): return u.core and u.hp>0 and u.get_meta("floor",-1)==n).size()

func run(g,_dt:float):
 var s=site(g)
 if s.alert and not helped:
  helped=true
  var u=g.hostiles.recruit(g,s,"scout","",center+Vector3(90.,34.,-90.))
  u.core=false
 if step==2: return
 if on_floor(g,0)==0 and left(g)>0: once(g,"rig_low")
 if left(g)==0:
  step=2
  tell(g,"rig_clear")
  g.hostiles.say("THE PLATFORM IS CLEAR   /   RAISE OUR FLAG BY THE LANDING DECK",6.)

func tasks(_g) -> Array: return [{"what":"RAISE FLAG","spot":mast+Vector3.UP*1.1,"time":2.4,"id":"flag","open":true}] if step==2 else []

func did(g,_item:Dictionary):
 hoist(true)
 finish(g,"%s IS OURS   /   REPAIR, REFUEL AND TRAVEL HERE"%o.name.to_upper(),"rig_ours")
 if not done(g): hoist(false)

func after(g): man(g)

func goal(_g) -> Vector3: return mast+Vector3.UP*3. if step==2 else center+Vector3.UP*(Offshore.TOP+2.)

func dots(g) -> Array:
 if step==2: return [[mast+Vector3.UP*2.4,TEAL]]
 if site(g)==null or gap>70. or not g.walker.active: return []
 return site(g).units.filter(func(u): return u.core and u.hp>0 and absf(u.node.position.y-g.walker.feet.y)<3.).map(func(u): return [u.node.position+Vector3.UP*2.2,RED])

func orders(g) -> String:
 if step==2: return "RAISE OUR FLAG ON FOOT"
 return "SOLDIERS LEFT   /   TOP  %d   MAIN DECK  %d   BELOW  %d"%[on_floor(g,2),on_floor(g,1),on_floor(g,0)]
func brief() -> String: return "Land here or come by boat. Clear three floors, raise our flag, and it stays yours."

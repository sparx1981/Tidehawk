extends "res://ops/op.gd"
# The Coral Bay closed years ago. Now five people are held in it. Go in quietly or not, untie them,
# and fly them out. The moment the alarm goes, more soldiers come over the sand and a boat from the sea.
const HOUSE=[0.,-17.]
const HELD=[[-9.,-1.6,"man",1],[-7.4,2.6,"woman",2],[9.2,-1.2,"woman",0],[7.2,2.8,"man",2],[3.6,-3.4,"woman",1]]
const CLEAR=190.
var floor_of=0.
var called=false
var late=0.

# The front looks at the sea.
func furnish(g):
 radius=36.
 clearing(g,Vector2(17.,12.),5.,3.4)
 clearing(g,Vector2(8.,20.),5.,4.)
 var node=put(g,"hotel",HOUSE[0],HOUSE[1],0.,5.)
 bare(g,[[-9.,-17.],[0.,-17.],[9.,-17.],[-9.,-24.],[9.,-24.],[0.,-24.]],6.)
 floor_of=node.position.y+.215
 deck(g,HOUSE[0],HOUSE[1],24.6,9.8,node.position.y+10.5)
 for p in [[-8.4,0.],[8.4,0.],[0.,.5]]: bulb(at_height(HOUSE[0]+p[0],floor_of+2.5,HOUSE[1]+p[1]),1.1,8.)
 put(g,"pool",0.,0.,0.,3.)
 house(g,"bungalow",-17.,2.,.5,2.6)
 house(g,"bungalow",17.,2.,-.5,2.6)
 house(g,"bungalow",-19.,-10.,1.1,2.6)
 put(g,"beach_bar",11.5,15.,-.3,1.8)
 for i in 4: put(g,"lounger",-9.+i*3.,14.6+.5*sin(i*2.),PI+.2*sin(i*3.))
 put(g,"bags",-4.6,7.4,.1)
 put(g,"bags",5.,7.4,-.1)
 put(g,"crates",7.6,-10.6,.3)
 put(g,"barrels",-6.6,-10.4,1.)
 put(g,"gunrack",-11.,-10.6,0.)
 put(g,"floodlight",-10.6,6.6,2.5)
 put(g,"floodlight",13.,-9.6,-2.2)
 flag(g,4.,-8.6)
 guard("technical",16.,-8.,{"core":false})
 for p in [["rifleman",-2.,5.4],["rifleman",6.,4.6],["gunner",-12.,8.],["skirmisher",13.,8.],["rocketeer",4.6,10.6],["spotter",-14.,-6.]]: guard(p[0],p[1],p[2],{"core":false})
 for p in [["elite",-.6,2.4],["rifleman",3.4,1.2],["skirmisher",-6.4,0.],["gunner",6.8,.2]]: guard(p[0],HOUSE[0]+p[1],HOUSE[1]+p[2],{"core":false,"deck":floor_of,"inside":true})

func prepare(g):
 called=false
 late=0.
 if done(g): return
 for p in HELD:
  var who=guest(g,p[2],p[3],at_height(HOUSE[0]+p[0],floor_of,HOUSE[1]+p[1]))
  who.node.rotation.y=turn+p[0]*.9

func arrive(g): once(g,"hotel_in",o.name)

func freed() -> int: return guests.filter(func(who): return who.free).size()

func run(g,dt:float):
 if gap<radius+30.: trace(g)
 for who in guests:
  who.clock+=dt
  if who.free: escort(g,who,dt)
  else: gait(who,0.,dt)
 var s=site(g)
 if s.alert and not called:
  late+=dt
  if late>22. or freed()>1:
   called=true
   wave(g,["skirmisher","rifleman","elite","rifleman","incendiary"],PI,56.,13.)
   landing(g)
   tell(g,"hotel_more")
   g.hostiles.say("MORE SOLDIERS ARE COMING   /   GET THEM OUT",5.)
 if aboard()==guests.size():
  once(g,"hotel_up")
  if gap>CLEAR: finish(g,"ALL FIVE ARE FREE","hotel_done")

# A boat runs along the beach with its gun on the sand.
func landing(g):
 var points=[]
 for q in [[-60.,80.],[0.,64.],[60.,80.],[0.,104.]]:
  var p:Vector3=frame*Vector3(q[0],0.,q[1])
  points.append([p.x,p.z])
 var line:PackedVector3Array=g.hostiles.raids.water(g,points)
 for p in line: if g.height(p.x,p.z)>-1.: return
 var u=g.hostiles.recruit(g,site(g),"boat","",line[0])
 g.hostiles.follow(site(g),u,{"track":line,"course":900+index,"lane":0.,"loop":true},0.)
 u.way=1.
 u.pace=6.
 u.core=false

func tasks(_g) -> Array: return guests.filter(func(who): return not who.free).map(func(who): return {"what":"UNTIE","spot":who.node.position+Vector3.UP*.9,"time":1.2,"id":who,"thing":who,"reach":1.9})

func did(g,item:Dictionary):
 untie(item.thing)
 var n=guests.size()-freed()
 tell(g,"hotel_all" if n==0 else ("hotel_one" if n==guests.size()-1 else "hotel_next"))
 g.hostiles.say("THEY FOLLOW YOU   /   %d MORE INSIDE"%n if n>0 else "THAT IS EVERYBODY   /   LEAD THEM TO THE HELICOPTER",5.)

func rest(g):
 if not done(g) and aboard()==guests.size() and not g.mayday.falling:
  finish(g,"ALL FIVE ARE FREE","hotel_done")
  if done(g): return
 super(g)

func after(_g): for who in guests: who.node.hide()

func dots(g) -> Array:
 if site(g)==null or gap>120.: return []
 return guests.filter(func(who): return not who.aboard and apart(who.node.position,g.player.position)>3.).map(func(who): return [who.node.position+Vector3.UP*2.2,FRIEND if who.free else AMBER])

func orders(_g) -> String:
 if aboard()==guests.size(): return "FLY THEM AWAY FROM HERE"
 return "UNTIE THE GUESTS  %d / %d"%[freed(),guests.size()] if freed()<guests.size() else "GUESTS ABOARD  %d / %d"%[aboard(),guests.size()]
func brief() -> String: return "Five people are held in this hotel. Clear it on foot, untie them and fly them out."

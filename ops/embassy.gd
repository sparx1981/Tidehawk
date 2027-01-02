extends "res://ops/village.gd"
# The embassy is under attack. Hold the gate, then fly the staff out from the lawn.
const CLEAR=190.
var leaving=false
const DOOR=[0.,1.6]

func plan() -> Array:
 return [{"foot":["rifleman","skirmisher","rifleman","gunner","rocketeer"],"road":["technical"],"air":0},
  {"foot":["elite","elite","berserker","incendiary"],"road":["tank","technical"],"air":1}]

func furnish(g):
 radius=38.
 clearing(g,Vector2(18.,16.),5.,3.6)
 track(g,[0.,20.])
 put(g,"embassy",0.,-8.,0.,5.4)
 for x in [-16.,-12.,-8.,-4.,4.,8.,12.,16.]: put(g,"embassy_wall",x,18.)
 put(g,"embassy_gate",0.,18.,0.)
 for z in range(-16,17,4):
  put(g,"embassy_wall",-18.,z,PI*.5)
  put(g,"embassy_wall",18.,z,PI*.5)
 for x in range(-16,17,4): put(g,"embassy_wall",x,-18.,PI)
 # The lawn in front is wide enough to land on.
 put(g,"roofpad",9.,8.,0.,4.)
 put(g,"planter",-6.,6.4)
 put(g,"planter",-12.,6.4)
 put(g,"bench",-9.,9.,PI*.5)
 put(g,"bags",-3.6,15.,0.)
 put(g,"bags",3.6,15.,0.)
 put(g,"bags",-9.,14.6,.3)
 put(g,"streetlamp",-3.,12.)
 put(g,"streetlamp",3.,12.)
 flag(g,-15.,15.,true)

func prepare(g):
 health=100.
 wave_no=0
 hot=PAUSE
 told=0
 leaving=false
 for p in [[-3.6,13.8],[3.6,13.8],[-9.,13.2],[-4.,2.4],[13.,1.]]: if not done(g) or p[1]>13.5: g.operations.allies.post(g,self,spot(g,p[0],p[1]))
 if done(g): return
 for i in 4:
  var who=guest(g,["man","woman","man","woman"][i],[1,0,2,1][i],spot(g,DOOR[0]-1.2+i*.8,DOOR[1]))
  who.node.hide()

func arrive(g):
 once(g,"embassy_in",o.name)
 clock=0.

func run(g,dt:float):
 if not leaving:
  # The last wave down, the staff come out.
  if wave_no>=plan().size() and raiders(g).is_empty():
   leaving=true
   for who in guests: who.node.show()
   tell(g,"embassy_out")
   g.hostiles.say("THE WAY IS CLEAR   /   LAND AND FLY THE STAFF OUT",6.)
   return
  super(g,dt)
  return
 for who in guests: fetch(g,who,dt,30.)
 if aboard()==guests.size():
  once(g,"embassy_up")
  if gap>CLEAR: finish(g,"THE STAFF ARE SAFE")

func rest(g):
 if not done(g) and leaving and aboard()==guests.size():
  finish(g,"THE STAFF ARE SAFE")
  if done(g): return
 super(g)

func after(_g): for who in guests: who.node.hide()

func dots(g) -> Array:
 if not leaving: return super(g)
 return guests.filter(func(who): return not who.aboard and apart(who.node.position,g.player.position)>6.).map(func(who): return [who.node.position+Vector3.UP*2.1,FRIEND])

func bars(g) -> Array: return [] if leaving else super(g)
func orders(g) -> String:
 if leaving: return "FLY THEM AWAY FROM HERE" if aboard()==guests.size() else "STAFF ABOARD  %d / %d"%[aboard(),guests.size()]
 return "GET TO THE EMBASSY" if gap>START and wave_no==0 else super(g)
func brief() -> String: return "Soldiers are storming the embassy. Hold them off, then fly four people out."

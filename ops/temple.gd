extends "res://ops/op.gd"
# Ruins under the trees, older than the island's name. A tablet says in which order to press four stones.
# The enemy digs at the door meanwhile. Bring the golden sun out before they do.
const SIGNS=["sun","moon","fish","bird"]
const STONES=[[-8.6,9.4,.62],[-3.6,12.6,.24],[3.6,12.6,-.24],[8.6,9.4,-.62]]
const HOUSE=[0.,-12.]
const TABLET=[-25.,16.,2.1]
const DIG=300.             # Seconds the enemy needs to get in.
const CLEAR=170.
var gate:Door
var idol:MeshInstance3D
var idol_rest:Vector3
var shown=[]               # The four signs on the tablet.
var stones=[]
var order=[]
var pressed=0
var known=false
var dug=0.
var glint:OmniLight3D

func furnish(g):
 radius=36.
 clearing(g,Vector2(11.,10.),4.,3.)
 bare(g,[[0.,-12.],[-8.,-12.],[8.,-12.],[-8.,-18.],[8.,-18.],[-14.,-12.],[14.,-12.]],6.)
 # Room for a helicopter among the trees.
 bare(g,[[21.,20.],[24.,23.],[18.,23.],[21.,26.]],7.)
 bare(g,[[TABLET[0],TABLET[1]]],3.6)
 for i in 7: bare(g,[[lerpf(-8.,TABLET[0],i/6.),lerpf(13.,TABLET[1],i/6.)],[lerpf(8.,20.,i/6.),lerpf(13.,20.,i/6.)]],1.6)
 var node=put(g,"temple",HOUSE[0],HOUSE[1],0.,6.)
 node.position.y+=.14
 var y=node.position.y
 for t in [[22.4,20.4,3.4],[17.2,15.2,6.],[12.,10.,8.6],[6.6,5.6,12.3]]: deck(g,HOUSE[0],HOUSE[1],t[0],t[1],y+t[2])
 gate=door("temple_door",at_height(HOUSE[0],y+.14,HOUSE[1]+9.6),turn,Vector3.UP*-2.72)
 var altar=Sites.piece(root,"idol_altar",at_height(HOUSE[0],y+.14,HOUSE[1]-2.9),turn)
 idol_rest=altar.position+Vector3.UP
 idol=part("idol",idol_rest,turn)
 glint=bulb(altar.transform*Vector3(0.,2.1,.9),1.5,8.,Color("ffc870"))
 var slab=put(g,"tablet",TABLET[0],TABLET[1],TABLET[2])
 for i in 4:
  var sign=part("glyph_sun",slab.transform*Vector3(-.87+i*.58,1.1,.125))
  sign.rotation=Vector3(-.12,turn+TABLET[2],0.)
  sign.visibility_range_end=70.
  shown.append(sign)
 for i in 4:
  var s=STONES[i]
  var stone=put(g,"sign_stone",s[0],s[1],s[2])
  var mark=part("glyph_"+SIGNS[i],stone.transform*Vector3(0.,1.05,.34),turn+s[2])
  mark.visibility_range_end=110.
  stones.append({"sign":SIGNS[i],"spot":stone.transform*Vector3(0.,1.05,.6),"node":mark,"rest":mark.position,"on":false})
 for p in [[-12.6,5.,.3],[12.8,5.4,1.9],[-15.,15.6,2.6],[14.4,16.6,.9]]: put(g,"old_column",p[0],p[1],p[2])
 put(g,"stone_head",-19.6,7.4,.5)
 put(g,"stone_head",19.,8.,-.7)
 put(g,"stone_head",-22.6,-6.,1.2)
 # The camp of the diggers.
 put(g,"tent",17.4,-1.6,-PI*.5)
 put(g,"table",14.6,1.8,.4)
 put(g,"crates",5.,3.2,.5)
 put(g,"barrels",-5.4,2.6,1.1)
 put(g,"gunrack",18.,2.6,-1.2)
 put(g,"floodlight",7.4,5.2,3.5)
 for p in [["rifleman",-1.5,1.6],["skirmisher",1.6,1.8],["rifleman",.1,3.2]]: guard(p[0],p[1],p[2],{"digs":true})
 for p in [["gunner",5.6,9.],["elite",-7.,5.4],["rifleman",-18.,12.],["skirmisher",13.,10.4],["rocketeer",15.,20.],["comms",13.,-1.]]: guard(p[0],p[1],p[2],{"core":false})
 for s in [-1.,1.]: guard("spotter" if s<0. else "rocketeer",HOUSE[0]+s*7.2,HOUSE[1]+8.7,{"core":false,"deck":y+3.4})

func prepare(g):
 order=SIGNS.duplicate()
 order.shuffle()
 for i in 4: shown[i].mesh=Sites.mesh("glyph_"+order[i])
 pressed=0
 known=false
 dug=0.
 for s in stones: push(s,false)
 set_door(g,gate,done(g),true)
 idol.visible=not done(g)
 glint.visible=not done(g)

func push(s:Dictionary,on:bool):
 s.on=on
 s.node.position=s.rest+Basis(Vector3.UP,s.node.rotation.y)*Vector3(0.,0.,-.035 if on else 0.)

func arrive(g): once(g,"temple_in",o.name)

func diggers(g) -> int:
 var s=site(g)
 return 0 if s==null else s.units.filter(func(u): return u.core and u.hp>0).size()

func run(g,dt:float):
 if step==2:
  if gap>CLEAR: finish(g,"THE GOLDEN SUN IS SAFE","temple_done")
  return
 if step==1: return
 if diggers(g)>0 and gap<radius+120.:
  dug+=dt
  if fmod(dug,1.3)<dt and gap<110.:
   g.weapons.puff(at_height(HOUSE[0]+randf_range(-.8,.8),gate.node.position.y+.7,HOUSE[1]+10.2),Vector3(randf_range(-.5,.5),.5,1.),Color(.60,.56,.46,.6),.8,.12,.9)
   if g.walker.active: g.walker.say(g,"step",-22.,.6)
  if dug>DIG*.72: once(g,"temple_hurry")
  if dug>DIG: fail(g,"THEY GOT IN FIRST   /   ANOTHER TEAM IS COMING","temple_lost")

func tasks(_g) -> Array:
 if step==1: return [{"what":"TAKE THE TREASURE","spot":idol_rest+Vector3.UP*.2+frame.basis.z*.5,"time":1.6,"id":"idol"}]
 if step>1: return []
 var list=stones.filter(func(s): return not s.on).map(func(s): return {"what":"PRESS THE "+s.sign.to_upper(),"spot":s.spot,"time":.7,"id":s.sign,"thing":s,"reach":1.7})
 if not known: list.append({"what":"READ THE TABLET","spot":shown[1].position+Basis(Vector3.UP,turn+TABLET[2])*Vector3(.3,-.1,.5),"time":1.,"id":"read","reach":2.4})
 return list

func did(g,item:Dictionary):
 match item.id:
  "read":
   known=true
   tell(g,"temple_read")
   g.hostiles.say("PRESS THE STONES IN THIS ORDER   /   "+words(),9.)
  "idol":
   idol.hide()
   glint.hide()
   step=2
   tell(g,"temple_taken")
   g.hostiles.say("YOU HAVE IT   /   CARRY IT AWAY FROM HERE",6.)
   wave(g,["skirmisher","elite","rifleman","berserker","skirmisher"],.7,52.,9.)
   g.hostiles.recruit(g,site(g),"scout","",center+Vector3(70.,24.,-60.))
   rouse(g)
  _:
   push(item.thing,true)
   g.walker.say(g,"step",-9.,.45)
   if item.id!=order[pressed]:
    pressed=0
    for s in stones: push(s,false)
    g.walker.say(g,"step",-5.,.3)
    for i in 10: g.weapons.puff(item.spot+Vector3(randf_range(-.5,.5),.5,randf_range(-.5,.5)),Vector3(randf_range(-1.,1.),.8,randf_range(-1.,1.)),Color(.62,.58,.48,.7),1.1,.14,1.1)
    tell(g,"temple_wrong")
    g.hostiles.say("THE STONES SLIDE BACK   /   "+("START AGAIN WITH THE "+order[0].to_upper() if known else "THE TABLET TELLS THE ORDER"),5.)
    return
   pressed+=1
   if pressed<4: return
   step=1
   set_door(g,gate,true)
   tell(g,"temple_open")
   g.hostiles.say("THE DOOR SINKS INTO THE FLOOR",5.)

func words() -> String: return ", ".join(order.map(func(s): return s.to_upper()))

func idle(g,dt:float):
 if gap>120.: return
 move_doors(dt,.28)
 if gate.share>0. and gate.share<1.:
  if fmod(gate.share,.06)<dt*.28: g.weapons.puff(at_height(HOUSE[0]+randf_range(-1.2,1.2),gate.home.origin.y+.1,HOUSE[1]+9.9),Vector3(0.,.4,.6),Color(.62,.58,.48,.55),1.2,.2,1.)
 if idol.visible: glint.light_energy=1.5+.25*sin(g.atmosphere.elapsed*2.3)

func rest(g):
 if step==2 and not done(g) and not g.mayday.falling:
  finish(g,"THE GOLDEN SUN IS SAFE","temple_done")
  if done(g): return
 super(g)

func after(_g):
 idol.hide()
 glint.hide()

func goal(_g) -> Vector3: return gate.home.origin+Vector3.UP*3. if step==1 else super(_g)

func dots(g) -> Array:
 if site(g)==null or gap>110.: return []
 if step==1: return [[idol_rest+Vector3.UP*.9,Color("ffcf5e")]]
 if step>1: return []
 var list=stones.filter(func(s): return s.on).map(func(s): return [s.spot+Vector3.UP*1.3,TEAL])
 if not known: list.append([shown[1].position+Vector3.UP*1.5,AMBER])
 else:
  for s in stones: if s.sign==order[pressed]: list.append([s.spot+Vector3.UP*1.3,AMBER])
 return list

func bars(g) -> Array:
 if site(g)==null: return []
 if step==2: return [["CARRY IT AWAY",gap/CLEAR,Color("ffcf5e")]]
 return [["THE ENEMY DIGS",dug/DIG,RED if dug>DIG*.72 else AMBER]] if step==0 and dug>2. and diggers(g)>0 else []

func orders(_g) -> String:
 if step==2: return "TAKE THE TREASURE AWAY FROM HERE"
 if step==1: return "GO INTO THE TEMPLE"
 return "FIND THE TABLET AMONG THE RUINS" if not known else "PRESS  %s   /   %d OF 4"%[words(),pressed]
func brief() -> String: return "The enemy digs for a treasure under these ruins. Read the tablet and be first."

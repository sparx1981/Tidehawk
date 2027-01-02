extends "res://ops/op.gd"
# An airfield in enemy hands. Clear the tower, the hangars and the terminal.
# Two cargo planes try to leave: stop both for a bonus. Afterwards the strip is ours.
const Trim=preload("res://walls/trim.gd")
const Mason=preload("res://walls/mason.gd")
const LONG=52.             # Half the runway.
const HALF=4.6
const ZONES={"tower":"TOWER","hangar":"HANGARS","terminal":"TERMINAL"}
const FIRST=24.            # Seconds after the alarm until the first plane rolls.
const NEXT=26.
var planes=[]
var late=0.
var escaped=0
var told_zones={}

# The strip lies along the smoothest line through the middle.
func lay(g):
 var best=INF
 var at=Vector2(o.at[0],o.at[1])
 for i in 24:
  var a=PI*i/24.
  var way=Vector2(cos(a),-sin(a))
  var bumps=0.
  var last=0.
  for k in range(-27,28):
   var p=at+way*k*2.
   var step_up:float=g.height(p.x+way.x,p.y+way.y)-g.height(p.x-way.x,p.y-way.y)
   if k>-27: bumps+=absf(step_up-last)*3.+absf(step_up)*.5
   var across=way.orthogonal()*16.
   bumps+=absf(g.height(p.x+across.x,p.y+across.y)-g.height(p.x,p.y))*.05
   last=step_up
  if bumps<best:
   best=bumps
   o.turn=a
 super(g)

func furnish(g):
 radius=58.
 reach=190.
 runway(g)
 clearing(g,Vector2(30.,2.),5.,3.)
 var marks=[]
 for x in range(-50,51,4): for z in [-6.,6.]: marks.append([x,z])
 bare(g,marks,2.6)
 var yard=[]
 for x in range(-34,35,5): for z in [-22.,-17.,-12.]: yard.append([x,z])
 bare(g,yard,3.8)
 house(g,"tower",0.,-19.,0.,2.4)
 house(g,"terminal",-22.,-18.,0.,4.4)
 put(g,"crates",-13.,-14.,.2)
 put(g,"barrels",-32.,-15.,.6)
 put(g,"bags",-6.,-12.6)
 put(g,"bags",6.,-12.6)
 put(g,"crates",11.,-20.5,1.2)
 put(g,"floodlight",-30.,-12.,.4)
 put(g,"floodlight",32.,-12.,-.4)
 put(g,"tent",-36.,-19.,.3)
 flag(g,5.,-15.)
 var deck=g.hostiles.kit.piece(root,"pad",spot(g,-8.,-9.5))
 deck.position.y+=g.hostiles.crown(g,deck.position)
 var tower=func(k,x,z): guard(k,x,z,{"zone":"tower"})
 var hangar=func(k,x,z,more={}): guard(k,x,z,{"zone":"hangar"}.merged(more))
 var hall=func(k,x,z): guard(k,x,z,{"zone":"terminal"})
 tower.call("rifleman",3.,-13.)
 tower.call("rifleman",-3.,-14.)
 tower.call("flak",9.,-13.)
 tower.call("elite",0.,-11.)
 hangar.call("hangar",21.,-20.)
 hangar.call("hangar",30.,-20.)
 hangar.call("rifleman",18.,-13.)
 hangar.call("gunner",25.,-12.)
 hangar.call("skirmisher",33.,-14.)
 hall.call("rifleman",-18.,-12.6)
 hall.call("rocketeer",-27.,-12.)
 hall.call("comms",-22.,-12.2)
 hall.call("berserker",-15.,-16.)
 hall.call("elite",-30.,-18.)
 guard("sam",14.,13.,{"core":false})
 guard("technical",-40.,11.,{"core":false})
 for x in [38.,46.]: guard("carrier",x,-9.6,{"core":false,"fixed":true,"plane":true})

func pad(g) -> Vector3: return spot(g,-8.,-9.5)

# A ribbon of old tarmac laid over the ground, with its stripes.
func runway(g):
 var t=Trim.new()
 var n=40
 var at=func(x,z,up): return frame*Vector3(x,0.,z)+Vector3.UP*(g.height((frame*Vector3(x,0.,z)).x,(frame*Vector3(x,0.,z)).z)+up)-center
 for i in n:
  var x0=lerpf(-LONG,LONG,i/float(n))
  var x1=lerpf(-LONG,LONG,(i+1.)/n)
  for k in 4:
   var z0=lerpf(-HALF,HALF,k/4.)
   var z1=lerpf(-HALF,HALF,(k+1)/4.)
   t.clad(["5b5c59","555652","605f5a"][(i+k)%3],Trim.CONCRETE).face([at.call(x0,z0,.07),at.call(x1,z0,.07),at.call(x1,z1,.07),at.call(x0,z1,.07)],Vector3.UP)
  for s in [-1.,1.]: t.clad("4b4a45",Trim.GRAVEL).face([at.call(x0,s*HALF,.07),at.call(x1,s*HALF,.07),at.call(x1,s*(HALF+.5),-.25),at.call(x0,s*(HALF+.5),-.25)],Vector3(0.,1.,0.))
  if i%3==1: t.cloth("d8d4c4").face([at.call(x0,-.14,.10),at.call(x1,-.14,.10),at.call(x1,.14,.10),at.call(x0,.14,.10)],Vector3.UP)
 for s in [-1.,1.]: for k in 6: t.cloth("d8d4c4").face([at.call(s*(LONG-4.5),-3.6+k*1.3,.10),at.call(s*(LONG-1.),-3.6+k*1.3,.10),at.call(s*(LONG-1.),-3.1+k*1.3,.10),at.call(s*(LONG-4.5),-3.1+k*1.3,.10)],Vector3.UP)
 t.solid_box(Vector3(-.01,-.3,-.01),Vector3(.01,-.29,.01))
 var node=MeshInstance3D.new()
 node.mesh=t.commit()
 node.material_override=Mason.coats()[1]
 node.visibility_range_end=900.
 node.position=center
 root.add_child(node)
 for i in 11: for s in [-1.,1.]: put(g,"bollard",-50.+i*10.,s*(HALF+1.1))

func prepare(g):
 planes.clear()
 late=0.
 escaped=0
 told_zones.clear()
 hoist(done(g))
 if done(g): for p in [[3.,-13.],[-18.,-12.6],[22.,-12.],[-4.,-10.]]: g.operations.allies.post(g,self,spot(g,p[0],p[1]))

func hire(g,post:Dictionary):
 var u=super(g,post)
 u.home.y=u.node.position.y
 u.set_meta("zone",post.get("zone",""))
 if post.has("plane"):
  u.node.rotation.y=turn+PI
  planes.append({"unit":u,"state":0,"at":0.,"speed":0.,"from":u.node.position})
 return u

func arrive(g): once(g,"airport_in",o.name)

func in_zone(g,zone:String) -> int:
 var s=site(g)
 return 0 if s==null else s.units.filter(func(u): return u.hp>0 and u.get_meta("zone","")==zone).size()

func run(g,dt:float):
 var s=site(g)
 for zone in ZONES:
  if told_zones.has(zone) or in_zone(g,zone)>0: continue
  told_zones[zone]=true
  if told_zones.size()<ZONES.size(): g.hostiles.say("%s CLEAR   /   %d TO GO"%[ZONES[zone],ZONES.size()-told_zones.size()],4.)
  tell(g,"airport_zone")
 if s.alert: late+=dt
 for i in planes.size(): taxi(g,planes[i],i,dt)
 if told_zones.size()==ZONES.size():
  for p in planes: if p.state>0 and p.state<4 and p.unit.hp>0: return
  finish(g,"%s IS OURS   /   REPAIR, REFUEL AND TRAVEL HERE"%o.name.to_upper(),"airport_done")

# Out to the end of the strip, around, and away.
func taxi(g,p:Dictionary,i:int,dt:float):
 var u=p.unit
 if u.hp<=0 or p.state>=4: return
 if u.stall>0.: return
 match p.state:
  0:
   if late<FIRST+NEXT*i or told_zones.size()==ZONES.size(): return
   p.state=1
   tell(g,"airport_plane")
   g.hostiles.say("A CARGO PLANE IS LEAVING   /   STOP IT",5.)
  1:
   if go(g,u,spot(g,LONG-3.,0.),4.5,dt): p.state=2
  2:
   var want=turn+PI*.5
   u.node.rotation.y=rotate_toward(u.node.rotation.y,want,dt*.9)
   if absf(angle_difference(u.node.rotation.y,want))<.03:
    p.state=3
    p.at=LONG-3.
  3:
   p.speed=minf(34.,p.speed+dt*(4.2 if p.speed<16. else 7.))
   p.at-=p.speed*dt
   var q=spot(g,p.at,0.)
   var lift=maxf(0.,-(p.at+14.))
   q.y=maxf(q.y+.05,u.node.position.y) if lift>0. else q.y+.05
   if lift>0.: q.y+=p.speed*.30*dt
   u.node.position=q
   u.node.rotation.x=lerpf(u.node.rotation.x,.17 if lift>0. else 0.,minf(1.,dt*2.))
   if randf()<dt*14. and lift<=0.: g.weapons.puff(q+Vector3.UP*.3,Vector3(randf_range(-1.,1.),.8,randf_range(-1.,1.)),Color(.56,.50,.40,.4),1.4,.5,1.6)
   if p.at<-260.:
    p.state=4
    escaped+=1
    site(g).units.erase(u)
    u.node.queue_free()
    u.hp=0
    tell(g,"airport_gone")
    g.hostiles.say("A PLANE GOT AWAY   /   NO BONUS",4.)

func go(g,u,to:Vector3,pace:float,dt:float) -> bool:
 var d=(to-u.node.position).slide(Vector3.UP)
 if d.length()<.6: return true
 var want=atan2(-d.x,-d.z)
 u.node.rotation.y=rotate_toward(u.node.rotation.y,want,dt*.8)
 var facing=maxf(0.,(-u.node.basis.z).dot(d.normalized()))
 var q=u.node.position+d.normalized()*minf(d.length(),pace*facing*dt)
 q.y=g.height(q.x,q.z)+.05
 u.node.position=q
 return false

func clean() -> bool: return escaped==0

func after(g):
 hoist(true)
 for p in [[3.,-13.],[-18.,-12.6],[22.,-12.],[-4.,-10.]]: g.operations.allies.post(g,self,spot(g,p[0],p[1]))

func dots(g) -> Array: return planes.filter(func(p): return p.state>0 and p.state<4 and p.unit.hp>0).map(func(p): return [p.unit.node.position+Vector3.UP*5.,RED]) if site(g) else []
func bars(g) -> Array:
 var s=site(g)
 if s==null or not s.alert: return []
 for i in planes.size(): if planes[i].state==0 and planes[i].unit.hp>0 and late>FIRST+NEXT*i-14.: return [["NEXT PLANE LEAVES",clampf(1.-(FIRST+NEXT*i-late)/14.,0.,1.),AMBER]]
 return []
func orders(g) -> String:
 var s=""
 for zone in ZONES: s+="%s %s    "%[ZONES[zone],"CLEAR" if told_zones.has(zone) else str(in_zone(g,zone))]
 return s.strip_edges()
func brief() -> String: return "Clear the tower, the hangars and the terminal. Stop both cargo planes for a bonus."

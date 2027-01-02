extends "res://ops/op.gd"
# People who would not pay. Soldiers come in waves: on foot, by road and by air. Keep them out of the village.
const PAUSE=7.
const NEAR=17.             # Attackers this close do harm.
const HARM=.55             # Each of them, in hundredths a second.
const START=115.
var health=100.
var wave_no=0
var hot=0.
var told=0

func plan() -> Array:
 var tough=o.level>=8
 return [{"foot":["rifleman","rifleman","skirmisher","rifleman"]+(["rocketeer"] if tough else []),"road":[],"air":0},
  {"foot":["skirmisher","gunner","incendiary"],"road":["technical","truck"] if not tough else ["technical","technical","truck"],"air":0},
  {"foot":["berserker","rifleman","rifleman","elite"],"road":["technical"] if not tough else ["tank"],"air":1}]

func furnish(g):
 radius=34.
 clearing(g,Vector2(8.,7.),5.,4.)
 track(g,[0.,8.])
 if o.region==1:
  house(g,"joglo",-10.,-8.,.3,3.6)
  house(g,"rice_barn",1.,-12.6,0.,1.8)
  house(g,"warung",11.,2.,-PI*.5,2.2)
  house(g,"bale_hut",9.6,-8.4,-.5,1.8)
  put(g,"split_gate",0.,13.4,0.,1.8)
  put(g,"shrine",5.6,-12.,.1)
  put(g,"penjor",-4.,13.6,PI*.5)
  put(g,"penjor",4.,13.6,-PI*.5)
  for x in [-12.,-8.,8.,12.]: put(g,"yard_wall",x,13.2)
 else:
  house(g,"casita",-10.5,-7.,.45,3.4)
  house(g,"casita_blue",0.,-11.5,0.,3.4)
  house(g,"casita_rose",11.,-6.4,-.5,3.4)
  house(g,"tiendita",-12.,5.,PI*.5,2.8)
  put(g,"banner_line",0.,8.6)
  put(g,"palapa",6.4,2.)
  put(g,"garden",12.8,5.,-PI*.5)
 put(g,"well",0.,0.,.2)
 put(g,"clothesline",5.,-6.6,.5)
 put(g,"coop",-5.6,-3.4,.8)
 put(g,"woodpile",-4.6,-8.6,1.2)
 put(g,"bags",-7.,10.6,.2)
 put(g,"bags",7.,10.6,-.2)
 put(g,"fruit_stand",-6.6,3.4,.7)

func prepare(g):
 health=100.
 wave_no=0
 hot=PAUSE
 told=0
 for p in [[-7.,9.4],[7.,9.4],[-3.,4.6],[4.,-1.6]]: if not done(g) or p[1]>9.: g.operations.allies.post(g,self,spot(g,p[0],p[1]))
 var folk=[["woman",-2.,-4.],["man",1.8,-5.],["farmhand",-3.6,-1.6],["woman",3.4,3.]]
 for f in folk: guest(g,f[0],folk.find(f)%2,spot(g,f[1],f[2]),"wave" if done(g) else "")

func arrive(g):
 once(g,"village_in",o.name)
 clock=0.

func idle(g,dt:float):
 if gap<120.: for who in guests: if who.node.visible:
  who.clock+=dt
  rest_pose(g,who,dt)

func raiders(g) -> Array:
 var s=site(g)
 return [] if s==null else s.units.filter(func(u): return u.core and u.hp>0)

func run(g,dt:float):
 if gap>START and wave_no==0: return
 var foes=raiders(g)
 if foes.is_empty():
  if wave_no>=plan().size():
   finish(g,"%s IS SAFE"%o.name.to_upper())
   return
  hot-=dt
  if hot<=0.: send(g)
  return
 rouse(g)
 var close=foes.filter(func(u): return apart(u.node.position,center)<NEAR+(9. if u.spec.has("move") and not u.spec.has("foot") else 0.)).size()
 if close>0:
  health-=close*HARM*dt*g.preferences.toll()
  if randf()<dt*close*.5: hit_something(g)
 if health<60. and told<1:
  told=1
  tell(g,"village_hurt")
  burn(g)
 elif health<30. and told<2:
  told=2
  burn(g)
 if health<=0.: fail(g,"THE VILLAGE IS LOST FOR NOW","village_lost")

func send(g):
 var w=plan()[wave_no]
 wave_no+=1
 hot=PAUSE
 var from=[PI*.85,-PI*.6,PI*.35][(wave_no+index)%3]
 wave(g,w.foot,from,62.,11.)
 if not w.road.is_empty(): column(g,w.road,wave_no%2==0,170.,2.)
 for i in w.air:
  var u=g.hostiles.recruit(g,site(g),"scout" if o.level<8 else "gunship","",center+Vector3(70.,16.,-50.))
  u.core=true
 rouse(g)
 tell(g,["village_one","village_two","village_three"][wave_no-1])
 g.hostiles.say("WAVE %d OF %d   /   KEEP THEM OUT"%[wave_no,plan().size()],4.)
 for who in guests: who.act=""

# Bullets knock dust off the walls.
func hit_something(g):
 var p=spot(g,randf_range(-11.,11.),randf_range(-11.,8.),randf_range(.5,2.6))
 g.weapons.puff(p,Vector3(randf_range(-.6,.6),.6,randf_range(-.6,.6)),Color(.68,.60,.48,.6),.7,.12,.8)

func burn(g):
 var at=[[-10.,-4.],[9.,-4.]][told-1]
 g.blaze.kindle(g,spot(g,at[0],at[1]),1.4,16.,g.blaze.LASTING)

func bars(g) -> Array: return [[o.name.to_upper(),health*.01,FRIEND if health>45. else RED]] if site(g) and wave_no>0 else []
func dots(g) -> Array: return raiders(g).filter(func(u): return apart(u.node.position,center)<NEAR+6.).map(func(u): return [u.node.position+Vector3.UP*(u.aim+2.2),RED])

func orders(g) -> String:
 if gap>START and wave_no==0: return "GET TO THE VILLAGE"
 var n=raiders(g).size()
 return "ATTACKERS LEFT  %d"%n if n>0 else "THEY ARE COMING   %d s"%ceili(maxf(0.,hot))
func brief() -> String: return "They refused to pay, so soldiers are on the way. Hold the village through three waves."

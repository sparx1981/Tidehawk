extends "res://ops/op.gd"
# Soldiers hold the dam and have put explosives on its three gates. Once the alarm goes, the clocks run.
# Clear the road along the top, stop the three clocks on foot, and raise our flag. Then the dam stays ours.
const Gorge=preload("res://gorge.gd")
const TIME=170.            # Seconds on the clocks.
const GATES=[-11.2,0.,11.2]
const PAD=-37.             # The painted H.
const LEVEL=Gorge.CREST+.02
var bombs=[]               # Model, lamp, place and whether it is safe.
var armed=false
var due=TIME
var beat=0.
var mast:Vector3

# x runs along the top of the dam to the east, z downstream.
func lay(g):
 o.turn=Gorge.heading()
 super(g)

func furnish(g):
 radius=92.
 reach=210.
 center.y=LEVEL
 # What the guards built on the road: cover, and a lane through it that a car fits.
 for c in [[-52.,-1.2,PI*.5],[-50.,3.2,PI*.5],[-22.,3.4,-PI*.5],[-20.,-1.6,-PI*.5],[22.,3.2,PI*.5],[24.,-1.4,PI*.5],[50.,-1.2,-PI*.5],[52.,3.2,-PI*.5]]: put(g,"bags",c[0],c[1],c[2])
 put(g,"boom",-73.,-3.4,PI*.5)
 put(g,"boom",73.,4.2,-PI*.5)
 put(g,"crates",-27.5,3.6,.1)
 put(g,"gunrack",30.,-3.6,0.)
 put(g,"crates",33.5,-3.2,1.5)
 put(g,"barrels",42.,3.9,.7)
 put(g,"table",-64.,3.4,PI)
 put(g,"floodlight",-45.,-3.7,PI*.5)
 put(g,"floodlight",45.,-3.7,-PI*.5)
 flag(g,6.,-3.7)
 mast=flags[0].foot
 for p in [["rifleman",-70.,1.4],["gunner",-50.4,1.2],["rifleman",-29.,1.6],["elite",-20.6,1.4],["rocketeer",-4.,3.6],["elite",5.,2.6],["rifleman",20.,1.2],["skirmisher",29.,2.],["gunner",50.6,1.],["rifleman",70.,1.6]]: guard(p[0],p[1],p[2],{"fixed":true})
 # Lookouts on the two towers, guns at both ends, a boat on the lake.
 for s in [-1.,1.]: guard("spotter" if s<0. else "rocketeer",s*60.,-7.6,{"fixed":true,"up":5.6})
 guard("flak",-66.,-1.8,{"fixed":true})
 guard("flak",64.,2.6,{"fixed":true})
 if o.level>=9: guard("sam",38.,1.,{"fixed":true})
 var lake=[]
 for i in 8: lake.append([Gorge.world(Vector2(212.+78.*cos(TAU*i/8.),26.*sin(TAU*i/8.))).x,Gorge.world(Vector2(212.+78.*cos(TAU*i/8.),26.*sin(TAU*i/8.))).y])
 var track_of:PackedVector3Array=g.hostiles.raids.water(g,lake)
 for p in track_of: if g.height(p.x,p.z)>-1.2: g.operations.unplaced.append(o.id+"/shallow")
 guard("boat",0.,120.,{"core":false,"track":track_of,"lane":0.,"loop":true,"at":.3,"pace":2.6})
 for x in GATES:
  var node=Camps.piece(root,"gate_bomb",spot(g,x,-1.5),turn)
  var lamp=MeshInstance3D.new()
  lamp.mesh=SphereMesh.new()
  lamp.mesh.radius=.055
  lamp.mesh.height=.11
  lamp.mesh.radial_segments=10
  lamp.mesh.rings=5
  lamp.position=node.position+frame.basis*Vector3(.19,.66,.17)
  lamp.visibility_range_end=160.
  lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(lamp)
  bombs.append({"node":node,"lamp":lamp,"p":node.position,"safe":false})

func on_top(x:float,z:float) -> bool: return absf(x)<Gorge.WING and z>-4.5 and z<5.3

func spot(g,x:float,z:float,up=0.) -> Vector3:
 var p=super(g,x,z,up)
 if on_top(x,z) or absf(absf(x)-60.)<3. and z>-10. and z<0.: p.y=LEVEL+up
 return p

func pad(g) -> Vector3: return spot(g,PAD,.8)

func prepare(g):
 armed=false
 due=TIME
 for b in bombs:
  b.safe=done(g)
  b.node.visible=not done(g)
  show_lamp(g,b,false)
 hoist(done(g))
 if done(g): man(g)

func man(g): for p in [[-50.4,1.2],[-20.6,1.4],[20.,1.2],[50.6,1.]]: g.operations.allies.post(g,self,spot(g,p[0],p[1]))

func hire(g,post:Dictionary):
 var u=super(g,post)
 # The top of the dam is no ground to walk on, so they hold their places.
 if u.spec.has("foot"): u.perch=true
 return u

func arrive(g): once(g,"dam_in",o.name)

func safe() -> int: return bombs.filter(func(b): return b.safe).size()

func run(g,dt:float):
 var s=site(g)
 if step==2: return
 if not armed and (s.alert or left(g)<8):
  armed=true
  tell(g,"dam_clocks")
  g.hostiles.say("THREE BOMBS ON THE GATES   /   LAND AND STOP THE CLOCKS",6.)
 if armed and safe()<bombs.size():
  due-=dt
  if due<50.: once(g,"dam_hurry")
  # A beep for each second, and faster at the end.
  beat-=dt
  if beat<=0.:
   beat=1. if due>30. else (.5 if due>10. else .22)
   for b in bombs: show_lamp(g,b,not b.safe)
   if g.walker.active and gap<60.: g.walker.say(g,"click",-13.,1.9)
  elif beat<.7 and due>30. or beat<.12: for b in bombs: show_lamp(g,b,false)
  if due<=0.:
   burst(g)
   return
 if left(g)==0 and safe()==bombs.size():
  step=2
  tell(g,"dam_clear")
  g.hostiles.say("THE DAM IS CLEAR   /   RAISE OUR FLAG",6.)

func show_lamp(g,b:Dictionary,on:bool):
 b.lamp.material_override=g.material("ff2a12" if not b.safe else "2dff7a",true) if on or b.safe else g.material("3a0d0a",false)
 b.lamp.visible=b.node.visible

func burst(g):
 for b in bombs:
  if b.safe: continue
  g.weapons.burst(b.p+Vector3.UP*.6,true,false,true)
  g.blaze.detonate(g,b.p+Vector3.UP*.5,6.5,18)
 fail(g,"A GATE IS DAMAGED   /   THE SOLDIERS DUG IN AGAIN","dam_lost")

func tasks(_g) -> Array:
 if step==2: return [{"what":"RAISE FLAG","spot":mast+Vector3.UP*1.1,"time":2.4,"id":"flag"}]
 var list=[]
 for b in bombs: if not b.safe: list.append({"what":"STOP THE CLOCK","spot":b.p+Vector3.UP*.7,"time":2.6,"id":b.p,"thing":b,"open":true})
 return list

func did(g,item:Dictionary):
 if item.what=="RAISE FLAG":
  hoist(true)
  finish(g,"%s IS OURS   /   REPAIR, REFUEL AND TRAVEL HERE"%o.name.to_upper(),"dam_ours")
  if not done(g): hoist(false)
  return
 item.thing.safe=true
 show_lamp(g,item.thing,true)
 rouse(g)
 var n=bombs.size()-safe()
 if n>0:
  g.hostiles.say("ONE CLOCK STOPPED   /   %d TO GO"%n,4.)
  if n==1: tell(g,"dam_one")

func after(g):
 for b in bombs:
  b.node.hide()
  b.lamp.hide()
 man(g)

func goal(_g) -> Vector3: return mast+Vector3.UP*3. if step==2 else super(_g)

func dots(g) -> Array:
 if step==2: return [[mast+Vector3.UP*2.4,TEAL]]
 return bombs.filter(func(b): return not b.safe).map(func(b): return [b.p+Vector3.UP*1.7,RED if armed else AMBER]) if site(g) and gap<140. else []

func bars(g) -> Array: return [["%d BOMB%s   %d:%02d"%[bombs.size()-safe(),"" if bombs.size()-safe()==1 else "S",floori(maxf(0.,due)/60.),int(maxf(0.,due))%60],due/TIME,RED if due<50. else AMBER]] if site(g) and armed and safe()<bombs.size() else []

func orders(g) -> String:
 if step==2: return "RAISE OUR FLAG ON FOOT"
 return ("STOP THE CLOCKS ON FOOT  %d / 3   /   "%safe() if safe()<bombs.size() else "")+"GUARDS LEFT  %d"%left(g)
func brief() -> String: return "They will blow the gates if they lose it. Clear the top, stop three clocks, raise our flag."

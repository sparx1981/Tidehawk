extends "res://ops/op.gd"
# A road block. Beat the guards, raise our flag, and it stays ours: a pad, guards and a car.
var edge=4.
var side=1.
var mast:Vector3

func furnish(g):
 radius=24.
 reach=150.
 edge=road.half
 # The quiet side, where the pad stands.
 var pad=Vector3(o.pad[0],0.,o.pad[1])
 side=1. if (frame.affine_inverse()*pad).z>0. else -1.
 var e=edge+2.
 clearing_by_road(g)
 put(g,"guardhouse",-5.,side*(e+4.6),0. if side<0. else PI,2.3)
 put(g,"boom",4.6,-side*(edge+1.1),PI if side>0. else 0.)
 put(g,"boom",-4.6,side*(edge+1.1),0. if side>0. else PI)
 for c in [[-9.,1.],[9.,-1.],[-12.5,-1.],[12.5,1.]]: put(g,"barrier",c[0],c[1]*(edge+1.3),.25*c[1])
 put(g,"bags",1.8,side*(e+.6),0. if side>0. else PI)
 put(g,"bags",-8.5,-side*(e+.8),0. if side<0. else PI)
 put(g,"crates",8.6,side*(e+4.6),.3)
 put(g,"gunrack",1.6,side*(e+5.),PI*.5)
 put(g,"barrels",-10.6,side*(e+2.4),1.)
 put(g,"tent",11.,-side*(e+6.4),0. if side<0. else PI)
 put(g,"floodlight",-1.2,side*(e+2.2),0. if side>0. else PI)
 flag(g,4.6,side*(e+3.2))
 mast=flags[0].foot
 # The pad itself belongs to whoever holds the post.
 var deck=g.hostiles.kit.piece(root,"pad",Vector3(o.pad[0],0.,o.pad[1]))
 deck.position.y=g.height(o.pad[0],o.pad[1])
 deck.position.y+=g.hostiles.crown(g,deck.position)
 g.meadow.reserve([Vector2(o.pad[0],o.pad[1])],4.6)
 solid.append(Rect2(o.pad[0]-3.4,o.pad[1]-3.4,6.8,6.8))
 guard("rifleman",3.,side*(e+1.9))
 guard("rifleman",-3.4,-side*(e+1.6))
 guard("skirmisher",7.,-side*(e+2.4))
 guard("gunner",-7.6,side*(e+1.6))
 guard("rifleman",9.,-side*(e+4.))
 if o.level>=7: guard("rocketeer",-2.,side*(e+7.6))
 if o.level>=9: guard("elite",11.,side*(e+2.6))
 if o.level>=11: guard("tower",-13.,-side*(e+4.2))
 posts.append({"kind":"technical","x":18.,"z":0.,"fixed":true,"track":lane_of(g,road.course,road.i,46.,46.),"lane":1.7,"pace":3.4})

func pad(g) -> Vector3: return Vector3(o.pad[0],g.height(o.pad[0],o.pad[1]),o.pad[1])

func clearing_by_road(g):
 var marks=[]
 for x in range(-15,16,5): for z in [edge+3.,edge+7.]: for s in [-1.,1.]: marks.append([x,z*s])
 bare(g,marks,3.3)

func prepare(g):
 hoist(done(g))
 if done(g): man(g)

# Four of ours stand where theirs stood.
func man(g):
 var e=edge+2.
 for p in [[3.,side*(e+1.9)],[-3.4,-side*(e+1.6)],[-8.5,-side*(e+2.2)],[7.,side*(e+2.8)]]: g.operations.allies.post(g,self,spot(g,p[0],p[1]))

func run(g,_dt:float):
 if step==0 and left(g)==0:
  step=1
  tell(g,"post_clear")
  g.hostiles.say("CHECKPOINT CLEAR   /   LAND AND RAISE OUR FLAG",6.)

func tasks(_g) -> Array: return [{"what":"RAISE FLAG","spot":mast+Vector3.UP*1.1,"time":2.4,"id":"flag"}] if step==1 else []

func did(g,_item:Dictionary):
 hoist(true)
 finish(g,"%s IS OURS   /   REPAIR, REFUEL AND TRAVEL HERE"%o.name.to_upper(),"post_done")
 if not done(g): hoist(false)

func after(g):
 man(g)
 g.hostiles.raids.block(g)

func goal(_g) -> Vector3: return mast+Vector3.UP*3. if step==1 else super(_g)
func dots(_g) -> Array: return [[mast+Vector3.UP*2.4,TEAL]] if step==1 else []
func orders(g) -> String: return "RAISE OUR FLAG ON FOOT" if step==1 else "GUARDS LEFT  %d"%left(g)
func brief() -> String: return "Take it and it stays ours: a pad, guards, a car, and no more patrols on this road."

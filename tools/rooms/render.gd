extends SceneTree
# Draws the rooms seen behind building windows, each from straight in front of its window.
# Every room is built here from plain shapes. The result is one sheet of 16 pictures.
# Its alpha channel marks screens and lamps, which stay bright when the room is dark.
# xvfb-run godot --path . --rendering-method forward_plus -s tools/rooms/render.gd [-- OUTPUT]
const W=4.
const H=3.05
const D=4.2
const SIDE=512
const ACROSS=4
const KINDS=["office","desks","meeting","operations","radio","servers","bunks","armory","store","lounge","bedroom","kitchen","canteen","workshop","clinic","hall"]

var view:SubViewport
var room:Node3D
var glow:=[]
var shades:={}
var random:=RandomNumberGenerator.new()

func _initialize(): call_deferred("run")

func paint(color,rough=.8,light=0.,metal=0.) -> StandardMaterial3D:
 var tone=Color(color)
 var key=[tone,rough,light,metal]
 if shades.has(key): return shades[key]
 var m=StandardMaterial3D.new()
 m.albedo_color=tone
 m.roughness=rough
 m.metallic=metal
 if light>0.:
  m.emission_enabled=true
  m.emission=tone
  m.emission_energy_multiplier=light
  glow.append(m)
 shades[key]=m
 return m

func solid(mesh:Mesh,at:Vector3,material:Material,turn:=Vector3.ZERO) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.material_override=material
 node.position=at
 node.rotation=turn
 room.add_child(node)
 return node

# Boxes stand on y, with x across the room and z from the window (0) to the back wall (-D).
func box(x:float,y:float,z:float,w:float,h:float,d:float,color,rough=.8,light=0.,yaw=0.,metal=0.):
 var m=BoxMesh.new()
 m.size=Vector3(w,h,d)
 return solid(m,Vector3(x,y+h*.5,z),paint(color,rough,light,metal),Vector3(0.,yaw,0.))

func tube(x:float,y:float,z:float,r:float,h:float,color,rough=.7,light=0.,top=-1.):
 var m=CylinderMesh.new()
 m.bottom_radius=r
 m.top_radius=r if top<0. else top
 m.height=h
 m.radial_segments=24
 return solid(m,Vector3(x,y+h*.5,z),paint(color,rough,light))

func ball(x:float,y:float,z:float,r:float,color,flat=1.):
 var m=SphereMesh.new()
 m.radius=r
 m.height=r*2.*flat
 return solid(m,Vector3(x,y,z),paint(color))

func lamp(x:float,z:float,power:float,tone="fff0d8",y=H-.35,reach=7.):
 var light=OmniLight3D.new()
 light.position=Vector3(x,y,z)
 light.light_color=Color(tone)
 light.light_energy=power
 light.omni_range=reach
 light.omni_attenuation=1.1
 light.shadow_enabled=true
 light.shadow_blur=2.
 light.light_size=.25
 room.add_child(light)

func panel(x:float,z:float,w=1.1,d=.28,tone="fff4e0"):
 box(x,H-.06,z,w,.05,d,tone,.5,2.4)

func shell(wall,floor_color,ceiling="d9d6cd",trim="6d675e"):
 box(0.,-.1,-D*.5,W+.4,.1,D,floor_color,.55)
 box(0.,H,-D*.5,W+.4,.1,D,ceiling,.95)
 box(0.,0.,-D-.05,W+.4,H,.1,wall,.9)
 for side in [-1.,1.]:
  box(side*(W*.5+.05),0.,-D*.5,.1,H,D,wall,.9)
  box(side*(W*.5-.012),0.,-D*.5,.025,.1,D,trim)
 box(0.,0.,-D+.012,W,.1,.025,trim)

func door(x:float,color="7b5a3c"):
 box(x,0.,-D+.02,1.02,2.14,.05,"d6d1c4")
 box(x,0.,-D+.045,.88,2.06,.05,color,.6)
 ball(x+.34,1.02,-D+.09,.035,"c9b27a")

func chair(x:float,z:float,yaw:float,color="2f3a42"):
 var turn=Basis(Vector3.UP,yaw)
 var back=turn*Vector3(0.,0.,.22)
 box(x,.44,z,.46,.07,.46,color,.8,0.,yaw)
 box(x+back.x,.55,z+back.z,.44,.46,.06,color,.8,0.,yaw)
 tube(x,.08,z,.035,.38,"30343a")
 tube(x,.03,z,.24,.05,"30343a")

func screen(x:float,y:float,z:float,yaw:float,tone="8fd0e8",w=.54):
 var ahead=Basis(Vector3.UP,yaw)*Vector3(0.,0.,1.)
 box(x,y+.1,z,w,.34,.04,"1a1e22",.5,0.,yaw)
 box(x+ahead.x*.024,y+.13,z+ahead.z*.024,w-.05,.28,.006,tone,.4,1.6,yaw)
 box(x,y,z,.05,.12,.05,"1a1e22")
 box(x,y,z,.22,.015,.16,"1a1e22")

func desk(x:float,z:float,w:float,top="a98258",yaw=0.,d=.7):
 box(x,.70,z,w,.05,d,top,.5,0.,yaw)
 var across=Basis(Vector3.UP,yaw)*Vector3(1.,0.,0.)
 for side in [-1.,1.]: box(x+across.x*side*(w*.5-.05),0.,z+across.z*side*(w*.5-.05),.05,.7,d-.06,"59616a",.6,0.,yaw)

func plant(x:float,z:float,tall=1.3):
 tube(x,0.,z,.13,.34,"c9c2b2",.7,0.,.19)
 for i in 15:
  var a=i*2.4
  ball(x+cos(a)*.18*(1.-i*.03),.5+i*tall*.055,z+sin(a)*.18*(1.-i*.03),.15,["3d6a3c","55833f","2f5735"][i%3],.5)

func shelf(x:float,z:float,w:float,tall:float,yaw=0.,frame="6e5439",fill="books",rows=4):
 var b=Basis(Vector3.UP,yaw)
 var at=func(o:Vector3): return Vector3(x,0.,z)+b*o
 for side in [-1.,1.]:
  var p=at.call(Vector3(side*w*.5,0.,0.))
  box(p.x,0.,p.z,.04,tall,.34,frame,.7,0.,yaw)
 for row in rows+1:
  var y=row*(tall-.04)/rows
  box(x,y,z,w,.035,.34,frame,.7,0.,yaw)
  if row==rows: break
  var gap=tall/rows-.08
  var o=-w*.5+.06
  while o<w*.5-.1:
   var wide=.045 if fill=="books" else random.randf_range(.18,.34)
   if fill=="books" and random.randf()<.12:
    o+=.14
    continue
   if fill!="books" and random.randf()<.2:
    o+=.2
    continue
   wide=minf(wide,w*.5-.04-o)
   var high=gap*random.randf_range(.66,.96)
   var p=at.call(Vector3(o+wide*.5,0.,0.))
   var set=["8f3b32","34597a","c0a05a","4d6c4b","d9d2bf","5a4464","2c3138"] if fill=="books" else ["5b6444","77724f","8a6b46","454d42","9a8b66"]
   box(p.x,y+.035,p.z,wide*.93,high,.24,set[random.randi()%set.size()],.8,0.,yaw)
   o+=wide+(.004 if fill=="books" else .04)

func picture(x:float,y:float,w:float,h:float,colors:Array,z=-D+.02):
 box(x,y,z,w+.08,h+.08,.03,"2b2622")
 for i in colors.size(): box(x,y+.04+h*i/colors.size(),z+.014,w,h/colors.size(),.012,colors[i])

func side_picture(side:float,z:float,y:float,w:float,h:float,color):
 box(side*(W*.5-.02),y,z,.03,h+.08,w+.08,"2b2622")
 box(side*(W*.5-.034),y+.04,z,.012,h,w,color)

func chart(x:float,y:float,w:float,h:float,light=0.):
 box(x,y-.04,-D+.02,w+.1,h+.08,.04,"30363a")
 box(x,y,-D+.045,w,h,.02,"2c5c73" if light>0. else "a9c3c9",.6,light*.5)
 for i in 9:
  var px=x+w*(random.randf()-.5)*.62
  var py=y+h*random.randf_range(.18,.62)
  box(px,py,-D+.058,w*random.randf_range(.12,.3),h*random.randf_range(.12,.28),.012,["8aa05c","b9a46a","6f8f58"][i%3],.7,light*.4)
 for i in 6: box(x+w*(random.randf()-.5)*.8,y+h*random.randf_range(.15,.85),-D+.07,.06,.06,.012,"e2523a",.6,light)
 for i in 3: box(x,y+h*(.25+.25*i),-D+.066,w,.008,.01,"dfe7e2",.6,light*.4)

func crate(x:float,z:float,w:float,h:float,d:float,y=0.,yaw=0.,color="5d6843"):
 box(x,y,z,w,h,d,color,.8,0.,yaw)
 for side in [-.34,.34]:
  var o=Basis(Vector3.UP,yaw)*Vector3(side*w,0.,0.)
  box(x+o.x,y-.002,z+o.z,.05,h+.012,d+.02,"3d452f",.7,0.,yaw)

func bunk(x:float,z:float,yaw:float):
 var b=Basis(Vector3.UP,yaw)
 for y in [.42,1.45]:
  box(x,y,z,.86,.05,1.94,"4a5250",.6,0.,yaw)
  box(x,y+.05,z,.82,.14,1.9,"d4cfbe",.9,0.,yaw)
  var o=b*Vector3(0.,0.,.22)
  box(x+o.x,y+.10,z+o.z,.85,.12,1.42,"56664a",.95,0.,yaw)
  o=b*Vector3(0.,0.,-.72)
  box(x+o.x,y+.18,z+o.z,.55,.11,.34,"ece8dc",.95,0.,yaw)
 for sx in [-.42,.42]:
  for sz in [-.96,.96]:
   var p=b*Vector3(sx,0.,sz)
   box(p.x+x,0.,p.z+z,.05,1.95,.05,"3a4240",.5)

func sofa(x:float,z:float,w:float,yaw:float,color):
 var b=Basis(Vector3.UP,yaw)
 box(x,.1,z,w,.34,.82,color,.95,0.,yaw)
 var o=b*Vector3(0.,0.,-.34)
 box(x+o.x,.3,z+o.z,w,.52,.2,color,.95,0.,yaw)
 for side in [-1.,1.]:
  o=b*Vector3(side*(w*.5-.09),0.,0.)
  box(x+o.x,.2,z+o.z,.2,.44,.84,color,.95,0.,yaw)
  o=b*Vector3(side*w*.24,0.,-.15)
  box(x+o.x,.42,z+o.z,w*.3,.3,.14,Color(color).lightened(.25),.95,0.,yaw+side*.15)

func locker(x:float,z:float,n:int,color="5c6b68",yaw=0.):
 var b=Basis(Vector3.UP,yaw)
 for i in n:
  var o=b*Vector3((i-(n-1)*.5)*.42,0.,0.)
  box(x+o.x,0.,z+o.z,.4,1.86,.46,color,.5,0.,yaw)
  for k in 4:
   var v=b*Vector3((i-(n-1)*.5)*.42,0.,.234)
   box(x+v.x,1.48+k*.06,z+v.z,.22,.018,.01,"2c3433",.5,0.,yaw)
  var h=b*Vector3((i-(n-1)*.5)*.42+.14,0.,.245)
  box(x+h.x,.95,z+h.z,.03,.14,.03,"cfd4d0",.4,0.,yaw)

func rug(x:float,z:float,w:float,d:float,color):
 box(x,0.,z,w,.015,d,color,.98)
 box(x,.002,z,w-.2,.016,d-.2,Color(color).lightened(.14),.98)

func build(kind:String):
 match kind:
  "office":
   shell("cfc9ba","6b5a49")
   for x in [-1.,1.]: panel(x,-2.1)
   lamp(0.,-1.9,2.2)
   desk(-.9,-2.5,1.5)
   screen(-.9,.75,-2.6,.25)
   chair(-.85,-3.25,PI)
   box(-.35,.75,-2.4,.24,.05,.32,"efece2")
   desk(1.,-1.5,1.4,"8d6b4a",PI*.5)
   screen(1.1,.75,-1.5,-PI*.5+.2)
   chair(.45,-1.4,-PI*.5)
   shelf(1.25,-D+.2,1.3,2.)
   picture(-.9,1.5,.8,.55,["8b6f4a","c7a15f","7fa5b5"])
   plant(-1.65,-3.75)
   side_picture(-1.,-1.9,1.35,.7,.5,"6f8a5d")
  "desks":
   shell("b9c3c4","4f5a60","dfe1de","4a5256")
   for z in [-1.1,-2.9]:
    panel(-.9,z,1.2)
    panel(.9,z,1.2)
   lamp(0.,-2.,2.6,"eef4ff")
   for z in [-1.3,-2.5,-3.6]:
    for x in [-1.1,1.1]:
     desk(x,z,1.4,"c9cbc6")
     screen(x-.2,.75,z-.1,.12*signf(x))
     if z!=-2.5: screen(x+.4,.75,z-.1,-.1,"a7e0c0",.44)
     chair(x,z+.55,0.,"39505c")
     box(x,.75,z-.34,1.4,.42,.03,"7d8f94")
   door(0.,"5a6a70")
  "meeting":
   shell("d3cbb8","57483b")
   panel(0.,-2.2,2.2,.3)
   lamp(0.,-2.2,2.6)
   box(0.,.70,-2.2,1.2,.07,2.4,"7a5234",.35)
   box(0.,0.,-2.2,.5,.7,1.5,"4f3724")
   for z in [-1.4,-2.2,-3.]:
    chair(-.95,z,-PI*.5,"3a3e48")
    chair(.95,z,PI*.5,"3a3e48")
    box(-.3,.77,z,.21,.01,.3,"f0ede4")
    box(.3,.77,z,.21,.01,.3,"f0ede4")
   box(0.,1.15,-D+.04,1.9,1.1,.06,"15191c")
   box(0.,1.2,-D+.075,1.8,1.,.01,"7cb6d2",.4,1.5)
   box(-.3,1.45,-D+.085,.9,.5,.008,"dfeaf0",.4,1.4)
   plant(-1.65,-3.7)
   plant(1.65,-3.7,1.1)
  "operations":
   shell("6f7a74","3e4543","8d948e","2e3533")
   panel(-.9,-1.6,1.,.2,"ffd9a0")
   panel(.9,-1.6,1.,.2,"ffd9a0")
   lamp(0.,-1.8,1.7,"ffe2b8")
   lamp(0.,-3.5,.7,"8fd6ff",1.7,3.)
   chart(0.,.95,3.3,1.6,1.3)
   box(0.,.0,-2.2,1.7,.82,1.1,"4d4237")
   box(0.,.82,-2.2,1.9,.05,1.3,"b9a37a",.7)
   box(0.,.87,-2.2,1.6,.012,1.,"7e9a67")
   for i in 9: box(-.6+random.randf()*1.2,.88,-2.55+random.randf()*.7,.07,.07,.07,["c8402f","3a78b0"][i%2])
   for side in [-1.,1.]:
    box(side*1.65,.0,-1.9,.55,1.05,1.6,"4c5650",.6)
    for z in [-2.4,-1.9,-1.4]: box(side*1.37,.62,z,.01,.26,.38,["8fe0a8","ffb765","8fe0a8"][int(-z*2.)%3],.4,1.5)
  "radio":
   shell("8a8f80","4b473d","b6b6aa","3a3a33")
   panel(0.,-1.8,1.,.2,"ffe0ac")
   lamp(0.,-1.8,1.7,"ffe3ba")
   desk(0.,-3.5,3.5,"6a6150",0.,.8)
   for i in 5:
    var x=-1.4+i*.7
    box(x,.75,-3.65,.62,.46,.42,["4f5a48","59624f","444e43"][i%3],.6)
    box(x-.12,.98,-3.43,.26,.14,.01,["8fe0a8","ffb765","9bd8f0"][i%3],.4,1.7)
    for k in 3: tube(x+.14+.06*(k-1),.82,-3.43,.022,.03,"d8d4c4")
    box(x,1.24,-3.7,.58,.34,.36,"525c4c",.6)
    for k in 4: box(x-.18+k*.12,1.4,-3.515,.035,.035,.01,["ff6a4d","8fe0a8"][k%2],.4,2.)
   chair(-.7,-2.7,0.)
   chair(.8,-2.6,.3)
   chart(0.,1.8,1.9,.85)
   crate(-1.55,-1.4,.6,.5,.8)
   crate(-1.55,-1.4,.5,.36,.6,.5,.15)
   box(1.5,0.,-1.5,.7,1.1,.5,"566050",.6)
  "servers":
   shell("97a2a6","39444a","bcc4c6","2f383c")
   panel(0.,-1.4,2.,.2,"dff0ff")
   panel(0.,-3.,2.,.2,"dff0ff")
   lamp(0.,-2.2,2.1,"d8ecff")
   for side in [-1.,1.]:
    for i in 4:
     var z=-1.-i*.86
     box(side*1.5,0.,z,.9,2.15,.8,"22282c",.4,0.,0.,.3)
     for k in 11:
      box(side*1.042,.25+k*.17,z,.012,.12,.66,"343d43",.4)
      for l in 4: box(side*1.032,.29+k*.17,z-.26+l*.12+(k%3)*.03,.01,.03,.04,["58e08a","57b8ff","58e08a","ffb04d"][(k+l+i)%4],.4,2.6)
   box(0.,0.,-D+.3,.9,2.1,.5,"1d2327",.4)
   screen(0.,1.05,-D+.62,0.,"9fe3b5",.6)
   box(0.,.98,-D+.6,.7,.05,.4,"454e53")
  "bunks":
   shell("a8a48f","5b5646","c4c0b0","474334")
   panel(0.,-2.1,1.3,.22)
   lamp(0.,-2.,2.)
   for side in [-1.,1.]:
    bunk(side*1.5,-1.35,0.)
    bunk(side*1.5,-3.1,0.)
   door(0.,"66604a")
   for x in [-.45,.4]: crate(x,-3.2+x*.4,.5,.34,.4)
   rug(0.,-1.8,1.1,1.6,"5d5a44")
  "armory":
   shell("8b8d86","4a4a46","a9aaa2","34352f")
   panel(0.,-2.,1.6,.22)
   lamp(0.,-1.9,2.2)
   box(0.,.4,-D+.1,3.4,1.75,.08,"4b4a3e")
   for i in 11:
    var x=-1.5+i*.3
    box(x,.62,-D+.2,.05,1.02,.07,"1e2122",.4)
    box(x,.55,-D+.21,.08,.28,.06,"5a3f28")
    box(x+.04,.98,-D+.22,.05,.2,.04,"1e2122")
   for row in 2:
    for i in 3: crate(-1.45,-1.1-i*.85,.8,.42,.76,row*.43,0.,["5d6843","6b6a45","515c3f"][(i+row)%3])
   desk(1.3,-1.9,2.1,"77705c",PI*.5,.75)
   for i in 5: tube(1.25,.75,-1.2-i*.34,.05,.3,"8f7a3c",.4,0.,.015)
   crate(1.35,-3.4,.9,.6,.6)
   crate(1.35,-3.4,.7,.34,.5,.6,.1,"77653c")
  "store":
   shell("b1aa98","5f5c54")
   panel(0.,-2.,1.4,.22)
   lamp(0.,-1.9,2.)
   shelf(-1.72,-1.9,2.9,2.3,PI*.5,"5b6265","boxes")
   shelf(1.72,-1.9,2.9,2.3,-PI*.5,"5b6265","boxes")
   shelf(0.,-D+.2,2.5,2.3,0.,"5b6265","boxes")
   crate(-.5,-3.1,.7,.55,.6,0.,.2,"8a6b46")
   crate(.45,-2.6,.6,.45,.6,0.,-.25,"8a6b46")
   crate(-.45,-3.1,.5,.4,.45,.55,.4,"9a7a50")
  "lounge":
   shell("dcc9ab","7a5638")
   lamp(0.,-2.,1.7,"ffe0b4")
   lamp(-1.55,-3.6,.9,"ffcf90",1.5,3.)
   tube(-1.6,0.,-3.7,.14,.03,"4a4038")
   tube(-1.6,0.,-3.7,.015,1.4,"4a4038")
   tube(-1.6,1.32,-3.7,.22,.28,"ffe2a8",.8,1.7,.13)
   rug(.1,-2.2,2.3,1.9,"7c4238")
   sofa(.1,-3.5,2.,0.,"5b7480")
   sofa(-1.35,-2.,1.1,PI*.5,"a06a48")
   box(.1,.0,-2.2,.9,.34,.5,"5a3c28",.4)
   tube(.2,.34,-2.2,.07,.16,"b9633f")
   box(1.72,0.,-1.8,.4,.5,1.4,"4b3627")
   box(1.66,.55,-1.8,.05,.66,1.1,"14171a")
   box(1.63,.58,-1.8,.01,.6,1.04,"86b7d8",.4,1.4)
   picture(.1,1.55,1.2,.7,["395f6e","c98a4f","e9c98a"])
   picture(1.3,1.6,.45,.6,["b9a98a","6b4a3a"])
   plant(1.6,-3.75)
  "bedroom":
   shell("c3b4b0","8a6a4e")
   lamp(0.,-1.9,1.6,"ffe2bd")
   lamp(1.2,-3.7,.7,"ffcb88",1.1,2.4)
   rug(-.1,-2.2,2.6,1.7,"5f6f7f")
   box(0.,.0,-3.05,1.75,.34,2.1,"5d4230")
   box(0.,.34,-3.05,1.66,.2,2.02,"efeade",.95)
   box(0.,.42,-2.72,1.74,.17,1.42,"7f93a6",.95)
   for x in [-.42,.42]: box(x,.54,-3.8,.66,.15,.4,"fbf7ee",.95)
   box(0.,.3,-D+.06,1.85,.9,.08,"4f3625")
   for x in [-1.25,1.25]:
    box(x,0.,-3.85,.48,.5,.44,"5d4230")
    tube(x,.5,-3.85,.05,.2,"c8b48c")
    tube(x,.66,-3.85,.15,.2,"ffdca0",.8,1.6,.09)
   box(-1.68,0.,-1.7,.58,2.1,1.5,"765740")
   box(-1.385,.1,-1.7,.01,1.9,.02,"3c2a1e")
   picture(0.,1.6,1.,.6,["6f8f9a","d9c8a0","a0655a"])
  "kitchen":
   shell("dfd8c4","a58a68")
   lamp(0.,-2.1,2.3,"fff0d4")
   panel(0.,-2.1,.9,.3)
   box(0.,0.,-D+.32,3.9,.88,.62,"6d8577")
   box(0.,.88,-D+.32,3.95,.05,.66,"3d3b38",.3)
   box(0.,1.5,-D+.19,3.9,.68,.36,"6d8577")
   for i in 7: box(-1.65+i*.55,.1,-D+.64,.5,.7,.015,"7c9486")
   for i in 7: box(-1.65+i*.55,1.55,-D+.38,.5,.58,.015,"7c9486")
   box(-.55,.93,-D+.3,.62,.02,.5,"15181a",.3)
   box(-.55,.16,-D+.655,.54,.5,.02,"15181a",.3)
   box(.9,.93,-D+.3,.6,.03,.42,"c3c8c8",.25)
   tube(.9,.95,-D+.14,.018,.3,"c3c8c8")
   tube(-.7,.95,-D+.3,.12,.16,"a8402f")
   box(1.62,0.,-2.9,.72,1.9,.7,"d5d9d8",.35)
   tube(-.2,.70,-1.9,.62,.05,"9a7046")
   tube(-.2,0.,-1.9,.06,.7,"4f3724")
   for a in [.3,2.4,4.5]: chair(-.2+sin(a)*.85,-1.9+cos(a)*.85,a,"b38a58")
   tube(-.2,.75,-1.9,.17,.07,"d8c9a4",.7,0.,.2)
   for i in 4: ball(-.28+.07*i,.85,-1.9+.05*(i%2),.05,["d9582f","e0b02c","5f9440"][i%3])
  "canteen":
   shell("b7bca6","66655a")
   for z in [-1.3,-3.]: panel(0.,z,1.8,.22)
   lamp(0.,-2.1,2.4)
   for z in [-1.4,-2.7]:
    box(0.,.70,z,3.,.05,.72,"b8b09a",.5)
    for x in [-1.3,1.3]: box(x,0.,z,.06,.7,.5,"4b5350")
    for side in [-1.,1.]:
     box(0.,.42,z+side*.58,2.9,.05,.28,"8a6b46")
     for x in [-1.2,1.2]: box(x,0.,z+side*.58,.05,.42,.2,"4b5350")
    for i in 4:
     box(-1.1+i*.72,.75,z+.12*(i%2),.34,.02,.26,"c26a42")
     tube(-.95+i*.72,.76,z-.18,.04,.1,"e7e4da")
   box(0.,0.,-D+.3,3.2,1.02,.55,"7e8683",.35)
   for i in 4: tube(-1.1+i*.7,1.02,-D+.3,.16,.22,"c3c8c6",.25)
   box(0.,1.75,-D+.03,2.2,.6,.04,"2e3b36")
   for i in 3: box(-.2,1.9+i*.14,-D+.06,1.3-i*.2,.03,.01,"d8dcc8",.5,.5)
  "workshop":
   shell("9b968a","55524c","b3afa4","3d3b36")
   panel(-.8,-2.,1.2,.2)
   panel(.9,-2.,1.2,.2)
   lamp(0.,-2.,2.2)
   desk(0.,-3.7,3.4,"7e5f3c",0.,.75)
   box(0.,1.15,-D+.04,3.,1.15,.04,"8d7350")
   for i in 14:
    var x=-1.3+i*.2
    box(x,1.45+.2*(i%2),-D+.08,.035,.34,.03,["3a3f42","b0432f","3a3f42","c9a23c"][i%4],.4)
    box(x,1.74+.2*(i%2),-D+.08,.11,.06,.04,"70787a",.4)
   box(-.9,.75,-3.6,.3,.24,.3,"2f6b8a",.5)
   box(.5,.75,-3.6,.6,.3,.34,"6a7275",.4)
   box(0.,.0,-2.1,1.5,.3,.9,"454b4d")
   tube(-.35,.3,-2.1,.33,.55,"6c7578",.35)
   box(.35,.3,-2.1,.55,.45,.6,"5e676a",.35)
   for i in 3: tube(.2+i*.14,.75,-2.1,.04,.22,"a9b0b0",.3)
   tube(1.6,0.,-1.5,.28,.85,"a5452f",.5)
   tube(1.6,0.,-2.2,.28,.85,"35607c",.5)
   shelf(-1.72,-1.8,1.9,1.7,PI*.5,"545b5e","boxes",3)
  "clinic":
   shell("dfe6e2","8fa09c","eef0ec","7f908c")
   panel(-.8,-2.2,1.2,.3,"f4fbff")
   panel(.8,-2.2,1.2,.3,"f4fbff")
   lamp(0.,-2.1,2.5,"f2f8ff")
   for x in [-1.05,1.05]:
    box(x,.45,-2.9,.9,.08,1.95,"b4bdbd",.4)
    box(x,.53,-2.9,.86,.14,1.9,"f6f6f1",.95)
    box(x,.6,-2.55,.9,.1,1.2,"6fa3a5",.95)
    box(x,.67,-3.65,.6,.12,.34,"ffffff",.95)
    for sx in [-.4,.4]:
     for sz in [-.9,.9]: box(x+sx,0.,-2.9+sz,.04,.45,.04,"8d9696")
    tube(x+.62*signf(x)*-1.,0.,-3.6,.015,1.8,"aeb6b6")
    box(x+.62*signf(x)*-1.,1.5,-3.6,.14,.26,.05,"d8ecf0")
    screen(x,1.45,-D+.1,0.,"7fe5b0",.42)
   box(0.,1.5,-D+.03,.5,.5,.04,"f4f4f0")
   box(0.,1.7,-D+.055,.36,.11,.02,"c23a2e")
   box(0.,1.575,-D+.055,.11,.36,.02,"c23a2e")
   box(0.,0.,-3.9,.6,.85,.4,"c9d2d0",.4)
  "hall":
   shell("c9c2ae","7a7264")
   for z in [-1.2,-3.]: panel(0.,z,.9,.3)
   lamp(0.,-2.1,2.1)
   door(-1.1,"5f4a36")
   door(1.1,"5f4a36")
   box(-1.1,2.24,-D+.05,.5,.16,.04,"3f8a58",.4,1.8)
   picture(0.,1.35,.6,.8,["4a5f70","8fa3a0","d9c9a2"])
   rug(0.,-2.3,1.1,3.4,"70443a")
   plant(0.,-3.8,1.2)
   for side in [-1.,1.]:
    box(side*1.7,.0,-2.1,.42,.45,1.3,"8a6b46")
    box(side*1.7,.45,-2.1,.42,.07,1.3,"4f6a70",.95)
    side_picture(side,-2.1,1.4,.8,.55,["6f8a5d","a4714b"][int(side>0.)])

func shoot() -> Image:
 for i in 3: await process_frame
 await RenderingServer.frame_post_draw
 return view.get_texture().get_image()

func run():
 var out="res://materials/rooms.png"
 if not OS.get_cmdline_user_args().is_empty(): out=OS.get_cmdline_user_args()[0]
 view=SubViewport.new()
 view.size=Vector2i(1408,1074)
 view.own_world_3d=true
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var camera=Camera3D.new()
 # One room depth in front of the window, so its opening exactly fills the picture.
 camera.fov=rad_to_deg(2.*atan(H*.5/D))
 camera.near=D-.01
 camera.position=Vector3(0.,H*.5,D)
 view.add_child(camera)
 camera.current=true
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color.BLACK
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b9c4cf")
 env.ambient_light_energy=.42
 env.ssao_enabled=true
 env.ssao_radius=.7
 env.ssao_intensity=2.6
 env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 world.environment=env
 view.add_child(world)
 var sheet=Image.create_empty(SIDE*ACROSS,SIDE*ceili(KINDS.size()/float(ACROSS)),false,Image.FORMAT_RGBA8)
 for i in KINDS.size():
  random.seed=40+i
  glow.clear()
  shades.clear()
  if room: room.free()
  room=Node3D.new()
  view.add_child(room)
  build(KINDS[i])
  var picture_image:Image=await shoot()
  # Second look: only lamps and screens, white on black.
  env.ambient_light_energy=0.
  env.ssao_enabled=false
  for node in room.get_children():
   if node is Light3D: node.visible=false
  for m in shades.values():
   m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   m.emission_enabled=false
   m.albedo_color=Color.WHITE if m in glow else Color.BLACK
  var mask:Image=await shoot()
  env.ambient_light_energy=.42
  env.ssao_enabled=true
  for image in [picture_image,mask]:
   image.convert(Image.FORMAT_RGBA8)
   image.resize(SIDE,SIDE,Image.INTERPOLATE_LANCZOS)
  for y in SIDE:
   for x in SIDE:
    var c=picture_image.get_pixel(x,y)
    c.a=clampf(mask.get_pixel(x,y).r,0.,1.)
    picture_image.set_pixel(x,y,c)
  sheet.blit_rect(picture_image,Rect2i(0,0,SIDE,SIDE),Vector2i(i%ACROSS,i/ACROSS)*SIDE)
  print(KINDS[i])
 sheet.save_png(out)
 print("DONE")
 quit()

extends Node3D

# Bit 12 is a receiver mask, additional to the ordinary view layer.
const ROAD=1<<11
const CAP=72
const RESERVE=12
const SKID=0
const OIL=1
const PATCH=2
const SCORCH=3
const TREAD=4
const CONTACT=5
const BEAM=6
var pool=[]
var images=[]
var maps=[]
var transfers=[]
var vehicles=[]
var next=0
var active={}
var head=SpotLight3D.new()
var brake=OmniLight3D.new()
var cutoff=Decal.new()
var selection=-1
var timer=0.

# Reusable projector masks. Wide longitudinal taper for skid ends,
# broken tread on bridge entries and irregular oil/scorch edges.
func masks():
 for kind in 7:
  var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
  var orm=Image.create(64,64,false,Image.FORMAT_RGB8)
  var base=Color(["322e26","252023","434241","211915","755532","0a0704","ffdfaa"][kind])
  var rough=[.86,.18,.76,.94,.67,.9,.5][kind]
  orm.fill(Color(.88,rough,0.))
  for j in 64:
   for i in 64:
    var p=Vector2(i-31.5,j-31.5)/32.
    var noise=sin(p.x*21.+p.y*11.)*.05+sin(p.x*14.-p.y*32.)*.035
    var a=1.-smoothstep(.52,.98,p.length()+noise)
    match kind:
     SKID: a=(1.-smoothstep(.07,.162,abs(abs(p.x+.09*p.y*p.y)-.64)))*(1.-p.y*p.y)
     OIL: a*=.81+.17*sin(p.x*13.+p.y)
     PATCH: a=1.-smoothstep(.74,.92,maxf(absf(p.x),absf(p.y))+noise)
     SCORCH: a*=.78+.2*sin(atan2(p.y,p.x)*17.)*p.length()
     TREAD:
      var x=absf(p.x)-.53
      a=(1.-smoothstep(.089,.15,absf(x)))*smoothstep(-.4,.05,sin(p.y*53.+absf(x)*16.))*(.5+.5*p.y)
     CONTACT: a=1.-smoothstep(.38,.97,absf(p.x))
     BEAM:
      var d=.5-.5*p.y
      a=(1.-smoothstep(.32+.56*d,.38+.6*d,absf(p.x)))*smoothstep(.02,.22,d)*(1.-smoothstep(.24,.99,d))
    # Godot samples projector emission RGB without multiplying its alpha.
    # Bake the cutoff and distance falloff into the radiance itself.
    if kind==BEAM:
     var intensity=a*(1.-smoothstep(.55,.96,absf(p.x)))
     image.set_pixel(i,j,Color(base.r*intensity,base.g*intensity,base.b*intensity,1.))
    else:
     image.set_pixel(i,j,Color(base,a))
  image.generate_mipmaps()
  images.append(ImageTexture.create_from_image(image))
  maps.append(ImageTexture.create_from_image(orm))

func transfer(pos,dir):
 transfers.append([pos,dir])

func project(i,kind,pos,dir,size):
 var d=pool[i]
 d.visible=true
 d.position=pos
 d.rotation.y=atan2(-dir.x,-dir.y)
 d.size=Vector3(size.x,1.35,size.y)
 d.texture_albedo=images[kind]
 d.texture_orm=maps[kind] if kind!=CONTACT else null
 d.modulate=Color(1.,1.,1.,.64 if kind!=CONTACT else .47)
 d.distance_fade_begin=48.
 d.distance_fade_length=34.

func setup(g,r):
 masks()
 for i in CAP:
  var d=Decal.new()
  d.visible=false
  d.distance_fade_enabled=true
  d.cull_mask=ROAD
  add_child(d)
  pool.append(d)
 var k=0
 for t in transfers:
  var step=Vector3(t[1].x,0.,t[1].y)
  project(k,TREAD,t[0]+step*1.4,t[1],Vector2(1.82,2.8))
  k+=1
 for i in 4:
  var lane=r.paths[i]
  for j in range(45,lane.size()-3,149):
   if k>=CAP-RESERVE-3: break
   var p=lane[j]
   var dir=p.direction_to(lane[j+1])
   var kind=k%3
   var at=p+dir.orthogonal()*(1.34 if k%2 else -1.34)
   var h=maxf(g.height(at.x,at.y)+.32,r.deck(at))
   project(k,kind,Vector3(at.x,h,at.y),dir,[Vector2(2.1,6.),Vector2(1.,1.55),Vector2(1.55,2.14)][kind])
   k+=1
 # Anchored wear at the busiest junctions.
 for spot in [Vector2(-472,-757),Vector2(470,-2876),Vector2(3696,-2473)]:
  var q:Vector2=spot
  for n in r.joints.nodes: if n.pos.distance_to(spot)<20.: q=n.pos+Vector2(1.1,.6)
  project(k,OIL,Vector3(q.x,maxf(g.height(q.x,q.y)+.28,r.deck(q)),q.y),Vector2.RIGHT,Vector2(.91,1.33))
  k+=1
 vehicles=r.farms.trucks
 add_child(head)
 add_child(brake)
 add_child(cutoff)
 head.spot_angle=32.
 head.spot_angle_attenuation=1.9
 head.spot_range=10.
 head.light_color=Color("ffe0ab")
 head.light_energy=3.4
 brake.light_color=Color("ff3016")
 brake.omni_range=2.65
 brake.light_energy=1.36
 # A projected, sharply clipped beam supplements the unshadowed light.
 # Godot's native light projector requires a shadow map on mobile.
 cutoff.texture_emission=images[BEAM]
 cutoff.emission_energy=.14
 cutoff.size=Vector3(5.,1.4,8.)
 cutoff.cull_mask=ROAD|1
 for light in [head,brake,cutoff]: light.visible=false

func scorch(pos):
 var slot=CAP-RESERVE+next
 next=(next+1)%RESERVE
 project(slot,SCORCH,pos,Vector2.from_angle(next*2.4),Vector2.ONE*2.8)
 active[slot]=12.

func tick(observer,dt):
 for slot in active.keys():
  active[slot]-=dt
  pool[slot].modulate.a=.79*smoothstep(0.,3.,active[slot])
  if active[slot]<=0.:
   pool[slot].visible=false
   active.erase(slot)
 timer-=dt
 if dt>0. and timer>0.: return
 timer=.12
 var near=-1
 var dist=31.*31.
 for i in vehicles.size():
  var d=observer.distance_squared_to(vehicles[i].origin)
  if d<dist:
   dist=d
   near=i
 if near==selection: return
 selection=near
 for light in [head,brake,cutoff]: light.visible=near>=0
 if near<0: return
 var pose=vehicles[near]
 var dir=pose.basis.x.normalized()
 head.position=pose*Vector3(2.26,.93,0)
 head.look_at(head.position+dir-Vector3.UP*.18)
 brake.position=pose*Vector3(-2.36,.74,0)
 cutoff.position=head.position+dir*4.-Vector3.UP*.72
 cutoff.rotation.y=atan2(-dir.x,-dir.z)

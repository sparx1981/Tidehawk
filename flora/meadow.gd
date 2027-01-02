extends Node3D

# A rotating pool of fixed world cells around the aircraft or the player.
# The nearest missing cell fills first. Each cell holds one grass batch and,
# close by, one batch of flowers, ferns, reeds or seed stalks.
const SIDE=15.
const REACH=3               # Rings of cells kept around the centre cell.
const COUNT=560             # Grass clumps in a full cell.
const EXTRA=72              # Flowers and other plants in a full cell.
const STEP=1.               # Ground samples inside a cell, in metres.
const FAR_SHARE=.46
const SCARS=150
const CROP_GREEN=Color(.11,.21,.04)
const CROP_RIPE=Color(.32,.28,.075)
var close_share=1.
var far_share=FAR_SHARE
const Zones=preload("res://world_zones.gd")
const Ecology=preload("res://flora/ecology.gd")
const Soil=preload("res://land/soil.gd")

# One clump per region: blades, spread, lowest and tallest blade, width, lean,
# share of blades with a seed head, and the head color.
const TURF=[
 {"blades":12,"spread":.33,"low":.26,"high":.60,"width":.019,"lean":.36,"heads":.16,"seed":"c9ad72"},
 {"blades":11,"spread":.36,"low":.48,"high":1.02,"width":.027,"lean":.17,"heads":.18,"seed":"6d4a2c"},
 {"blades":14,"spread":.45,"low":.24,"high":.56,"width":.020,"lean":.26,"heads":.22,"seed":"cdb277"},
 {"blades":15,"spread":.34,"low":.28,"high":.70,"width":.016,"lean":.44,"heads":.34,"seed":"d9bf85"},
 {"blades":12,"spread":.44,"low":.18,"high":.50,"width":.034,"lean":.32,"heads":0.,"seed":"8a7a48"},
 {"blades":14,"spread":.44,"low":.15,"high":.37,"width":.019,"lean":.18,"heads":.14,"seed":"b9a26c"},
 {"blades":14,"spread":.47,"low":.11,"high":.24,"width":.018,"lean":.10,"heads":0.,"seed":"b9a26c"}]
# Share of ground covered, a lush tone and a dry tone.
const COVER=[.60,1.,.92,.66,.94,.74,.72]
const LUSH=Ecology.FRESH
const DRY=Ecology.FADED
const LIGHT=.80             # Blades stand in more sun than the ground between them.
# Plants mixed into each region, with petal colors. Each cell picks one.
const PLANTS=[
 [["flower","f4efe0"],["flower","e58fb0"],["stalk","cdb27a"]],
 [["reed","5b3a20"],["fern",""],["reed","6a4526"],["flower","f2d24a"]],
 [["flower","f0c93a"],["flower","e0482e"],["stalk","d8b765"],["flower","f6f1e4"],["flower","7c86e0"]],
 [["stalk","cfa75c"],["sprig","c98a3e"],["stalk","b98f4e"],["flower","e8a13a"]],
 [["fern",""],["leaf",""],["fern",""],["flower","d86ab4"]],
 [["sprig","9a62b0"],["flower","f3eddc"],["sprig","b774a8"],["stalk","c4ab74"]],
 [["flower","f6f1e4"],["flower","f0d049"]]]

class Patch:
 var turf:MultiMeshInstance3D
 var plants:MultiMeshInstance3D
 var region=0
 var count=0
 var extra=0
 var charred=0               # Clumps burnt to stubble.

var cells={}
var pool=[]
var roads={}
var noise=FastNoiseLite.new()
var tones=FastNoiseLite.new()
var center=Vector2i(-9999,-9999)
var pending=[]
var rng=RandomNumberGenerator.new()
var near=[]
var middle=[]
var distant=[]
var kinds={}
var ink:ShaderMaterial
var scars=[]
var shock=Vector4(0.,0.,0.,0.)
# Filling a cell takes several milliseconds, so it is spread over frames.
const SHARE=1300            # Microseconds of a frame for filling cells.
signal more
var deadline=0              # When the work of this frame ends. 0 is never.
var filling=null            # The cell being filled.
var job=0

func reserve(points,radius):
 for p in points:
  var key=Vector2i((p/4.).floor())
  if not roads.has(key): roads[key]=[]
  roads[key].append(Vector3(p.x,p.y,radius*radius))

func blade(st:SurfaceTool,at:Vector3,tip:Vector3,side:Vector3,sag:Vector3,phase:float,fine:bool,start:int) -> int:
 st.set_color(Color.WHITE)
 if not fine:
  for j in 3:
   st.set_uv(Vector2(phase,[0.,0.,1.][j]))
   st.add_vertex([at-side*1.7,at+side*1.7,at+tip+sag][j])
  for k in 3: st.add_index(start+k)
  return start+3
 var half=at+tip*.57+sag*.26
 var points=[at-side,at+side,half-side*.78,half+side*.78,at+tip+sag]
 for j in 5:
  st.set_uv(Vector2(phase,[0.,0.,.5,.5,1.][j]))
  st.add_vertex(points[j])
 for k in [0,1,2,2,1,3,2,3,4]: st.add_index(start+k)
 return start+5

# A closed card of two triangles. Petals use alpha 0, which the shader
# replaces with the color of the instance.
func card(st:SurfaceTool,points:Array,tint:Color,v:float,phase:float,start:int) -> int:
 st.set_color(tint)
 for p in points:
  st.set_uv(Vector2(phase,v))
  st.add_vertex(p)
 for k in range(1,points.size()-1):
  for j in [0,k,k+1]: st.add_index(start+j)
 return start+points.size()

func begin(key:int) -> SurfaceTool:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_normal(Vector3.UP)
 rng.seed=key
 return st

func around(reach:float) -> Vector3: return Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)*reach

func clump(spec:Dictionary,fine:bool,wide:float) -> ArrayMesh:
 var st=begin(hash(spec.low)+17)
 var at=0
 for i in spec.blades:
  var way=Vector3.FORWARD.rotated(Vector3.UP,i*2.39996+rng.randf()*.6)
  var root=way*spec.spread*sqrt((i+.35)/spec.blades)*rng.randf_range(.8,1.12)
  # Taller blades stand in the middle of the clump.
  var tall:float=lerpf(spec.high,spec.low,clampf(root.length()/spec.spread*.6+rng.randf()*.5,0.,1.))
  var side=way.rotated(Vector3.UP,PI*.5+rng.randf_range(-.8,.8))*spec.width*rng.randf_range(.8,1.25)*wide
  var sag=way.rotated(Vector3.UP,rng.randf_range(-.7,.7))*spec.lean*tall*rng.randf_range(.5,1.4)
  at=blade(st,root,Vector3.UP*tall,side,sag,float(i)/spec.blades,fine,at)
  if fine and rng.randf()<spec.heads:
   var tip=root+Vector3.UP*tall+sag
   var thick=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*PI)*.022
   at=card(st,[tip-Vector3.UP*.02,tip+thick+Vector3.UP*.05,tip+Vector3.UP*.15+sag*.12,tip-thick+Vector3.UP*.05],Color(spec.seed)*1.9,1.,float(i)/spec.blades,at)
 return st.commit()

func plant(kind:String) -> ArrayMesh:
 var st=begin(hash(kind))
 var petal=Color(1.,1.,1.,0.)
 var at=0
 match kind:
  "flower":
   for i in 6:
    var root=around(rng.randf_range(.03,.34))
    var tall=rng.randf_range(.26,.50)
    var lean=around(.07)
    at=blade(st,root,Vector3.UP*tall,around(.008),lean,i/6.,false,at)
    at=blade(st,root,Vector3.UP*tall*.45,around(.022),around(.12),i/6.,false,at)
    var top=root+Vector3.UP*tall+lean
    var tilt=Basis(around(1.),rng.randf_range(.1,.5))
    for j in 5:
     var out=tilt*Vector3.FORWARD.rotated(Vector3.UP,j*TAU/5.)
     var flat=tilt*Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)
     at=card(st,[top,top+out*.045-flat*.030+Vector3.UP*.012,top+out*.085+Vector3.UP*.004,top+out*.045+flat*.030+Vector3.UP*.012],petal,1.,i/6.,at)
    at=card(st,[top+Vector3(-.016,.018,-.012),top+Vector3(.016,.018,-.012),top+Vector3(0.,.018,.018)],Color(2.2,1.5,.35),1.,i/6.,at)
  "fern":
   for i in 7:
    var out=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/7.+rng.randf()*.5)
    var flat=out.cross(Vector3.UP)
    var long=rng.randf_range(.46,.76)
    for j in range(1,8):
     var t=j/8.
     var p=out*long*t+Vector3.UP*(.46*sin(t*2.3)*long+.04)
     var size=.17*long/.6*sin(PI*(.16+.80*t))
     for s in [-1.,1.]:
      at=card(st,[p-out*.026,p+flat*s*size+out*.05-Vector3.UP*.02,p+out*.036],Color(.92,1.12,.72),.35+.6*t,i/7.,at)
  "leaf":
   for i in 6:
    var out=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/6.+rng.randf()*.6)
    var flat=out.cross(Vector3.UP)
    var tall=rng.randf_range(.22,.52)
    var top=out*rng.randf_range(.10,.26)+Vector3.UP*tall
    var size=rng.randf_range(.14,.23)
    at=blade(st,out*.03,top-out*.03,flat*.010,Vector3.ZERO,i/6.,false,at)
    at=card(st,[top-out*size*.28,top+flat*size*.62-out*size*.1,top+flat*size*.5+out*size*.7-Vector3.UP*.03,top+out*size*1.5-Vector3.UP*size*.5,top-flat*size*.5+out*size*.7-Vector3.UP*.03,top-flat*size*.62-out*size*.1],Color(.86,1.1,.74),.8,i/6.,at)
  "reed":
   for i in 9:
    var root=around(rng.randf_range(.04,.30))
    var tall=rng.randf_range(1.0,1.55)
    if i<5:
     at=blade(st,root,Vector3.UP*tall*.9,around(.024),around(.22),i/9.,true,at)
     continue
    at=blade(st,root,Vector3.UP*tall,around(.011),around(.05),i/9.,false,at)
    var top=root+Vector3.UP*(tall-.12)
    for k in 2:
     var wide=Vector3.RIGHT.rotated(Vector3.UP,k*PI*.5)*.034
     at=card(st,[top-wide,top+wide,top+wide+Vector3.UP*.25,top-wide+Vector3.UP*.25],petal,.9,i/9.,at)
  "stalk":
   for i in 9:
    var root=around(rng.randf_range(.02,.32))
    var tall=rng.randf_range(.42,.86)
    var lean=around(.10)
    at=blade(st,root,Vector3.UP*tall,around(.008),lean,i/9.,false,at)
    var top=root+Vector3.UP*tall+lean
    var wide=around(.020)
    at=card(st,[top-Vector3.UP*.10,top+wide,top+Vector3.UP*.13+lean*.3,top-wide],petal,1.,i/9.,at)
  "sprig":
   for i in 16:
    var root=around(.26*sqrt(rng.randf()))
    var tall=rng.randf_range(.16,.34)
    var lean=root*.5
    at=blade(st,root,Vector3.UP*tall,around(.016),lean,i/16.,false,at)
    var top=root+(Vector3.UP*tall+lean)*.55
    var wide=around(.026)
    at=card(st,[top-wide*.6,top+wide,top+(Vector3.UP*tall+lean)*.62,top-wide],petal,.95,i/16.,at)
 return st.commit()

func batch(size:int,custom:bool) -> MultiMeshInstance3D:
 var node=MultiMeshInstance3D.new()
 var m=MultiMesh.new()
 m.transform_format=MultiMesh.TRANSFORM_3D
 m.use_colors=true
 m.use_custom_data=custom
 m.mesh=near[0]
 m.instance_count=size
 m.visible_instance_count=0
 node.multimesh=m
 node.material_override=ink
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.extra_cull_margin=1.
 node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 add_child(node)
 return node

func _ready():
 noise.frequency=.10
 tones.seed=71
 tones.frequency=.031
 for spec in TURF:
  near.append(clump(spec,true,1.))
  middle.append(clump(spec,false,1.))
  distant.append(clump(spec,false,1.9))
 for list in PLANTS:
  for item in list:
   if not kinds.has(item[0]): kinds[item[0]]=plant(item[0])
 ink=ShaderMaterial.new()
 ink.shader=preload("res://flora/grass.gdshader")
 for i in (2*REACH+1)*(2*REACH+1):
  var patch=Patch.new()
  patch.turf=batch(COUNT,false)
  patch.plants=batch(EXTRA,true)
  pool.append(patch)

# Ground heights on a 1 m grid. Blades read the grid, so a cell needs 256
# terrain samples however many clumps it holds.
var grid=PackedFloat32Array()
func survey(g,corner:Vector2):
 var n=int(SIDE/STEP)+1
 grid.resize(n*n)
 for z in n:
  for x in n: grid[z*n+x]=g.atmosphere.ground_at(corner+Vector2(x,z)*STEP)

# Fields lie above the shore, on gentle ground. land.gdshader follows the same rule.
func level_ground(local:Vector2,side:int) -> bool:
 var at=int(local.y/STEP)*side+int(local.x/STEP)
 return grid[at]>6. and Vector2(grid[at+1]-grid[at],grid[at+side]-grid[at]).length()<.17*STEP

func fill(g,key:Vector2i,patch:Patch):
 job+=1
 var mine=job
 filling=key
 rng.seed=hash(key)
 var m=patch.turf.multimesh
 var extras=patch.plants.multimesh
 var n=0
 var low=INF
 var high=-INF
 var corner=Vector2(key)*SIDE
 var area=Rect2(corner,Vector2.ONE*SIDE)
 var marks=[]
 for site in Zones.POSITIONS:
  var pad=Vector2(site.x,site.z)
  if area.grow(6.).has_point(pad): marks.append(Vector3(pad.x,pad.y,25.))
 for z in range(floori((corner.y-5.)/4.),floori((corner.y+SIDE+5.)/4.)+1):
  for x in range(floori((corner.x-5.)/4.),floori((corner.x+SIDE+5.)/4.)+1):
   var k=Vector2i(x,z)
   if roads.has(k): marks.append_array(roads[k])
 # Marram grass fades out over the sand of a beach.
 var bay=null
 for b in g.full_world.beaches.bays: if b.box.intersects(area): bay=b
 var soaked:bool=g.full_world.gorge.inside(area)
 var burnt=[]
 for scar in scars:
  if area.grow(scar.z).has_point(Vector2(scar.x,scar.y)): burnt.append(scar)
 survey(g,corner)
 var side=int(SIDE/STEP)+1
 var middle_point=corner+Vector2.ONE*SIDE*.5
 var elevation=g.atmosphere.ground_at(middle_point)
 var region:int=g.forest.biome(middle_point,elevation,g.forest.patches.get_noise_2dv(middle_point))
 var cover:float=COVER[region]*(1.-smoothstep(205.,315.,elevation))
 var lush=Color(LUSH[region]).srgb_to_linear()*LIGHT
 var dry=Color(DRY[region]).srgb_to_linear()*LIGHT
 var farmed:bool=region==Ecology.FARM
 var ash=Color(.012,.011,.010)
 # Roofs are rare, so test blocks first and single clumps only inside them.
 var covered={}
 for z in 5:
  for x in 5:
   if g.roof_at(corner+Vector2(x+.5,z+.5)*3.,2.6).size.y>0.: covered[Vector2i(x,z)]=true
 var town:bool=middle_point.distance_squared_to(g.citadel.center)<190.*190.
 var choice=PLANTS[region][rng.randi()%PLANTS[region].size()]
 # Sun reaches the ground in a clearing: higher grass and drifts of flowers.
 var glade=Ecology.glade(middle_point,region)
 if glade>.35: choice=["flower",["f4efe0","f0c93a","e0482e","d86ab4","f6f1e4","7c86e0"][rng.randi()%6]]
 var petal=Color(choice[1]) if choice[1]!="" else Color.WHITE
 var extra=0
 patch.charred=0
 var wanted=roundi(COUNT*cover)
 for i in wanted+EXTRA*2:
  if deadline and i&15==0 and Time.get_ticks_usec()>deadline:
   await more
   if mine!=job: return
  var turf=i<wanted
  if not turf and extra>=EXTRA: break
  var local=Vector2(rng.randf(),rng.randf())*SIDE
  var roll=rng.randf()
  var turn=rng.randf()*TAU
  var size=rng.randf()
  var shade=rng.randf()
  var p=corner+local
  var swell=noise.get_noise_2dv(p)
  # Crops stand in rows. Bare furrows stay bare.
  var ripe=-1.
  if farmed:
   var field=Soil.field_at(p)
   if field.x>.1 and field.y>4.4 and level_ground(local,side):
    if field.x<.6 or not turf: continue
    local+=Soil.to_row(p)*.84
    local=local.clamp(Vector2.ZERO,Vector2.ONE*(SIDE-.01))
    p=corner+local
    ripe=field.w
  # Flowers and ferns gather in drifts. Grass thins out on worn ground.
  if turf and ripe<0. and roll>.90+swell*1.1: continue
  if not turf and roll>-.05+noise.get_noise_2dv(p+Vector2(311.,97.))*2.4+glade*.35: continue
  var cell=Vector2i((local/STEP).floor()).min(Vector2i.ONE*(side-2))
  var f=local/STEP-Vector2(cell)
  var at=cell.y*side+cell.x
  var a=grid[at]
  var b=grid[at+1]
  var c=grid[at+side]
  var d=grid[at+side+1]
  var y=lerpf(lerpf(a,b,f.x),lerpf(c,d,f.x),f.y)
  if y<.62: continue
  var slope=Vector2(lerpf(b-a,d-c,f.y),lerpf(c-a,d-b,f.x))/STEP
  if slope.length_squared()>.42: continue
  if bay!=null and g.full_world.beaches.shape(bay,p,0.).y>.06+shade*.5: continue
  if soaked and g.full_world.gorge.wet(p): continue
  var blocked=false
  for mark in marks:
   var dx=p.x-mark.x
   var dy=p.y-mark.y
   if dx*dx+dy*dy<mark.z: blocked=true; break
  if blocked: continue
  if town and g.citadel.streets.reserves(Rect2(p-Vector2.ONE*.4,Vector2.ONE*.8)): continue
  if covered.has(Vector2i((local/3.).floor()).min(Vector2i.ONE*4)) and g.roof_at(p,.4).size.y>0.: continue
  var tone=clampf(.42-tones.get_noise_2dv(p)*1.25-swell*.45+(shade-.5)*.5,0.,1.)
  var tall=lerpf(.66,1.30,size)*clampf(1.+swell*1.1,.55,1.5)*(1.+.7*glade)
  var color=lush.lerp(dry,tone)*lerpf(.74,1.22,shade)
  if not turf: tall=lerpf(.78,1.24,size)
  if ripe>=0.:
   tall=lerpf(1.15,1.7,size*.5+ripe*.5)
   color=CROP_GREEN.lerp(CROP_RIPE,ripe)*lerpf(.74,1.22,shade)
  for scar in burnt:
   var gap=p.distance_to(Vector2(scar.x,scar.y))/scar.z
   if gap>=1.: continue
   var heat=1.-smoothstep(.55,1.,gap+(roll-.5)*.3)
   tall*=lerpf(1.,.16,heat)
   color=color.lerp(ash,heat*.94)
  if not burnt.is_empty() and tall<.3: patch.charred+=1
  if not turf and tall<.5: continue
  # Stand up between the slope and the sky so hillsides look combed, not flat.
  var up=Vector3(-slope.x*.5,1.,-slope.y*.5).normalized()
  var right=up.cross(Vector3(sin(turn),0.,cos(turn))).normalized()
  var wide=lerpf(.86,1.22,shade)
  var basis=Basis(right*wide,up*tall,right.cross(up)*wide)
  var pose=Transform3D(basis,Vector3(p.x,y-.04,p.y))
  color.a=1.
  if turf:
   m.set_instance_transform(n,pose)
   m.set_instance_color(n,color)
   n+=1
  else:
   extras.set_instance_transform(extra,pose)
   extras.set_instance_color(extra,color)
   var hue=petal.srgb_to_linear()*lerpf(.72,1.1,size)
   extras.set_instance_custom_data(extra,hue)
   extra+=1
  low=minf(low,y)
  high=maxf(high,y)
 # Keep unused instances at the world origin out of the bounds.
 if n+extra:
  var box=AABB(Vector3(corner.x,low-.15,corner.y),Vector3(SIDE,high-low+2.3,SIDE))
  m.custom_aabb=box
  extras.custom_aabb=box
 patch.region=region
 patch.count=n
 patch.extra=extra
 extras.mesh=kinds[choice[0]]
 filling=null
 dress(key,patch)

# Full blades close by, single-triangle blades further out, and fewer but
# wider ones at the rim.
func dress(key:Vector2i,patch:Patch):
 var ring=maxi(absi(key.x-center.x),absi(key.y-center.y))
 var m=patch.turf.multimesh
 var shape=near if ring<2 else (middle if ring==2 else distant)
 if m.mesh!=shape[patch.region]: m.mesh=shape[patch.region]
 m.visible_instance_count=ceili(patch.count*(close_share if ring<3 else far_share))
 patch.plants.multimesh.visible_instance_count=ceili(patch.extra*close_share) if ring<3 else 0

# How much of the grass to draw near you and at the rim. Clumps are in random order, so it thins evenly.
func thin(close:float,far:float):
 if close==close_share and far==far_share: return
 close_share=close
 far_share=far
 for key in cells: if cells[key].turf.multimesh.mesh!=null: dress(key,cells[key])

func retire(key:Vector2i):
 var patch:Patch=cells[key]
 patch.turf.multimesh.visible_instance_count=0
 patch.plants.multimesh.visible_instance_count=0
 pool.append(patch)
 cells.erase(key)
 if filling==key:
  filling=null
  job+=1

func stream(g,focus:Vector3,budget=1):
 ink.set_shader_parameter("heart",Vector2(focus.x,focus.z))
 var key=Vector2i((Vector2(focus.x,focus.z)/SIDE).floor())
 if center!=key:
  center=key
  pending.clear()
  for old in cells.keys():
   if maxi(absi(old.x-center.x),absi(old.y-center.y))<=REACH: dress(old,cells[old])
   else: retire(old)
  for j in range(-REACH,REACH+1):
   for i in range(-REACH,REACH+1):
    var k=center+Vector2i(i,j)
    if not cells.has(k): pending.append(k)
  pending.sort_custom(func(a,b): return a.distance_squared_to(center)>b.distance_squared_to(center))
 # A large budget fills the view at once, after a jump.
 deadline=0 if budget>50 else Time.get_ticks_usec()+SHARE
 if filling!=null: more.emit()
 while filling==null and not pending.is_empty() and (deadline==0 or Time.get_ticks_usec()<deadline):
  var k=pending.pop_back()
  if not cells.has(k): cells[k]=pool.pop_back()
  fill(g,k,cells[k])

# Burn a circle of grass. Cells already drawn refill over the next frames.
func char_ground(point:Vector3,radius:float):
 var here=Vector2(point.x,point.z)
 for scar in scars:
  if here.distance_to(Vector2(scar.x,scar.y))<radius*.3 and scar.z>=radius*.9: return
 scars.append(Vector3(here.x,here.y,radius))
 if scars.size()>SCARS: scars.pop_front()
 for key in cells:
  if Rect2(Vector2(key)*SIDE,Vector2.ONE*SIDE).grow(radius).has_point(here) and not key in pending: pending.append(key)

# Lay the grass flat under a vehicle and in its track. size: half width, half length, track.
func press(at:Vector3,way:Vector3,size:Vector3,strength:float):
 ink.set_shader_parameter("tyres",Vector4(at.x,at.z,way.x,way.z))
 ink.set_shader_parameter("pressed",Vector4(size.x,size.y,size.z,strength))

# A pressure wave flattens the grass as it passes.
func push(point:Vector3,strength:float):
 shock=Vector4(point.x,point.z,0.,strength)

func _process(dt):
 if shock.w<=0.: return
 shock.z+=dt*21.
 shock.w=maxf(0.,shock.w-dt*1.5)
 ink.set_shader_parameter("shock",shock)

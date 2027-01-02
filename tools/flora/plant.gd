extends SceneTree

# Plants every tree and boulder of the island and saves them in flora/grove.dat.
# The work is split so four processes can share it, then joined:
#   godot --headless --path . -s tools/flora/plant.gd -- FOLDER PART PARTS    (for each part)
#   godot --headless --path . -s tools/flora/plant.gd -- FOLDER join PARTS
const Garden=preload("res://flora/garden.gd")
const Ecology=preload("res://flora/ecology.gd")
const Soil=preload("res://land/soil.gd")
const SIDE=40.
var g
var f
var groves=FastNoiseLite.new()
var counts={}

func _initialize(): call_deferred("go")

func go():
 var args=OS.get_cmdline_user_args()
 if args[1]=="join": join(args[0],int(args[2]))
 else: await grow(args[0],int(args[1]),int(args[2]))
 quit()

func join(folder:String,parts:int):
 var table=[]
 var body=PackedByteArray()
 var total=0
 for i in parts:
  var file=FileAccess.open("%s/grove%d.raw"%[folder,i],FileAccess.READ)
  var n=file.get_32()
  for j in n:
   var x=file.get_16()
   var z=file.get_16()
   var count=file.get_16()
   table.append([x,z,total,count])
   total+=count
  body.append_array(file.get_buffer(file.get_32()))
 var out=FileAccess.open_compressed("res://flora/grove.dat",FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
 out.store_32(table.size())
 for t in table:
  out.store_16(t[0]); out.store_16(t[1]); out.store_32(t[2]); out.store_16(t[3])
 out.store_32(body.size())
 out.store_buffer(body)
 out.close()
 shade_map(table,body)
 print("PASS ",total," plants in ",table.size()," squares, ",FileAccess.get_file_as_bytes("res://flora/grove.dat").size()/1024," KB")

# How much of each 20 m square the crowns cover. The ground reads it from the alpha of regions_b.png.
func shade_map(table:Array,body:PackedByteArray):
 var w=load("res://world_scale.gd")
 var sum=PackedFloat32Array()
 sum.resize(w.SIZE.x*w.SIZE.y)
 for t in table:
  for n in t[3]:
   var i=(t[2]+n)*10
   var s=body[i+6]
   if s>=Garden.TREES: continue
   var p=(Vector2(t[0]-1000,t[1]-1000)+Vector2(body.decode_u16(i),body.decode_u16(i+2))/65535.)*SIDE
   var c=Vector2i(((p-w.ORIGIN)/w.CELL).round()).clamp(Vector2i.ZERO,w.SIZE-Vector2i.ONE)
   sum[c.y*w.SIZE.x+c.x]+=pow(Garden.CROWNS[s]*(.3+body[i+7]*.01),2.)*PI*.8/400.
 var image=Image.load_from_file("res://land/regions_b.png")
 image.convert(Image.FORMAT_RGBA8)
 for z in w.SIZE.y:
  for x in w.SIZE.x:
   var c=image.get_pixel(x,z)
   c.a=1.-exp(-1.25*sum[z*w.SIZE.x+x])
   image.set_pixel(x,z,c)
 image.save_png("res://land/regions_b.png")

func grow(folder:String,part:int,parts:int):
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.preferences.path=""
 g.camera_settings_path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 f=g.forest
 groves.seed=5
 groves.frequency=.011
 var w=g.full_world
 var avenues=lanes(w)
 var from=Vector2i((w.ORIGIN/SIDE).floor())
 var to=Vector2i(((w.ORIGIN+Vector2(w.SIZE)*w.CELL)/SIDE).ceil())
 var table=PackedByteArray()
 var body=PackedByteArray()
 var squares=0
 for z in range(from.y,to.y+1):
  for x in range(from.x,to.x+1):
   if posmod(x,parts)!=part: continue
   var list=square(Vector2i(x,z),avenues)
   if list.is_empty(): continue
   var head=PackedByteArray()
   head.resize(6)
   head.encode_u16(0,x+1000); head.encode_u16(2,z+1000); head.encode_u16(4,list.size())
   table.append_array(head)
   squares+=1
   for t in list:
    var r=PackedByteArray()
    r.resize(10)
    r.encode_u16(0,clampi(roundi((t.p.x-x*SIDE)/SIDE*65535.),0,65535))
    r.encode_u16(2,clampi(roundi((t.p.y-z*SIDE)/SIDE*65535.),0,65535))
    r.encode_u16(4,clampi(roundi((t.y+8.)/.0075),0,65535))
    r[6]=t.s
    r[7]=clampi(roundi((t.size-.3)*100.),0,255)
    r[8]=int(t.turn*256.)&255
    r[9]=(t.region<<5)|clampi(int(t.light*32.),0,31)
    body.append_array(r)
    counts[t.s]=counts.get(t.s,0)+1
 var file=FileAccess.open("%s/grove%d.raw"%[folder,part],FileAccess.WRITE)
 file.store_32(squares)
 file.store_buffer(table)
 file.store_32(body.size())
 file.store_buffer(body)
 file.close()
 var words=[]
 for s in counts: words.append("%s %d"%[Garden.NAMES[s],counts[s]])
 print("part ",part,": ",squares," squares, ",body.size()/10," plants. ",", ".join(words))
 g.queue_free()
 await process_frame
 await process_frame

# Royal palms on both sides of the roads through farmland and the city, by square.
func lanes(w) -> Dictionary:
 var found={}
 for i in w.routes.size():
  var route=w.routes[i]
  var off=w.width(i)+4.6
  var run=0.
  for k in route.size()-1:
   var a:Vector2=route[k]
   var b:Vector2=route[k+1]
   var way=(b-a).normalized()
   var long=a.distance_to(b)
   while run<long:
    for side in [-1.,1.]:
     var p=a+way*run+way.orthogonal()*off*side
     var key=Vector2i((p/SIDE).floor())
     if not found.has(key): found[key]=[]
     found[key].append(p)
    run+=12.5
   run-=long
 return found

func odds(cell:Vector2i,salt:int) -> RandomNumberGenerator:
 var r=RandomNumberGenerator.new()
 r.seed=hash(Vector3i(cell.x,cell.y,salt))
 return r

func land(p:Vector2):
 if g.full_world.contains_detail(p) and p.x>=-30.: return null
 var y:float=g.atmosphere.ground_at(p)
 if y<.72 or y>385.: return null
 var slope=Vector2(g.atmosphere.ground_at(p+Vector2(2.,0.))-y,g.atmosphere.ground_at(p+Vector2(0.,2.))-y).length()*.5
 return [y,slope,f.biome(p,y,f.patches.get_noise_2dv(p))]

# Slow change from one kind of wood to the next.
func drift(p:Vector2) -> float: return f.slow.get_noise_2dv(p)*1.6

# Chance that a grove stands here, from 0 to about 1.5.
func grove_at(p:Vector2,region:int,y:float) -> float:
 var clump:float=Ecology.CLUMPS[region]
 var n=groves.get_noise_2dv(p)*1.7+f.patches.get_noise_2dv(p)*.5
 var thick=lerpf(1.,smoothstep(-.35,.55,n)*1.55,clump)
 if region==Ecology.RIDGE: thick*=1.-smoothstep(250.,350.,y)
 return thick

# The one tall tree a 12 m cell may hold. Neighbours ask too, so squares agree without sharing.
var known={}
func giant(cell:Vector2i):
 if known.has(cell): return known[cell]
 if known.size()>60000: known.clear()
 var r=odds(cell,11)
 var p=(Vector2(cell)+Vector2(r.randf_range(.1,.9),r.randf_range(.1,.9)))*12.
 var roll=r.randf()
 known[cell]=null
 if not g.WorldZones.FOOTPRINT.has_point(p): return null
 var spot=land(p)
 if spot==null: return null
 var rule=Ecology.GIANTS[spot[2]]
 if rule==null or roll>Ecology.stand(spot[2],drift(p))[3]*grove_at(p,spot[2],spot[0]) or spot[1]>.75: return null
 if Ecology.glade(p,spot[2])>.1: return null
 if spot[2]==Ecology.FARM:
  var field=Soil.field_at(p)
  if field.x>.1 and field.y>4.: return null
 var size:float=r.randf_range(.68,1.12) if rule[0]==Garden.KAPOK else r.randf_range(.55,1.)
 if g.full_world.contains_detail(p): size*=.6
 known[cell]={"p":p,"y":spot[0]-.12-spot[1]*.5,"s":rule[0],"size":size,"turn":r.randf(),"light":r.randf(),"region":spot[2]}
 return known[cell]

func square(key:Vector2i,avenues:Dictionary) -> Array:
 var corner=Vector2(key)*SIDE
 var area=Rect2(corner,Vector2.ONE*SIDE)
 var probe=false
 for j in 3: for i in 3: if g.atmosphere.ground_at(corner+Vector2(i,j)*SIDE*.5)>.5: probe=true
 if not probe: return []
 var marks=f.marks_near(g,area)
 var list=[]
 var open=func(p:Vector2,margin:float) -> bool: return f.clear_of(g,p,marks) and g.roof_at(p,margin).size.y==0.
 # Avenues first: nothing else may crowd them.
 var rows=[]
 for p in avenues.get(key,[]):
  var spot=land(p)
  if spot==null or not spot[2] in [Ecology.FARM,Ecology.TOWN] or spot[1]>.3: continue
  # Long gaps in the farmland keep views open.
  if spot[2]==Ecology.FARM and groves.get_noise_2dv(p*.6)<.02: continue
  if not open.call(p,3.2): continue
  if rows.any(func(t): return t.p.distance_to(p)<7.): continue
  var r=odds(Vector2i(p*2.),3)
  rows.append({"p":p,"y":spot[0]-.12,"s":Garden.ROYAL,"size":r.randf_range(.82,1.02)*(.62 if g.full_world.contains_detail(p) else 1.),"turn":r.randf(),"light":r.randf(),"region":spot[2]})
 list.append_array(rows)
 var tall=[]
 var c0=Vector2i((corner/12.).floor())-Vector2i.ONE
 var c1=Vector2i((area.end/12.).floor())+Vector2i.ONE
 for z in range(c0.y,c1.y+1):
  for x in range(c0.x,c1.x+1):
   var t=giant(Vector2i(x,z))
   if t==null: continue
   tall.append(t)
   if area.has_point(t.p) and open.call(t.p,6.) and not rows.any(func(o): return o.p.distance_to(t.p)<7.): list.append(t)
 var pitch=6.
 c0=Vector2i((corner/pitch).floor())
 c1=Vector2i((area.end/pitch).floor())
 for z in range(c0.y,c1.y+1):
  for x in range(c0.x,c1.x+1):
   var r=odds(Vector2i(x,z),23)
   var p=(Vector2(x,z)+Vector2(r.randf_range(.06,.94),r.randf_range(.06,.94)))*pitch
   var roll=r.randf()
   if not area.has_point(p) or not g.WorldZones.FOOTPRINT.has_point(p): continue
   var spot=land(p)
   if spot==null or spot[1]>.85: continue
   var region:int=spot[2]
   # The borders between two kinds of wood are a few trees wide.
   var wood:Array=Ecology.stand(region,drift(p)+r.randf_range(-.05,.05))
   var chance:float=wood[1]*grove_at(p,region,spot[0])*(1.-Ecology.glade(p,region))
   # Farmers leave trees along the edges of their fields.
   if region==Ecology.FARM and spot[1]<.22 and spot[0]>6.:
    var field=Soil.field_at(p)
    if field.y<4.6: chance=.20
    elif field.x>.1: continue
   if roll>chance: continue
   if tall.any(func(t): return t.p.distance_to(p)<(3.6 if t.s==Garden.KAPOK else 5.)) or rows.any(func(t): return t.p.distance_to(p)<6.): continue
   if not open.call(p,4.): continue
   var kinds:Array=wood[2]
   var size=lerpf(Ecology.SIZES[region][0],Ecology.SIZES[region][1],r.randf())
   if g.full_world.contains_detail(p): size*=.62
   list.append({"p":p,"y":spot[0]-.10-spot[1]*.4,"s":kinds[r.randi()%kinds.size()],"size":size,"turn":r.randf(),"light":r.randf(),"region":region})
 pitch=16.
 c0=Vector2i((corner/pitch).floor())
 c1=Vector2i((area.end/pitch).floor())
 for z in range(c0.y,c1.y+1):
  for x in range(c0.x,c1.x+1):
   var r=odds(Vector2i(x,z),37)
   var p=(Vector2(x,z)+Vector2(r.randf(),r.randf()))*pitch
   var roll=r.randf()
   if not area.has_point(p) or g.full_world.contains_detail(p): continue
   var spot=land(p)
   if spot==null or spot[1]>1.4: continue
   # Boulders gather on slopes, where they roll down.
   if roll>Ecology.STONES[spot[2]]*lerpf(.55,2.2,smoothstep(.1,.7,spot[1]))*(1.+1.5*Ecology.glade(p,spot[2])): continue
   var size=lerpf(.45,1.7,pow(r.randf(),2.))
   if not open.call(p,4.) or list.any(func(t): return t.p.distance_to(p)<1.6+size): continue
   list.append({"p":p,"y":spot[0]-.16*size-spot[1]*size*.7,"s":Garden.ROCKS+r.randi()%5,"size":size,"turn":r.randf(),"light":r.randf(),"region":spot[2]})
 return list

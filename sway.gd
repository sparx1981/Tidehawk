extends Node3D
# Who the island believes in. The garrison's posters stand along the roads, and every one that
# falls makes the guards of that region slower to notice and worse shots. The dam lights one of
# their sites: break its transformers and that site goes dark. Each pays once.
const Sidework=preload("res://sidework.gd")
const Monuments=preload("res://monuments.gd")
const Mason=preload("res://walls/mason.gd")
const Zones=preload("res://world_zones.gd")
const Gorge=preload("res://gorge.gd")
const KEY=400              # Site keys from here up are works.
const WAKE=190.
const SLEEP=250.
const SEEN=230.            # A poster this close goes on the map.
const PAPER=Color("e9b04a")
const POWER=Color("ffd84d")
const INK=Color("081e27")
const WRECK_AFTER=1.1

class Board:
 var job:Dictionary
 var node:MeshInstance3D
 var wreck:MeshInstance3D
 var point:Vector3
 var home:Transform3D
 var clearing=[]          # Where no tree may stand: middle, and reach squared.
 var up=true
 var wait=-1.

class Work:
 var key:int
 var job:Dictionary
 var point:Vector3
 var radius=70.
 var spots=[]             # Where each target stands.
 var yaw=0.
 var stands=[]            # How the targets look while nobody is near.
 var dead={}
 var posts=[]

var boards:Array[Board]=[]
var works:Array[Work]=[]
var sheets=[]
var stands:=Node3D.new()
var paper:ShaderMaterial
var told={}

func build(g):
 add_child(stands)
 paper=ShaderMaterial.new()
 paper.shader=preload("res://poster.gdshader")
 paper.set_shader_parameter("sheet",preload("res://walls/posters.webp"))
 paper.set_shader_parameter("wear",g.WEAR)
 for job in Sidework.BOARDS: boards.append(hang(g,job) if not job.has("road") else paste(g,job))
 works.append(dam(g,Sidework.WORKS[0],KEY))

# ---- Posters ----

# A sheet over the whole face of a board. poster counts along the rows of walls/posters.webp.
static func sheet(size:Vector2,poster:int) -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var corner=Vector2((poster%2)*.5,(poster/2)/3.)
 for v in [0.,1.]: for u in [0.,1.]:
  st.set_normal(Vector3.BACK)
  st.set_color(Color.BLACK)
  st.set_uv(corner+Vector2(lerpf(.002,.498,u),lerpf(.003,.330,v)))
  st.add_vertex(Vector3((u-.5)*size.x,Monuments.SILL+(1.-v)*size.y,0.))
 for i in [0,1,2,2,1,3]: st.add_index(i)
 return st.commit()

# The long banner hangs from a pole. On the sheet its top lies to the left.
const LONG=Vector2(4.8,9.6)
static func banner() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows=17
 for r in rows:
  var v=r/float(rows-1)
  for c in 5:
   var u=c/4.
   st.set_normal(Vector3.BACK)
   st.set_color(Color(v*v,0.,0.))
   st.set_uv(Vector2(lerpf(.002,.498,v),lerpf(.998,.670,u)))
   st.add_vertex(Vector3((u-.5)*LONG.x,(1.-v)*LONG.y,0.))
 for r in rows-1:
  for c in 4:
   var k=r*5+c
   for i in [k,k+1,k+5,k+5,k+1,k+6]: st.add_index(i)
 var mesh=st.commit()
 mesh.set_meta("blocks",[AABB(Vector3(-LONG.x*.5,0.,-.2),Vector3(LONG.x,LONG.y,.5))])
 return mesh

func linen() -> ShaderMaterial:
 var m:ShaderMaterial=paper.duplicate()
 m.set_shader_parameter("cloth",1.)
 return m

func hang(g,job:Dictionary) -> Board:
 var b=Board.new()
 b.job=job
 var church:Node3D=g.citadel.cathedral
 b.node=MeshInstance3D.new()
 b.node.mesh=banner()
 b.node.material_override=linen()
 b.node.set_meta("piece","banner")
 add_child(b.node)
 # On the front of the higher tower.
 b.node.position=church.position+Vector3(-9.2,4.9,21.55)
 b.point=b.node.position+Vector3.UP*LONG.y*.5
 b.home=b.node.transform
 return b

func paste(g,job:Dictionary) -> Board:
 var b=Board.new()
 b.job=job
 var h=g.hostiles
 var course:Array=g.roads.courses[job.road[0]]
 var n:int=course[0].size()
 var edge:float=course[2]
 var lanes=[]
 var around:Vector2=course[0][clampi(int(n*job.road[1]),3,n-4)]
 for c in g.roads.courses:
  for i in range(0,c[0].size(),2): if c[0][i].distance_squared_to(around)<14400.: lanes.append(Vector3(c[0][i].x,c[2]*1.1,c[0][i].y))
 var solid:Array[Rect2]=[]
 var taken:Array[Vector3]=[]
 for rank in h.layouts:
  for post in h.layouts[rank].posts: if post.has("pos") and post.pos.distance_to(Vector3(around.x,post.pos.y,around.y))<130.: taken.append(Vector3(post.pos.x,2.,post.pos.z))
 for pad in Zones.POSITIONS: if Vector2(pad.x,pad.z).distance_to(around)<130.: taken.append(Vector3(pad.x,13.,pad.z))
 var spot=Vector3.INF
 var along:Vector2
 var side:Vector2
 # The next clear place along the road will do.
 for k in 90:
  var i=clampi(int(n*job.road[1])+(k+1)/2*(1 if k%2 else -1)*maxi(1,int(2.5/maxf(.2,course[0][0].distance_to(course[0][1])))),3,n-4)
  var middle:Vector2=course[0][i]
  along=(course[0][i+3]-course[0][i-3]).normalized()
  side=along.orthogonal()*job.road[2]
  spot=h.clear_spot(g,middle,side*(edge+6.4),4.3,solid,lanes,taken,false,0.)
  if spot!=Vector3.INF and Vector2(spot.x,spot.z).distance_to(middle)<edge+13. and in_view(g,spot,(-along*.86-side*.5).normalized(),middle): break
  spot=Vector3.INF
 if spot==Vector3.INF:
  h.unplaced.append(job.id)
  spot=Vector3(around.x,g.height(around.x,around.y),around.y)
 var face=(-along*.86-side*.5).normalized()
 b.point=spot+Vector3.UP*(Monuments.SILL+Monuments.SHEET.y*.5)
 b.node=Monuments.piece(self,"board",spot,atan2(face.x,face.y))
 b.home=b.node.transform
 var page=MeshInstance3D.new()
 page.mesh=sheet(Monuments.SHEET,job.poster)
 page.material_override=paper
 page.set_meta("sheet",true)
 b.node.add_child(page)
 sheets.append(page)
 b.wreck=Monuments.piece(self,"board_wreck",spot,b.node.rotation.y)
 b.wreck.hide()
 sheets.append(b.wreck)
 for node in [b.node,page,b.wreck]: node.visibility_range_end=760.
 g.meadow.reserve([Vector2(spot.x,spot.z)-face*1.6],2.)
 for m in [[0.,6.4],[8.,6.2],[15.,5.4],[21.,4.4]]: b.clearing.append(Vector3(spot.x+face.x*m[0],spot.z+face.y*m[0],m[1]*m[1]))
 return b

# The road lies level with the foot of the board, and no rise in front hides the sheet.
func in_view(g,spot:Vector3,face:Vector2,middle:Vector2) -> bool:
 if absf(maxf(g.roads.deck(middle),g.height(middle.x,middle.y))-spot.y)>2.2: return false
 for reach in [5.,10.,15.,20.,27.]:
  for turn in [-.2,0.,.2]:
   var q=Vector2(spot.x,spot.z)+face.rotated(turn)*reach
   if maxf(g.height(q.x,q.y),g.roads.deck(q))>spot.y+2.5: return false
 return true

func region(rank:int) -> int: return Zones.TERRITORY_BY_RANK[clampi(rank,0,Zones.TERRITORY_BY_RANK.size()-1)]

# [torn down, all] in the region of a rank.
func tally(g,rank:int) -> Array:
 var here=region(rank)
 var gone=0
 var all=0
 for job in Sidework.BOARDS:
  if region(job.rank)!=here: continue
  all+=1
  gone+=int(g.world_zones.jobs.has(job.id))
 return [gone,all]

func lost_nerve(g,site) -> float:
 var t=tally(g,site.rank if site.rank<g.hostiles.Raids.KEY else site.level)
 return t[0]/float(t[1]) if t[1]>0 else 0.

# How far guards see, and how much their aim shakes, once the posters are gone.
func eyes(g,site) -> float: return 1.-.20*lost_nerve(g,site)

func shaking(g,site) -> float: return 1.+.60*lost_nerve(g,site)

# demolition.gd brings a board down and calls this as it starts to fall.
func fallen(g,node:Node3D):
 for b in boards:
  if b.node!=node or not b.up: continue
  b.up=false
  b.wait=WRECK_AFTER
  if not g.sortie_complete or g.world_zones.jobs.has(b.job.id): return
  var z=g.world_zones
  z.jobs[b.job.id]=true
  z.spotted.erase(b.job.id)
  unpin(g,b.point)
  var t=tally(g,b.job.rank)
  var place:String=Zones.TERRITORIES[region(b.job.rank)].to_upper()
  g.save_checkpoint()
  g.hangar.banner="POSTER DOWN    /    +%d CR"%Sidework.BOARD_PAY
  g.hangar.until=g.timer+4.
  g.hostiles.say("%s   /   "%place+("THE GUARDS HAVE LOST THEIR NERVE" if t[0]==t[1] else "GUARDS SEE LESS AND AIM WORSE   %d / %d"%t),6.)
  g.radio.tell("boards_gone" if boards.all(func(other): return z.jobs.has(other.job.id)) else "board")
  g.radio.tell("board_lost","",true)
  if b.job.poster==4: g.ambience.play(g,"bell",b.point+Vector3.UP*14.)

# ---- The dam ----

func dam(g,job:Dictionary,key:int) -> Work:
 var w=Work.new()
 w.key=key
 w.job=job
 w.point=Gorge.spot(Vector2(Gorge.DAM-20.,0.),6.)
 w.yaw=Gorge.heading()
 for x in Monuments.PLINTHS:
  var p=Gorge.spot(Vector2(Gorge.DAM-39.,-39.5+x),2.55)
  w.spots.append(p)
  var stand=g.hostiles.kit.piece(stands,"transformer",p)
  stand.rotation.y=w.yaw
  stand.visibility_range_end=900.
  w.stands.append(stand)
 var top:float=Gorge.CREST
 for post in [["rifleman",.8,-18.,top],["rifleman",.8,20.,top],["rocketeer",.8,51.,top],["flak",.8,35.,top],
  ["rifleman",-46.6,31.,2.2],["rifleman",-46.6,49.,2.2],["gunner",-41.7,39.5,12.],["rifleman",-46.4,-31.,2.2],["skirmisher",-46.4,-48.,2.2]]:
  w.posts.append({"kind":post[0],"pos":Gorge.spot(Vector2(Gorge.DAM+post[1],post[2]),post[3])})
 var middle=Gorge.world(Vector2(188.,0.))
 var course:Dictionary=g.hostiles.ring_track(g,middle,[0.,0.,58.,24.,Gorge.ALONG.angle()])
 if course.is_empty(): g.hostiles.unplaced.append(job.id)
 else: w.posts.append({"kind":"boat","pos":Vector3(middle.x,0.,middle.y),"course":course})
 return w

func wake(g,w:Work):
 var h=g.hostiles
 var site=h.raids.gather(g,w.key,w.job,w.point,w.radius)
 for i in w.spots.size():
  if w.dead.has(i): continue
  var u=h.recruit(g,site,"transformer","%s#%d"%[w.job.id,i],w.spots[i])
  u.node.rotation.y=w.yaw
  u.core=true
 for post in w.posts:
  var u=h.recruit(g,site,post.kind,"",post.pos)
  if post.has("course"):
   h.follow(site,u,post.course,.3)
   u.pace=4.
   u.way=1.
   continue
  u.perch=true
  # Everybody looks down the lake.
  u.node.rotation.y=w.yaw+PI

func done(g,job:Dictionary) -> bool: return g.world_zones.jobs.has(job.id)

func left(g,w:Work) -> int: return 0 if done(g,w.job) else w.spots.size()-w.dead.size()

func lost(g,site,u):
 var w=works[site.rank-KEY]
 w.dead[int(u.id.get_slice("#",1))]=true
 var p:Vector3=u.node.position+Vector3.UP*2.
 for i in 26:
  var way=Vector3(randf_range(-1.,1.),randf_range(-.2,1.),randf_range(-1.,1.)).normalized()
  g.weapons.puff(p+way*.6,way*randf_range(5.,14.),Color(1.4,4.6,8.,1.),randf_range(.18,.5),.14,0.,0.,.10)
 if left(g,w)>0:
  g.hostiles.say("TRANSFORMER DOWN   /   %d LEFT"%left(g,w),4.)
  return
 var z=g.world_zones
 z.jobs[w.job.id]=true
 z.spotted.erase(w.job.id)
 unpin(g,w.point)
 var fed:int=w.job.feeds
 g.save_checkpoint()
 g.hangar.banner="POWER CUT    /    +%d CR"%Sidework.WORKS_PAY
 g.hangar.until=g.timer+6.
 if g.hostiles.contested(fed,g): g.hostiles.say("%s HAS LOST POWER   /   NO REINFORCEMENTS, AND MISSILES TRACK POORLY"%Zones.NAMES[fed].to_upper(),8.)
 g.radio.tell("dam_done")
 g.radio.tell("dark","",true)
 g.music.celebrate()

func orders(g,key:int) -> String:
 var n=left(g,works[key-KEY])
 return "TRANSFORMERS LEFT  %d / %d"%[n,works[key-KEY].spots.size()] if n>0 else "POWER CUT"

func unpin(g,p:Vector3):
 var pin=g.world_zones.waypoint
 if pin is Vector2 and pin.distance_to(Vector2(p.x,p.z))<20.: g.world_zones.waypoint=null

# ---- Every frame ----

func reset(): for w in works: w.dead.clear()

func solid(g,b:Board,on:bool):
 var solids=g.impacts.solids
 if on:
  for box in b.node.mesh.get_meta("blocks"): solids.add(b.node.global_transform,box,false,b.node)
  return
 for id in solids.owner.size(): if solids.owner[id]==b.node: solids.remove(id)

# What the save says is down is down, and the other way round after another save was loaded.
func settle(g):
 for b in boards:
  var gone=done(g,b.job)
  if gone==not b.up: continue
  b.up=not gone
  b.node.visible=b.up
  if b.wreck: b.wreck.visible=gone
  if b.up:
   g.demolition.sites.erase(b.node)
   b.node.transform=b.home
   b.node.material_override=Mason.coats()[1] if b.wreck else linen()
   for page in b.node.get_children(): page.material_override=paper
  solid(g,b,b.up)

func advance(g,dt:float):
 for b in boards:
  if b.wait<=0.: continue
  b.wait-=dt
  if b.wait<=0. and b.wreck: b.wreck.show()
 var here:Vector3=g.player.position
 for w in works:
  var finished=done(g,w.job)
  var gap=Vector2(here.x-w.point.x,here.z-w.point.z).length()
  var awake=g.hostiles.sites.has(w.key)
  if awake and gap>SLEEP: g.hostiles.retire(w.key)
  elif not awake and not finished and g.sortie_complete and gap<WAKE: wake(g,w)
  awake=g.hostiles.sites.has(w.key)
  for i in w.stands.size():
   var broken:bool=finished or w.dead.has(i)
   var stand:MeshInstance3D=w.stands[i]
   # While the guards are awake the real one stands here, also when it has burnt out.
   stand.visible=not awake or (w.dead.has(i) and not living(g,w,i))
   stand.material_override=g.hostiles.kit.charred if broken else g.hostiles.kit.paint
   stand.scale=Vector3(1.03,.62,1.03) if broken else Vector3.ONE
  if g.sortie_complete and not finished and gap<420. and not told.has(w.job.id):
   told[w.job.id]=true
   g.radio.tell("dam_near")
 if not g.sortie_complete: return
 settle(g)
 for b in boards:
  if not b.up or b.point.distance_to(here)>SEEN or g.world_zones.spotted.has(b.job.id): continue
  g.world_zones.spotted[b.job.id]=true
  if told.has("board"): continue
  told["board"]=true
  g.hostiles.say("ENEMY POSTER NEARBY   /   SHOOT IT DOWN FOR %d CR"%Sidework.BOARD_PAY,6.)
  g.radio.tell("board_near")

func living(g,w:Work,i:int) -> bool:
 for u in g.hostiles.sites[w.key].units: if u.id=="%s#%d"%[w.job.id,i]: return true
 return false

# ---- On the radar and the map ----

# What the map shows: the dam from the start, a poster once it was seen.
func listed(g) -> Array:
 if not g.sortie_complete: return []
 var list=[]
 for w in works: if not done(g,w.job): list.append({"job":w.job,"p":Vector2(w.point.x,w.point.z)})
 for b in boards: if b.up and g.world_zones.spotted.has(b.job.id): list.append({"job":b.job,"p":Vector2(b.point.x,b.point.z)})
 return list

func symbol(g,p:Vector2,job:Dictionary,s=1.):
 var hud=g.hud
 if job.has("feeds"):
  hud.draw_circle(p,15.*s,INK)
  hud.draw_arc(p,12.*s,0.,TAU,32,POWER,2.4*s,true)
  hud.draw_colored_polygon(PackedVector2Array([p+Vector2(2.6,-8.)*s,p+Vector2(-5.4,1.5)*s,p+Vector2(-.6,1.5)*s,p+Vector2(-2.6,8.)*s,p+Vector2(5.4,-1.7)*s,p+Vector2(.6,-1.7)*s]),POWER)
  return
 hud.draw_rect(Rect2(p+Vector2(-11.5,-10.5)*s,Vector2(23.,16.)*s),INK)
 hud.draw_rect(Rect2(p+Vector2(-9.5,-8.5)*s,Vector2(19.,12.)*s),PAPER)
 for x in [-5.5,5.5]: hud.draw_line(p+Vector2(x,5.)*s,p+Vector2(x,11.5)*s,INK,4.6*s)
 for x in [-5.5,5.5]: hud.draw_line(p+Vector2(x,4.)*s,p+Vector2(x,10.5)*s,PAPER,2.2*s)
 for k in 2: hud.draw_polyline(PackedVector2Array([p+Vector2(-5.,-.6+k*3.6)*s,p+Vector2(0.,-4.6+k*3.6)*s,p+Vector2(5.,-.6+k*3.6)*s]),INK,2.*s,true)

func draw_radar(g,radar:Vector2):
 if not g.sortie_complete: return
 for item in listed(g):
  var way:Vector2=item.p-Vector2(g.player.position.x,g.player.position.z)
  if way.length()>320.: continue
  symbol(g,radar+(way*1.65).limit_length(66.),item.job,.62)

# The map card of a target.
func facts(g,item:Dictionary,rows:Array) -> Dictionary:
 var job:Dictionary=item.job
 if job.has("feeds"):
  rows.append(["Destroy the three transformers at the foot of the dam for %d CR."%Sidework.WORKS_PAY,g.GOLD])
  rows.append(["Guards on the top and on both terraces, one flak gun and a patrol boat.",Color.WHITE])
  rows.append(["%s then gets no reinforcements, and its missiles track poorly."%Zones.NAMES[job.feeds],Color("b9c5ca")])
  return {"title":job.name,"chip":"POWER STATION   /   DANGER %d"%job.level,"tone":POWER,"rows":rows}
 rows.append([("Burn the banner on the tower" if job.poster==4 else "Shoot it down")+" for %d CR. One rocket is enough."%Sidework.BOARD_PAY,g.GOLD])
 rows.append(["Each one that falls makes guards here see less and aim worse.",Color.WHITE])
 rows.append(["%s: %d of %d torn down."%([Zones.TERRITORIES[region(job.rank)]]+tally(g,job.rank)),Color("b9c5ca")])
 return {"title":job.name+(" banner" if job.poster==4 else " poster"),"chip":"ENEMY POSTER","tone":PAPER,"rows":rows}

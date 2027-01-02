extends RefCounted

# The world map. One chart zooms from the whole island to a city street, so a
# place never sits on a view the player is not looking at. The shader draws the
# land and zones. This file draws symbols and panels, and owns map input.
const Zones=preload("res://world_zones.gd")
const Strongholds=Zones.Strongholds
const Terrain=preload("res://mainland.gd")
const Radio=preload("res://radio.gd")
const FullWorld=preload("res://world_scale.gd")
const Citadel=preload("res://citadel_district.gd")
const Gazetteer=preload("res://gazetteer.gd")
const INK=Color(.024,.063,.086,.93)
const EDGE=Color(.31,.45,.51,.55)
const SOFT=Color("a9bdc4")
var HELD=Color("ff5440")
var FREED=Color("5fe0bd")
var HOME=Color("7fd0ff")
var held_fill=Color("c92c1c")
var freed_fill=Color("1c7f6c")
const UNSEEN=Color("8b9aa2")
var sands=[]                 # Outlines of the sandy bays.
const SAND=Color("e6d3a3")
const BAR=76.              # Height of the top bar.
const MAX_ZOOM=6.
const ROWS=32.              # Height of a row in the symbol key.
const NEAR=.45             # From this zoom up, the southern sites are apart.
const TOUCH=27.            # Finger reach around a symbol.
const DASHES=30
const DASH_STEPS=5
const SOUTH=Vector2(-90.,-62.)
const LAND=Vector2(-150.,-3000.)   # Middle of all there is, from the cargo ship to the oil platform.
# Where names have room: the territories of the southern island, and the regions of the story.
const TITLES=[Vector2(2.,44.),Vector2(12.,-45.),Vector2(-160.,62.),Vector2(-232.,-150.)]
const REGIONS=[Vector2(1500.,-1480.),Vector2(-2900.,-3180.),Vector2(-650.,-4900.),Vector2(2850.,-4850.)]
# Straight flight at a normal pace. The coast is a short, slow hop. The frontier is a cruise.
const BURN=.0058            # Fuel used for each metre at a usual pace.
const THREATS=[["siege","heavy tanks"],["tank","tanks"],["sam","guided missiles"],["gunship","attack gunships"],
 ["bunker","bunkers"],["flak","flak guns"],["hangar","attack aircraft"],["boat","patrol boats"],["spotter","mortar spotters"],
 ["technical","gun trucks"],["tower","snipers"],["elite","special forces"],["rocketeer","rocket troops"],["scout","scout helicopters"],
 ["incendiary","firebomb troops"],["gunner","heavy gunners"]]
const COMPASS=["north","north-east","east","south-east","south","south-west","west","north-west"]
const SYMBOLS=[["held","Held by enemies. The number is its danger rank"],["boss","Has a boss"],
 ["freed","Freed. Repair, refuel and fast travel"],["unseen","Not found yet"],["home","Tidehawk Atoll, your base"],
 ["goal","Your next goal"],["camp","Field camp. Repair and refuel"],["cache","Supply cache"],["run","Heron Run time trial"],
 ["pin","Your waypoint"],["craft","You"],["storm","Coastal squall. Poor visibility"],
 ["convoy","Enemy convoy. Points the way it travels"],["patrol","Enemy boat patrol"],
 ["job","Small base with a job inside. Go in on foot"],["recorder","Flight recorder from a crash"],["drop","Smuggler crate, with guards"],
 ["dock","Mooring for the patrol boat"],["works","Power station. Destroy its transformers"],["board","Enemy poster. Shoot it down"],
 ["op","Mission. Tap it to read more, then press TRACK"],["chief","Commander. Beat them to free the region"],["post","Your checkpoint. Repair and fast travel"],
 ["hide","Hide a stolen vehicle here"],["past","Mission you finished"],["town","Town, with cars to take"],["village","Village"],
 ["stall","Food stall, farm, shrine or forest hut"],["sight","Landmark"]]
# Each filter keeps one kind of symbol. You, your waypoint and your next goal stay.
const LAYERS=["ALL","MISSIONS","THREATS","SAFE ZONES","COLLECT"]

var selection=0            # Chosen site rank, or -1 for any other spot.
var cursor:=Vector2.ZERO   # Chosen world point. The waypoint button uses it.
var focus:=Vector2.ZERO    # World point at the center of the screen.
var zoom=.1                # Pixels per metre.
var glide_focus:=Vector2.ZERO
var glide_zoom=.1
var gliding=false
var panel=""               # "", "places" or "symbols".
var page=0                # Of the places: sites, the four regions, towns.
var book=Gazetteer.new()
var layer=0               # Chosen filter.
var chase=-1              # The convoy the cursor follows, or -1.
var squeezed=false        # A trigger counts once per pull.
var touches={}
var press:=Vector2.ZERO
var dragged=false
var steering=false
var clock=0.
var rise=1.                # The card slides up as the selection changes.
var shown=null
var covering=false
var paper:=ColorRect.new()
var ink:=ShaderMaterial.new()
var lanes:=Control.new()
var paint:=ShaderMaterial.new()
var dash_shape:PackedVector2Array
var dash_index:PackedInt32Array
var dash_colors:PackedColorArray
var idle=0.
var drawn=[]
var bold:=FontVariation.new()
var spaced:=FontVariation.new()
var labels:Array[Rect2]=[]
var marks:Array[Rect2]=[]  # Symbols that names keep clear of where they can.

func setup(g):
 bold.base_font=ThemeDB.fallback_font
 bold.variation_embolden=.55
 spaced.base_font=ThemeDB.fallback_font
 spaced.variation_embolden=.7
 spaced.spacing_glyph=5
 ink.shader=preload("res://atlas.gdshader")
 var far:Image=g.full_world.surface.duplicate()
 far.convert(Image.FORMAT_RH)
 var near:Image=g.terrain_surface.duplicate()
 far.generate_mipmaps()
 near.generate_mipmaps()
 ink.set_shader_parameter("coarse",ImageTexture.create_from_image(far))
 ink.set_shader_parameter("detail",ImageTexture.create_from_image(near))
 var cell:float=FullWorld.CELL
 var start:Vector2=FullWorld.ORIGIN-Vector2.ONE*cell*.5
 ink.set_shader_parameter("coarse_rect",Vector4(start.x,start.y,FullWorld.SIZE.x*cell,FullWorld.SIZE.y*cell))
 start=(-Vector2(Zones.GRID_ORIGIN)-Vector2.ONE*.5)*Terrain.CELL
 ink.set_shader_parameter("detail_rect",Vector4(start.x,start.y,Zones.GRID_SIZE.x*Terrain.CELL,Zones.GRID_SIZE.y*Terrain.CELL))
 paper.material=ink
 paper.show_behind_parent=true
 paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
 paper.visible=false
 g.hud.add_child(paper)
 paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 paint.shader=preload("res://atlas_roads.gdshader")
 lanes.material=paint
 lanes.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var roads=road_mesh(g)
 lanes.draw.connect(func(): lanes.draw_mesh(roads,null))
 paper.add_child(lanes)
 # Four copies of these points make a dash with a soft edge on both sides.
 var count=DASHES*DASH_STEPS
 for i in count: dash_shape.append(Vector2.from_angle(TAU*(i/DASH_STEPS+.58*(i%DASH_STEPS)/(DASH_STEPS-1.))/DASHES))
 for band in 3:
  for i in count:
   var p=band*count+i
   if i%DASH_STEPS<DASH_STEPS-1: dash_index.append_array([p,p+count,p+1,p+count,p+count+1,p+1])

 book.setup(g)

# Called when the marker colors change.
func repaint():
 var usual=HELD==Color("ff5440")
 held_fill=Color("c92c1c") if usual else HELD.darkened(.14)
 freed_fill=Color("1c7f6c") if usual else FREED.darkened(.34)
 dash_colors.clear()
 for band in 4: for i in DASHES*DASH_STEPS: dash_colors.append(Color(HELD,.95 if band in [1,2] else 0.))
 for tone in [["held_tone",HELD,Vector3(.93,.20,.13)],["freed_tone",FREED,Vector3(.16,.86,.70)],["home_tone",HOME,Vector3(.30,.74,1.)]]:
  ink.set_shader_parameter(tone[0],tone[2] if usual else Vector3(tone[1].r,tone[1].g,tone[1].b))

# Roads as one mesh of ribbons. The shader sets their width at each zoom.
func road_mesh(g) -> ArrayMesh:
 var points=PackedVector2Array()
 var sides=PackedVector2Array()
 var marks=PackedColorArray()
 var index=PackedInt32Array()
 for local in 2:
  for k in range(0 if local==0 else g.full_world.routes.size(),g.full_world.routes.size() if local==0 else g.roads.courses.size()):
   # The finished road, at every third station, so side roads meet it on the map too.
   var route=[]
   var course:PackedVector2Array=g.roads.courses[k][0]
   for i in range(0,course.size(),3): route.append(course[i])
   if route[-1]!=course[-1]: route.append(course[-1])
   for i in route.size():
    var p:Vector2=route[i]
    var before:Vector2=(p-route[i-1]).normalized() if i>0 else Vector2.ZERO
    var after:Vector2=(route[i+1]-p).normalized() if i<route.size()-1 else Vector2.ZERO
    var way=(before+after).normalized()
    var side=way.orthogonal()/maxf(.6,way.dot(after if i==0 else before))
    if i>0:
     var n=points.size()
     index.append_array([n-2,n-1,n,n-1,n+1,n])
    points.append_array([p,p])
    sides.append_array([side,-side])
    marks.append_array([Color(0.,local,0.),Color(1.,local,0.)])
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_TEX_UV]=sides
 data[Mesh.ARRAY_COLOR]=marks
 data[Mesh.ARRAY_INDEX]=index
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return mesh

# ---- View ----

func open(g):
 g.state="WORLD MAP"
 panel=""
 touches.clear()
 gliding=false
 var pad:int=g.world_zones.service_pad_at(g.craft.position,g.stage)
 var op=g.operations.find(g.operations.tracked) if g.operations.tracked!="" else null
 if pad>=Zones.POST: op=g.operations.ops[pad-Zones.POST]
 if op!=null and (pad<0 or pad>=Zones.POST):
  selection=-1
  chase=-1
  cursor=g.operations.mark(g,op)
 else: select(g,pad%Zones.CAMP if pad>=0 else next_goal(g))
 var here=flat(g.player.position)
 zoom=1.9 if FullWorld.contains_detail(here) else .16
 focus=framed(g,here)
 bound(g)

func close(g):
 touches.clear()
 g.state=""

# Runs every frame. The covered 3D view is not worth drawing.
func refresh(g,dt:float):
 var up:bool=g.state=="WORLD MAP"
 if up!=covering:
  covering=up
  paper.visible=up
  g.get_viewport().disable_3d=up
 if not up: return
 clock+=dt
 rise=minf(1.,rise+dt*6.)
 if chase>=0:
  var raid=g.hostiles.raids.raids[chase]
  if g.hostiles.raids.on_map(g,raid): cursor=flat(raid.point)
  else: chase=-1
 if gliding:
  # Ease the target toward the middle in pixels, so zoom and pan land together.
  var t=1.-exp(-dt*7.5)
  var off=(glide_focus-focus)*zoom*(1.-t)
  zoom*=pow(glide_zoom/zoom,t)
  focus=glide_focus-off/zoom
  if absf(log(glide_zoom/zoom))<.004 and off.length()<.6: settle()
 steer(g,dt)
 var states=PackedVector4Array()
 for rank in Zones.POSITIONS.size():
  var p:Vector3=Zones.POSITIONS[rank]
  states.append(Vector4(p.x,p.z,["unseen","held","freed","home"].find(status(g,rank)),Zones.TERRITORY_BY_RANK[rank]))
 ink.set_shader_parameter("sites",states)
 for sheet in [ink,paint]:
  sheet.set_shader_parameter("focus",focus)
  sheet.set_shader_parameter("zoom",zoom)
  sheet.set_shader_parameter("extent",g.hud.size)
 ink.set_shader_parameter("chosen",selection if selection>=11 or zoom>=NEAR else -1)
 ink.set_shader_parameter("beat",clock)

# Symbols redraw at once when anything moves, and 20 times a second otherwise.
func due(g,dt:float) -> bool:
 idle+=dt
 var now=[focus,zoom,selection,cursor,panel,layer,g.pad,g.world_zones.waypoint,g.hud.size]
 if now==drawn and rise>=1. and idle<.05: return false
 drawn=now
 idle=0.
 return true

func settle():
 if not gliding: return
 focus=glide_focus
 zoom=glide_zoom
 gliding=false

func screen(g,p:Vector2) -> Vector2: return g.hud.size*.5+(p-focus)*zoom

func world(g,at:Vector2) -> Vector2: return focus+(at-g.hud.size*.5)/zoom

func marker(g,rank:int) -> Vector2: return screen(g,site_point(rank))

func site_point(rank:int) -> Vector2: return Vector2(Zones.POSITIONS[rank].x,Zones.POSITIONS[rank].z)

func flat(p:Vector3) -> Vector2: return Vector2(p.x,p.z)

# The closest view that still fits all land between the bar and the card.
func whole(g) -> float: return minf(g.hud.size.x/Zones.FOOTPRINT.size.x,(g.hud.size.y-BAR-card_space()-20.)/7250.)

# Center a point in the space between the bar and the card.
func framed(g,p:Vector2,scale=0.) -> Vector2:
 return p+Vector2(0.,(card_space()-BAR)*.5/(scale if scale>0. else zoom))

func card_space() -> float: return 196.

func limit(g,p:Vector2,scale:float) -> Vector2:
 if scale<=whole(g)*1.02: return framed(g,LAND,scale)
 # A strip of the forbidden sea stays in view at the edges.
 var half=(g.hud.size*.5-Vector2.ONE*52.)/scale
 var low=Zones.FOOTPRINT.position+half-Vector2(0.,BAR/scale)
 var high=Zones.FOOTPRINT.end-half+Vector2(0.,card_space()/scale)
 for axis in 2: p[axis]=clampf(p[axis],low[axis],high[axis]) if low[axis]<high[axis] else (low[axis]+high[axis])*.5
 return p

func bound(g):
 zoom=clampf(zoom,whole(g),MAX_ZOOM)
 focus=limit(g,focus,zoom)

func glide(g,p:Vector2,scale:float):
 glide_zoom=clampf(scale,whole(g),MAX_ZOOM)
 glide_focus=limit(g,framed(g,p,glide_zoom),glide_zoom)
 gliding=true
 if g.preferences.calm(): settle()

func magnify(g,factor:float,anchor:Vector2):
 gliding=false
 var fixed=world(g,anchor)
 zoom=clampf(zoom*factor,whole(g),MAX_ZOOM)
 focus+=fixed-world(g,anchor)
 bound(g)

func step_zoom(g,direction:int):
 settle()
 var scale=clampf(zoom*pow(1.7,direction),whole(g),MAX_ZOOM)
 var at=screen(g,cursor)
 if not Rect2(Vector2.ZERO,g.hud.size).grow(-20.).has_point(at): at=g.hud.size*.5
 glide_focus=limit(g,world(g,at)-(at-g.hud.size*.5)/scale,scale)
 glide_zoom=scale
 gliding=true

func find_craft(g):
 var here=flat(g.player.position)
 glide(g,here,maxf(zoom,1.9) if FullWorld.contains_detail(here) else clampf(zoom,.16,1.2))

# Bring a selected point out from under the bar, the card or the screen edge.
func reveal(g,p:Vector2):
 var at=screen(g,p)
 var safe=at.clamp(Vector2(70.,BAR+44.),g.hud.size-Vector2(110.,card_space()+34.))
 if safe==at: return
 glide_zoom=zoom
 glide_focus=limit(g,focus+(at-safe)/zoom,zoom)
 gliding=true

# ---- Selection ----

func select(g,rank:int):
 selection=rank
 chase=-1
 cursor=site_point(rank)
 if rank==Zones.CITADEL and g.citadel_available(): cursor=flat(g.citadel_target())

func visit(g,rank:int):
 select(g,rank)
 var scale=zoom
 if rank<Zones.FIRST_HIGHLAND: scale=maxf(zoom,1.9)
 elif zoom<.13 or zoom>1.2: scale=.21
 glide(g,site_point(rank),scale)

func visit_spot(g,p:Vector2,scale:float):
 selection=-1
 chase=-1
 cursor=p
 glide(g,p,maxf(zoom,scale))

func step(g,delta:int): visit(g,posmod(maxi(selection,0)+delta,Zones.POSITIONS.size()))

# Everything with its own symbol at the current zoom, for touch and the stick.
func symbols(g) -> Array: return every_symbol(g).filter(func(item): return kept(g,item))

func kept(g,item:Dictionary) -> bool:
 if layer==0 or item.kind in ["pin","south"]: return true
 var state=status(g,item.rank) if item.kind=="site" else ""
 if item.kind=="site" and item.rank==next_goal(g) and has_goal(g): return true
 match layer:
  1: return item.kind in ["run","roof","job","works","board","hide","past"] or state in ["held","unseen"] or item.kind=="op" and not item.own
  2: return state=="held" or item.kind in ["convoy","drop","job","works"] or item.kind=="op" and not item.own
  3: return state in ["home","freed"] or item.kind in ["camp","dock"] or item.kind=="op" and item.own
 return item.kind in ["cache","recorder","drop"]

func every_symbol(g) -> Array:
 var found=book.listed(g,zoom)
 if zoom<NEAR: found.append({"kind":"south","p":SOUTH})
 for rank in Zones.POSITIONS.size():
  if rank>=Zones.FIRST_HIGHLAND or zoom>=NEAR: found.append({"kind":"site","rank":rank,"p":site_point(rank)})
 if g.sortie_complete and zoom>=.30:
  for rank in g.world_zones.camps:
   if status(g,rank)!="unseen": found.append({"kind":"camp","rank":rank,"p":flat(g.world_zones.camps[rank])})
 if zoom>=1.1:
  for i in Zones.CACHE_IDS.size():
   if g.world_zones.found_caches.has(Zones.CACHE_IDS[i]): found.append({"kind":"cache","rank":i,"p":Zones.CACHE_POINTS[i]})
 if zoom>=NEAR: found.append({"kind":"run","p":g.trial.start()})
 # Moorings, once there is room between each one and its pad.
 var boat=g.rover.sea
 if g.sortie_complete:
  for id in boat.DOCKS:
   var at=flat(boat.dock(id))
   if g.world_zones.pad_unlocked(id,g.stage) and at.distance_to(site_point(id))*zoom>34.: found.append({"kind":"dock","rank":id,"p":at})
 if zoom>=1.4 and (status(g,Zones.CITADEL)!="unseen" or g.citadel_available()):
  for i in g.citadel.rooftops.size(): found.append({"kind":"roof","rank":i,"p":flat(g.citadel.rooftops[i])})
 for f in g.salvage.open(g):
  var p=flat(f.point)
  if zoom>=(1.1 if near_south(p) else .0 if layer>0 else .13): found.append({"kind":"drop" if f.drop>=0 else "recorder","find":f,"p":p})
 for y in g.missions.listed(g):
  var p=flat(y.center)
  if zoom>=(1.1 if near_south(p) else .0): found.append({"kind":"job","job":y,"p":p})
 for item in g.sway.listed(g):
  if zoom>=(1.1 if near_south(item.p) else .0 if item.job.has("feeds") or layer>0 else .13): found.append({"kind":"works" if item.job.has("feeds") else "board","item":item,"p":item.p})
 for op in g.operations.listed(g): found.append({"kind":"op","op":op,"own":g.operations.done(g,op),"p":g.operations.mark(g,op)})
 var raids=g.hostiles.raids
 for i in raids.raids.size():
  if not raids.on_map(g,raids.raids[i]): continue
  var p=flat(raids.raids[i].point)
  if zoom>=NEAR or not near_south(p): found.append({"kind":"convoy","rank":i,"p":p})
 if g.world_zones.waypoint!=null: found.append({"kind":"pin","p":g.world_zones.waypoint})
 return found

# Inside the corner that one symbol stands for when zoomed out.
func near_south(p:Vector2) -> bool: return p.distance_to(SOUTH)<330.

func nearest(g,at:Vector2) -> Dictionary:
 var best={}
 var span=TOUCH
 for item in symbols(g):
  # Small places give way to everything there is to do.
  var d=screen(g,item.p).distance_to(at)-(13. if item.kind=="south" else 0.)+(9. if item.kind in Gazetteer.MINOR else 0.)
  if d<span:
   span=d
   best=item
 return best

func choose(g,item:Dictionary):
 match item.kind:
  "site": select(g,item.rank)
  "south":
   visit(g,next_goal(g) if next_goal(g)<Zones.FIRST_HIGHLAND else 0)
   glide(g,SOUTH,2.)
   return
  _:
   selection=-1
   cursor=item.p
   chase=item.rank if item.kind=="convoy" else -1
 reveal(g,cursor)

func tap(g,at:Vector2):
 var item=nearest(g,at)
 if not item.is_empty():
  choose(g,item)
  return
 selection=-1
 chase=-1
 var area=Zones.FOOTPRINT
 cursor=world(g,at).clamp(area.position,area.end)

func steer(g,dt:float):
 if g.pad<0 or panel!="": return
 var axis=Vector2(Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_Y))
 if axis.length()<.20:
  if steering:
   # Letting go near a symbol selects it.
   steering=false
   var item=nearest(g,screen(g,cursor))
   if not item.is_empty() and item.kind!="south": choose(g,item)
  return
 settle()
 steering=true
 selection=-1
 chase=-1
 cursor=(cursor+axis.limit_length()*dt*430./zoom).clamp(Zones.FOOTPRINT.position,Zones.FOOTPRINT.end)
 var at=screen(g,cursor)
 focus+=(at-at.clamp(Vector2(70.,BAR+44.),g.hud.size-Vector2(110.,card_space()+34.)))/zoom
 bound(g)

# ---- World state ----

# The same states colour the zones, symbols, list and card.
func status(g,rank:int) -> String:
 var z=g.world_zones
 if rank==0: return "home"
 if z.pad_unlocked(rank,g.stage): return "freed"
 return "held" if z.discovered[rank] or rank<=g.stage+1 and rank<=Zones.STARTER_COUNT or rank==g.goal_rank() else "unseen"

func freed(g) -> int:
 var count=0
 for rank in range(1,Zones.POSITIONS.size()):
  if status(g,rank)=="freed": count+=1
 return count

# The target on the flight display comes first, then the weakest site still held.
func next_goal(g) -> int:
 var target:int=g.goal_rank()
 if target>0 or not g.sortie_complete or g.survey_handover_ready(): return target
 for rank in range(1,Zones.POSITIONS.size()):
  if status(g,rank)!="freed": return rank
 return 0

# False once every site is free and the survey is delivered.
func has_goal(g) -> bool: return next_goal(g)>0 or not g.sortie_complete or g.survey_handover_ready()

func warp(p:Vector2,south:bool) -> Vector2:
 if south:
  return p+Vector2(4.2*sin(p.y*.083+1.3)+1.8*sin(p.y*.21+p.x*.07),4.2*sin(p.x*.079+.7)+1.8*sin(p.x*.19-p.y*.08))
 return p+Vector2(170.*sin(p.y*.0021+1.3)+75.*sin(p.y*.0053+p.x*.0017),170.*sin(p.x*.0019+.7)+75.*sin(p.x*.0047-p.y*.0023))

# The site whose zone holds a point.
func zone_of(p:Vector2) -> int:
 var south=FullWorld.contains_detail(p)
 var q=warp(p,south)
 var best=0
 var span=INF
 var east=p.x>-34.5
 for rank in Zones.POSITIONS.size():
  if south!=(rank<Zones.FIRST_HIGHLAND) or south and east!=(rank<=Zones.STARTER_COUNT): continue
  var d=q.distance_squared_to(site_point(rank))
  if d<span:
   span=d
   best=rank
 return best

func fuel_to(from:Vector2,to:Vector2) -> float: return from.distance_to(to)*BURN

func comma(value:int) -> String:
 var s=str(value)
 return s if value<1000 else s.left(-3)+","+s.right(3)

# ---- Card ----

func route(g,p:Vector2) -> Array:
 var here=flat(g.player.position)
 var d=here.distance_to(p)
 if d<9.: return ["You are here.",FREED]
 var way=COMPASS[posmod(roundi((p-here).angle()/(TAU/8.))+2,8)]
 var need=ceili(fuel_to(here,p))
 var line="%s %s   /   uses about %d%% fuel"%[g.distance_text(d),way,need]
 if need+4>g.fuel: return [line+", and you have %d%%. Refuel first."%floori(g.fuel),HELD]
 return [line,g.GOLD if need*2+4>g.fuel else FREED]

func enemies(rank:int) -> String:
 var kinds={}
 for post in Strongholds.ZONES[rank].posts: kinds[post[0]]=true
 var names=PackedStringArray()
 for threat in THREATS:
  if kinds.has(threat[0]) and names.size()<5: names.append(threat[1])
 return ", ".join(names)

func boss(g,rank:int) -> String:
 if not Strongholds.ZONES.has(rank) or not Strongholds.ZONES[rank].has("boss"): return ""
 for post in Strongholds.ZONES[rank].posts:
  var spec:Dictionary=g.hostiles.KINDS[post[0]]
  if spec.has("boss"): return spec.boss.capitalize()
 return ""

# What the card says: title, state and up to four rows of [text, colour].
func facts(g) -> Dictionary:
 var z=g.world_zones
 var rows=[route(g,cursor)]
 if selection>=0: return site_facts(g,selection,rows)
 if chase>=0: return raid_facts(g,chase,rows)
 for y in g.missions.listed(g): if cursor.is_equal_approx(flat(y.center)): return job_facts(g,y,rows)
 for item in g.sway.listed(g): if cursor.is_equal_approx(item.p): return g.sway.facts(g,item,rows)
 var op=g.operations.chosen(g,cursor)
 if op!=null: return g.operations.facts(g,op,rows)
 var find=g.salvage.chosen(g)
 if find!=null: return find_facts(g,find,rows)
 var spot=book.chosen(g,cursor)
 if spot!=null: return book.facts(g,spot,rows)
 var cache:int=g.hangar.selected_cache(g)
 if cache>=0:
  var got=z.collected_caches.has(Zones.CACHE_IDS[cache])
  rows.append(["Already collected. Install upgrades at Tidehawk Atoll." if got else "Holds 350 CR and 1 blueprint.",g.GOLD])
  if not got: rows.append(["Hover below 8 m over the amber crate to recover it.",Color.WHITE])
  return {"title":Zones.CACHE_NAMES[cache],"chip":"SUPPLY CACHE","tone":g.GOLD,"rows":rows}
 if g.trial.selected(g):
  rows.append(["Unlocks the High Ground upgrade." if z.run_best_ms==0 else "High Ground unlocked. Best time %.2f s."%(z.run_best_ms*.001),g.GOLD])
  rows.append(["Fly west through the cyan gate, then follow the river: 8 gates in 18 seconds.",Color.WHITE])
  return {"title":"Heron Run","chip":"TIME TRIAL","tone":g.BLUE,"rows":rows}
 for rank in z.camps:
  if cursor.is_equal_approx(flat(z.camps[rank])):
   rows.append(["Hover over the pad to repair, refuel and rearm.",Color.WHITE])
   return {"title":"Camp at "+Zones.NAMES[rank],"chip":"FIELD CAMP","tone":FREED,"rows":rows}
 for id in g.rover.sea.DOCKS:
  if not cursor.is_equal_approx(flat(g.rover.sea.dock(id))) or not z.pad_unlocked(id,g.stage): continue
  rows.append(["The patrol boat and the jet ski start here. Press VEHICLES at the pad.",g.GOLD])
  rows.append(["Stop beside the teal light for repairs, more mines or another vehicle.",Color.WHITE])
  return {"title":Zones.NAMES[id]+" mooring","chip":"BOAT MOORING","tone":FREED,"rows":rows}
 for i in g.citadel.rooftops.size():
  if cursor.is_equal_approx(flat(g.citadel.rooftops[i])):
   rows.append(["Roof scanned." if i<z.citadel_stops else "Hover over this roof to scan it.",Color.WHITE])
   return {"title":Citadel.ROOF_NAMES[i],"chip":"SURVEY ROOF","tone":g.BLUE if i<z.citadel_stops else g.GOLD,"rows":rows}
 var pinned:bool=z.waypoint!=null and cursor.is_equal_approx(z.waypoint)
 var rank=zone_of(cursor)
 var dry:bool=g.height(cursor.x,cursor.y)>0.
 rows.append([Zones.NAMES[rank]+" zone" if dry else "Open water",SOFT])
 return {"title":"Your waypoint" if pinned else "Open spot","chip":"WAYPOINT" if pinned else "","tone":g.PIN,"rows":rows}

func raid_facts(g,index:int,rows:Array) -> Dictionary:
 var raid=g.hostiles.raids.raids[index]
 var job=raid.job
 var boats:bool=raid.loop
 var paid:bool=g.world_zones.jobs.has(job.id)
 var counts={}
 for kind in job.units: counts[kind]=counts.get(kind,0)+1
 var parts=PackedStringArray()
 for pair in [["truck","supply truck"],["tanker","fuel tanker"],["boat","patrol boat"],["technical","gun truck"],["tank","tank"],["scout","scout helicopter"]]:
  if counts.has(pair[0]): parts.append("%d %s%s"%[counts[pair[0]],pair[1],"" if counts[pair[0]]==1 else "s"])
 var work="Sink every boat" if boats else "Destroy every supply truck and tanker"
 rows.append([work+(" for %d CR."%Zones.Sidework.CONVOY_PAY if not paid else ". Already paid. Free %s to stop it for good."%Zones.NAMES[job.home]),g.GOLD])
 rows.append([", ".join(parts)+(". Circles "+job.ends if boats else "")+".",Color.WHITE])
 rows.append([("" if boats else "Travels between %s. "%job.ends)+"Carries fuel, rockets and a clue to a find.",SOFT])
 return {"title":job.name,"chip":"BOAT PATROL" if boats else "ENEMY CONVOY","tone":HELD,"rows":rows}

func job_facts(g,y,rows:Array) -> Dictionary:
 rows.append(["%s for %d CR, and %d CR more if nobody sees you."%[g.missions.WORK[y.job.work],Zones.Sidework.BASE_PAY,Zones.Sidework.HIDDEN_PAY],g.GOLD])
 rows.append(["Land or park out of sight and walk in. One fence panel is torn open.",Color.WHITE])
 rows.append([{"power":"%s then gets no reinforcements, and its missiles track poorly."%Zones.NAMES[y.job.get("feeds",0)],"plans":"The plans mark two finds on your map.",
  "prisoners":"They follow you out. Bring a vehicle or call the helicopter close by."}[y.job.work],SOFT])
 return {"title":y.job.name,"chip":"JOB INSIDE   /   DANGER %d"%y.job.level,"tone":g.missions.TEAL,"rows":rows}

func find_facts(g,find,rows:Array) -> Dictionary:
 if find.drop>=0:
  rows.append(["Hover below 9 m over the crate for %d CR, full fuel and full rockets."%Zones.Sidework.DROP_PAY,g.GOLD])
  rows.append(["Armed boats circle it." if g.hostiles.raids.drops[find.drop].job.has("sea") else "A roadblock guards it. You do not have to destroy the guards.",Color.WHITE])
  return {"title":find.name,"chip":"SMUGGLER CRATE","tone":g.salvage.ORANGE,"rows":rows}
 rows.append(["Hover below 9 m over the orange box for %d CR."%Zones.Sidework.RECORDER_PAY,g.GOLD])
 rows.append(["%d of %d flight recorders found."%[g.world_zones.logs(),Zones.Sidework.RECORDERS.size()],SOFT])
 return {"title":find.name,"chip":"FLIGHT RECORDER","tone":g.salvage.ORANGE,"rows":rows}

func site_facts(g,rank:int,rows:Array) -> Dictionary:
 var z=g.world_zones
 var state=status(g,rank)
 var chip={"home":"YOUR BASE","freed":"FREED","held":"HELD BY ENEMIES","unseen":"NOT FOUND YET"}[state]
 var tone={"home":HOME,"freed":FREED,"held":HELD,"unseen":UNSEEN}[state]
 if state=="held" and Strongholds.ZONES.has(rank) and g.sortie_complete:
  chip="HELD   %d OF %d TARGETS LEFT"%[g.hostiles.remaining(rank,g),g.hostiles.total(rank)]
 if state in ["held","unseen"]:
  if Strongholds.ZONES.has(rank):
   var pay="Free it for %s CR"%comma(Strongholds.ZONES[rank].reward)
   var chief=boss(g,rank)
   if chief!="": pay+=" and 1 blueprint"+("   /   Boss: "+chief if state=="held" else "")
   rows.append([pay,g.GOLD])
   rows.append(["Expect "+enemies(rank)+"." if state=="held" else "Enemy forces unknown. Fly there to scout them.",Color.WHITE])
   if state=="held": rows.append(["Best rounds: "+Zones.Armory.ITEMS[Zones.Armory.best_rounds(Strongholds.ZONES[rank].posts,g.hostiles.KINDS)].name+".   Rockets lock on above %d m."%g.hostiles.Skywatch.HIGH,g.BLUE])
  else:
   var guns=0
   for id in Zones.EMPLACEMENTS[rank-1]: if not z.destroyed.has(id): guns+=1
   rows.append(["Rescue the crew for 1,500 CR",g.GOLD])
   rows.append(["Guarded by %d anti-air gun%s."%[guns,"" if guns==1 else "s"] if guns>0 else "The guns are down. Winch the crew aboard.",Color.WHITE])
 if state=="held" and g.missions.dark(g,rank): rows.append(["Its power is cut. No reinforcements come, and its missiles track poorly.",FREED])
 rows.append([task(g,rank),SOFT])
 if state=="freed" and z.collected_black_boxes.has(Zones.Sidework.recorder(Zones.NAMES[rank])): rows.append(["Last log:  "+Zones.Sidework.RECORDERS[rank].log,Color("ffd2a6")])
 return {"title":Zones.NAMES[rank],"chip":chip,"tone":tone,"rows":rows}

# The next step at a site: its contract first, then why travel is closed.
func task(g,rank:int) -> String:
 var z=g.world_zones
 if rank>=Zones.FIRST_SURVEY and not g.sortie_complete: return "Rescue the three crews on Kestrel Sound first."
 if rank==0 and g.survey_handover_ready(): return "Hover over the base to hand in your mainland survey."
 if rank==Zones.DUSTBOWL and not z.collected_black_boxes.has(Zones.DUSTBOWL_RECORDER):
  return "Hover over the wreck west of the runway to recover the flight recorder."
 if rank==Zones.MISTFALL and g.mistfall_available():
  return "Return the crew to the relay pad." if g.mistfall_carrying else "Winch the ranger crew from the river platform, then return to the relay pad."
 if rank==Zones.IRONCLAD and g.supply_available():
  return "Settle the load above the pass pad." if g.supply.carrying else "Sling the crate from the staging platform to the pass station."
 if rank==Zones.CLOUDSPIRE and g.cloudspire_available():
  if z.cloudspire_links<Zones.CLOUDSPIRE_RELAY_COUNT: return "Fly through the relay gates in order. %d of %d linked."%[z.cloudspire_links,Zones.CLOUDSPIRE_RELAY_COUNT]
  return "Hover over the summit pad to activate the network."
 if rank==Zones.PORT_SOVEREIGN and g.port_available(): return "Stay close above the harbor launch. %d of %d channel legs surveyed."%[z.port_legs,Zones.PORT_LEG_COUNT]
 if rank==Zones.CITADEL and g.citadel_available():
  if z.citadel_stops<Zones.CITADEL_ROOF_COUNT: return "Hover over %s to scan its roof. %d of %d scanned."%[Citadel.ROOF_NAMES[z.citadel_stops],z.citadel_stops,Zones.CITADEL_ROOF_COUNT]
  return "Return to the civic pad to submit the survey."
 if rank==g.survey_rank(): return "Hover over the beacon to log your survey."
 var blocked:String=g.travel_blocker(rank)
 return "Travel is available." if blocked.is_empty() else blocked

func card_rect(g,info={}) -> Rect2:
 var tall=maxf(148.,70.+(info if info else facts(g)).rows.size()*26.)
 var wide=minf(1000.,g.hud.size.x-48.)
 return Rect2((g.hud.size.x-wide)*.5,g.hud.size.y-16.-tall,wide,tall)

func travel_rect(g,info={}) -> Rect2:
 var card=card_rect(g,info)
 return Rect2(card.end.x-228.,card.position.y+14.,212.,56.)

func pin_rect(g,info={}) -> Rect2:
 var card=card_rect(g,info)
 return Rect2(card.end.x-228.,card.position.y+78.,212.,56.)

# ---- Buttons and panels ----

func places_button(_g) -> Rect2: return Rect2(24.,12.,164.,52.)

func close_button(g) -> Rect2: return Rect2(g.hud.size.x-154.,12.,130.,52.)

func symbols_button(g) -> Rect2: return Rect2(g.hud.size.x-326.,12.,162.,52.)

func goal_button(g) -> Rect2: return Rect2(g.hud.size.x-522.,12.,186.,52.)

# With the whole island in view: how far each region is, beside the map.
func region_rect(i:int) -> Rect2: return Rect2(24.,BAR+68.+i*50.,236.,44.)

# Only where the screen is wide enough to leave room beside the island.
func overview(g) -> bool: return panel=="" and g.sortie_complete and zoom<whole(g)*1.3 and region_rect(0).end.x<screen(g,Zones.FOOTPRINT.position).x+30.

func layer_rect(i:int) -> Rect2:
 var x=24.
 for n in i: x+=width(LAYERS[n],15,bold)+38.
 return Rect2(x,BAR+10.,width(LAYERS[i],15,bold)+30.,44.)

func turn_layer(way:int): layer=posmod(layer+way,LAYERS.size())

func side_button(g,index:int) -> Rect2: return Rect2(g.hud.size.x-84.,BAR+18.+index*70.,60.,60.)

func drawer() -> Rect2: return Rect2(24.,BAR+8.,692.,604.)

# Two columns, read from top to bottom.
func symbols_panel(g) -> Rect2: return Rect2(g.hud.size.x-24.-980.,BAR+8.,980.,24.+ceilf(SYMBOLS.size()*.5)*ROWS)

# Two columns of eight sites, then two activities.
func places() -> Array:
 var rows=[]
 for column in 2:
  var x=drawer().position.x+18.+column*334.
  var y=drawer().position.y+12.
  for territory in ([0,1,2] if column==0 else [3,4,5]):
   rows.append({"head":Zones.TERRITORIES[territory].to_upper(),"at":Vector2(x,y+20.)})
   y+=28.
   for rank in Zones.POSITIONS.size():
    if Zones.TERRITORY_BY_RANK[rank]!=territory: continue
    rows.append({"rank":rank,"rect":Rect2(x,y,322.,48.)})
    y+=52.
  rows.append({"head":["TIME TRIAL","SUPPLIES AND FINDS"][column],"at":Vector2(x,y+20.)})
  rows.append({"extra":["run","cache"][column],"rect":Rect2(x,y+28.,322.,48.)})
 return rows

# ---- Input ----

func handle(g,event:InputEvent,down:bool,shut:bool):
 var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
 var button=event.button_index if event is InputEventJoypadButton and event.pressed else -1
 var at:Vector2=event.position if event is InputEventScreenTouch or event is InputEventScreenDrag else Vector2.INF
 if panel!="" and (key==KEY_ESCAPE or button==JOY_BUTTON_B):
  panel=""
  return
 if shut or (down and close_button(g).has_point(at)):
  close(g)
  return
 if key==KEY_P or (down and places_button(g).has_point(at)):
  panel="" if panel=="places" else "places"
  return
 if key==KEY_K or button==JOY_BUTTON_START or (down and symbols_button(g).has_point(at)):
  panel="" if panel=="symbols" else "symbols"
  return
 if key==KEY_TAB or button==JOY_BUTTON_Y or (down and goal_button(g).has_point(at)):
  panel=""
  visit(g,next_goal(g))
  return
 if panel=="places" and (key in [KEY_Q,KEY_E] or button in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]):
  page=posmod(page+(-1 if key==KEY_Q or button==JOY_BUTTON_LEFT_SHOULDER else 1),Gazetteer.PAGES.size())
  return
 if panel!="":
  if down: tap_panel(g,at)
  if event is InputEventScreenTouch or event is InputEventScreenDrag: return
 if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
  if event.axis_value>.6 and not squeezed: turn_layer(1 if event.axis==JOY_AXIS_TRIGGER_RIGHT else -1)
  squeezed=event.axis_value>.35
  return
 if key==KEY_F:
  turn_layer(-1 if event.shift_pressed else 1)
  return
 if down:
  for i in LAYERS.size():
   if layer_rect(i).grow(3.).has_point(at):
    layer=i
    return
 if down and overview(g):
  for i in REGIONS.size():
   if region_rect(i).grow(3.).has_point(at):
    glide(g,REGIONS[i],.27)
    return
 if key==KEY_T:
  g.trial.focus(g)
  return
 if key==KEY_L or button==JOY_BUTTON_LEFT_STICK:
  g.hangar.cycle(g)
  return
 if key==KEY_EQUAL or button==JOY_BUTTON_RIGHT_SHOULDER or (down and side_button(g,0).has_point(at)):
  step_zoom(g,1)
  return
 if key==KEY_MINUS or button==JOY_BUTTON_LEFT_SHOULDER or (down and side_button(g,1).has_point(at)):
  step_zoom(g,-1)
  return
 if key==KEY_HOME or button==JOY_BUTTON_RIGHT_STICK or (down and side_button(g,2).has_point(at)):
  find_craft(g)
  return
 if key==KEY_W or button==JOY_BUTTON_X or (down and pin_rect(g).has_point(at)):
  pin(g)
  return
 if key==KEY_BACKSPACE or button==JOY_BUTTON_B:
  unpin(g)
  return
 if key==KEY_ENTER or button==JOY_BUTTON_A or (down and travel_rect(g).has_point(at)):
  var op=g.operations.chosen(g,cursor) if selection<0 else null
  if op!=null and not g.operations.done(g,op): g.operations.track(g,"" if g.operations.tracked==op.o.id else op.o.id)
  elif g.travel_to(selection if op==null else Zones.POST+op.index) and button==JOY_BUTTON_A: g.suppress_map_confirm=true
  return
 if key in [KEY_LEFT,KEY_UP] or button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]: step(g,-1)
 elif key in [KEY_RIGHT,KEY_DOWN] or button in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]: step(g,1)
 elif event is InputEventScreenTouch:
  if down:
   if at.y<BAR or card_rect(g).has_point(at): return
   if touches.is_empty():
    press=at
    dragged=false
   touches[event.index]=at
   if touches.size()>1: dragged=true
  elif touches.has(event.index):
   touches.erase(event.index)
   if touches.is_empty() and not dragged and not event.canceled: tap(g,at)
 elif event is InputEventScreenDrag and touches.has(event.index): drag(g,event)

# One finger pans. Two fingers pan and zoom about the point between them.
func drag(g,event:InputEventScreenDrag):
 var others=touches.keys().filter(func(id): return id!=event.index)
 var before:Vector2=touches[event.index]
 if not dragged:
  if event.position.distance_to(press)<10.: return
  dragged=true
 touches[event.index]=event.position
 gliding=false
 if others.is_empty():
  focus-=(event.position-before)/zoom
  bound(g)
  return
 var anchor:Vector2=touches[others[0]]
 var was=maxf(24.,anchor.distance_to(before))
 var now=maxf(24.,anchor.distance_to(event.position))
 focus-=(event.position-before)*.5/zoom
 magnify(g,now/was,(anchor+event.position)*.5)

func tap_panel(g,at:Vector2):
 if panel=="symbols" and symbols_panel(g).has_point(at): return
 if panel=="places":
  for i in Gazetteer.PAGES.size():
   if book.page_rect(g,i).has_point(at):
    page=i
    return
 if panel=="places" and drawer().has_point(at):
  if page>0:
   if book.tap(g,page,at): panel=""
   return
  for row in places():
   if not row.has("rect") or not row.rect.has_point(at): continue
   if row.has("rank"): visit(g,row.rank)
   elif row.extra=="run": g.trial.focus(g)
   elif g.hangar.marked(g).is_empty(): return
   else: g.hangar.cycle(g)
   panel=""
   return
  return
 panel=""

func pin(g):
 var z=g.world_zones
 var raids=g.hostiles.raids
 raids.followed=-1
 if z.waypoint!=null and cursor.is_equal_approx(z.waypoint):
  unpin(g)
  return
 if not Zones.waypoint_in_world(cursor): return
 z.waypoint=cursor
 raids.followed=chase
 g.save_checkpoint()

func unpin(g):
 g.hostiles.raids.followed=-1
 if g.world_zones.waypoint==null: return
 g.world_zones.waypoint=null
 g.save_checkpoint()

# ---- Drawing ----

func write(g,p:Vector2,text:String,size:int,color=Color.WHITE,center=false,font:Font=null,outline=0):
 if font==null: font=ThemeDB.fallback_font
 if center: p.x-=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
 if outline>0: g.hud.draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,Color(.01,.03,.045,.82))
 g.hud.draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func width(text:String,size:int,font:Font=null) -> float:
 return (font if font else ThemeDB.fallback_font).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func plate(g,box:Rect2,fill:Color,edge:Color):
 g.hud.draw_rect(box,fill)
 g.hud.draw_rect(box,edge,false,1.6)

func button(g,box:Rect2,text:String,hint:String,fill:Color,color:Color,size=18):
 plate(g,box,fill,Color(color,.5))
 var at=box.get_center()+Vector2(0.,size*.36)
 if g.pad>=0 and hint!="":
  # Controller names follow the label in small type.
  var span=width(hint,13,bold)+9.
  write(g,at+Vector2((width(text,size,bold)-span)*.5+9.,-1.),hint,13,Color(color,.72),false,bold)
  at.x-=span*.5
 write(g,at,text,size,color,true,bold)

func polygon(center:Vector2,radius:float,sides:int,turn:float) -> PackedVector2Array:
 var points=PackedVector2Array()
 for i in sides: points.append(center+Vector2.from_angle(TAU*i/sides+turn)*radius)
 return points

func diamond(g,p:Vector2,r:float,color:Color):
 g.hud.draw_colored_polygon(polygon(p,r+3.,4,0.),Color(.02,.04,.05,.9))
 g.hud.draw_colored_polygon(polygon(p,r,4,0.),color)

func crown(g,p:Vector2,color:Color):
 g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-11,5),p+Vector2(-12,-7),p+Vector2(-5,-1),p+Vector2(0,-10),p+Vector2(5,-1),p+Vector2(12,-7),p+Vector2(11,5)]),Color(.02,.04,.05))
 g.hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,3),p+Vector2(-9,-4),p+Vector2(-4,1),p+Vector2(0,-6),p+Vector2(4,1),p+Vector2(9,-4),p+Vector2(8,3)]),color)

# Shape carries the meaning as well as colour, for players who confuse red and green.
func symbol(g,kind:String,p:Vector2,text="",r=17.):
 var dark=Color(.02,.045,.06)
 match kind:
  "held","boss":
   g.hud.draw_colored_polygon(polygon(p,r+4.,6,PI/6.),dark)
   g.hud.draw_colored_polygon(polygon(p,r+1.,6,PI/6.),Color("ffd9d0"))
   g.hud.draw_colored_polygon(polygon(p,r-1.5,6,PI/6.),held_fill)
   write(g,p+Vector2(0.,r*.38),text,roundi(r*1.08),Color.WHITE,true,bold)
   if kind=="boss": crown(g,p-Vector2(0.,r+8.),Color("ffbc59"))
  "freed":
   g.hud.draw_circle(p,r,dark)
   g.hud.draw_circle(p,r-2.5,freed_fill)
   g.hud.draw_arc(p,r-2.,0.,TAU,40,FREED,2.4,true)
   write(g,p+Vector2(0.,r*.38),"H",roundi(r*1.08),Color.WHITE,true,bold)
  "unseen":
   g.hud.draw_circle(p,r,dark)
   g.hud.draw_circle(p,r-2.5,Color("39474f"))
   g.hud.draw_arc(p,r-2.,0.,TAU,40,UNSEEN,2.,true)
   write(g,p+Vector2(0.,r*.38),"?",roundi(r*1.08),Color("d5dfe3"),true,bold)
  "home":
   g.hud.draw_colored_polygon(star(p,r+8.),dark)
   g.hud.draw_colored_polygon(star(p,r+4.5),HOME)
   write(g,p+Vector2(0.,r*.34),"H",roundi(r*.95),Color("08222f"),true,bold)
  "goal": diamond(g,p,r*.72,g.GOLD)
  "camp":
   g.hud.draw_colored_polygon(polygon(p,r*.86,3,-PI*.5),dark)
   g.hud.draw_colored_polygon(polygon(p+Vector2(0.,.5),r*.62,3,-PI*.5),FREED)
  "cache":
   var box=Rect2(p-Vector2.ONE*r*.55,Vector2.ONE*r*1.1)
   g.hud.draw_rect(box.grow(2.5),dark)
   g.hud.draw_rect(box,g.GOLD)
   g.hud.draw_line(box.position,box.end,dark,2.,true)
   g.hud.draw_line(Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y),dark,2.,true)
  "run":
   g.hud.draw_circle(p,r*.8,dark)
   g.hud.draw_arc(p,r*.58,0.,TAU,32,g.BLUE,3.,true)
   g.hud.draw_circle(p,2.6,g.BLUE)
  "pin": g.draw_waypoint_pin(p,r*.7)
  "roof":
   g.hud.draw_circle(p,r*.72,dark)
   g.hud.draw_arc(p,r*.66,0.,TAU,32,g.GOLD,2.,true)
   write(g,p+Vector2(0.,5.),text,14,g.GOLD,true,bold)
  "convoy": g.hostiles.raids.chevron(g,p,Vector3.RIGHT,r*.78,HELD)
  "patrol":
   g.hostiles.raids.chevron(g,p,Vector3.RIGHT,r*.78,HELD)
   ripple(g,p,r)
  "recorder","drop": g.salvage.symbol(g,p,kind=="drop",r/13.)
  "works","board": g.sway.symbol(g,p,{"feeds":0} if kind=="works" else {},r/15.)
  "job": g.missions.symbol(g,p,text if text!="" else "plans",r/15.)
  "op": g.operations.symbol(g,p,text if text!="" else "depot",r/16.)
  "chief": g.operations.symbol(g,p,"boss",r/16.,HELD)
  "post": g.operations.symbol(g,p,"post",r/16.,FREED)
  "craft": arrow(g,p,0.)
  "dock": g.rover.sea.mark(g,p,r/15.,FREED)
  "town","village","stall","sight","hide","past": book.symbol(g,kind,p,r/12.)
  "storm": g.hud.draw_rect(Rect2(p-Vector2.ONE*r*.7,Vector2.ONE*r*1.4),Color(.48,.73,.92,.55))

func star(p:Vector2,r:float) -> PackedVector2Array:
 var points=PackedVector2Array()
 for i in 16: points.append(p+Vector2.from_angle(TAU*i/16.-PI*.5)*(r if i%2==0 else r*.80))
 return points

func arrow(g,p:Vector2,yaw:float):
 var tip=Vector2.UP.rotated(yaw)
 var side=tip.orthogonal()
 for layer in [[19.,Color(.01,.03,.045)],[14.5,Color.WHITE]]:
  var r:float=layer[0]
  g.hud.draw_colored_polygon(PackedVector2Array([p+tip*r,p-tip*r*.72+side*r*.74,p-tip*r*.30]),layer[1])
  g.hud.draw_colored_polygon(PackedVector2Array([p+tip*r,p-tip*r*.30,p-tip*r*.72-side*r*.74]),layer[1])

func draw(g):
 labels.clear()
 marks.clear()
 var view=Rect2(Vector2.ZERO,g.hud.size)
 draw_ground(g,view)
 draw_edge(g,view)
 draw_titles(g,view)
 draw_markers(g,view)
 if panel=="": draw_card(g)
 draw_bar(g)
 match panel:
  "places": draw_places(g)
  "symbols": draw_symbols(g)
  _:
   for i in LAYERS.size():
    var box=layer_rect(i)
    plate(g,box,Color("1d5564") if i==layer else INK,g.GOLD if i==layer else EDGE)
    write(g,box.get_center()+Vector2(0.,5.5),LAYERS[i],15,Color.WHITE if i==layer else SOFT,true,bold)
   if overview(g): draw_regions(g)
   for i in 3:
    var box=side_button(g,i)
    plate(g,box,INK,EDGE)
    if i<2: write(g,box.get_center()+Vector2(0.,11.),"+" if i==0 else "−",32,Color.WHITE,true,bold)
    else: arrow(g,box.get_center()+Vector2(0.,1.),0.)

func draw_regions(g):
 for i in REGIONS.size():
  var region:Dictionary=Gazetteer.Story.REGIONS[i]
  var free:bool=g.world_zones.jobs.has(region.boss)
  var all=book.missions(i)
  var box=region_rect(i)
  plate(g,box,INK,EDGE)
  g.hud.draw_rect(Rect2(box.position,Vector2(5.,box.size.y)),FREED if free else Color(Gazetteer.Story.LEADERS[region.boss].tone))
  write(g,box.position+Vector2(18.,28.),region.name.trim_prefix("The "),17,Color("b5f2e2") if free else Color.WHITE,false,bold)
  var words="%d / %d"%[all.filter(func(o): return g.world_zones.jobs.has(o.id)).size(),all.size()]
  write(g,Vector2(box.end.x-12.-width(words,15),box.position.y+28.),words,15,FREED if free else SOFT)

# A dashed ring as one shape. The engine scales the points.
func dashed_ring(g,p:Vector2,radius:float):
 var points=PackedVector2Array()
 for edge in [-2.2,-1.2,1.2,2.2]: points.append_array(Transform2D(0.,Vector2.ONE*(radius+edge),0.,p)*dash_shape)
 RenderingServer.canvas_item_add_triangle_array(g.hud.get_canvas_item(),dash_index,points,dash_colors)

func surface(g,area:Rect2,color:Color): g.hud.draw_rect(Rect2(screen(g,area.position),area.size*zoom),color)

# Past this line the blockade fires. See frontier.gd.
func draw_edge(g,view:Rect2):
 var area=Rect2(screen(g,Zones.FOOTPRINT.position),Zones.FOOTPRINT.size*zoom)
 if area.encloses(view): return
 var tint=Color(HELD,.17)
 var low=area.position.max(view.position)
 var high=area.end.min(view.end)
 for box in [Rect2(view.position,Vector2(view.size.x,low.y-view.position.y)),Rect2(Vector2(view.position.x,high.y),Vector2(view.size.x,view.end.y-high.y)),
  Rect2(Vector2(view.position.x,low.y),Vector2(low.x-view.position.x,high.y-low.y)),Rect2(Vector2(high.x,low.y),Vector2(view.end.x-high.x,high.y-low.y))]:
  if box.size.x>0. and box.size.y>0.: g.hud.draw_rect(box,tint)
 g.hud.draw_rect(area,Color(0.,0.,0.,.5),false,6.)
 g.hud.draw_rect(area,HELD,false,2.5)
 if zoom<whole(g)*1.6: return
 var middle=(low+high)*.5
 if area.position.x>view.position.x+20.: edge_text(g,Vector2(area.position.x-15.,middle.y),-PI*.5)
 if area.end.x<view.end.x-20.: edge_text(g,Vector2(area.end.x+15.,middle.y),PI*.5)
 if area.end.y<view.end.y-20.: edge_text(g,Vector2(middle.x,area.end.y+24.),0.)

func edge_text(g,p:Vector2,turn:float):
 var text="THE BLOCKADE FIRES ON ANYTHING PAST THIS LINE"
 g.hud.draw_set_transform(p,turn)
 write(g,Vector2(0.,5.),text,14,Color("ffb3a8"),true,bold)
 g.hud.draw_set_transform(Vector2.ZERO)

func draw_ground(g,view:Rect2):
 if sands.is_empty(): for b in g.full_world.beaches.bays: sands.append([b.box,g.full_world.beaches.outline(b)])
 for sand in sands:
  var area:Rect2=sand[0]
  if not Rect2(screen(g,area.position),area.size*zoom).intersects(view): continue
  var ring=PackedVector2Array()
  for p in sand[1]: ring.append(screen(g,p))
  if zoom>.16: g.hud.draw_colored_polygon(ring,SAND)
  # From afar a bay is a short bright line.
  else: g.hud.draw_polyline(ring.slice(0,15),SAND,3.,true)
 if zoom>=.55:
  var area=Rect2(g.citadel.center+Citadel.CHART_EXTENT.position,Citadel.CHART_EXTENT.size)
  var known:bool=status(g,Zones.CITADEL)!="unseen" or g.citadel_available()
  if known and Rect2(screen(g,area.position),area.size*zoom).intersects(view): draw_city(g)
 var front=PackedVector2Array()
 for share in [.97,.74]:
  front.clear()
  for i in 40: front.append(screen(g,g.weather.center+Vector2.from_angle(TAU*i/40.)*g.CoastalWeather.FRONT_EXTENT*share))
  g.hud.draw_colored_polygon(front,Color(.48,.73,.92,.15))

func draw_city(g):
 var streets=g.citadel.streets
 for street in streets.roadways: surface(g,street.grow(streets.SIDEWALK_WIDTH),Color("a3a092"))
 surface(g,streets.plaza,Color("ada897"))
 for street in streets.roadways: surface(g,street,Color("39454a"))
 for block in g.citadel.buildings:
  var box=Rect2(block.position.x,block.position.z,block.size.x,block.size.z)
  surface(g,Rect2(box.position+Vector2(1.6,1.6),box.size),Color(.03,.05,.06,.5))
  surface(g,box,Color("c3c6b8"))

func draw_titles(g,_view:Rect2):
 if zoom>=1.:
  for i in TITLES.size(): headline(g,Zones.TERRITORIES[i].to_upper(),TITLES[i],clampf(25.*pow(zoom/1.9,.35),20.,38.),Color(1.,.96,.86,.80))
 if zoom>.42: return
 for i in REGIONS.size():
  var region:Dictionary=Gazetteer.Story.REGIONS[i]
  # A region whose commander is gone shows it.
  var free:bool=g.world_zones.jobs.has(region.boss)
  headline(g,region.name.trim_prefix("The ").to_upper(),REGIONS[i],clampf(20.*pow(zoom/.088,.4),16.,34.),Color(Color(FREED).lerp(Color.WHITE,.45),.85) if free else Color(1.,.96,.86,.80))

func headline(g,text:String,p:Vector2,tall:float,color:Color):
 var size=roundi(tall)
 var at=screen(g,p)
 write(g,at,text,size,color,true,spaced,8)
 var span=width(text,size,spaced)
 labels.append(Rect2(at.x-span*.5,at.y-size,span,size*1.3))

# Names try below, right, left and above their symbol, and give way to others. Sites may cover smaller symbols.
func name_tag(g,at:Vector2,text:String,size:int,color:Color,gap:float,must=false):
 var span=width(text,size,bold)
 for strict in ([true,false] if must else [true]):
  for place in [Vector2(-span*.5,gap+size),Vector2(gap+4.,size*.36),Vector2(-span-gap-4.,size*.36),Vector2(-span*.5,-gap-8.)]:
   var box=Rect2(at+place-Vector2(2.,size),Vector2(span+4.,size*1.3))
   if labels.any(func(other): return other.intersects(box)) or strict and marks.any(func(other): return other.intersects(box) and not other.has_point(at)): continue
   labels.append(box)
   write(g,at+place,text,size,color,false,bold,6)
   return

# Two short waves under a boat patrol tell it from a road convoy.
func ripple(g,p:Vector2,r:float):
 for i in 2:
  var wave=PackedVector2Array()
  for k in 9: wave.append(p+Vector2((k-4)*r*.20,r*(.95+i*.28)+sin(k*PI*.5)*r*.10))
  g.hud.draw_polyline(wave,Color(.02,.045,.06),5.,true)
  g.hud.draw_polyline(wave,Color("9fdcff"),2.2,true)

func draw_markers(g,view:Rect2):
 var room=view.grow(60.)
 var goal=next_goal(g)
 var items=symbols(g)
 var later=[]                # Names lie on top of every symbol.
 for item in items:
  if item.kind=="site": labels.append(Rect2(screen(g,item.p)-Vector2.ONE*19.,Vector2.ONE*38.))
  elif room.has_point(screen(g,item.p)):
   var half=12. if item.kind in ["op","convoy","job","hide","works"] else 7.
   marks.append(Rect2(screen(g,item.p)-Vector2.ONE*half,Vector2.ONE*half*2.))
 if g.world_zones.waypoint!=null:
  dashes(g,screen(g,flat(g.player.position)),screen(g,g.world_zones.waypoint),g.PIN)
 if zoom>=NEAR: g.trial.draw_chart(g)
 for item in items:
  var at=screen(g,item.p)
  if not room.has_point(at): continue
  match item.kind:
   "town","village","stall","sight","hide","past":
    if selection<0 and cursor.is_equal_approx(item.p): g.ring(at,20.+sin(clock*3.2)*1.5,g.GOLD)
    book.symbol(g,item.kind,at,clampf(.62+zoom*.6,.66,1.))
   "site":
    var rank:int=item.rank
    var state=status(g,rank)
    if state=="held" and g.sortie_complete and g.world_zones.contested(rank): g.hostiles.draw_danger(g,rank,at)
    if rank==selection:
     g.ring(at,27.+sin(clock*3.2)*1.5,g.GOLD)
    symbol(g,"boss" if state=="held" and boss(g,rank)!="" else state,at,str(rank),15. if state=="freed" else 17.)
    if rank==goal and has_goal(g): symbol(g,"goal",at-Vector2(0.,(45. if state=="held" and boss(g,rank)!="" else 34.)+sin(clock*3.)*3.))
    later.append([at,Zones.NAMES[rank],17,{"home":HOME,"freed":Color("b5f2e2"),"held":Color("ffe1d9"),"unseen":Color("b9c5ca")}[state],21.,true])
   "south": draw_south(g,at,goal)
   "camp","dock": symbol(g,item.kind,at)
   "cache":
    if g.world_zones.collected_caches.has(Zones.CACHE_IDS[item.rank]): g.hud.draw_circle(at,5.,Color(g.GOLD,.45))
    else: symbol(g,"cache",at)
   "run": symbol(g,"run",at)
   "roof": symbol(g,"roof",at,str(item.rank+1))
   "recorder","drop":
    symbol(g,item.kind,at,"",15.)
    if zoom>=.30: later.append([at,item.find.name if item.kind=="drop" else "Recorder",15,Color("ffd2a6"),15.])
   "job":
    if selection<0 and cursor.is_equal_approx(item.p): g.ring(at,23.+sin(clock*3.2)*1.5,g.GOLD)
    symbol(g,"job",at,item.job.job.work,15.)
    if zoom>=.30: later.append([at,item.job.job.name,15,Color("b9f5ec"),17.])
   "works","board":
    if selection<0 and cursor.is_equal_approx(item.p): g.ring(at,23.+sin(clock*3.2)*1.5,g.GOLD)
    symbol(g,item.kind,at,"",15. if item.kind=="works" else 12.)
    if zoom>=(.30 if item.kind=="works" else .60): later.append([at,item.item.job.name,15,Color("ffe9a8"),17.])
   "op":
    var op=item.op
    var on:bool=selection<0 and cursor.is_equal_approx(item.p)
    var wide:Array=op.area(g)
    if not wide.is_empty() and not item.own and wide[1]*zoom>20.:
     g.hud.draw_circle(at,wide[1]*zoom,Color(g.GOLD,.13))
     dashed_ring(g,at,wide[1]*zoom)
    if on or g.operations.tracked==op.o.id: g.ring(at,26.+sin(clock*3.2)*1.5,g.GOLD)
    if g.operations.tracked==op.o.id: symbol(g,"goal",at-Vector2(0.,34.+sin(clock*3.)*3.))
    var big:bool=op.o.kind=="boss"
    g.operations.symbol(g,at,op.o.kind,(1.15 if big else .88)*clampf(.72+zoom,.8,1.1),FREED if item.own else (Color(op.who.tone) if big else g.GOLD))
    if zoom>=.30 or on or big and zoom>=.12: later.append([at,op.who.name if big else op.o.name,16 if big else 15,Color("b5f2e2") if item.own else Color("fff0c8"),20.])
   "convoy":
    var raid=g.hostiles.raids.raids[item.rank]
    if item.rank==chase: g.ring(at,24.+sin(clock*3.2)*1.5,g.GOLD)
    g.hostiles.raids.chevron(g,at,raid.ahead,13.,HELD)
    if raid.loop: ripple(g,at,17.)
    if zoom>=.30 or item.rank==chase: later.append([at,raid.job.name,15,Color("ffc4ba"),17.])
   "pin": symbol(g,"pin",at)
 for tag in later: name_tag.callv([g]+tag)
 # Names of small places come last, so they give way to the rest.
 for item in items:
  if not item.kind in Gazetteer.MINOR+["hide"]: continue
  var at=screen(g,item.p)
  if not view.has_point(at) or zoom<{"town":.15,"hide":.30,"sight":.30,"past":.60,"village":.60,"stall":1.4}[item.kind] and not (selection<0 and cursor.is_equal_approx(item.p)): continue
  name_tag(g,at,item.name,16 if item.kind=="town" else 14,{"town":Color("f5e6c0"),"past":Color("b5f2e2"),"sight":Color("c9f5ec"),"hide":Color("fff0c8")}.get(item.kind,Color("ffdcb8")),13.)
 if selection<0 and chase<0:
  var at=screen(g,cursor)
  for way in 4:
   var axis=Vector2.from_angle(way*PI*.5)
   g.hud.draw_line(at+axis*11.,at+axis*24.,Color(.01,.03,.045,.8),6.,true)
   g.hud.draw_line(at+axis*12.,at+axis*23.,g.GOLD,2.6,true)
 if not g.flying():
  # What was left behind: the helicopter, and a vehicle when on foot.
  var craft=screen(g,flat(g.craft.position))
  if room.has_point(craft): g.walker.emblem(g,craft,1.)
  var wheels=screen(g,flat(g.rover.base))
  if g.walker.active and g.rover.placed and not g.rover.wrecked and room.has_point(wheels): g.walker.wheels_mark(g,wheels,1.)
 var here=screen(g,flat(g.player.position))
 if room.has_point(here):
  var beat=fmod(clock*.7,1.)
  g.hud.draw_arc(here,16.+beat*22.,0.,TAU,40,Color(1.,1.,1.,.55*(1.-beat)),2.,true)
  arrow(g,here,-g.facing())

func dashes(g,from:Vector2,to:Vector2,color:Color):
 var span=from.distance_to(to)
 if span<24. or span>6000.: return
 var way=(to-from)/span
 var d=18.
 while d<span-12.:
  g.hud.draw_line(from+way*d,from+way*minf(d+9.,span-12.),color,2.4,true)
  d+=17.

# Eleven sites share one corner of the island. Zoomed out they are one symbol.
func draw_south(g,at:Vector2,goal:int):
 var done=0
 for rank in range(1,Zones.FIRST_HIGHLAND): if status(g,rank)=="freed": done+=1
 g.hud.draw_circle(at,29.,Color(.02,.045,.06))
 g.hud.draw_arc(at,24.,0.,TAU,48,Color("8a2b20"),6.,true)
 if done>0: g.hud.draw_arc(at,24.,-PI*.5,-PI*.5+TAU*done/10.,48,FREED,6.,true)
 g.hud.draw_colored_polygon(star(at,16.),HOME)
 write(g,at+Vector2(0.,6.),"H",16,Color("08222f"),true,bold)
 if selection>=0 and selection<Zones.FIRST_HIGHLAND: g.ring(at,34.+sin(clock*3.2)*1.5,g.GOLD)
 if goal<Zones.FIRST_HIGHLAND and has_goal(g): symbol(g,"goal",at-Vector2(0.,44.+sin(clock*3.)*3.))
 write(g,at+Vector2(42.,-1.),"Kestrel Sound",18,Color.WHITE,false,bold,6)
 write(g,at+Vector2(42.,20.),"%d of 10 freed. Tap to zoom in"%done if g.pad<0 else "%d of 10 freed"%done,15,Color("cfe3e2"),false,null,6)

func draw_bar(g):
 g.hud.draw_rect(Rect2(0.,0.,g.hud.size.x,BAR),INK)
 g.hud.draw_rect(Rect2(0.,BAR-2.,g.hud.size.x,2.),EDGE)
 button(g,places_button(g),"PLACES","",Color("1d5564") if panel=="places" else Color("123641"),Color.WHITE)
 var total=Zones.POSITIONS.size()-1
 var right=goal_button(g).position.x-20.
 # The time of day, and the weather under it.
 var now:String=g.sky.clock()
 write(g,Vector2(right-width(now,20,bold),34.),now,20,g.GOLD if g.sky.day>.2 else g.BLUE,false,bold)
 var weather:String=g.sky.label(0.)
 write(g,Vector2(right-width(weather,13),59.),weather,13,SOFT)
 # One block per site, in rank order. Under it, the missions.
 var from=384.
 var span=minf(right-118.,from+420.)-from
 tally(g,31.,freed(g),total,"SITES",FREED)
 for rank in range(1,total+1):
  var box=Rect2(from+(rank-1)*span/total,20.,span/total-3.,12.)
  g.hud.draw_rect(box,{"freed":FREED,"held":HELD,"unseen":Color("44545c")}[status(g,rank)])
 var won:int=book.won(g)
 var all:int=Gazetteer.Story.OPS.size()
 tally(g,59.,won,all,"MISSIONS",g.GOLD)
 g.hud.draw_rect(Rect2(from,48.,span-3.,12.),Color("44545c"))
 g.hud.draw_rect(Rect2(from,48.,(span-3.)*won/all,12.),g.GOLD)
 button(g,goal_button(g),"NEXT GOAL" if has_goal(g) else "ALL DONE","Y",Color("4a3b1c"),g.GOLD)
 button(g,symbols_button(g),"SYMBOLS","START",Color("1d5564") if panel=="symbols" else Color("123641"),Color.WHITE)
 button(g,close_button(g),"CLOSE","BACK",Color("123641"),Color.WHITE)

func tally(g,y:float,done:int,all:int,what:String,tone:Color):
 var words="%d / %d"%[done,all]
 write(g,Vector2(208.,y),words,18,Color.WHITE,false,bold)
 write(g,Vector2(208.+width(words,18,bold)+8.,y),what,14,tone)

func draw_card(g):
 var key=[selection,cursor]
 if key!=shown:
  shown=key
  rise=0.
 var drop=Vector2(0.,pow(1.-rise,2.)*60.)
 var info=facts(g)
 var card=card_rect(g,info)
 card.position+=drop
 g.hud.draw_rect(card,Color(INK,.98))
 g.hud.draw_rect(Rect2(card.position,Vector2(6.,card.size.y)),info.tone)
 # A commander's card starts with the face.
 var side=0.
 if info.get("face",-1)>=0:
  side=minf(132.,card.size.y-28.)+14.
  Radio.portrait(g.hud,info.face,Rect2(card.position+Vector2(20.,14.),Vector2(side-14.,side-14.)),info.tone)
 var x=card.position.x+26.+side
 var y=card.position.y+38.
 # A long name gives way, so the tag behind it stays clear of the buttons.
 var large=27
 var tags=width(info.chip,15,bold)+20. if info.chip!="" else 0.
 while large>18 and x+width(info.title,large,bold)+18.+tags>travel_rect(g,info).position.x-12.: large-=1
 write(g,Vector2(x,y),info.title,large,Color.WHITE,false,bold)
 x+=width(info.title,large,bold)+18.
 if selection>0:
  var rank="RANK %d"%selection
  plate(g,Rect2(x,y-23.,width(rank,15,bold)+20.,29.),Color(1.,1.,1.,.08),Color(1.,1.,1.,.32))
  write(g,Vector2(x+10.,y-3.),rank,15,Color.WHITE,false,bold)
  x+=width(rank,15,bold)+30.
 if info.chip!="":
  var chip=Rect2(x,y-23.,width(info.chip,15,bold)+20.,29.)
  plate(g,chip,Color(info.tone,.20),info.tone)
  write(g,Vector2(x+10.,y-3.),info.chip,15,Color(info.tone).lerp(Color.WHITE,.35),false,bold)
 y+=32.
 var room=card.size.x-228.-44.-side
 for row in info.rows:
  var size=18
  while size>13 and width(row[0],size)>room: size-=1
  write(g,Vector2(card.position.x+26.+side,y),row[0],size,Color(row[1]).lerp(Color.WHITE,.22))
  y+=26.
 var go=travel_rect(g,info)
 go.position+=drop
 var ready:bool=g.travel_blocker(selection).is_empty()
 var words="TRAVEL HERE"
 if info.has("op"):
  var held:bool=g.operations.done(g,info.op)
  ready=not held or g.travel_blocker(Zones.POST+info.op.index).is_empty()
  if not held: words="STOP TRACKING" if g.operations.tracked==info.op.o.id else "TRACK"
 button(g,go,words,"A",g.GOLD if ready else Color("22343c"),Color("14232a") if ready else Color("7e9098"))
 var set_pin=pin_rect(g,info)
 set_pin.position+=drop
 var pinned:bool=g.world_zones.waypoint!=null and cursor.is_equal_approx(g.world_zones.waypoint)
 button(g,set_pin,"CLEAR WAYPOINT" if pinned else "SET WAYPOINT","X",Color("4f3658"),Color("f6d8ff"))

func draw_places(g):
 plate(g,drawer(),Color(INK,.98),EDGE)
 for i in Gazetteer.PAGES.size():
  var box:Rect2=book.page_rect(g,i)
  plate(g,box,Color("1d5564") if i==page else Color(INK,.96),g.GOLD if i==page else EDGE)
  var region=i-1
  var two:bool=region>=0 and region<4
  write(g,box.get_center()+Vector2(0.,-2. if two else 6.),Gazetteer.PAGES[i],17,Color.WHITE if i==page else SOFT,true,bold)
  if two:
   var all=book.missions(region)
   write(g,box.get_center()+Vector2(0.,20.),"%d of %d done"%[all.filter(func(o): return g.world_zones.jobs.has(o.id)).size(),all.size()],14,FREED,true)
 if page>0:
  book.draw(g,page)
  return
 for row in places():
  if row.has("head"):
   write(g,row.at,row.head,14,SOFT,false,spaced)
   continue
  var box:Rect2=row.rect
  var middle=box.position.y+box.size.y*.5
  if row.has("extra"):
   var found:int=g.hangar.marked(g).size()
   var run:bool=row.extra=="run"
   plate(g,box,Color(1.,1.,1.,.05),Color(1.,1.,1.,.10))
   symbol(g,row.extra,Vector2(box.position.x+28.,middle),"",15.)
   write(g,Vector2(box.position.x+58.,middle+6.),"Heron Run" if run else ("Next marked item" if found>0 else "Nothing marked yet"),17,Color.WHITE if run or found>0 else UNSEEN)
   var side="%.2f s"%(g.world_zones.run_best_ms*.001) if run and g.world_zones.run_best_ms>0 else ("" if run else "%d marked"%found)
   write(g,Vector2(box.end.x-12.-width(side,14),middle+5.),side,14,SOFT)
   continue
  var rank:int=row.rank
  var state=status(g,rank)
  plate(g,box,Color(1.,.74,.35,.16) if rank==selection else Color(1.,1.,1.,.05),g.GOLD if rank==selection else Color(1.,1.,1.,.10))
  symbol(g,state,Vector2(box.position.x+28.,middle),str(rank),14.)
  write(g,Vector2(box.position.x+58.,middle+6.),Zones.NAMES[rank],17,Color.WHITE if state!="unseen" else Color("b9c5ca"))
  var note={"home":"Base","freed":"Freed","held":"Held","unseen":"Not found"}[state]
  if state=="held" and g.sortie_complete and Strongholds.ZONES.has(rank): note="%d left"%g.hostiles.remaining(rank,g)
  if rank==next_goal(g) and has_goal(g):
   note="Next goal"
   diamond(g,Vector2(box.end.x-22.-width(note,14),middle),6.,g.GOLD)
  write(g,Vector2(box.end.x-12.-width(note,14),middle+5.),note,14,{"home":HOME,"freed":FREED,"held":Color("ff9a8a"),"unseen":UNSEEN}[state] if note!="Next goal" else g.GOLD)

func draw_symbols(g):
 var box=symbols_panel(g)
 plate(g,box,Color(INK,.98),EDGE)
 for i in SYMBOLS.size():
  var rows=ceili(SYMBOLS.size()*.5)
  var at=box.position+Vector2(38.+i/rows*490.,28.+i%rows*ROWS)
  symbol(g,SYMBOLS[i][0],at+(Vector2(0.,5.) if SYMBOLS[i][0]=="boss" else Vector2.ZERO),{"held":"9","boss":"12"}.get(SYMBOLS[i][0],""),13.)
  write(g,at+Vector2(36.,6.),SYMBOLS[i][1],17)

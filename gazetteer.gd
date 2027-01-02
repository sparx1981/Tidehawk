extends RefCounted
# Places on the world map that are neither enemy sites nor open missions: towns, villages, sights, garages for
# stolen vehicles and everything already won. Also the pages of the PLACES panel that list missions and towns.
const Story=preload("res://story.gd")
const Hamlets=preload("res://hamlet_sites.gd")
const Radio=preload("res://radio.gd")
const PAPER=Color("e6d3a3")
const WARM=Color("ffb877")
const TEAL=Color("8fe3d2")
const DONE=Color("5fe0bd")
const SOFT=Color("a9bdc4")
# In the order of the towns in network.json.
const TOWNS=["Piedra Seca","Santa Palma","Campo Viejo","Polvo Rojo","Dos Cruces","Altavista","Pico Blanco","Selva Clara",
 "Puerta Norte","Mercado Viejo","Molinos","Bahia Lenta","Rio Manso","Agua Honda","Monte Pinar","Ciudad Baja"]
# Villages take these names in turn.
const VILLAGES={"kampung":["Kampung Bambu","Kampung Melati","Kampung Padi","Kampung Kelapa","Kampung Sungai","Kampung Teratai","Kampung Bukit","Kampung Hujan","Kampung Rusa"],
 "pueblo":["San Gallo","Los Nopales","El Mezquite","La Noria","Tres Pozos"]}
const KINDS={"kampung":["VILLAGE","A few families live here."],"pueblo":["VILLAGE","A few families live here."],
 "rancho":["SMALL FARM","A family farm beside the road."],"warung":["FOOD STALL","Rice, noodles and cold drinks beside the road."],
 "taqueria":["FOOD STALL","Tacos and cold drinks beside the road."],"stand":["FRUIT STAND","Fruit from the farms nearby."],
 "shrine":["SHRINE","People stop here to leave flowers."],"hut":["FOREST HUT","One person lives here, far from any road."]}
const TITLES={"rancho":"Roadside farm","warung":"Warung","taqueria":"Taqueria","stand":"Fruit stand","shrine":"Roadside shrine","hut":"Forest hut"}
const MINOR=["town","village","stall","sight","past"]
const PAGES=["SITES","FARMLANDS","WETLANDS","HIGHLANDS","STRONGHOLD","TOWNS"]
const ROW=52.
var folk=[]                 # Villages and stalls: [kind, place, name].
var sights=[]               # [name, place, chip, what it is].

func setup(g):
 var used={"kampung":0,"pueblo":0}
 for s in Hamlets.LIST:
  var name:String=TITLES.get(s[0],"")
  if used.has(s[0]):
   name=VILLAGES[s[0]][used[s[0]]%VILLAGES[s[0]].size()]
   used[s[0]]+=1
  folk.append([s[0],Vector2(s[1],s[2]),name])
 var gorge=g.full_world.gorge
 sights=[["Mistfall Falls",gorge.world(Vector2(gorge.FALLS[0].u,0.)),"WATERFALLS","Three waterfalls drop from the cliffs into the lake."],
  ["Old City Cathedral",Vector2(g.citadel.cathedral.position.x,g.citadel.cathedral.position.z),"CATHEDRAL","Two towers of coral stone at the head of the square."]]
 var dam:Array=Story.find("op/mistfall-dam").at
 sights.append(["Mistfall Dam",Vector2(dam[0],dam[1]),"DAM","It holds back the lake and feeds the power station."])

func town(g,i:int) -> Vector2: return g.full_world.network.towns[i].center

# Missions that are over. Places that stay yours have their own symbol.
func past(g) -> Array: return g.operations.ops.filter(func(op): return g.sortie_complete and g.operations.done(g,op) and not op.o.kind in Story.OURS)

func spot(op) -> Vector2: return op.flat(op.center)

# Everything to show at this zoom. The atlas draws it under its own symbols.
func listed(g,zoom:float) -> Array:
 var found=[]
 for i in TOWNS.size(): found.append({"kind":"town","p":town(g,i),"name":TOWNS[i]})
 if zoom>=.45:
  for f in folk:
   var big:bool=VILLAGES.has(f[0])
   if big or zoom>=.9: found.append({"kind":"village" if big else "stall","p":f[1],"name":f[2],"what":f[0]})
 if zoom>=.30:
  for s in sights:
   if s[2]=="DAM" and g.sortie_complete: continue
   found.append({"kind":"sight","p":s[1],"name":s[0],"sight":s})
  for op in past(g): found.append({"kind":"past","p":spot(op),"name":op.o.name,"op":op})
 for op in g.operations.ops:
  if op.o.has("to") and g.operations.open(g,op) and (zoom>=.30 or g.operations.tracked==op.o.id):
   found.append({"kind":"hide","p":Vector2(op.o.to[0],op.o.to[1]),"name":shelter(op),"op":op})
 return found

func shelter(op) -> String: return "Boathouse" if op.o.to.size()>2 else "Garage"

func chosen(g,at:Vector2):
 for item in listed(g,9.): if at.is_equal_approx(item.p): return item
 return null

func facts(g,item:Dictionary,rows:Array) -> Dictionary:
 match item.kind:
  "town":
   rows.append(["People, traffic and parked cars. You can take any car you find.",Color.WHITE])
   rows.append(["Gunfire near the houses makes people run.",SOFT])
   return {"title":item.name,"chip":"TOWN","tone":PAPER,"rows":rows}
  "village","stall":
   rows.append([KINDS[item.what][1],Color.WHITE])
   return {"title":item.name,"chip":KINDS[item.what][0],"tone":WARM,"rows":rows}
  "sight":
   rows.append([item.sight[3],Color.WHITE])
   return {"title":item.name,"chip":item.sight[2],"tone":TEAL,"rows":rows}
  "hide":
   rows.append(["Drive the stolen vehicle inside and the chase is over.",g.GOLD])
   rows.append(["For the mission %s."%item.op.o.name,Color.WHITE])
   return {"title":item.name,"chip":"HIDING PLACE","tone":g.GOLD,"rows":rows}
 rows.append(["You finished this mission. It paid %s CR."%g.atlas.comma(Story.pay(item.op.o.id)),Color.WHITE])
 if item.op.o.region>=0: rows.append([g.operations.progress(g,item.op.o.region),SOFT])
 return {"title":item.op.who.name if item.op.o.kind=="boss" else item.name,"chip":"CAPTURED" if item.op.o.kind=="boss" else "DONE","tone":DONE,"rows":rows}

func house(hud,p:Vector2,s:float,wall:Color,rim:Color):
 for layer in [[1.45,rim],[1.,wall]]:
  var k:float=s*layer[0]
  hud.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-8.)*k,p+Vector2(9.,-.5)*k,p+Vector2(6.2,-.5)*k,p+Vector2(6.2,6.5)*k,p+Vector2(-6.2,6.5)*k,p+Vector2(-6.2,-.5)*k,p+Vector2(-9.,-.5)*k]),layer[1])

func symbol(g,kind:String,p:Vector2,s=1.):
 var hud=g.hud
 var ink=Color("0d2129")
 match kind:
  "town":
   house(hud,p+Vector2(4.5,1.5)*s,s*.72,PAPER,ink)
   house(hud,p+Vector2(-4.,0.)*s,s*.86,PAPER,ink)
  "village": house(hud,p,s*.86,WARM,ink)
  "stall":
   hud.draw_circle(p,5.6*s,ink)
   hud.draw_circle(p,3.6*s,WARM)
  "sight":
   hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-13.,9.)*s,p+Vector2(-3.5,-9.5)*s,p+Vector2(2.,-2.)*s,p+Vector2(5.,-6.)*s,p+Vector2(13.5,9.)*s]),ink)
   hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-9.,6.6)*s,p+Vector2(-3.4,-5.2)*s,p+Vector2(1.9,2.)*s,p+Vector2(4.9,-1.6)*s,p+Vector2(9.6,6.6)*s]),TEAL)
  "hide":
   hud.draw_rect(Rect2(p-Vector2(13.,12.)*s,Vector2(26.,24.)*s),ink)
   hud.draw_rect(Rect2(p-Vector2(10.,9.)*s,Vector2(20.,18.)*s),g.GOLD)
   for i in 3: hud.draw_line(p+Vector2(-7.,-2.5+i*3.6)*s,p+Vector2(7.,-2.5+i*3.6)*s,ink,2.*s)
  "past":
   hud.draw_circle(p,9.5*s,ink)
   hud.draw_arc(p,7.9*s,0.,TAU,28,Color(DONE,.75),1.6*s,true)
   hud.draw_polyline(PackedVector2Array([p+Vector2(-3.8,.2)*s,p+Vector2(-1.,3.2)*s,p+Vector2(4.2,-3.2)*s]),DONE,2.4*s,true)

# ---- The PLACES panel ----

func page_rect(g,i:int) -> Rect2:
 var box:Rect2=g.atlas.drawer()
 return Rect2(box.end.x+8.,box.position.y+i*72.,172.,64.)

func cell(g,i:int,top:float) -> Rect2:
 var box:Rect2=g.atlas.drawer()
 return Rect2(box.position.x+18.+i%2*334.,box.position.y+top+i/2*ROW,322.,48.)

func missions(region:int) -> Array: return Story.OPS.filter(func(o): return o.region==region)

# What a page lists, each with the place it leads to.
func rows(g,page:int) -> Array:
 var list=[]
 if page==5:
  for i in TOWNS.size(): list.append({"town":i,"rect":cell(g,i,54.)})
  return list
 var all=missions(page-1)
 for i in all.size(): list.append({"op":g.operations.find(all[i].id),"rect":cell(g,i,158.)})
 var box:Rect2=g.atlas.drawer()
 list.append({"op":g.operations.find(Story.LAST),"rect":Rect2(box.position.x+18.,box.end.y-64.,656.,50.)})
 return list

# Where a row leads. Commanders in hiding give nothing away.
func target(g,row:Dictionary):
 if row.has("town"): return town(g,row.town)
 if not g.sortie_complete: return null
 if g.operations.listed(g).has(row.op): return g.operations.mark(g,row.op)
 return spot(row.op) if g.operations.done(g,row.op) else null

func tap(g,page:int,at:Vector2) -> bool:
 for row in rows(g,page):
  if not row.rect.has_point(at): continue
  var p=target(g,row)
  if p==null: return false
  g.atlas.visit_spot(g,p,.5)
  return true
 return false

func won(g) -> int: return Story.OPS.filter(func(o): return g.world_zones.jobs.has(o.id)).size()

func note(g,op) -> Array:
 if not g.sortie_complete: return ["Later",SOFT]
 if g.operations.done(g,op): return ["Yours" if op.o.kind in Story.OURS else ("Captured" if op.o.kind=="boss" else "Done"),DONE]
 if not g.operations.open(g,op): return ["In hiding",SOFT]
 if g.operations.tracked==op.o.id: return ["Tracked",g.GOLD]
 return ["Danger %d"%op.o.level,Color("ffb9a8")]

func draw(g,page:int):
 var a=g.atlas
 var box:Rect2=a.drawer()
 var at:Vector2=box.position+Vector2(18.,0.)
 if page==5:
  a.write(g,at+Vector2(0.,32.),"TOWNS",20,Color.WHITE,false,a.bold)
  a.write(g,at+Vector2(96.,32.),"People, traffic and cars to take",15,SOFT)
 else: header(g,page-1,at)
 for row in rows(g,page):
  var cell_box:Rect2=row.rect
  var middle=cell_box.position.y+cell_box.size.y*.5
  var faint:bool=target(g,row)==null
  a.plate(g,cell_box,Color(1.,1.,1.,.03 if faint else .06),Color(1.,1.,1.,.10))
  if row.has("town"):
   symbol(g,"town",Vector2(cell_box.position.x+28.,middle),1.25)
   a.write(g,Vector2(cell_box.position.x+58.,middle+6.),TOWNS[row.town],17)
   var far:String=g.distance_text(a.flat(g.player.position).distance_to(town(g,row.town)))
   a.write(g,Vector2(cell_box.end.x-12.-a.width(far,14),middle+5.),far,14,SOFT)
   continue
  var op=row.op
  var side=note(g,op)
  var over:bool=g.operations.done(g,op)
  var boss:bool=op.o.kind=="boss"
  g.operations.symbol(g,Vector2(cell_box.position.x+28.,middle-1.),op.o.kind,.82,DONE if over else (Color("5f7078") if faint else (Color(op.who.tone) if boss else g.GOLD)))
  var text:String=op.who.name+(", "+op.who.title if op.o.region<0 else "") if boss else op.o.name
  var room:float=cell_box.size.x-58.-24.-a.width(side[0],14)
  var size=17
  while size>12 and a.width(text,size)>room: size-=1
  a.write(g,Vector2(cell_box.position.x+58.,middle+6.),text,size,Color("b9c5ca") if faint else Color.WHITE)
  a.write(g,Vector2(cell_box.end.x-12.-a.width(side[0],14),middle+5.),side[0],14,side[1])

# Who runs the region, and how close the player is to them.
func header(g,region:int,at:Vector2):
 var a=g.atlas
 var r:Dictionary=Story.REGIONS[region]
 var who:Dictionary=Story.LEADERS[r.boss]
 var jobs:Dictionary=g.world_zones.jobs
 var free:bool=jobs.has(r.boss)
 Radio.portrait(g.hud,who.person,Rect2(at+Vector2(0.,16.),Vector2(124.,124.)),DONE if free else Color(who.tone))
 at.x+=142.
 a.write(g,at+Vector2(0.,38.),r.name,23,Color.WHITE,false,a.bold)
 var all=missions(region)
 a.write(g,at+Vector2(a.width(r.name,23,a.bold)+16.,37.),"%d / %d MISSIONS"%[all.filter(func(o): return jobs.has(o.id)).size(),all.size()],15,DONE)
 a.write(g,at+Vector2(0.,66.),"%s, %s"%[who.name,who.title],17,Color(who.tone).lerp(Color.WHITE,.3))
 var have=Story.NEED if free else mini(Story.NEED,Story.points(region,jobs))
 for i in Story.NEED: g.hud.draw_rect(Rect2(at+Vector2(i*58.,80.),Vector2(52.,10.)),DONE if free else (g.GOLD if i<have else Color("44545c")))
 var words:String=g.operations.progress(g,region) if g.sortie_complete else "Rescue the three crews on Kestrel Sound first."
 g.preferences.paragraph(g,words,at+Vector2(0.,98.),510.,15,SOFT)

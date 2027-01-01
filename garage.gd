extends RefCounted
# The menu at service pads that swaps the helicopter for a land vehicle or the boat.
const Armory=preload("res://armory.gd")
const CRAFT="craft"
const AROUND=12.         # Metres from a pad's middle that count as being there.
const PANEL=Rect2(0.,0.,560.,720.)
const ROW=62.
const TEAL=Color("5fe0bd")
const SOFT=Color("a9bdc4")
const GLASS=Color(.024,.063,.086,.93)
var opened=false
var selected=0
var confirming=false
var status=""
var pad=-1
var sway=0.
var before={}            # What stood where when the menu opened.
var stowed=null          # A vehicle from out in the world, parked while the menu is open.
var seated=false         # The player drove it here.
var shown=""
var spot=[]              # Where the previewed vehicle stands: [point, heading].
var berth=[]             # The same for the boat. Empty when the pad has no water near.
var showing=false        # A vehicle is on view, rather than the helicopter.

func list() -> Array: return [CRAFT]+Armory.VEHICLES.keys()

func name_of(g,id:String) -> String: return Armory.ITEMS[Armory.flying(g.world_zones)].name if id==CRAFT else Armory.VEHICLES[id].name

# The open pad the player is stopped at, or -1.
func pad_id(g) -> int:
 if g.state!="" and not opened: return -1
 if g.player==g.craft and not g.impacts.landed: return -1
 if g.speed.length()>3.: return -1
 if g.rover.active and g.rover.water(): return g.rover.sea.at_dock(g,g.rover.base)
 var at:Vector3=g.player.position
 var id:int=g.world_zones.nearest_pad(at,g.stage)
 return id if g.walker.flat(g.world_zones.pad_point(id),at)<AROUND else -1

func button(g) -> Rect2: return Rect2(g.hud.size.x-274.,388.,168.,62.)

# The button, G or D-pad up. Returns true when the event is used up.
func summoned(g,e,tap:bool) -> bool:
 var asked=(e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_G) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_DPAD_UP)
 if not asked and not (tap and g.pad<0 and button(g).has_point(e.position)): return false
 if pad_id(g)<0: return false
 open(g)
 return true

func open(g):
 if g.hostiles.engaged():
  g.hostiles.say("FINISH THE FIGHT BEFORE YOU SWAP VEHICLES",2.5)
  return
 pad=pad_id(g)
 var v=g.rover
 stowed=null
 seated=v.active
 if v.placed and v.found(): stowed=g.rides.leave(g)
 before={"placed":v.placed,"kind":v.kind,"base":v.base,"yaw":v.yaw,"hull":v.hull,"wrecked":v.wrecked,"seat":v.active,"foot":g.walker.active}
 v.velocity=Vector3.ZERO
 opened=true
 g.state="VEHICLES"
 confirming=false
 status=""
 spot=parking(g)
 var docks:Dictionary=v.sea.DOCKS
 berth=[v.sea.dock(pad),docks[pad][2]] if docks.has(pad) else []
 shown=""
 selected=list().find(v.kind) if v.active else (0 if g.player==g.craft else maxi(0,list().find(v.kind) if v.placed and not v.wrecked else 0))
 g.walker.release(g)
 g.walker.capture(false)
 preview(g)

# Flat, dry, clear ground beside the pad, facing away from it. Roads come first.
func parking(g) -> Array:
 var p:Vector3=g.world_zones.pad_point(pad)
 p.y=g.walker.floor_at(g,p.x,p.z,maxf(g.height(p.x,p.z),0.)+1.2)
 var best=[]
 var least=INF
 for ring in [5.6,6.6,7.8,9.2,10.8,12.6,14.6,17.]:
  if ring*.35>=least: break
  for i in 20:
   var way=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/20.)
   var q=p+way*ring
   var y:float=g.walker.floor_at(g,q.x,q.z,p.y+.8)
   if y<.3 or absf(y-p.y)>2.2: continue
   q.y=y
   for turn in [0.,PI*.5,-PI*.5]:
    var heading=atan2(-way.x,-way.z)+turn
    var tilt=fits(g,q,heading)
    if tilt<0.: continue
    var f=Vector3.FORWARD.rotated(Vector3.UP,heading)
    var ahead=q+f*9.
    var score=ring*.35+tilt*6.+(0. if g.roads.deck(Vector2(ahead.x,ahead.z))>.05 else 1.6)+absf(turn)*.3
    # Room to pull away matters most.
    for step in [4.,8.]:
     if score>=least: break
     var c=q+f*step
     c.y=g.walker.floor_at(g,c.x,c.z,q.y+1.)
     if absf(c.y-q.y)>step*.6 or fits(g,c,heading)<0.: score+=6.
    if score<least:
     least=score
     best=[q,heading]
 return best

# Ground unevenness under a parked vehicle, or -1 when something is in the way.
func fits(g,q:Vector3,heading:float) -> float:
 var f=Vector3.FORWARD.rotated(Vector3.UP,heading)
 var side=f.cross(Vector3.UP)
 var low=INF
 var high=-INF
 for x in [-1.05,1.05]:
  for z in [-2.1,0.,2.1]:
   var c=q+side*x+f*z
   var y:float=g.walker.floor_at(g,c.x,c.z,q.y+.6)
   if y<.15: return -1.
   low=minf(low,y)
   high=maxf(high,y)
 if high-low>1.15: return -1.
 for z in [-1.3,0.,1.3]:
  var c=q+f*z
  if g.impacts.solids.push(c+Vector3.UP*.75,1.15,.1,1.)!=Vector3.ZERO: return -1.
  if g.walker.craft_gap(g,c)<1.5: return -1.
 for item in g.forest.trees_near(Vector2(q.x,q.z),4.6):
  if Vector2(item[0].origin.x-q.x,item[0].origin.z-q.z).length()<2.5+g.forest.trunk(item).x: return -1.
 for gun in g.guns: if gun.hp>0 and g.walker.flat(gun.node.position,q)<3.6: return -1.
 for crate in g.hangar.crates: if crate.visible and g.walker.flat(crate.position,q)<3.: return -1.
 return high-low

# Stand the vehicle under review beside the pad.
func preview(g):
 var id:String=list()[selected]
 if id==shown: return
 shown=id
 var at=place(id)
 showing=id!=CRAFT and (waiting(g,id) or not at.is_empty())
 if not showing or waiting(g,id): recall(g)
 else: g.rover.station(g,id,at[0],at[1])

func afloat(id:String) -> bool: return id!=CRAFT and Armory.VEHICLES[id].has("water")

func place(id:String) -> Array: return berth if afloat(id) else spot

# The same vehicle already stands at this pad.
func waiting(g,id:String) -> bool: return before.placed and before.kind==id and not before.wrecked and near_pad(g,before.base)

func near_pad(g,p:Vector3) -> bool:
 if afloat(before.kind): return not berth.is_empty() and g.walker.flat(berth[0],p)<g.rover.sea.AROUND+10.
 return g.walker.flat(g.world_zones.pad_point(pad),p)<AROUND+6.

# Put everything back as it was before the menu opened.
func recall(g):
 var v=g.rover
 if not before.placed:
  v.remove(g)
  return
 v.station(g,before.kind,before.base,before.yaw)
 v.hull=before.hull
 if before.wrecked:
  v.wrecked=true
  v.mount.hide()
  for node in [v.bodywork]+v.rolls: node.material_override=g.hostiles.kit.charred

func close(g):
 recall(g)
 if stowed and seated:
  g.rides.take(g,{"what":"ride","thing":stowed,"kind":stowed.kind})
  stowed=null
 if before.seat: g.rover.active=true
 opened=false
 confirming=false
 g.state=""

# Why the choice cannot be used now, or nothing.
func blocked(g,id:String) -> String:
 if id==CRAFT: return ""
 if afloat(id) and berth.is_empty(): return "NO WATER NEAR HERE"
 if g.world_zones.grade(id)>0: return "NO ROOM HERE" if place(id).is_empty() and not waiting(g,id) else ""
 var short:int=Armory.price(id,1)-g.world_zones.credits(g.stage)
 return "NEED %s CR"%g.atlas.comma(short) if short>0 else ""

func current(g,id:String) -> bool:
 return (id==CRAFT and g.player==g.craft) or (before.seat and before.kind==id)

func choose(g):
 var id:String=list()[selected]
 if blocked(g,id)!="": return
 if id!=CRAFT and g.world_zones.grade(id)==0:
  if not confirming:
   confirming=true
   return
  confirming=false
  g.world_zones.modules[id]=1
  if g.save_checkpoint()!=OK:
   g.world_zones.modules.erase(id)
   status="Could not save. No credits spent."
   return
 take(g,id)

# Leave the menu in the chosen vehicle. The other one stays parked.
func take(g,id:String):
 opened=false
 confirming=false
 g.state=""
 if id==CRAFT:
  if before.seat: g.rover.active=true
  bring(g)
  if g.player!=g.craft: g.walker.board(g)
  g.impacts.spin=maxf(g.impacts.spin,.10)
  return
 g.walker.active=false
 g.walker.rifle.hide()
 g.rides.recall(g,id)
 g.rover.enter(g)

# Fly the helicopter in to this pad when it stands somewhere else.
func bring(g):
 var p:Vector3=g.world_zones.pad_point(pad)
 if g.impacts.landed and g.walker.flat(g.craft.position,p)<AROUND: return
 var v=g.rover
 if v.placed and not v.water() and v.gap(Vector3(p.x,v.base.y,p.z))<4. and not spot.is_empty():
  var seat:bool=v.active
  var whole:float=v.hull
  v.station(g,v.kind,spot[0],spot[1])
  v.active=seat
  v.hull=whole
 var top:float=g.impacts.surface(g,Vector2(p.x,p.z),maxf(g.height(p.x,p.z),0.)+4.)
 g.craft.rotation=Vector3(0.,g.craft.rotation.y,0.)
 g.craft.position=Vector3(p.x,top+g.impacts.gear(g),p.z)
 g.impacts.deck=top
 g.impacts.landed=true
 g.impacts.settling=false
 g.impacts.heading=g.craft.rotation.y
 g.impacts.tilt=g.impacts.slope(g,g.craft.position)
 g.craft.basis=g.impacts.tilt*Basis(Vector3.UP,g.impacts.heading)
 g.craft.reset_physics_interpolation()

# ---- Input ----

func row(i:int) -> Rect2: return Rect2(24.,90.+i*(ROW+7.),512.,ROW)

func use_rect(g) -> Rect2: return Rect2(24.,g.hud.size.y-84.,330.,62.)

func back_rect(g) -> Rect2: return Rect2(366.,g.hud.size.y-84.,170.,62.)

func handle(g,e,tap:bool):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 var at:Vector2=e.position if tap else Vector2.INF
 if key in [KEY_ESCAPE,KEY_G] or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK] or back_rect(g).has_point(at):
  if confirming: confirming=false
  else: close(g)
  return
 if key in [KEY_UP,KEY_DOWN,KEY_W,KEY_S] or joy in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
  pick(g,posmod(selected+(-1 if key in [KEY_UP,KEY_W] or joy==JOY_BUTTON_DPAD_UP else 1),list().size()))
  return
 if key in [KEY_ENTER,KEY_E,KEY_SPACE] or joy==JOY_BUTTON_A or use_rect(g).has_point(at):
  choose(g)
  return
 for i in list().size(): if row(i).has_point(at): pick(g,i)

func pick(g,i:int):
 selected=i
 confirming=false
 status=""
 preview(g)

# ---- View ----

# Camera aim and offset: a slow look around whatever is under review.
func lens(g,dt:float) -> Array:
 sway+=dt
 var craft:bool=not showing
 var middle:Vector3=g.craft.position if craft else g.rover.base+Vector3.UP*1.1
 var heading:float=g.craft.rotation.y if craft else g.rover.yaw
 var out=Vector3(4.3,2.9,-6.4)*(1.42 if craft or afloat(list()[selected]) else 1.)
 out=out.rotated(Vector3.UP,heading+.42*sin(sway*.4))
 # Another side, when something stands in the way.
 for turn in [0.,-1.3,1.7,2.6,-2.6]:
  var way=out.rotated(Vector3.UP,turn)
  if g.impacts.solids.cast(middle+way.normalized()*3.,middle+way)<1.: continue
  out=way
  break
 var eye=middle+out
 eye.y=maxf(eye.y,maxf(g.height(eye.x,eye.z),0.)+.9)
 out=eye-middle
 # Sit in the open right part of the screen.
 var tall=out.length()*tan(deg_to_rad(42.)*.5)
 var wide:float=tall*g.hud.size.x/g.hud.size.y
 var ahead=-out.normalized()
 var right=ahead.cross(Vector3.UP).normalized()
 var shift:float=PANEL.size.x/g.hud.size.x
 return [middle-right*shift*wide,out]

func draw(g):
 var h=g.hud
 var a=g.atlas
 var z=g.world_zones
 h.draw_rect(Rect2(0.,0.,PANEL.size.x,h.size.y),GLASS)
 h.draw_rect(Rect2(PANEL.size.x-2.,0.,2.,h.size.y),a.EDGE)
 a.write(g,Vector2(24.,46.),"VEHICLES",30,Color.WHITE,false,a.bold)
 var place:String=z.pad_name(pad)
 a.write(g,Vector2(24.,76.),place.substr(0,1).to_upper()+place.substr(1),17,SOFT)
 var money:String=a.comma(z.credits(g.stage))+" CR"
 a.write(g,Vector2(536.-a.width(money,22,a.bold),48.),money,22,g.GOLD,false,a.bold)
 for i in list().size(): draw_row(g,i)
 var id:String=list()[selected]
 var y=90.+list().size()*(ROW+7.)+18.
 var about="Fast over any ground, with rockets. It waits at this pad while you drive." if id==CRAFT else Armory.VEHICLES[id].about
 for line in g.hangar.fold(a,about,17,512.):
  a.write(g,Vector2(24.,y),line,17,Color("d8e4e8"))
  y+=23.
 if id!=CRAFT: bars(g,id,Vector2(24.,y+4.))
 else: a.write(g,Vector2(24.,y+12.),"Change helicopters and parts at the HQ Hangar.",16,SOFT)
 var why=blocked(g,id)
 var note=status if status!="" else remark(g,id)
 if note!="": a.write(g,Vector2(24.,h.size.y-98.),note,16,g.GOLD)
 var words="CANCEL" if current(g,id) and why=="" else why
 if why=="" and not current(g,id):
  if id==CRAFT: words="FLY"
  elif z.grade(id)>0: words="DRIVE"
  else: words=("CONFIRM  %s CR" if confirming else "BUY  %s CR")%a.comma(Armory.price(id,1))
 elif why=="": words="KEEP FLYING" if id==CRAFT else "KEEP DRIVING"
 a.button(g,use_rect(g),words,"A" if why=="" else "",g.GOLD if why=="" else Color("22343c"),Color("14232a") if why=="" else Color("93a5ad"),20)
 a.button(g,back_rect(g),"CANCEL" if confirming else "BACK","B",Color("123641"),Color.WHITE)

func remark(g,id:String) -> String:
 if id==CRAFT: return ""
 if afloat(id):
  if berth.is_empty(): return "Start it from a pad near the sea or a river."
  var far:float=g.walker.flat(berth[0],g.world_zones.pad_point(pad))
  return "It is moored by the teal light, %s from this pad."%g.distance_text(far)
 return "This island is small. Roads start at the mainland pads." if pad<g.WorldZones.FIRST_SURVEY else ""

func draw_row(g,i:int):
 var a=g.atlas
 var id:String=list()[i]
 var box=row(i)
 var active=i==selected
 var mine:bool=id==CRAFT or g.world_zones.grade(id)>0
 a.plate(g,box,Color(1.,.74,.35,.13) if active else Color(1.,1.,1.,.05),g.GOLD if active else Color(1.,1.,1.,.12))
 if current(g,id): g.hud.draw_rect(Rect2(box.position,Vector2(6.,box.size.y)),TEAL)
 var hue:Color=g.GOLD if active else (TEAL if current(g,id) else Color("8fc3cc"))
 figure(g,id,box.position+Vector2(66.,box.size.y*.5),hue)
 a.write(g,box.position+Vector2(128.,28.),name_of(g,id),22,Color.WHITE if mine else Color("d3dee2"),false,a.bold)
 var tag="IN USE" if current(g,id) else ("YOURS" if mine else a.comma(Armory.price(id,1))+" CR")
 a.write(g,box.position+Vector2(128.,50.),tag,15,TEAL if current(g,id) else (SOFT if mine else g.GOLD),false,a.bold)

# Side views drawn with a few strokes.
func figure(g,id:String,c:Vector2,hue:Color):
 var h=g.hud
 if id==CRAFT:
  h.draw_colored_polygon(PackedVector2Array([c+Vector2(-34.,2.),c+Vector2(-24.,-10.),c+Vector2(0.,-12.),c+Vector2(10.,-5.),c+Vector2(40.,-7.),c+Vector2(40.,-2.),c+Vector2(8.,8.),c+Vector2(-26.,10.)]),hue)
  h.draw_line(c+Vector2(-42.,-19.),c+Vector2(34.,-19.),hue,2.5,true)
  h.draw_line(c+Vector2(-5.,-19.),c+Vector2(-5.,-11.),hue,3.,true)
  h.draw_line(c+Vector2(40.,-16.),c+Vector2(40.,4.),hue,3.,true)
  h.draw_line(c+Vector2(-28.,17.),c+Vector2(10.,17.),hue,2.5,true)
  for x in [-18.,2.]: h.draw_line(c+Vector2(x,9.),c+Vector2(x,17.),hue,2.,true)
  return
 if id=="petrel":
  h.draw_colored_polygon(PackedVector2Array([c+Vector2(-46.,-5.),c+Vector2(-36.,-3.),c+Vector2(42.,-1.),c+Vector2(42.,8.),c+Vector2(36.,14.),c+Vector2(-26.,14.),c+Vector2(-40.,5.)]),hue)
  h.draw_colored_polygon(PackedVector2Array([c+Vector2(-4.,-3.),c+Vector2(0.,-15.),c+Vector2(9.,-15.),c+Vector2(12.,-3.)]),hue)
  h.draw_line(c+Vector2(0.,-15.),c+Vector2(5.,-23.),hue,2.5,true)
  h.draw_line(c+Vector2(30.,-2.),c+Vector2(26.,-22.),hue,2.5,true)
  h.draw_line(c+Vector2(22.,-22.),c+Vector2(31.,-22.),hue,4.,true)
  h.draw_line(c+Vector2(-22.,-4.),c+Vector2(-22.,-13.),hue,4.,true)
  h.draw_line(c+Vector2(-18.,-14.),c+Vector2(-42.,-15.),hue,3.,true)
  h.draw_rect(Rect2(c+Vector2(41.,-9.),Vector2(8.,15.)),hue)
  h.draw_line(c+Vector2(-37.,4.),c+Vector2(42.,5.),Color("081e27"),2.,true)
  for k in 4: h.draw_arc(c+Vector2(-34.+k*23.,21.),11.,PI*1.2,PI*1.8,8,Color(hue,.6),2.,true)
  return
 var outline={
  "badger":[[-38.,10.],[-38.,-3.],[-17.,-6.],[-9.,-20.],[32.,-20.],[35.,-5.],[37.,-4.],[37.,10.]],
  "drover":[[-43.,11.],[-40.,-5.],[-21.,-8.],[-15.,-23.],[38.,-23.],[41.,-6.],[42.,-5.],[42.,11.]],
  "mule":[[-44.,7.],[-44.,-6.],[-25.,-9.],[-16.,-24.],[8.,-24.],[10.,-14.],[43.,-14.],[43.,7.]]}[id]
 var points=PackedVector2Array()
 for p in outline: points.append(c+Vector2(p[0],p[1]))
 h.draw_colored_polygon(points,hue)
 var ink=Color("081e27")
 var glass={"badger":[[-12.,-7.],[-6.,-17.],[8.,-17.],[8.,-7.]],"drover":[[-16.,-9.],[-12.,-19.],[6.,-19.],[6.,-9.]],"mule":[[-18.,-10.],[-12.,-20.],[4.,-20.],[4.,-10.]]}[id]
 points=PackedVector2Array()
 for p in glass: points.append(c+Vector2(p[0],p[1]))
 h.draw_colored_polygon(points,ink)
 var r={"badger":9.,"drover":10.,"mule":11.5}[id]
 for x in ([-23.,23.] if id!="mule" else [-27.,27.]):
  h.draw_circle(c+Vector2(x,12.),r+2.5,ink)
  h.draw_circle(c+Vector2(x,12.),r,hue)
  h.draw_circle(c+Vector2(x,12.),r*.42,ink)
 var top={"badger":Vector2(13.,-25.),"drover":Vector2(6.,-28.),"mule":Vector2(26.,-27.)}[id]
 h.draw_line(c+top,c+top+Vector2(-24.,-1.),hue,3.,true)
 h.draw_line(c+top,c+top+Vector2(2.,8.),hue,5.,true)

func bars(g,id:String,p:Vector2):
 var words:Array=Armory.VEHICLES[id].get("bars",Armory.DRIVES)
 for i in words.size():
  var at=p+Vector2(266.*(i%2),24.*floori(i/2.))
  g.atlas.write(g,at+Vector2(0.,10.),words[i],16,Color("d8e4e8"))
  var bar=Rect2(at.x+84.,at.y,162.,10.)
  g.hud.draw_rect(bar,Color(1.,1.,1.,.10))
  g.hud.draw_rect(Rect2(bar.position,Vector2(bar.size.x*Armory.VEHICLES[id].rating[i],bar.size.y)),TEAL)

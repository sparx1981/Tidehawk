extends RefCounted

const Zones=preload("res://world_zones.gd")
const HOLD=1.65
const RANGE=20.
const REACH=2.3
const CEILING=8.
const ROWS=["cooling","composite","high_ground"]
const TITLES=["Fast cooling","Composite armor","High Ground"]
const EFFECTS=["Cannon interval    0.13 s  →  0.09 s","Flak damage    8  →  6  per hit","2× cannon damage from 8 m above target"]
const PANEL=Color("102f3a")
const INK=Color("081e27")
const MUTED=Color("afc7cc")
var crates=[]
var hold=0.
var target=-1
var opened=false
var selected=0
var confirming=false
var status=""
var banner=""
var until=0.
var balance=0

func build(g):
 for q in Zones.CACHE_POINTS:
  var base=Vector3(q.x,g.height(q.x,q.y),q.y)
  g.meadow.reserve([q],1.75)
  g.contact.stamp(base,Vector2(.92,.73),.4,.55,false)
  var box=Node3D.new()
  g.add_child(box)
  box.position=base
  crates.append(box)
  g.part(box,Vector3.UP*.38,Vector3(1.32,.86,1.02),"a65b19")
  g.part(box,Vector3.UP*.81,Vector3(1.4,.16,1.08),"ffb532")
  for x in [-.45,.45]:
   g.part(box,Vector3(x,.44,0.),Vector3(.12,.94,1.10),"303d40")
  g.part(box,Vector3.UP*.905,Vector3(.42,.03,.42),"ffce60",0,true)

func restore(g):
 for i in crates.size():
  crates[i].visible=not g.world_zones.collected_caches.has(Zones.CACHE_IDS[i])
 balance=g.world_zones.credits(g.stage)
 reset_hover()

func reset_hover():
 hold=0.
 target=-1

func saved(g):
 var current=g.world_zones.credits(g.stage)
 if current>balance:
  banner="+%d CR    /    %d CR TOTAL" % [current-balance,current]
  until=g.timer+3.
 balance=current

func advance(g,dt:float):
 var z=g.world_zones
 var p=Vector2(g.craft.position.x,g.craft.position.z)
 for i in crates.size():
  var id=Zones.CACHE_IDS[i]
  if z.collected_caches.has(id): continue
  var q:Vector2=Zones.CACHE_POINTS[i]
  var distance=p.distance_to(q)
  if distance>RANGE: continue
  if not z.found_caches.has(id):
   z.found_caches[id]=true
   g.save_checkpoint()
   banner="CACHE FOUND    /    "+Zones.CACHE_NAMES[i].to_upper()
   until=g.timer+3.
  if distance>REACH: continue
  if target!=i: hold=0.
  target=i
  var altitude=g.craft.position.y-g.atmosphere.ground_at(p)
  if g.speed.length()>=3. or altitude>CEILING or altitude<0.:
   hold=0.
   return
  hold+=dt
  if hold<HOLD: return
  var pin=z.waypoint
  if pin is Vector2 and pin.is_equal_approx(q): z.waypoint=null
  z.collected_caches[id]=true
  if g.save_checkpoint()!=OK:
   z.collected_caches.erase(id)
   z.waypoint=pin
   banner="SAVE FAILED    /    RETRY PICKUP"
  else:
   crates[i].hide()
   banner="SUPPLY CACHE    /    +350 CR    +1 BLUEPRINT"
  until=g.timer+4.
  break
 reset_hover()

func at_base(g) -> bool:
 return g.world_zones.service_pad_at(g.craft.position,g.stage)==0 and g.speed.length()<3. and g.shots.is_empty() and g.weapons.missiles.is_empty()

func blocked(g,id:String) -> String:
 var z=g.world_zones
 if z.cannon_perk==id or (id=="composite" and z.installed.has(id)): return "INSTALLED"
 if id=="high_ground" and z.run_best_ms==0: return "WIN HERON RUN"
 if not at_base(g): return "HQ ONLY"
 if id=="high_ground" or z.installed.has(id): return ""
 if id=="composite" and z.blueprints()<1: return "NEED BLUEPRINT"
 if z.credits(g.stage)<Zones.PRICES[id]: return "NEED CREDITS"
 return ""

func activate(g):
 var id=ROWS[selected]
 if blocked(g,id)!="":
  confirming=false
  return
 if not confirming:
  confirming=true
  return
 confirming=false
 var z=g.world_zones
 var prior=z.cannon_perk
 var buying=id!="high_ground" and not z.installed.has(id)
 if buying: z.installed[id]=true
 if id!="composite": z.cannon_perk=id
 if g.save_checkpoint()!=OK:
  if buying: z.installed.erase(id)
  z.cannon_perk=prior
  status="Could not save. No resources spent."
 else:
  status=TITLES[selected]+" installed."

func button() -> Rect2:
 return Rect2(58,44,234,60)

func back(g) -> Rect2:
 return Rect2(g.hud.size.x*.5+320.,50.,190.,56.)

func row(g,i:int) -> Rect2:
 return Rect2(g.hud.size.x*.5-510.,214.+i*116.,1020.,104.)

func handle(g,e,tap):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 if key in [KEY_ESCAPE,KEY_H] or joy in [JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_BACK] or (tap and back(g).has_point(e.position)):
  if not confirming: opened=false
  confirming=false
  status=""
  return
 if key in [KEY_UP,KEY_DOWN] or joy in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
  selected=posmod(selected+(-1 if key==KEY_UP or joy==JOY_BUTTON_DPAD_UP else 1),ROWS.size())
  confirming=false
  status=""
 elif key==KEY_ENTER or joy==JOY_BUTTON_A:
  activate(g)
 elif tap:
  for i in ROWS.size():
   if row(g,i).has_point(e.position):
    if selected!=i: confirming=false
    selected=i
    status=""
    activate(g)
    return

func draw(g):
 var h=g.hud
 var z=g.world_zones
 var x=h.size.x*.5-510.
 h.draw_rect(Rect2(Vector2.ZERO,h.size),INK)
 g.label(Vector2(x,65),"TIDEHAWK ATOLL    /    AIRFRAME SERVICES",16,g.BLUE)
 g.label(Vector2(x,114),"HQ HANGAR",40)
 h.draw_rect(back(g),PANEL)
 g.label(back(g).get_center()+Vector2(0,6),"CANCEL  /  B" if confirming else "BACK  /  B",18,Color.WHITE,true)
 h.draw_rect(Rect2(x,133,1020,62),PANEL)
 for i in 3:
  var value=[str(z.credits(g.stage)),str(z.blueprints()),"%d / %d"%[z.collected_caches.size(),crates.size()]][i]
  var px=x+26+i*340
  g.label(Vector2(px,171),["CREDITS","BLUEPRINTS","CACHES"][i],17,MUTED)
  g.label(Vector2(px+153,174),value,27,g.GOLD if i==0 else g.BLUE)
 for i in ROWS.size():
  var r=row(g,i)
  var id=ROWS[i]
  var lock=blocked(g,id)
  var active=selected==i
  var hue=g.GOLD if active else g.BLUE
  h.draw_rect(r,Color("183f49") if active else PANEL)
  if active: h.draw_rect(r,hue,false,2.)
  var c=r.position+Vector2(62,52)
  if i==0:
   for j in 4:
    var a=c+Vector2(-26+j*14,18)
    h.draw_line(a,a+Vector2(11,-36),hue,7.,true)
  elif i==2:
   for step in [-6,11]:
    var v=c+Vector2(0,step)
    h.draw_polyline(PackedVector2Array([v+Vector2(-21,7),v+Vector2(0,-9),v+Vector2(21,7)]),hue,5.,true)
  else:
   var pts=PackedVector2Array()
   for p in [Vector2(0,-26),Vector2(23,-17),Vector2(18,12),Vector2(0,28),Vector2(-18,12),Vector2(-23,-17),Vector2(0,-26)]: pts.append(c+p)
   h.draw_polyline(pts,hue,4.,true)
   h.draw_line(c+Vector2(0,-24),c+Vector2(0,25),hue,3.)
  g.label(r.position+Vector2(118,43),TITLES[i],26)
  g.label(r.position+Vector2(118,76),EFFECTS[i],18,MUTED)
  if lock!="INSTALLED":
   var cost="UNLOCKED"
   if id=="high_ground": cost="HERON RUN" if z.run_best_ms==0 else "BEST  %.2f s"%(z.run_best_ms*.001)
   elif not z.installed.has(id): cost=str(Zones.PRICES[id])+" CR"+("  +  1 BP" if i else "")
   g.label(r.position+Vector2(563,59),cost,18,g.GOLD)
  var action=Rect2(r.position+Vector2(772,23),Vector2(222,58))
  h.draw_rect(action,INK)
  var caption=lock if lock!="" else ("CONFIRM  /  A" if active and confirming else "INSTALL  /  A")
  g.label(action.get_center()+Vector2(0,6),caption,17,g.BLUE if lock=="INSTALLED" else hue,true)
 var hint="Tap a module or use D-pad and A. Confirm to install."
 if not at_base(g): hint="Slow to a hover at Tidehawk Atoll after combat to install modules."
 if confirming:
  var free=selected==2 or z.installed.has(ROWS[selected])
  hint=("Equip "+TITLES[selected]+" for free?" if free else "Purchase "+TITLES[selected]+"?")+"   A to confirm, B to cancel."
 if status!="": hint=status
 g.label(Vector2(x,585),hint,19,g.GOLD)
 h.draw_line(Vector2(x,606),Vector2(x+1020,606),PANEL,2.)
 g.label(Vector2(x,636),"One cannon perk at a time. Switch free at HQ. Find the Heron Run on the regional map.",18,MUTED)
 g.label(Vector2(x,671),"Search the western farms and marsh for amber crates. Hover below 8 m for 350 CR and 1 blueprint.",18,g.BLUE)

func icon(g,p:Vector2,done=false):
 var color=Color("758788") if done else g.GOLD
 g.hud.draw_rect(Rect2(p-Vector2(9,8),Vector2(18,16)),INK)
 g.hud.draw_rect(Rect2(p-Vector2(7,6),Vector2(14,12)),color)
 g.hud.draw_rect(Rect2(p-Vector2(2,6),Vector2(4,12)),INK)

func flight_hud(g,radar:Vector2):
 var p=Vector2(g.craft.position.x,g.craft.position.z)
 for i in crates.size():
  if not crates[i].visible or not g.world_zones.found_caches.has(Zones.CACHE_IDS[i]): continue
  var offset=Zones.CACHE_POINTS[i]-p
  if offset.length()<40.: icon(g,radar+offset*1.65)
  var point=crates[i].position+Vector3.UP*1.7
  if offset.length()<=RANGE and i!=target and not g.cam.is_position_behind(point):
   var screen=g.cam.unproject_position(point)
   if screen.y>152.: icon(g,screen)
 if target<0 and g.timer>=until: return
 var center=Vector2(g.hud.size.x*.5,129)
 var msg=banner
 if target>=0: msg="HOLD STEADY    /    SUPPLY CACHE" if hold>0. else "HOVER BELOW 8 m    /    SUPPLY CACHE"
 g.hud.draw_rect(Rect2(center-Vector2(208,19),Vector2(416,38)),INK)
 g.label(center+Vector2(0,6),msg,16,g.GOLD,true)
 if hold>0.: g.hud.draw_rect(Rect2(center+Vector2(-208,16),Vector2(416*hold/HOLD,4)),g.BLUE)

func selected_cache(g) -> int:
 if not g.regional_chart or g.map_selection>=0: return -1
 for i in crates.size():
  if g.world_zones.found_caches.has(Zones.CACHE_IDS[i]) and g.chart_cursor.is_equal_approx(Zones.CACHE_POINTS[i]): return i
 return -1

func cycle(g):
 var current=selected_cache(g)
 for n in crates.size():
  var i=(current+n+1)%crates.size()
  if g.world_zones.found_caches.has(Zones.CACHE_IDS[i]):
   g.map_selection=-1
   g.chart_cursor=Zones.CACHE_POINTS[i]
   g.chart_zoom=maxf(3.,g.chart_zoom)
   g.chart_pan=g.chart_cursor-g.chart_bounds().get_center()
   g.bound_chart_pan()
   return

func chart_icons(g,touch=null) -> bool:
 if not g.regional_chart or g.chart_zoom<2.: return false
 for i in crates.size():
  var id=Zones.CACHE_IDS[i]
  if not g.world_zones.found_caches.has(id): continue
  var pos=g.chart_screen(Zones.CACHE_POINTS[i])
  if not g.map_chart_rect().grow(-12.).has_point(pos): continue
  if touch==null: icon(g,pos,g.world_zones.collected_caches.has(id))
  elif pos.distance_to(touch)<12.:
   g.map_selection=-1
   g.chart_cursor=Zones.CACHE_POINTS[i]
   return true
 return false

extends RefCounted

const Zones=preload("res://world_zones.gd")
# Supply caches in the field, and the workshop at Tidehawk Atoll.
const HOLD=1.65
const RANGE=20.
const REACH=2.3
const CEILING=8.
const Armory=Zones.Armory
const INK=Color("081e27")
const GLASS=Color(.024,.063,.086,.95)
const SOFT=Color("a9bdc4")
const TEAL=Color("5fe0bd")
const SLOT_NAMES={"ammo":"AMMO","extra":"EXTRA","armor":"ARMOR","defense":"DEFENSE"}
# Names that fit the strip at the bottom.
const SHORT={"ap":"Piercing","emp":"EMP","cooling":"Cooling","splash":"Splash","racks":"Racks","composite":"Composite","reactive":"Reactive","smoke":"Smoke","jammer":"Jammer"}
const RULES={"ammo":"one kind of ammo","extra":"two extras","armor":"one armor part","defense":"one defense","paint":"one paint job","craft":"one helicopter","crew":"one crew"}
var crates=[]
var hold=0.
var target=-1
var opened=false
var tab=0
var selected=0
var trial=false            # Look at the Little Bird with soldiers before buying it.
var confirming=false
var status=""
var sway=0.
var side=0.                # Where the camera stands, clear of trees.
var parked=Vector3.INF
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
  g.hostiles.kit.piece(box,"cache",Vector3.DOWN*.04)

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
 var p=Vector2(g.player.position.x,g.player.position.z)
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
  if distance>REACH+(1.4 if g.rover.active else 0.): continue
  if target!=i: hold=0.
  target=i
  var altitude=g.player.position.y-g.atmosphere.ground_at(p)
  if (g.speed.length()>=3. and g.flying()) or altitude>CEILING or altitude<-1.:
   hold=0.
   return
  hold+=dt*(1. if g.flying() else 2.5)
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

# ---- Workshop ----

func items() -> Array: return Armory.in_slot(Armory.TABS[tab][0])

func item() -> String: return items()[selected]

func show_item(id:String):
 for i in Armory.TABS.size(): if Armory.TABS[i][0]==Armory.ITEMS[id].slot: tab=i
 selected=items().find(id)
 confirming=false
 status=""

# Why the next level cannot be bought, or nothing when it can.
func blocked(g,id:String) -> String:
 var z=g.world_zones
 var level:int=z.grade(id)
 if level==Armory.top(id): return "FULLY UPGRADED"
 if id=="high_ground" and level==0: return "WIN HERON RUN"
 if not at_base(g): return "HQ ONLY"
 if level==0 and Armory.ITEMS[id].has("blueprint") and z.blueprints()<1: return "NEEDS A BLUEPRINT"
 if z.credits(g.stage)<Armory.price(id,level+1): return "NEED %s CR"%g.atlas.comma(Armory.price(id,level+1)-z.credits(g.stage))
 return ""

# Swapping parts already owned is free, but only at base.
func swap(g,id:String):
 var z=g.world_zones
 var aircraft:bool=Armory.ITEMS[id].slot=="craft"
 if z.grade(id)==0 or not at_base(g) or (aircraft and z.fitted(id)): return
 var before=z.loadout.duplicate(true)
 var out=""
 var fitting:bool=not z.fitted(id)
 if fitting: out=z.fit(id)
 else: z.unfit(id)
 if g.save_checkpoint()!=OK:
  z.loadout=before
  status="Could not save. Nothing changed."
  return
 g.rockets=mini(g.rockets,Armory.rockets(z))
 if aircraft:
  status="You now fly the %s."%name_of(id).to_lower()
  return
 status=name_of(id)+(" fitted." if fitting else " removed.")
 if out!="": status+=" "+name_of(out)+" came off to make room."

# The first press asks, the second buys. A new part is fitted at once.
func buy(g,id:String):
 if blocked(g,id)!="":
  confirming=false
  return
 if not confirming:
  confirming=true
  status=""
  return
 confirming=false
 var z=g.world_zones
 var before=[z.modules.duplicate(),z.loadout.duplicate(true)]
 var level:int=z.grade(id)+1
 z.modules[id]=level
 var out:String=z.fit(id) if level==1 else ""
 if id=="little" and trial: z.fit("squad")
 if g.save_checkpoint()!=OK:
  z.modules=before[0]
  z.loadout=before[1]
  status="Could not save. No credits spent."
  return
 g.rockets=mini(g.rockets,Armory.rockets(z))
 status="%s level %d is yours."%[name_of(id),level] if level>1 else name_of(id)+" bought and fitted."
 if Armory.ITEMS[id].slot=="craft": status="The %s is yours. You fly it now."%name_of(id).to_lower()
 elif out!="": status+=" "+name_of(out)+" came off to make room."

# The helicopter to show: the one under review, or the one in use.
func model(g) -> String:
 return item() if opened and Armory.TABS[tab][0]=="craft" else Armory.flying(g.world_zones)

# The paint to show: the one under review, or the one fitted.
func coat(g) -> String:
 return item() if opened and Armory.TABS[tab][0]=="paint" else Armory.paint(g.world_zones)

# Whether the helicopter on show has soldiers on its benches.
func squad(g) -> bool:
 if model(g)!="little": return false
 return not g.world_zones.loadout.crew.is_empty() if g.world_zones.grade("little")>0 else trial

# Guns or soldiers for the Little Bird. Changing is free, but only at base.
func seat(g,on:bool):
 var z=g.world_zones
 confirming=false
 if z.grade("little")==0:
  trial=on
  return
 if on==squad(g) or not at_base(g): return
 if on: z.fit("squad")
 else: z.unfit("squad")
 if g.save_checkpoint()!=OK:
  if on: z.unfit("squad")
  else: z.fit("squad")
  status="Could not save. Nothing changed."
  return
 g.rockets=Armory.rockets(z) if z.fitted("little") else g.rockets
 status="Four soldiers climb aboard." if on else "Miniguns and rockets fitted."

func name_of(id:String) -> String: return Armory.ITEMS[id].name

# ---- Layout ----

func button() -> Rect2: return Rect2(58,44,234,60)

func back(g) -> Rect2: return Rect2(g.hud.size.x-194.,12.,170.,52.)

func tab_rect(i:int) -> Rect2:
 var wide=680./Armory.TABS.size()
 return Rect2(24.+i*wide,88.,wide-6.,50.)

# Up to five rows share the space above the fitted strip.
func row(_g,i:int) -> Rect2:
 var pitch=minf(98.,440./items().size())
 return Rect2(24.,150.+i*pitch,674.,pitch-8.)

func slot_rect(i:int) -> Rect2:
 var count=sockets().size()
 var wide=(674.+8.)/count
 return Rect2(24.+i*wide,626.,wide-8.,78.)

func card(g) -> Rect2: return Rect2(g.hud.size.x-552.,426.,528.,278.)

func fit_rect(g) -> Rect2: return Rect2(card(g).position+Vector2(18.,202.),Vector2(236.,60.))

func buy_rect(g) -> Rect2: return Rect2(card(g).position+Vector2(270.,202.),Vector2(240.,60.))

# The open part of the screen, where the helicopter shows.
func window(g) -> Rect2: return Rect2(722.,BAR,g.hud.size.x-722.,350.)

# The two ways to fly the Little Bird, under its picture.
func chip(g,i:int) -> Rect2:
 var open=window(g)
 return Rect2(open.get_center().x-256.+i*260.,open.end.y-58.,252.,46.)

const BAR=76.

# Every place a part can go, as [slot, index in that slot].
func sockets() -> Array:
 var list=[]
 for slot in Armory.SLOTS:
  if slot in ["paint","craft","crew"]: continue # The live view shows these.
  for i in Armory.SLOTS[slot]: list.append([slot,i])
 return list

# Camera place and aim that put the helicopter in the open part of the screen.
func view(g,craft:Vector3,dt:float) -> Array:
 if not g.preferences.calm(): sway+=dt
 if craft.distance_to(parked)>2.:
  parked=craft
  side=open_side(g,craft)
 return frame(g,craft,side+.3*sin(sway*.35))

# The direction with the fewest trees in front of the helicopter, near the usual one.
func open_side(g,craft:Vector3) -> float:
 var best=0.
 var least=INF
 for turn in [0.,.45,-.45,.9,-.9,1.4,-1.4,2.,-2.,2.6,-2.6]:
  var shot=frame(g,craft,turn)
  var eye:Vector3=shot[0]+shot[1]
  var line=Vector2(eye.x-craft.x,eye.z-craft.z)
  var cost=absf(turn)*.12
  for item in g.forest.trees_near(Vector2(craft.x+eye.x,craft.z+eye.z)*.5,line.length()*.5+6.):
   var tree:Vector3=item[0].origin
   var t=clampf(Vector2(tree.x-craft.x,tree.z-craft.z).dot(line)/line.length_squared(),0.,1.)
   if tree.y+10.<lerpf(craft.y,eye.y,t): continue # It passes below.
   cost+=1.-smoothstep(3.,8.,Vector2(tree.x-craft.x,tree.z-craft.z).distance_to(line*t))
  if cost<least:
   least=cost
   best=turn
 return best

func frame(g,craft:Vector3,turn:float) -> Array:
 var offset=Vector3(11.5,8.4,-16.4).rotated(Vector3.UP,turn)*maxf(1.,660./window(g).size.x)*clampf(g.airframe.current().span/8.6,.90,1.28)
 var tall=offset.length()*tan(deg_to_rad(g.cam.fov)*.5)
 var wide=tall*g.hud.size.x/g.hud.size.y
 var middle=window(g).get_center()/g.hud.size*2.-Vector2.ONE
 var ahead=-offset.normalized()
 var right=ahead.cross(Vector3.UP).normalized()
 var focus=craft-right*middle.x*wide+right.cross(ahead)*middle.y*tall
 return [focus,offset]

# ---- Input ----

func turn_page(g,step:int):
 tab=posmod(tab+step,Armory.TABS.size())
 settle(g)

# Start each page on the part in use.
func settle(g):
 selected=0
 for i in items().size(): if g.world_zones.fitted(items()[i]): selected=i
 confirming=false
 status=""

func handle(g,e,tap):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 var at:Vector2=e.position if tap else Vector2.INF
 if key in [KEY_ESCAPE,KEY_H] or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK] or back(g).has_point(at):
  if not confirming: opened=false
  confirming=false
  status=""
  return
 if key in [KEY_LEFT,KEY_RIGHT] or joy in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
  turn_page(g,-1 if key==KEY_LEFT or joy in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_LEFT] else 1)
  return
 if key in [KEY_UP,KEY_DOWN] or joy in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
  selected=posmod(selected+(-1 if key==KEY_UP or joy==JOY_BUTTON_DPAD_UP else 1),items().size())
  confirming=false
  status=""
  return
 var id=item()
 if key==KEY_ENTER or joy==JOY_BUTTON_A:
  if confirming or g.world_zones.grade(id)==0: buy(g,id)
  else: swap(g,id)
 elif key==KEY_U or joy==JOY_BUTTON_X or buy_rect(g).has_point(at): buy(g,id)
 elif id=="little" and (key==KEY_T or joy==JOY_BUTTON_Y): seat(g,not squad(g))
 elif id=="little" and (chip(g,0).has_point(at) or chip(g,1).has_point(at)): seat(g,chip(g,1).has_point(at))
 elif fit_rect(g).has_point(at):
  confirming=false
  swap(g,id)
 elif tap:
  for i in Armory.TABS.size(): if tab_rect(i).has_point(at) and i!=tab: turn_page(g,i-tab)
  for i in items().size():
   if row(g,i).has_point(at): show_item(items()[i])
  for i in sockets().size():
   if not slot_rect(i).has_point(at): continue
   var socket=sockets()[i]
   var held:Array=g.world_zones.loadout[socket[0]]
   if socket[1]<held.size(): show_item(held[socket[1]])
   else: show_item(Armory.in_slot(socket[0])[0])

# ---- Drawing ----

func draw(g):
 var h=g.hud
 var a=g.atlas
 var z=g.world_zones
 h.draw_rect(Rect2(0.,0.,h.size.x,BAR),GLASS)
 h.draw_rect(Rect2(0.,BAR-2.,h.size.x,2.),a.EDGE)
 h.draw_rect(Rect2(0.,BAR,712.,h.size.y-BAR),GLASS)
 a.write(g,Vector2(24.,48.),"HQ HANGAR",30,Color.WHITE,false,a.bold)
 var x=246.
 for pair in [["CREDITS",a.comma(z.credits(g.stage)),g.GOLD],["BLUEPRINTS",str(z.blueprints()),g.BLUE],["CACHES","%d / %d"%[z.collected_caches.size(),crates.size()],Color.WHITE]]:
  a.write(g,Vector2(x,46.),pair[0],15,SOFT)
  x+=a.width(pair[0],15)+10.
  a.write(g,Vector2(x,48.),pair[1],25,pair[2],false,a.bold)
  x+=a.width(pair[1],25,a.bold)+34.
 a.button(g,back(g),"CANCEL" if confirming else "BACK","B",Color("123641"),Color.WHITE)
 for i in Armory.TABS.size():
  a.button(g,tab_rect(i),Armory.TABS[i][1],"",Color("1d5564") if i==tab else Color("0e2a34"),Color.WHITE if i==tab else SOFT)
 for i in items().size(): draw_row(g,items()[i],row(g,i),i==selected)
 a.write(g,Vector2(26.,611.),status if status!="" else hint(g),17,g.GOLD if status!="" else SOFT)
 for i in sockets().size(): draw_socket(g,sockets()[i],slot_rect(i))
 if Armory.TABS[tab][0] in ["paint","craft"] and not z.fitted(item()): a.write(g,Vector2(window(g).get_center().x,BAR+34.),"PREVIEW",18,Color.WHITE,true,a.bold,6)
 if item()=="little":
  for i in 2:
   var on:bool=squad(g)==(i==1)
   a.button(g,chip(g,i),["GUNS AND ROCKETS","FOUR SOLDIERS"][i],"" if on else "Y",Color("1d6a62") if on else Color("0e2a34"),Color.WHITE if on else SOFT,17)
 draw_card(g)

func hint(g) -> String:
 if not at_base(g): return "Slow to a hover over Tidehawk Atoll to change parts."
 if Armory.TABS[tab][0]=="craft": return "Every part and paint job you own fits every helicopter."
 return "You can fit %s at a time. Swapping is free."%RULES[Armory.TABS[tab][0]]

func pips(g,id:String,p:Vector2,size:float):
 var level:int=g.world_zones.grade(id)
 for i in Armory.top(id):
  var box=Rect2(p+Vector2(i*(size*2.2),0.),Vector2(size*1.8,size*.62))
  g.hud.draw_rect(box,TEAL if i<level else Color(1.,1.,1.,.10))
  if i>=level: g.hud.draw_rect(box,Color(1.,1.,1.,.28),false,1.)

func draw_row(g,id:String,box:Rect2,active:bool):
 var a=g.atlas
 var z=g.world_zones
 var level:int=z.grade(id)
 var fitted:bool=z.fitted(id)
 a.plate(g,box,Color(1.,.74,.35,.13) if active else Color(1.,1.,1.,.05),g.GOLD if active else Color(1.,1.,1.,.12))
 if fitted: g.hud.draw_rect(Rect2(box.position,Vector2(6.,box.size.y)),TEAL)
 glyph(g,id,box.position+Vector2(52.,box.size.y*.5),1.,g.GOLD if active else (TEAL if fitted else Color("8fc3cc")))
 a.write(g,box.position+Vector2(98.,38.),name_of(id),22,Color.WHITE if level>0 else Color("d3dee2"),false,a.bold)
 a.write(g,box.position+Vector2(98.,66.),Armory.ITEMS[id].levels[maxi(0,level-1)],16,SOFT)
 var side=box.end.x-196.
 var tag=("IN USE" if Armory.ITEMS[id].slot=="craft" else "FITTED") if fitted else ("OWNED" if level>0 else ("HERON RUN" if id=="high_ground" else a.comma(Armory.price(id,1))+" CR"))
 a.write(g,Vector2(side,box.position.y+37.),tag,17,TEAL if fitted else (Color.WHITE if level>0 else g.GOLD),false,a.bold)
 if level==0 and Armory.ITEMS[id].has("blueprint"): a.write(g,Vector2(side+a.width(tag,17,a.bold)+8.,box.position.y+37.),"+ 1 BP",15,g.BLUE,false,a.bold)
 if Armory.top(id)>1: pips(g,id,Vector2(side,box.position.y+53.),20.)

func draw_socket(g,socket:Array,box:Rect2):
 var a=g.atlas
 var held:Array=g.world_zones.loadout[socket[0]]
 var id:String=held[socket[1]] if socket[1]<held.size() else ""
 a.plate(g,box,Color(.37,.88,.74,.12) if id!="" else Color(1.,1.,1.,.04),Color(TEAL,.55) if id!="" else Color(1.,1.,1.,.18))
 var many:bool=Armory.SLOTS[socket[0]]>1
 a.write(g,box.position+Vector2(12.,24.),SLOT_NAMES[socket[0]]+(" %d"%(socket[1]+1) if many else ""),14,SOFT,false,a.bold)
 if id!="": glyph(g,id,Vector2(box.end.x-26.,box.position.y+24.),.52,TEAL)
 var text=SHORT.get(id,name_of(id)) if id!="" else ("Standard" if socket[0]=="ammo" else "Empty")
 var size=17
 while size>12 and a.width(text,size,a.bold)>box.size.x-22.: size-=1
 a.write(g,box.position+Vector2(12.,58.),text,size,Color.WHITE if id!="" else Color("7e9098"),false,a.bold)

func draw_card(g):
 var a=g.atlas
 var z=g.world_zones
 var id=item()
 var info=Armory.ITEMS[id]
 var box=card(g)
 var level:int=z.grade(id)
 a.plate(g,box,GLASS,a.EDGE)
 a.write(g,box.position+Vector2(18.,36.),info.name,24,Color.WHITE,false,a.bold)
 var single:bool=Armory.top(id)==1
 var aircraft:bool=info.slot=="craft"
 var state="Not owned" if level==0 else ("Owned" if single else "Level %d of %d"%[level,Armory.top(id)])
 a.write(g,Vector2(box.end.x-18.-a.width(state,16),box.position.y+34.),state,16,TEAL if level>0 else SOFT)
 var y=box.position.y+62.
 for line in fold(a,info.about,16,box.size.x-36.):
  a.write(g,Vector2(box.position.x+18.,y),line,16,Color("d8e4e8"))
  y+=21.
 y=box.position.y+118.
 if aircraft: ratings(g,id,Vector2(box.position.x+18.,box.position.y+110.))
 for i in (0 if aircraft else Armory.top(id)):
  var now:bool=i==level-1
  var next:bool=i==level
  g.hud.draw_rect(Rect2(box.position.x+18.,y-14.,22.,18.),TEAL if i<level else Color(1.,1.,1.,.10))
  a.write(g,Vector2(box.position.x+29.,y),str(i+1),14,INK if i<level else SOFT,true,a.bold)
  a.write(g,Vector2(box.position.x+52.,y),info.levels[i],17,Color.WHITE if now else (g.GOLD if next else SOFT),false,a.bold if now else null)
  var cost="" if i<level else (a.comma(info.cost[i])+" CR" if info.cost[i]>0 else "Heron Run")
  if i==0 and level==0 and info.has("blueprint"): cost+="  +  1 blueprint"
  a.write(g,Vector2(box.end.x-18.-a.width(cost,16),y),cost,16,g.GOLD if next else SOFT)
  y+=26.
 var home=at_base(g)
 if level>0 and not (aircraft and z.fitted(id)):
  a.button(g,fit_rect(g),"FLY THIS" if aircraft else ("REMOVE" if z.fitted(id) else "FIT"),"A",Color("1d5564") if home else Color("22343c"),Color.WHITE if home else Color("7e9098"))
 if single and level>0: return
 var why=blocked(g,id)
 var words="CONFIRM  %s CR"%a.comma(Armory.price(id,level+1)) if confirming else ("BUY" if level==0 else "BUY LEVEL %d"%(level+1))
 var ready=why==""
 a.button(g,buy_rect(g),words if ready else why,("A" if level==0 or confirming else "X") if ready else "",g.GOLD if ready else Color("22343c"),Color("14232a") if ready else Color("93a5ad"),18 if ready else 16)

# Bars that compare this helicopter with the one in use, marked in white.
func ratings(g,id:String,p:Vector2):
 var mine:Array=Armory.frame(g.world_zones).rating
 for i in Armory.RATINGS.size():
  var y=p.y+i*23.
  g.atlas.write(g,Vector2(p.x,y+5.),Armory.RATINGS[i],16,Color("d8e4e8"))
  var bar=Rect2(p.x+90.,y-6.,402.,11.)
  var value:float=(Armory.SQUAD if id=="little" and squad(g) else Armory.FRAMES[id]).rating[i]
  g.hud.draw_rect(bar,Color(1.,1.,1.,.10))
  g.hud.draw_rect(Rect2(bar.position,Vector2(bar.size.x*value,bar.size.y)),TEAL if value>=mine[i] else g.GOLD)
  g.hud.draw_rect(Rect2(bar.position.x+bar.size.x*mine[i]-1.5,bar.position.y-3.,3.,17.),Color.WHITE)

func fold(a,text:String,size:int,room:float) -> PackedStringArray:
 var lines=PackedStringArray([""])
 for word in text.split(" "):
  var longer=(lines[-1]+" "+word).strip_edges()
  if a.width(longer,size)>room: lines.append(word)
  else: lines[-1]=longer
 return lines

const SWATCH={"desert":["8f6a3c","c9a266","5f3f22"],"jungle":["2f4a22","5c7a34","1a2414"],"city":["4a4f57","8b9198","23272d"],"shark":["31465a","b9c0c2","9c1410"],"rescue":["e0661f","dcdccf","1b2c44"]}

# A small line drawing for each part, or a swatch for paint.
func glyph(g,id:String,c:Vector2,s:float,hue:Color):
 var h=g.hud
 if SWATCH.has(id):
  var box=Rect2(c-Vector2(25.,20.)*s,Vector2(50.,40.)*s)
  var tones=SWATCH[id]
  h.draw_rect(box,Color(tones[0]))
  match id:
   "desert":
    h.draw_rect(Rect2(box.position+Vector2(0,11)*s,Vector2(34,9)*s),Color(tones[1]))
    h.draw_rect(Rect2(box.position+Vector2(18,27)*s,Vector2(32,7)*s),Color(tones[2]))
   "jungle":
    for spot in [Vector2(5,5),Vector2(15,5),Vector2(15,15),Vector2(35,20),Vector2(25,30)]: h.draw_rect(Rect2(box.position+spot*s,Vector2(10,10)*s),Color(tones[1]))
    for spot in [Vector2(30,0),Vector2(40,10),Vector2(0,25),Vector2(10,30)]: h.draw_rect(Rect2(box.position+spot*s,Vector2(10,10)*s),Color(tones[2]))
   "city":
    h.draw_colored_polygon(PackedVector2Array([box.position,box.position+Vector2(26,0)*s,box.position+Vector2(9,24)*s,box.position+Vector2(0,20)*s]),Color(tones[1]))
    h.draw_colored_polygon(PackedVector2Array([box.end,box.end-Vector2(30,0)*s,box.end-Vector2(8,27)*s,box.end-Vector2(0,22)*s]),Color(tones[2]))
   "shark":
    h.draw_rect(Rect2(box.position+Vector2(0,22)*s,Vector2(50,18)*s),Color(tones[2]))
    for j in 5: h.draw_colored_polygon(PackedVector2Array([box.position+Vector2(j*10,22)*s,box.position+Vector2(j*10+10,22)*s,box.position+Vector2(j*10+5,33)*s]),Color(tones[1]))
  h.draw_rect(box,hue,false,2.)
  return
 match id:
  "ap":
   h.draw_colored_polygon(PackedVector2Array([c+Vector2(-26,-7)*s,c+Vector2(6,-7)*s,c+Vector2(27,0)*s,c+Vector2(6,7)*s,c+Vector2(-26,7)*s]),hue)
   h.draw_line(c+Vector2(-15,-11)*s,c+Vector2(-15,11)*s,INK,4.*s)
  "fire":
   h.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-28)*s,c+Vector2(9,-10)*s,c+Vector2(15,-15)*s,c+Vector2(18,6)*s,c+Vector2(10,22)*s,c+Vector2(-10,22)*s,c+Vector2(-18,6)*s,c+Vector2(-10,-6)*s]),hue)
   h.draw_circle(c+Vector2(0,11)*s,7.*s,INK)
  "emp":
   h.draw_colored_polygon(PackedVector2Array([c+Vector2(5,-27)*s,c+Vector2(-15,3)*s,c+Vector2(-2,3)*s]),hue)
   h.draw_colored_polygon(PackedVector2Array([c+Vector2(-5,27)*s,c+Vector2(15,-3)*s,c+Vector2(2,-3)*s]),hue)
   h.draw_arc(c,28.*s,-.7,.7,12,hue,3.*s,true)
   h.draw_arc(c,28.*s,PI-.7,PI+.7,12,hue,3.*s,true)
  "cooling":
   for j in 4: h.draw_line(c+Vector2(-26+j*14,18)*s,c+Vector2(-15+j*14,-18)*s,hue,7.*s,true)
  "high_ground":
   for step in [-6,11]: h.draw_polyline(PackedVector2Array([c+Vector2(-21,7+step)*s,c+Vector2(0,-9+step)*s,c+Vector2(21,7+step)*s]),hue,5.*s,true)
  "splash":
   h.draw_circle(c,7.*s,hue)
   h.draw_arc(c,16.*s,0.,TAU,28,hue,3.*s,true)
   for j in 8: h.draw_line(c+Vector2.from_angle(TAU*j/8.)*20.*s,c+Vector2.from_angle(TAU*j/8.)*28.*s,hue,3.5*s,true)
  "racks":
   for j in 3:
    var p=c+Vector2(-17+j*17,0)*s
    h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-25)*s,p+Vector2(6,-13)*s,p+Vector2(6,17)*s,p+Vector2(-6,17)*s,p+Vector2(-6,-13)*s]),hue)
    h.draw_line(p+Vector2(-9,21)*s,p+Vector2(9,21)*s,hue,4.*s)
  "flares":
   for j in 5:
    var way=Vector2.from_angle(PI*(.18+.16*j))
    h.draw_line(c+Vector2(0,-19)*s+way*7.*s,c+Vector2(0,-19)*s+way*28.*s,hue,3.*s,true)
    h.draw_circle(c+Vector2(0,-19)*s+way*33.*s,5.*s,hue)
  "smoke":
   for puff in [Vector3(-14,6,12),Vector3(1,-7,15),Vector3(16,5,11),Vector3(1,10,12)]: h.draw_circle(c+Vector2(puff.x,puff.y)*s,puff.z*s,hue)
  "jammer":
   h.draw_line(c+Vector2(0,24)*s,c+Vector2(0,-2)*s,hue,5.*s,true)
   h.draw_circle(c+Vector2(0,-6)*s,5.5*s,hue)
   for r in [14.,24.]:
    h.draw_arc(c+Vector2(0,-6)*s,r*s,-.75,.75,12,hue,3.5*s,true)
    h.draw_arc(c+Vector2(0,-6)*s,r*s,PI-.75,PI+.75,12,hue,3.5*s,true)
  "scout","heavy","stealth","transport","little":
   # Seen from the side, nose to the right.
   var body={"little":[Vector2(-29,-3),Vector2(-8,-5),Vector2(0,-10),Vector2(12,-10),Vector2(21,-4),Vector2(24,4),Vector2(18,10),Vector2(2,11),Vector2(-8,3),Vector2(-29,0)],
    "scout":[Vector2(-27,-4),Vector2(-4,-9),Vector2(11,-9),Vector2(24,2),Vector2(21,9),Vector2(0,10),Vector2(-9,3),Vector2(-27,0)],
    "heavy":[Vector2(-28,-2),Vector2(-9,-9),Vector2(3,-10),Vector2(8,-4),Vector2(16,-4),Vector2(20,2),Vector2(27,4),Vector2(26,10),Vector2(-2,12),Vector2(-10,5),Vector2(-28,2)],
    "stealth":[Vector2(-25,-3),Vector2(-8,-10),Vector2(8,-10),Vector2(28,5),Vector2(8,11),Vector2(-6,9),Vector2(-25,3)],
    "transport":[Vector2(-30,-6),Vector2(-12,-8),Vector2(-6,-11),Vector2(8,-11),Vector2(13,-7),Vector2(21,-6),Vector2(28,1),Vector2(26,8),Vector2(-8,8),Vector2(-14,0),Vector2(-30,-3)]}[id]
   var shape=PackedVector2Array()
   for p in body: shape.append(c+p*s)
   h.draw_colored_polygon(shape,hue)
   h.draw_line(c+Vector2(-24,-17)*s,c+Vector2(28,-17)*s,hue,2.5*s,true)
   h.draw_line(c+Vector2(2,-17)*s,c+Vector2(2,-9)*s,hue,4.*s)
   match id:
    "little":
     h.draw_line(c+Vector2(-8,18)*s,c+Vector2(21,18)*s,hue,2.5*s,true)
     for x in [0,13]: h.draw_line(c+Vector2(x,10)*s,c+Vector2(x,18)*s,hue,2.5*s)
     h.draw_line(c+Vector2(-29,5)*s,c+Vector2(-29,-10)*s,hue,4.*s)
     h.draw_line(c+Vector2(-34,-10)*s,c+Vector2(-24,-10)*s,hue,3.*s)
     h.draw_rect(Rect2(c+Vector2(8,-5)*s,Vector2(9,8)*s),INK)
    "scout":
     h.draw_line(c+Vector2(-9,17)*s,c+Vector2(20,17)*s,hue,2.5*s,true)
     for x in [-2,13]: h.draw_line(c+Vector2(x,9)*s,c+Vector2(x,17)*s,hue,2.5*s)
     h.draw_line(c+Vector2(-27,-2)*s,c+Vector2(-31,-13)*s,hue,5.*s)
    "heavy":
     h.draw_line(c+Vector2(-27,0)*s,c+Vector2(-32,-14)*s,hue,6.*s)
     h.draw_circle(c+Vector2(2,-21)*s,5.*s,hue)
     h.draw_line(c+Vector2(-9,5)*s,c+Vector2(11,5)*s,INK,5.*s)
     h.draw_line(c+Vector2(13,15)*s,c+Vector2(30,15)*s,hue,3.5*s)
     h.draw_circle(c+Vector2(0,15)*s,4.5*s,hue)
    "transport":
     h.draw_rect(Rect2(c+Vector2(-5,-5)*s,Vector2(15,10)*s),INK)
     h.draw_circle(c+Vector2(3,-2)*s,2.6*s,hue)
     h.draw_line(c+Vector2(3,1)*s,c+Vector2(3,5)*s,hue,5.*s)
     h.draw_line(c+Vector2(-29,-4)*s,c+Vector2(-35,-15)*s,hue,5.*s)
     h.draw_circle(c+Vector2(16,13)*s,4.5*s,hue)
     h.draw_circle(c+Vector2(-20,10)*s,3.*s,hue)
    "stealth":
     h.draw_circle(c+Vector2(-27,-2)*s,8.*s,hue)
     h.draw_circle(c+Vector2(-27,-2)*s,4.5*s,INK)
     h.draw_line(c+Vector2(-34,-14)*s,c+Vector2(-22,-14)*s,hue,3.*s)
     h.draw_line(c+Vector2(-29,-8)*s,c+Vector2(-29,-14)*s,hue,4.*s)
  "reactive":
   for j in 3: h.draw_rect(Rect2(c+Vector2(-24+j*17,-20+j*4)*s,Vector2(14,36)*s),hue,j==1,-1. if j==1 else 3.*s)
  _:
   var points=PackedVector2Array()
   for p in [Vector2(0,-26),Vector2(23,-17),Vector2(18,12),Vector2(0,28),Vector2(-18,12),Vector2(-23,-17),Vector2(0,-26)]: points.append(c+p*s)
   h.draw_polyline(points,hue,4.*s,true)
   h.draw_line(c+Vector2(0,-24)*s,c+Vector2(0,25)*s,hue,3.*s)

func icon(g,p:Vector2,done=false):
 var color=Color("758788") if done else g.GOLD
 g.hud.draw_rect(Rect2(p-Vector2(9,8),Vector2(18,16)),INK)
 g.hud.draw_rect(Rect2(p-Vector2(7,6),Vector2(14,12)),color)
 g.hud.draw_rect(Rect2(p-Vector2(2,6),Vector2(4,12)),INK)

func flight_hud(g,radar:Vector2):
 var p=Vector2(g.player.position.x,g.player.position.z)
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
 if g.atlas.selection>=0: return -1
 for i in crates.size():
  if g.world_zones.found_caches.has(Zones.CACHE_IDS[i]) and g.atlas.cursor.is_equal_approx(Zones.CACHE_POINTS[i]): return i
 return -1

# Step through every cache, recorder and smuggler crate marked on the map.
func marked(g) -> Array:
 var spots=[]
 for i in crates.size():
  if g.world_zones.found_caches.has(Zones.CACHE_IDS[i]): spots.append(Zones.CACHE_POINTS[i])
 for f in g.salvage.open(g): spots.append(Vector2(f.point.x,f.point.z))
 return spots

func cycle(g):
 var spots=marked(g)
 if spots.is_empty(): return
 var next=0
 for i in spots.size():
  if g.atlas.selection<0 and g.atlas.cursor.is_equal_approx(spots[i]): next=(i+1)%spots.size()
 g.atlas.visit_spot(g,spots[next],2.6 if g.full_world.contains_detail(spots[next]) else .9)

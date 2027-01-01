extends RefCounted

const TABS=["GRAPHICS","AUDIO","CONTROLS"]
const ROWS=[
 ["Render scale","Sun shadows","Bloom"],
 ["Master volume","Rotor volume","Effects volume"],
 ["Turn speed","Climb speed","Vertical axis","Stick dead zone"]]
const HELP=[
 "Render scale affects the 3D world. The instruments stay sharp.",
 "Effects include weapons, impacts and splashes.",
 "Left stick moves and strafes. Right stick turns and adjusts height above terrain."]
const DEFAULTS=[[100,1,1],[100,100,100],[100,8,0,16]]
const LIMITS=[
 [Vector3i(60,100,10),Vector3i(0,1,1),Vector3i(0,1,1)],
 [Vector3i(0,100,10),Vector3i(0,100,10),Vector3i(0,100,10)],
 [Vector3i(50,150,10),Vector3i(4,16,2),Vector3i(0,1,1),Vector3i(4,32,2)]]
var values=DEFAULTS.duplicate(true)
var path="user://pilot.cfg"
var opened=false
var tab=0
var row=0
var save_failed=false

func restore(g):
 var cfg=ConfigFile.new()
 if not path.is_empty() and cfg.load(path)==OK:
  for i in TABS.size():
   for j in ROWS[i].size():
    var value=cfg.get_value(TABS[i],ROWS[i][j],DEFAULTS[i][j])
    var bounds=LIMITS[i][j]
    if value is int: values[i][j]=clampi(value,bounds.x,bounds.y)
 apply(g)

func apply(g):
 g.get_viewport().scaling_3d_scale=values[0][0]*.01
 g.sun.shadow_enabled=bool(values[0][1])
 g.environment.glow_enabled=bool(values[0][2])
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,values[1][0]*.01)))
 AudioServer.set_bus_mute(0,values[1][0]==0)
 g.engine_db=-17.+linear_to_db(maxf(.0001,values[1][1]*.01))
 g.engine.volume_db=g.engine_db
 g.weapons.effects_db=linear_to_db(maxf(.0001,values[1][2]*.01))

func adjust(g,direction):
 var bounds=LIMITS[tab][row]
 var v=values[tab][row]
 values[tab][row]=1-v if bounds.y==1 else clampi(v+direction*bounds.z,bounds.x,bounds.y)
 apply(g)
 if path.is_empty(): return
 var cfg=ConfigFile.new()
 for i in TABS.size():
  for j in ROWS[i].size(): cfg.set_value(TABS[i],ROWS[i][j],values[i][j])
 save_failed=cfg.save(path)!=OK

func value_label(i):
 var n=values[tab][i]
 if tab==2 and i==2: return "Inverted" if n else "Normal"
 if tab==2 and i==1: return str(n)+" m/s"
 if tab==0 and i>0: return "On" if n else "Off"
 return str(n)+"%"

func button(g):
 return Rect2(g.hud.size.x-292.,44,234,60)

func origin(g):
 return (g.hud.size-Vector2(970,596))*.5

func back(g):
 return Rect2(origin(g)+Vector2(752,24),Vector2(180,54))

func section(g,i):
 return Rect2(origin(g)+Vector2(39+i*300,102),Vector2(292,57))

func arrow(g,i,side):
 return Rect2(origin(g)+Vector2(731+side*155,185+i*75),Vector2(64,56))

func select_tab(i):
 tab=posmod(i,TABS.size())
 row=0

func handle(g,e,tap):
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 if key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK] or (tap and back(g).has_point(e.position)):
  opened=false
 elif key==KEY_Q or joy==JOY_BUTTON_LEFT_SHOULDER: select_tab(tab-1)
 elif key in [KEY_E,KEY_TAB] or joy==JOY_BUTTON_RIGHT_SHOULDER: select_tab(tab+1)
 elif key==KEY_UP or joy==JOY_BUTTON_DPAD_UP: row=posmod(row-1,ROWS[tab].size())
 elif key==KEY_DOWN or joy==JOY_BUTTON_DPAD_DOWN: row=(row+1)%ROWS[tab].size()
 elif key==KEY_LEFT or joy==JOY_BUTTON_DPAD_LEFT: adjust(g,-1)
 elif key in [KEY_RIGHT,KEY_ENTER] or joy in [JOY_BUTTON_A,JOY_BUTTON_DPAD_RIGHT]: adjust(g,1)
 elif tap:
  for i in TABS.size():
   if section(g,i).has_point(e.position): select_tab(i); return
  for i in ROWS[tab].size():
   for side in [-1,1]:
    if arrow(g,i,side).grow(6).has_point(e.position):
     row=i
     adjust(g,side)
     return

func draw(g):
 var h=g.hud
 var o=origin(g)
 var panel=Color("0b2229")
 var tile=Color("17404b")
 h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(0,.04,.06,.67))
 h.draw_rect(Rect2(o,Vector2(970,596)),panel)
 h.draw_rect(Rect2(o,Vector2(970,4)),g.BLUE)
 g.label(o+Vector2(40,63),"SETTINGS",32)
 h.draw_rect(back(g),tile)
 g.label(back(g).get_center()+Vector2(0,7),"BACK   /   B",20,g.GOLD,true)
 for i in TABS.size():
  var box=section(g,i)
  h.draw_rect(box,tile if tab==i else Color("102f38"))
  if tab==i: h.draw_rect(Rect2(box.position,Vector2(box.size.x,3)),g.GOLD)
  g.label(box.get_center()+Vector2(0,7),TABS[i],21,g.GOLD if tab==i else g.BLUE,true)
 for i in ROWS[tab].size():
  var y=185+i*75
  var c=g.GOLD if row==i else Color.WHITE
  if row==i: h.draw_rect(Rect2(o+Vector2(39,y),Vector2(892,56)),Color("11333d"))
  g.label(o+Vector2(58,y+36),ROWS[tab][i],23,c)
  g.label(o+Vector2(763,y+36),value_label(i),22,Color.WHITE,true)
  for side in [-1,1]:
   var box=arrow(g,i,side)
   h.draw_rect(box,tile)
   g.label(box.get_center()+Vector2(0,8),"<" if side<0 else ">",25,c,true)
 g.label(o+Vector2(40,515),HELP[tab],20,g.BLUE)
 var hint="LB / RB   Sections       D-pad   Adjust" if g.pad>=0 else "Tap arrows to adjust   •   Q / E   Sections"
 g.label(o+Vector2(40,562),hint,17)
 g.label(o+Vector2(695,562),"Save failed" if save_failed else "Auto-save on",17,g.GOLD if save_failed else g.BLUE)

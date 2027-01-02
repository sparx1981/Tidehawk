extends RefCounted

# Privacy, credits and licenses, opened from the last tab of the settings.
const Startup=preload("res://startup.gd")
const PAGES=["PRIVACY","CREDITS","LICENSES"]
# The same words stand in PRIVACY.md, which is the public page for the store.
const PRIVACY=[
 "Tidehawk does not collect, store online, share or sell any information about you.",
 "The game works offline. It does not ask for permission to use the internet, so it cannot send anything. It has no accounts, no ads, no purchases and no tracking or statistics tools.",
 "Your progress and settings are saved only on your own device. They are deleted when you delete a save in the game, clear the app's data, or uninstall it.",
 "The performance test writes a report with the name of your device, its graphics chip and the measured speed. It stays on your device. It is only copied to your clipboard when you press COPY REPORT, and you decide whether to send it to anyone.",
 "The game uses the phone's vibration motor. It does not use your location, camera, microphone, contacts, photos or files.",
 "Google Play handles downloads, updates, reviews and crash reports under Google's own privacy policy.",
 "The game shows military action and is meant for players aged 16 and over. It is not directed at children.",
 "If this policy ever changes, the new text appears here and on the store page before the change takes effect. For questions, use the developer contact on the game's Google Play page."]
const CREDITS=[
 ["Made by","Polymorphic Studio"],
 ["Engine","Godot Engine. Its license and those of its parts are on the next page."],
 ["Plants, ground, walls and sky light","Free scans from Poly Haven (polyhaven.com), released under CC0. Artists include Rob Tuytel, Dimitrios Savva and Jarod Guest."],
 ["People","They start from MakeHuman assets, released under CC0. Nobody in the game is a real person."],
 ["Hand poses","They start from Handcraft, © 2026 Kevin Ngo."],
 ["Worn metal, cloth and paint","Layered with SubCraft, © Aalzard and the SubCraft contributors."],
 ["Radio voices","Computer voices made with Kokoro 82M by hexgrad. No real person speaks."],
 ["Music, sounds, vehicles, buildings and islands","Made in code for this game."],
 ["",Startup.FICTION]]
var opened=false
var page=0
var scroll=0.
var longest=0.
var finger=-1
var blocks={}                # Laid out text for each page and width.

func open():
 opened=true
 page=0
 turn(0)

func turn(i:int):
 page=posmod(i,PAGES.size())
 scroll=0.
 finger=-1

func back(g) -> Rect2: return Rect2(g.hud.size.x-194.,12.,170.,52.)

func tab(g,i:int) -> Rect2:
 var wide=minf((g.hud.size.x-48.)/PAGES.size(),300.)
 return Rect2(24.+i*wide,78.,wide-6.,50.)

func view(g) -> Rect2: return Rect2(24.,142.,g.hud.size.x-48.,g.hud.size.y-142.-46.)

# Every paragraph as [text, size, color, space above].
func words() -> Array:
 var ink=Color("d3dfe2")
 var gold=Color("e9c46a")
 var out=[]
 if page==0:
  for text in PRIVACY: out.append([text,18,ink,14.])
 elif page==1:
  for item in CREDITS:
   if item[0]!="": out.append([item[0],18,gold,16.])
   out.append([item[1],18 if item[0]!="" else 15,ink,2. if item[0]!="" else 22.])
 else:
  out.append(["Godot Engine",18,gold,10.])
  out.append([Engine.get_license_text(),14,ink,4.])
  out.append(["Hands, people and materials",18,gold,20.])
  out.append([FileAccess.get_file_as_string("res://gear/NOTICE.txt"),14,ink,4.])
  out.append(["Parts inside Godot Engine",18,gold,20.])
  for part in Engine.get_copyright_info():
   for bit in part.parts: out.append([part.name+": © "+", ".join(bit.copyright)+". "+bit.license+".",14,ink,4.])
  var texts=Engine.get_license_info()
  for name in texts:
   out.append([name,16,gold,18.])
   out.append([texts[name],13,ink,4.])
 return out

func laid(g) -> Array:
 var wide=view(g).size.x-52.
 var key="%d %d"%[page,roundi(wide)]
 if not blocks.has(key):
  var rows=[]
  var y=0.
  for item in words():
   y+=item[3]
   var block=TextParagraph.new()
   block.add_string(item[0].strip_edges(),ThemeDB.fallback_font,item[1])
   block.width=wide
   rows.append([block,y,item[2]])
   y+=block.get_size().y
  blocks={key:[rows,y+20.]}
 longest=maxf(0.,blocks[key][1]-view(g).size.y)
 return blocks[key][0]

func move(by:float): scroll=clampf(scroll+by,0.,longest)

func handle(g,e,tap:bool):
 if e is InputEventScreenDrag:
  if e.index==finger: move(-e.relative.y)
  return
 if e is InputEventScreenTouch and not e.pressed:
  if e.index==finger: finger=-1
  return
 if tap:
  if back(g).has_point(e.position): opened=false
  elif view(g).has_point(e.position): finger=e.index
  else:
   for i in PAGES.size(): if tab(g,i).has_point(e.position): turn(i)
  return
 var key=e.keycode if e is InputEventKey and e.pressed else KEY_NONE
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 if key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK]: opened=false
 elif key==KEY_Q or joy==JOY_BUTTON_LEFT_SHOULDER: turn(page-1)
 elif key in [KEY_E,KEY_TAB] or joy==JOY_BUTTON_RIGHT_SHOULDER: turn(page+1)
 elif key in [KEY_UP,KEY_PAGEUP] or joy==JOY_BUTTON_DPAD_UP: move(-view(g).size.y*.6)
 elif key in [KEY_DOWN,KEY_PAGEDOWN] or joy==JOY_BUTTON_DPAD_DOWN: move(view(g).size.y*.6)

func draw(g):
 var h=g.hud
 var a=g.atlas
 var size:Vector2=h.size
 h.draw_rect(Rect2(Vector2.ZERO,size),Color("081a20"))
 var box=view(g)
 var rows=laid(g)
 for row in rows:
  var y:float=box.position.y+row[1]-scroll
  if y>box.end.y or y+row[0].get_size().y<box.position.y: continue
  row[0].draw(h.get_canvas_item(),Vector2(box.position.x+12.,y),row[2])
 # Covers what has scrolled out above and below.
 h.draw_rect(Rect2(0.,0.,size.x,134.),Color("0b2229"))
 h.draw_rect(Rect2(0.,box.end.y,size.x,size.y-box.end.y),Color("081a20"))
 if longest>0.:
  var part=box.size.y/(box.size.y+longest)
  h.draw_rect(Rect2(box.end.x-8.,box.position.y,6.,box.size.y),Color("17414d"))
  h.draw_rect(Rect2(box.end.x-8.,box.position.y+scroll/longest*box.size.y*(1.-part),6.,maxf(18.,box.size.y*part)),g.GOLD)
 a.write(g,Vector2(26.,50.),"PRIVACY AND CREDITS",30,Color.WHITE,false,a.bold)
 a.button(g,back(g),"BACK","B",Color("123641"),Color.WHITE)
 for i in PAGES.size():
  var cell=tab(g,i)
  h.draw_rect(cell,Color("1d5564" if i==page else "123641"))
  if i==page: h.draw_rect(Rect2(cell.position.x,cell.end.y-4.,cell.size.x,4.),g.GOLD)
  a.write(g,cell.get_center()+Vector2(0.,7.),PAGES[i],18,Color.WHITE if i==page else Color("b9c8cc"),true,a.bold)
 if longest>0.: a.write(g,Vector2(26.,size.y-16.),"LB  RB  Pages      D-pad  Read on" if g.pad>=0 else "Drag up to read on.",15,Color("a9bbc0"))

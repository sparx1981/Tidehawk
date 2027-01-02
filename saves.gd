extends RefCounted

# The game saves itself as you play. Three slots keep copies that you can return to.
const Zones=preload("res://world_zones.gd")
const SLOTS=3
const MONTHS=["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
const INK=Color("0b2229")
const TILE=Color("123641")
const SIDE=420.
static var resume=false     # Skip the title after a game is loaded.
var folder="user://"
var opened=false
var selected=0              # 0 is the current game. 1 to 3 are the slots.
var choice=0                # Which button the D-pad is on.
var asking=""               # The action that waits for a second press.
var status=""
var starting=false          # NEW GAME on the title asks first.
var cards=[]
var restart=func(g): g.get_tree().reload_current_scene.call_deferred()

func file(slot:int) -> String: return folder+"slot-%d.json"%slot

func path_of(g,card:int) -> String: return g.checkpoint_path if card==0 else file(card)

# What a card shows, or nothing when it holds no game.
func summary(path:String) -> Dictionary:
 if path.is_empty() or not FileAccess.file_exists(path): return {}
 var z=Zones.new()
 var game=z.read_checkpoint(path)
 if game.is_empty(): return {"broken":true}
 var freed:int=game.rescued+z.liberated.size()
 return {"freed":freed,"started":game.completed,"rescued":game.rescued,"credits":z.credits(game.rescued),"logged":z.surveyed,"when":date(FileAccess.get_modified_time(path))}

static func date(unix:int) -> String:
 var d=Time.get_datetime_dict_from_unix_time(unix+Time.get_time_zone_from_system().bias*60)
 return "%d %s %d, %02d:%02d"%[d.day,MONTHS[d.month-1],d.year,d.hour,d.minute]

func refresh(g):
 cards.clear()
 for card in SLOTS+1: cards.append(summary(path_of(g,card)))

func kept(card:int) -> bool: return not cards[card].is_empty() and not cards[card].has("broken")

func open(g):
 opened=true
 selected=0
 choice=0
 asking=""
 status=""
 refresh(g)

func close(g):
 opened=false
 asking=""
 g.hud.queue_redraw()

# ---- Actions ----

# Each button on the right: [action, words, why it is blocked].
func actions(g) -> Array:
 if asking!="": return [[asking,{"save":"YES, REPLACE IT","load":"YES, LOAD IT","new":"YES, START AGAIN","delete":"YES, DELETE IT"}[asking],""],["no","CANCEL",""]]
 if selected==0: return [["go","BACK TO THE GAME" if g.state!="TIDEHAWK" else ("RESUME" if kept(0) or g.airborne else "START"),""],["new","NEW GAME","" if not cards[0].is_empty() or g.airborne else "This is a new game already."]]
 var list=[["save","SAVE HERE",busy(g)]]
 if not cards[selected].is_empty():
  list.append(["load","LOAD","" if kept(selected) else "This save cannot be read."])
  list.append(["delete","DELETE",""])
 return list

# Saving waits until nobody is shooting at you.
func busy(g) -> String:
 if g.state!="TIDEHAWK" and (g.mayday.falling or g.hostiles.engaged() or not g.shots.is_empty() or not g.weapons.missiles.is_empty()): return "You cannot save during a fight."
 if not kept(0) and g.state=="TIDEHAWK": return "Nothing to save yet."
 return ""

func question(g) -> String:
 match asking:
  "save": return "Replace the game in slot %d with your current game?"%selected
  "load": return "Load slot %d? It takes the place of your current game. Save that to another slot first if you want to keep it."%selected
  "new": return "Start again from the beginning? Your current game is lost unless you save it to a slot first. The slots stay as they are."
  "delete": return "Delete the game in slot %d? This cannot be undone."%selected
 return ""

func press(g,index:int):
 var list=actions(g)
 if index<0 or index>=list.size(): return
 var action:String=list[index][0]
 status=list[index][2]
 if status!="": return
 if action=="no":
  asking=""
  choice=0
  return
 # Anything that overwrites a game asks first.
 var costly:bool={"save":not cards[selected].is_empty(),"load":kept(0),"new":true,"delete":true}.get(action,false)
 if asking=="" and costly:
  asking=action
  choice=1
  return
 asking=""
 choice=0
 match action:
  "go":
   close(g)
   g.state=""
  "save": store(g)
  "load": fetch(g)
  "new": begin_again(g)
  "delete":
   var gone=DirAccess.remove_absolute(file(selected))
   refresh(g)
   status="Slot %d is empty now."%selected if gone==OK else "Could not delete slot %d."%selected

func store(g) -> bool:
 # Brings the game on file up to date first, with the clock and weather.
 if g.begun(): g.save_checkpoint()
 var error=g.world_zones.write_checkpoint(file(selected),g.stage,g.sortie_complete)
 refresh(g)
 var fine=error==OK and kept(selected)
 status="Saved to slot %d."%selected if fine else "Could not save. The slot is unchanged."
 return fine

func fetch(g) -> bool:
 if not kept(selected) or g.checkpoint_path.is_empty(): return false
 var spare:String=g.checkpoint_path+".tmp"
 var error=DirAccess.copy_absolute(file(selected),spare)
 if error==OK: error=DirAccess.rename_absolute(spare,g.checkpoint_path)
 if error!=OK:
  status="Could not load. Your current game is unchanged."
  return false
 leave(g)
 return true

func begin_again(g) -> bool:
 if not g.checkpoint_path.is_empty() and FileAccess.file_exists(g.checkpoint_path) and DirAccess.remove_absolute(g.checkpoint_path)!=OK:
  status="Could not start a new game."
  return false
 leave(g)
 return true

# The world is rebuilt from the file, so nothing of the old game remains.
func leave(g):
 g.checkpoint_path=""
 opened=false
 resume=true
 restart.call(g)

# ---- New game, from the title ----

func ask_new(g):
 refresh(g)
 starting=true
 choice=0
 status=""

# Going on is first, so a hasty press loses nothing.
func start_choices() -> Array: return [["keep","KEEP MY GAME"],["copy","SAVE A COPY FIRST"],["new","START NEW GAME"]]

func start_box(g) -> Rect2: return Rect2((g.hud.size.x-880.)*.5,g.hud.size.y*.5-150.,880.,270.)

func start_rect(g,i:int) -> Rect2:
 var box=start_box(g)
 return Rect2(box.position.x+28.+i*278.,box.end.y-86.,266.,58.)

func decide(g,i:int):
 starting=false
 choice=0
 match start_choices()[i][0]:
  "copy":
   open(g)
   # The first slot without a game, ready to save to.
   for slot in range(SLOTS,0,-1): if cards[slot].is_empty(): selected=slot
   if selected==0: selected=1
  "new": begin_again(g)

func handle_starting(g,e,tap:bool):
 if tap:
  for i in start_choices().size():
   if start_rect(g,i).has_point(e.position): return decide(g,i)
  if not start_box(g).has_point(e.position): starting=false
  return
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 if key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK]: starting=false
 elif key==KEY_ENTER or joy==JOY_BUTTON_A: decide(g,choice)
 elif key==KEY_LEFT or joy==JOY_BUTTON_DPAD_LEFT: choice=posmod(choice-1,3)
 elif key==KEY_RIGHT or joy==JOY_BUTTON_DPAD_RIGHT: choice=(choice+1)%3

func draw_starting(g):
 var art=g.title_art
 var box=start_box(g)
 g.hud.draw_rect(Rect2(Vector2.ZERO,g.hud.size),Color(.10,.05,.02,.55))
 art.paper(g.hud,box)
 art.caption(g.hud,box.position+Vector2(0.,58.),"START A NEW GAME?",32,box.size.x)
 art.caption(g.hud,box.position+Vector2(0.,100.),"You begin again from the first mission. Your current game is replaced.",19,box.size.x)
 art.caption(g.hud,box.position+Vector2(0.,130.),"Your three save slots stay as they are.",19,box.size.x)
 var words=start_choices()
 for i in words.size():
  art.button(g.hud,start_rect(g,i),words[i][1],i==0)
  if i==choice and g.pad>=0: g.hud.draw_rect(start_rect(g,i).grow(5.),Color("b5301f"),false,4.)

# ---- Layout ----

# Where the SAVE button sits on the pause screen.
func button(_g) -> Rect2: return Rect2(306.,44.,234.,60.)

func back(g) -> Rect2: return Rect2(g.hud.size.x-194.,12.,170.,52.)

func card_rect(g,i:int) -> Rect2:
 var pitch=(g.hud.size.y-88.-46.)/(SLOTS+1)
 return Rect2(24.,88.+i*pitch,g.hud.size.x-48.-SIDE-14.,pitch-10.)

func panel(g) -> Rect2: return Rect2(g.hud.size.x-24.-SIDE,88.,SIDE,g.hud.size.y-88.-56.)

func action_rect(g,i:int) -> Rect2:
 var box=panel(g)
 var count=actions(g).size()
 return Rect2(box.position.x+16.,box.end.y-16.-(count-i)*66.,SIDE-32.,56.)

# ---- Input ----

func handle(g,e,tap:bool):
 if tap:
  if back(g).has_point(e.position):
   close(g)
   return
  for i in actions(g).size():
   if action_rect(g,i).has_point(e.position):
    press(g,i)
    return
  for i in SLOTS+1: if card_rect(g,i).has_point(e.position): pick(i)
  return
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 if key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK]:
  if asking!="":
   asking=""
   choice=0
  else: close(g)
 elif key==KEY_ENTER or joy==JOY_BUTTON_A: press(g,choice)
 elif key==KEY_UP or joy==JOY_BUTTON_DPAD_UP: pick(posmod(selected-1,SLOTS+1))
 elif key==KEY_DOWN or joy==JOY_BUTTON_DPAD_DOWN: pick((selected+1)%(SLOTS+1))
 elif key==KEY_LEFT or joy==JOY_BUTTON_DPAD_LEFT: choice=posmod(choice-1,actions(g).size())
 elif key==KEY_RIGHT or joy==JOY_BUTTON_DPAD_RIGHT: choice=(choice+1)%actions(g).size()

func pick(card:int):
 selected=card
 asking=""
 status=""
 choice=0

# ---- Display ----

func draw(g):
 var h=g.hud
 var a=g.atlas
 var size:Vector2=h.size
 h.draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.06,.08,.97 if g.state=="TIDEHAWK" else .80))
 h.draw_rect(Rect2(0.,0.,size.x,76.),INK)
 a.write(g,Vector2(26.,50.),"SAVED GAMES",30,Color.WHITE,false,a.bold)
 a.button(g,back(g),"BACK","B",TILE,Color.WHITE)
 for i in SLOTS+1: draw_card(g,i)
 draw_side(g)
 a.write(g,Vector2(26.,size.y-18.),"D-pad up and down  Game      Left and right  Action      A  Select" if g.pad>=0 else "Your current game saves by itself. The slots only change when you save to them.",15,Color("a9bbc0"))

func draw_card(g,i:int):
 var h=g.hud
 var a=g.atlas
 var box=card_rect(g,i)
 var info=cards[i]
 h.draw_rect(box,Color("17414d") if i==selected else Color(INK,.96))
 h.draw_rect(box,Color(g.GOLD,.9) if i==selected else Color(1.,1.,1.,.12),false,2.)
 var x=box.position.x+24.
 var y=box.position.y
 a.write(g,Vector2(x,y+38.),"CURRENT GAME" if i==0 else "SLOT %d"%i,21,g.GOLD if i==0 else Color.WHITE,false,a.bold)
 if not kept(i):
  a.write(g,Vector2(x,y+76.),"This save cannot be read." if info.has("broken") else ("Not started yet" if i==0 else "Empty"),18,g.RED if info.has("broken") else Color("93a6ac"))
  return
 a.write(g,Vector2(box.end.x-24.-a.width(info.when,16),y+36.),info.when,16,Color("b9c8cc"))
 var words="%d of %d sites freed"%[info.freed,Zones.POSITIONS.size()-1] if info.started else "First sortie   /   %d of 3 crews home"%info.rescued
 a.write(g,Vector2(x,y+74.),words,19)
 var credit=a.comma(info.credits)+" CR"
 a.write(g,Vector2(box.end.x-24.-a.width(credit,19,a.bold),y+74.),credit,19,g.GOLD,false,a.bold)
 var count=Zones.POSITIONS.size()-1
 var wide=(box.size.x-48.)/count
 for k in count: h.draw_rect(Rect2(x+k*wide,y+92.,wide-5.,10.),g.atlas.FREED if k<info.freed else Color("2c444c"))

func draw_side(g):
 var a=g.atlas
 var box=panel(g)
 a.plate(g,box,Color(INK,.98),Color(g.BLUE,.35))
 var x=box.position.x+20.
 var y=box.position.y+42.
 a.write(g,Vector2(x,y),"CURRENT GAME" if selected==0 else "SLOT %d"%selected,24,Color.WHITE,false,a.bold)
 var text=question(g)
 if text=="":
  if selected==0: text="This is the game you are playing. It saves each time you free a site, finish a job or buy something."
  elif cards[selected].is_empty(): text="This slot is empty. Save here to keep a copy of your current game."
  elif not kept(selected): text="This file is damaged or comes from a newer version of the game."
  else: text="Save here to replace this game, or load it to play on from it. You start again from Tidehawk Atoll."
 y+=18.
 y+=g.preferences.paragraph(g,text,Vector2(x,y),SIDE-40.)+14.
 if status!="": g.preferences.paragraph(g,status,Vector2(x,y),SIDE-40.,18,g.GOLD)
 var list=actions(g)
 for i in list.size():
  var open=list[i][2]==""
  var risky:bool=asking!="" and i==0
  var fill=Color("7a2f22") if risky else (Color("1d5564") if i==choice else TILE)
  a.button(g,action_rect(g,i),list[i][1],"A" if i==choice else "",fill if open else Color("152832"),Color.WHITE if open else Color("7c9097"))
  if i==choice and g.pad>=0: g.hud.draw_rect(action_rect(g,i),g.GOLD,false,3.)

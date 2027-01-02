extends RefCounted
# Voices over the radio, spoken and shown as text. Each speaker has a colour and a short name.
# One message plays at a time. chatter.gd holds the lines and says how much each one matters:
# 3 cuts in at once, 2 waits for a gap, 1 is a remark that is dropped if anybody is talking, 0 is small talk.
const Chatter=preload("res://chatter.gd")
const INK=Color(.018,.055,.074,.84)
const FACES=preload("res://leaders.webp")   # Five squares of 192 points, from tools/cast/sheet.py.
const FACE=74.
const CHANNELS={
 "hq":{"name":"HEADQUARTERS","tone":Color("62e08f")},
 "pilot":{"name":"CO-PILOT","tone":Color("62e08f")},
 "pirate":{"name":"RADIO PELICAN","tone":Color("ffbf4d")},
 "enemy":{"name":"ENEMY RADIO","tone":Color("ff6a55")},
 "varga":{"name":"MAJOR VARGA","tone":Color("e0a24a"),"face":0},
 "renk":{"name":"CAPTAIN RENK","tone":Color("5fb7d8"),"face":1},
 "krow":{"name":"COLONEL KROW","tone":Color("a9b7ff"),"face":2},
 "architect":{"name":"THE ARCHITECT","tone":Color("d98cff"),"face":3},
 "moreno":{"name":"GENERAL MORENO","tone":Color("ff6a55"),"face":4}
}
const WIDE=[0.,320.,356.,440.]
const SIZES=[0,14,17,22]
const GAP=.5
const TOP=334.
const PAUSE=[16.,28.]    # Quiet after a remark, in seconds.
const AGAIN=75.          # Before the same kind of remark comes back.
const WARN=14.           # The same for a warning.
const IDLE=55.           # Calm air before somebody makes small talk.
var queue=[]
var now={}
var left=0.
var wait=0.
var clock=0.
var hush=6.              # Until the next remark.
var calm=0.
var next=IDLE
var turn=0
var heard={}             # Event -> when it last played.
var last={}              # Event -> the line it used.
var was={}               # What the last look at the game saw.
var voice:=AudioStreamPlayer.new()
var voice_db=0.
var most=2               # 0 missions and warnings only, 1 fewer remarks, 2 everything.
var enemy=true
var size=2               # Text: 0 none, 1 small, 2 normal, 3 large.

func build(parent:Node): parent.add_child(voice)

func clear():
 queue.clear()
 now={}
 left=0.
 wait=0.
 was={}
 calm=0.
 voice.stop()

# ---- Speaking ----

# A line of text. Events should use tell(), which also picks the words.
func say(channel:String,text:String,urgent=false,weight=-1):
 var line={"channel":channel,"text":text,"weight":weight if weight>=0 else (3 if urgent else 2)}
 if (not now.is_empty() and now.text==text) or queue.any(func(other): return other.text==text): return
 if urgent:
  # An order that was cut off early comes back afterwards.
  if not now.is_empty() and now.weight==2 and left>span(now.text)*.45: queue.push_front(now)
  queue.push_front(line)
  left=0.
  wait=0.
  now={}
  voice.stop()
 elif queue.size()<3: queue.append(line)

# Somebody reacts to an event. fill takes the place of %s, and after lets a remark wait for its turn.
func tell(event:String,fill="",after=false) -> bool:
 var entry:Array=Chatter.LINES[event]
 var weight:int=entry[1]
 if entry[0]=="enemy" and not enemy: return false
 if weight<2:
  if most==0 or (most==1 and weight==0): return false
  if not after and (hush>0. or not now.is_empty() or not queue.is_empty()): return false
  if clock-heard.get(event,-AGAIN)<(AGAIN if not after else 0.): return false
  hush=randf_range(PAUSE[0],PAUSE[1])*(1. if most>1 else 2.5)
 elif weight==3 and fill=="" and clock-heard.get(event,-WARN)<WARN: return false
 heard[event]=clock
 say(entry[0],choose(event,fill),weight==3,weight)
 return true

# Any line but the one this event used last.
func choose(event:String,fill="") -> String:
 var lines:Array=Chatter.LINES[event][2]
 var i=randi()%lines.size()
 if lines.size()>1 and last.get(event,-1)==i: i=(i+1)%lines.size()
 last[event]=i
 return lines[i]%fill if "%s" in lines[i] else lines[i]

# The host of Radio Pelican. He talks between songs whatever the chatter setting says.
func host(g,count:int):
 if not queue.is_empty(): return
 say("pirate",choose("hello" if count==0 else ("song" if count%2==1 else gossip(g))),false,0)

# What there is to gossip about today.
func gossip(g) -> String:
 var free:int=g.world_zones.liberated.size()
 var all:int=g.hostiles.Strongholds.ZONES.size()
 var subjects=["gossip","gossip","gossip"]
 if g.sky.day<.2: subjects.append("gossip_night")
 if g.sky.rain>.4: subjects.append("gossip_rain")
 if clock-heard.get("lost",-900.)<600.: subjects.append("gossip_lost")
 var caught=Chatter.Story.beaten(g.world_zones.jobs)
 if g.world_zones.jobs.has(Chatter.Story.LAST): subjects.append("gossip_end")
 elif caught>0: subjects.append("gossip_boss")
 if free>=all: subjects.append("gossip_all")
 elif free*2>=all: subjects.append("gossip_half")
 elif free>1: subjects.append("gossip_few")
 return subjects.pick_random()

# Long enough to read twice.
static func span(text:String) -> float: return 2.6+text.length()*.062

func begin(line:Dictionary):
 now=line
 left=span(line.text)
 var file=Chatter.voice(line.channel,line.text)
 if voice_db>-60. and ResourceLoader.exists(file):
  voice.stream=load(file)
  voice.volume_db=voice_db+(-6.5 if line.channel in ["hq","pilot"] else -8.5)
  voice.play()
  left=maxf(2.4,voice.stream.get_length()+.9)
 line.long=left

func advance(dt:float):
 clock+=dt
 hush=maxf(0.,hush-dt)
 if not now.is_empty():
  left-=dt
  if left>0.: return
  now={}
  wait=GAP
 wait-=dt
 if wait>0. or queue.is_empty(): return
 begin(queue.pop_front())

# ---- Watching ----

# Compares the game with a moment ago. Most remarks come from here, so the rest of the code stays quiet.
func watch(g,dt:float):
 var h=g.hostiles
 var flying:bool=g.flying()
 var see={
  "missiles":h.incoming(),"lock":h.skywatch.lock>.35,"fuel":g.mayday.told[0],"hull":g.mayday.told[1],"rockets":g.rockets,
  "landed":g.impacts.landed,"seat":"foot" if g.walker.active else ("air" if flying else "wheels"),"sky":g.sky.kind,"dark":g.sky.day<.15,
  "free":g.world_zones.liberated.size(),"home":g.active_service==0,"falling":g.mayday.falling,"hp":g.hp if flying else (g.rover.hull if g.rover.active else g.walker.health)}
 var old=was
 was=see
 if old.is_empty(): return
 var busy:bool=h.engaged()
 if see.missiles>old.missiles: tell("missile")
 elif see.missiles==0 and old.missiles>0 and see.hp>=old.hp-.5 and not see.falling: tell("dodged")
 if see.lock and not old.lock: tell("locked")
 if flying and not see.falling:
  if see.fuel>old.fuel: tell("fuel_last" if see.fuel>=g.mayday.FUEL.size() else "fuel")
  if see.hull>old.hull: tell("hull")
  if see.rockets==0 and old.rockets>0: tell("empty")
  if see.landed and not old.landed and not busy: tell("landed")
  if see.home and not old.home and old.seat=="air": tell("home")
 if see.falling and not old.falling and g.mayday.why not in ["fuel","crash","fire"]: tell("got_him")
 if see.seat!=old.seat and not see.falling:
  if see.seat=="foot" and old.seat=="air": tell("on_foot")
  elif see.seat=="air": tell("aboard")
  elif see.seat=="wheels": tell("boat" if g.rover.water() else ("tank" if g.rover.spec.has("pivot") else "car"))
 if see.sky!=old.sky and see.sky=="storm": tell("storm")
 if see.dark and not old.dark: tell("night")
 if see.free>old.free:
  tell("site_lost","",true)
  tell("all_freed" if see.free>=h.Strongholds.ZONES.size() else "freed")
  g.music.celebrate()
 # Small talk: the co-pilot, a bored guard or the pirate host, by turns.
 calm=calm+dt if g.music.mood<=1 and not busy and now.is_empty() else 0.
 if calm<next: return
 calm=0.
 next=randf_range(IDLE,IDLE*2.)
 turn+=1
 hush=0.
 if g.music.mood==1: tell("idle_guard")
 elif turn%2==1 and flying: tell("quiet")
 elif not g.music.listening(g): tell(gossip(g) if heard.has("hello") else "hello")

# ---- Drawing ----

func draw(g):
 if now.is_empty() or size==0: return
 var spec:Dictionary=CHANNELS[now.channel]
 var shown:bool=spec.has("face")
 var side:float=FACE+8. if shown else 0.   # The commanders show their faces.
 var wide:float=WIDE[size]+side
 var words=TextParagraph.new()
 words.add_string(now.text,ThemeDB.fallback_font,SIZES[size])
 words.width=wide-34.-side
 var tall:float=maxf(words.get_size().y+41.,FACE+16. if shown else 0.)
 var fade:float=clampf(minf(left,now.get("long",span(now.text))-left)*5.,0.,1.)
 var box=Rect2(32.,TOP,wide,tall)
 g.hud.draw_rect(box,Color(INK,INK.a*fade))
 g.hud.draw_rect(Rect2(box.position,Vector2(5.,tall)),Color(spec.tone,fade))
 if shown: portrait(g.hud,spec.face,Rect2(box.position+Vector2(13.,8.),Vector2(FACE,FACE)),Color(spec.tone),fade)
 g.label(box.position+Vector2(18.+side,22.),spec.name,13,Color(spec.tone,fade))
 # Four bars that move while somebody talks.
 for i in 4: g.hud.draw_rect(Rect2(box.end.x-38.+i*7.,box.position.y+21.,4.,-(3.+8.*absf(sin(left*9.+i*1.7)))),Color(spec.tone,.85*fade))
 words.draw(g.hud.get_canvas_item(),box.position+Vector2(18.+side,30.),Color(1.,1.,1.,fade))

# One of the five commanders. The map uses it too.
static func portrait(h:CanvasItem,which:int,box:Rect2,tone:Color,fade=1.):
 h.draw_texture_rect_region(FACES,box,Rect2(which*192.,0.,192.,192.),Color(1.,1.,1.,fade))
 h.draw_rect(box,Color(tone,fade*.9),false,2.)

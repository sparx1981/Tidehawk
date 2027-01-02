extends SceneTree

# The radio and the music: every line has a voice, who may interrupt whom, what sets a line off,
# how the music follows the danger, when it steps back, and the songs in the cockpit.
# Run: godot --headless --fixed-fps 60 -s tools/radio/check.gd
const STEP=1./60.
const Chatter=preload("res://chatter.gd")
const Story=preload("res://story.gd")
var g
var h
var r
var t

func _initialize(): call_deferred("run")

func run():
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 g.set_process(false)
 g.set_physics_process(false)
 h=g.hostiles
 r=g.radio
 t=g.music
 lines()
 order()
 manners()
 events()
 loops()
 danger()
 ducking()
 victory()
 station()
 options()
 screen()
 g.queue_free()
 await process_frame
 quit()

func fresh():
 g.walker.active=false
 g.rover.active=false
 h.reset()
 for ledger in [g.world_zones.destroyed,g.world_zones.liberated,g.world_zones.jobs,g.world_zones.spotted]: ledger.clear()
 g.preferences.values=g.preferences.defaults()
 g.preferences.apply(g)
 g.stage=3
 g.sortie_complete=true
 g.state=""
 g.hp=100.
 g.fuel=100.
 g.rockets=8
 g.speed=Vector3.ZERO
 g.active_service=-1
 g.trial.reset()
 g.mayday.reset(g)
 g.sky.reset(11.,"clear")
 g.missions.reset(g)
 g.missions.quiet=1e9
 g.player=g.craft
 g.craft.position=Vector3(900.,300.,900.)
 g.impacts.landed=false
 r.clear()
 r.heard.clear()
 r.hush=0.
 r.next=1e9
 t.reset()
 t.gains=[0.,0.,0.,0.]
 t.quiet=1e9
 t.duck=1.
 t.look=0.

func radio(seconds:float):
 for i in roundi(seconds/STEP):
  r.advance(STEP)
  r.watch(g,STEP)

func play(seconds:float): for i in roundi(seconds/STEP): t.advance(g,STEP)

# ---- The lines ----

func lines():
 var all=Chatter.all()
 assert(all.size()>150)
 var files={}
 var longest=0.
 for line in all:
  assert(line[0] in Chatter.SPEAKERS and r.CHANNELS.has(line[0]))
  assert(line[1].split(" ",false).size()<12,line[1])
  assert(not "%" in line[1],line[1])
  var path:String=Chatter.voice(line[0],line[1])
  assert(ResourceLoader.exists(path),"No voice for: "+line[1]+"  (run tools/radio/speak.py)")
  assert(not files.has(path.get_file()),line[1])
  files[path.get_file()]=true
  var long:float=load(path).get_length()
  longest=maxf(longest,long)
  assert(long>.7 and long<5.,"%s %.1f s"%[line[1],long])
 for name in DirAccess.get_files_at("res://radio"): assert(files.has(name.trim_suffix(".import")),"No line uses radio/"+name)
 # Every event is set off somewhere, and nothing asks for one that is missing.
 var code=""
 for name in DirAccess.get_files_at("res://"): if name.ends_with(".gd") and name!="chatter.gd": code+=FileAccess.get_file_as_string("res://"+name)
 for name in DirAccess.get_files_at("res://ops"): if name.ends_with(".gd"): code+=FileAccess.get_file_as_string("res://ops/"+name)
 # Calls end in a kind of mission, and a commander's lines begin with their channel.
 var voices=Story.LEADERS.values().map(func(who): return who.voice)
 for event in Chatter.LINES:
  var stem:String=event.get_slice("/",0)+("/" if "/" in event else "")
  var head:String=event.get_slice("_",0)
  if head=="call": assert(Story.KINDS.has(event.trim_prefix("call_")),event)
  elif event.right(1).is_valid_int() and not "\"%s\""%stem in code: assert("\"%s%%d\""%event.left(-1) in code,event)
  elif head in voices and not "\"%s\""%stem in code: assert("\"%s\""%event.trim_prefix(head) in code,event)
  else: assert("\"%s\""%stem in code,event)
 for kind in Story.KINDS: assert(Chatter.LINES.has("call_"+kind),"Nobody calls in "+kind)
 var find=RegEx.create_from_string("\\btell\\((?:g,)?\"([a-z_]+)\"(?!\\+)")
 for hit in find.search_all(code): assert(Chatter.LINES.has(hit.get_string(1)),hit.get_string(1))
 print("PASS %d lines under twelve words, each with its own voice, the longest %.1f s"%[all.size(),longest])

# ---- Who may speak ----

func order():
 fresh()
 r.tell("freed")
 r.advance(STEP)
 assert(r.now.channel=="hq" and r.voice.playing)
 var first:String=r.now.text
 # A remark never talks over anybody. An order waits. A warning cuts in, and the order comes back.
 assert(not r.tell("bump"))
 r.tell("convoy")
 assert(r.now.text==first and r.queue.size()==1)
 assert(r.tell("missile"))
 r.advance(STEP)
 assert(r.now.channel=="pilot" and r.now.weight==3 and r.queue.size()==2 and r.queue[0].text==first)
 for i in 400:
  if r.now.is_empty() or r.now.weight<3: break
  r.advance(.05)
 r.advance(r.GAP+.1)
 assert(r.now.text==first)
 # The text stays at least as long as the voice.
 assert(r.now.long>=r.voice.stream.get_length())
 fresh()
 for event in Chatter.LINES:
  if Chatter.LINES[event][2].size()<2: continue
  var before=""
  for i in 12:
   var text:String=r.choose(event)
   assert(text!=before)
   before=text
 print("PASS warnings cut in, orders come back, remarks wait, and no line plays twice in a row")

func manners():
 fresh()
 # Strafing trucks all day brings one remark, not fifty.
 var count=0
 for i in 1200:
  if r.tell("bump"): count+=1
  r.advance(.1)
 assert(count==2,str(count))
 var said=0
 for i in 42:
  if r.tell(["landed","car","tower","storm","night","boat","empty"][i%7]): said+=1
  r.advance(1.)
 assert(said<=3,str(said))
 # Chatter settings.
 fresh()
 r.most=0
 assert(not r.tell("bump") and not r.tell("quiet") and r.tell("freed"))
 fresh()
 r.most=1
 assert(not r.tell("quiet") and r.tell("bump"))
 fresh()
 r.enemy=false
 assert(not r.tell("alarm") and not r.tell("site_lost","",true) and r.tell("bump"))
 # Silent voices still show their words.
 fresh()
 r.voice_db=-80.
 r.tell("freed")
 r.advance(STEP)
 assert(not r.now.is_empty() and not r.voice.playing and is_equal_approx(r.left,r.span(r.now.text)))
 print("PASS one remark every quarter minute at most, and the talk, enemy and voice settings")

# ---- What sets a line off ----

func expect(event:String,set_off:Callable,still=false):
 fresh()
 radio(.1)
 assert(r.now.is_empty() and r.queue.is_empty(),event)
 set_off.call()
 radio(.1)
 assert(r.heard.has(event) if not still else not r.heard.has(event),event+" "+str(r.heard.keys()))

func missile() -> Object:
 var shot=h.Round.new()
 shot.p=g.craft.position+Vector3(60.,0.,0.)
 shot.turn=1.
 shot.life=9.
 h.rounds.append(shot)
 return shot

func events():
 expect("missile",missile)
 expect("dodged",func():
  missile()
  radio(.1)
  r.clear()
  radio(.1)
  r.hush=0.
  h.rounds.clear())
 expect("dodged",func():
  missile()
  radio(.1)
  g.hp-=20.
  h.rounds.clear(),true)
 expect("locked",func(): h.skywatch.lock=.6)
 expect("hull",func(): g.hp=18.; g.mayday.watch(g,STEP))
 expect("fuel",func(): g.fuel=28.; g.mayday.watch(g,STEP))
 expect("fuel_last",func(): g.fuel=5.; g.mayday.watch(g,STEP))
 expect("empty",func(): g.rockets=0)
 expect("landed",func(): g.impacts.landed=true)
 expect("home",func(): g.active_service=0)
 expect("storm",func(): g.sky.kind="storm")
 expect("night",func(): g.sky.day=.05)
 expect("freed",func(): g.world_zones.liberated[4]=true)
 expect("site_lost",func(): g.world_zones.liberated[4]=true)
 expect("quiet",func(): r.next=0.; r.turn=0)
 expect("hello",func(): r.next=0.; r.turn=1)
 expect("on_foot",func(): g.walker.active=true; g.player=g.walker)
 # A real garrison: the alarm, a fallen tower and the last of them.
 fresh()
 var rank:int=h.layouts.keys()[0]
 g.craft.position=h.layouts[rank].center+Vector3(0.,20.,0.)
 h.raise(g,rank)
 var site=h.sites[rank]
 radio(.1)
 h.sound_alarm(g,site)
 assert(r.heard.has("alarm"))
 r.clear()
 r.hush=0.
 var mast=null
 for u in site.units: if u.kind in ["mast","depot"] and mast==null: mast=u
 assert(mast!=null)
 h.struck(g,mast,999,mast.node.position,true)
 assert(r.heard.has(mast.kind))
 radio(.1)
 for u in site.units.duplicate():
  if u.core and u.hp>0: h.struck(g,u,999,u.node.position,false)
 radio(.1)
 assert(r.heard.has("freed") and r.heard.has("site_lost") and t.jingle)
 # A new flight after a loss starts with a word from headquarters, not with a list of old news.
 fresh()
 radio(.1)
 g.respawn()
 radio(.2)
 assert(r.heard.keys()==["lost"],str(r.heard.keys()))
 print("PASS 20 things that set off a line, and nothing false after a new start")

# ---- The music ----

func loops():
 var size=-1.
 for name in t.LOOPS:
  var loop:AudioStreamOggVorbis=load("res://music/%s.ogg"%name)
  assert(loop.loop)
  if size<0.: size=loop.get_length()
  assert(is_equal_approx(loop.get_length(),size),name)
 assert(t.layers.stream_count==4)
 var win:float=t.tunes.win.get_length()
 assert(win>=3. and win<=6.)
 for song in t.SONGS: assert(t.tunes[song].get_length()>45.)
 print("PASS four loops of %.2f s, a %.1f s victory tune and %d songs"%[size,win,t.SONGS.size()])

func danger():
 fresh()
 play(1.)
 assert(t.mood==t.CALM and not t.score.playing)
 var rank:int=h.layouts.keys()[0]
 var layout=h.layouts[rank]
 # Close to a site that has not noticed: only the low pulse.
 g.craft.position=layout.center+Vector3(layout.radius+10.,60.,0.)
 h.raise(g,rank)
 var site=h.sites[rank]
 play(.3)
 assert(t.mood==t.TENSE and t.score.playing)
 assert(t.gains[0]>0. and t.gains[0]<t.MIX[1][0])
 play(1.5)
 assert(is_equal_approx(t.gains[0],.95) and t.gains[1]==0. and t.gains[3]==0.)
 # Noticed: drums at once.
 site.alert=true
 play(.3)
 assert(t.mood in [t.FIGHT,t.WAR])
 for u in site.units: if u.kind in t.HEAVY or u.spec.has("boss"): u.hp=0
 t.mood=0
 play(2.)
 assert(t.mood==t.FIGHT and t.gains[1]>.8 and t.gains[3]==0.)
 # They call for help: everything plays.
 site.waves=1
 play(1.9)
 assert(t.mood==t.WAR and is_equal_approx(t.gains[3],.85) and is_equal_approx(t.gains[2],.72))
 # It ends some seconds after the fight does, and slowly.
 site.alert=false
 play(t.KEEP-.6)
 assert(t.mood==t.WAR)
 play(1.)
 assert(t.mood==t.TENSE and t.gains[3]>.2)
 play(t.FALL)
 assert(t.gains[3]==0. and t.gains[1]==0. and t.gains[0]>.9)
 g.craft.position=Vector3(900.,300.,900.)
 h.reset()
 play(t.KEEP+t.FALL+1.)
 assert(t.mood==t.CALM and not t.score.playing)
 assert(t.RISE>=1.5 and t.FALL<=3.)
 # A walled base: a pulse while you hide, all of it once the siren sounds.
 fresh()
 var y=g.missions.yards[0]
 g.craft.position=y.center+Vector3(0.,20.,30.)
 g.missions.advance(g,STEP)
 play(.3)
 assert(t.mood==t.TENSE,str(t.mood))
 h.sites[y.key].alert=true
 play(.3)
 assert(t.mood==t.WAR)
 # A few quiet notes in calm air, by day and by night.
 fresh()
 t.quiet=.1
 play(1.)
 assert(t.extra.playing and t.extra.stream==t.tunes.swell and not t.score.playing and t.quiet>90.)
 g.sky.day=0.
 t.extra.stop()
 t.quiet=.1
 play(1.)
 assert(t.extra.stream==t.tunes.dusk)
 print("PASS music follows the danger in four steps, with fades of %.1f to %.1f s"%[t.RISE,t.FALL])

func ducking():
 fresh()
 play(.5)
 assert(t.duck==1.)
 var shot=missile()
 play(.5)
 assert(t.duck>=.4 and t.duck<=.6)
 h.rounds.erase(shot)
 play(1.)
 assert(t.duck==1.)
 r.tell("freed")
 r.advance(STEP)
 play(.4)
 assert(t.duck>.6 and t.duck<.8)
 print("PASS warnings halve the music and voices lower it")

func victory():
 fresh()
 t.mood=t.WAR
 t.gains=[0.,.8,.72,.85]
 t.celebrate()
 assert(t.extra.playing and t.jingle)
 play(1.)
 assert(t.gains.max()==0.)
 t.extra.stop()
 play(.1)
 assert(not t.jingle)
 print("PASS a victory tune clears the stage")

func press(event:InputEvent):
 g._input(event)

func station():
 fresh()
 t.air=5.
 play(.2)
 assert(not t.station.playing and not t.listening(g))
 var tap=InputEventScreenTouch.new()
 tap.pressed=true
 tap.position=t.button().get_center()
 press(tap)
 assert(t.listening(g) and not g.fingers.has(tap.index))
 play(.1)
 assert(t.station.playing and t.station.stream==t.tunes[t.SONGS[0]] and r.queue.size()+int(not r.now.is_empty())==1)
 # The score is silent while a song plays.
 h.skywatch.lock=.2
 play(2.)
 assert(t.mood==t.TENSE and t.gains.max()==0.)
 h.skywatch.lock=0.
 # The host talks between two songs, then the next one starts.
 r.clear()
 t.air=t.tunes[t.SONGS[0]].get_length()-.1
 play(.3)
 assert(t.song==-1 and not r.queue.is_empty() and r.queue[0].channel=="pirate")
 t.station.stop()
 play(t.TALK)
 assert(t.song==1 and t.station.playing and t.station.stream==t.tunes[t.SONGS[1]])
 # Nobody carries the radio on foot. The station goes on without you.
 var at:float=t.air
 g.walker.active=true
 g.player=g.walker
 play(2.)
 assert(not t.station.playing and t.air>at+1.9)
 assert(not t.handle(g,tap,true))
 g.walker.active=false
 g.player=g.craft
 play(.1)
 assert(t.station.playing)
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_B
 press(key)
 assert(not t.listening(g))
 var pad=InputEventJoypadButton.new()
 pad.pressed=true
 pad.button_index=JOY_BUTTON_DPAD_RIGHT
 press(pad)
 assert(t.listening(g))
 press(pad)
 play(2.)
 assert(not t.station.playing)
 print("PASS Radio Pelican by touch, key and controller, with a host between songs")

func options():
 fresh()
 var p=g.preferences
 p.put(g,"music",0)
 assert(t.music_db<-70.)
 p.put(g,"voices",0)
 assert(r.voice_db<-70.)
 p.put(g,"chatter",0)
 p.put(g,"enemies",0)
 p.put(g,"words",3)
 assert(r.most==0 and not r.enemy and r.size==3)
 # A pause holds the words and the voice.
 fresh()
 r.tell("freed")
 r.advance(STEP)
 g.state="PAUSED"
 g._process(STEP)
 assert(r.voice.stream_paused)
 g.state=""
 g._process(STEP)
 assert(not r.voice.stream_paused)
 print("PASS volume, text size, talk and enemy settings, and a pause")

# The longest text at the largest size ends above the thumb stick, beside the sights.
func screen():
 fresh()
 var tallest=0.
 for size in [1,2,3]:
  for line in Chatter.all():
   var words=TextParagraph.new()
   words.add_string(line[1],ThemeDB.fallback_font,r.SIZES[size])
   words.width=r.WIDE[size]-34.
   tallest=maxf(tallest,words.get_size().y+41.)
 assert(r.TOP+tallest<720.-160.-g.THROW,str(tallest))
 assert(not t.button().intersects(Rect2(32.,24.,314.,86.)) and not t.button().intersects(Rect2(32.,153.,211.,36.)))
 var widest=0.
 for kind in g.sky.KINDS: widest=maxf(widest,ThemeDB.fallback_font.get_string_size(g.sky.KINDS[kind].name,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)
 assert(109.+widest<t.button().position.x,str(widest))
 print("PASS the words and the button fit beside the other displays")

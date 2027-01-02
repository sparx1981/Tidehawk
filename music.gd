extends Node
# Music that follows the danger. Most of the time there is none.
# Four loops of the same length play together: a low pulse, drums, guitar with bass, and a fierce part on top.
# How loud each one is depends on what the enemy knows. tools/music/compose.py writes them all.
const LOOPS=["bed","drums","guitar","fury"]
const CALM=0
const TENSE=1            # Near the enemy, and nobody has noticed.
const FIGHT=2
const WAR=3              # Reinforcements, heavy machines or an alarm inside a walled base.
const MIX=[[0.,0.,0.,0.],[.95,0.,0.,0.],[.5,.9,.45,0.],[0.,.8,.72,.85]]
const LEVEL=-12.5        # Above the rotor, below the explosions.
const RISE=1.5           # Seconds for a part to come in.
const FALL=3.
const KEEP=7.            # Seconds a fight must be over before the music believes it.
const HEAVY=["tank","gunship","frigate","jet","seaplane","juggernaut","siege","warden"]
# Radio Pelican plays round the clock, whether anybody listens or not.
const SONGS=["rumba","surf","boat"]
const TALK=8.            # Seconds between two songs, for the host.
var score:=AudioStreamPlayer.new()
var extra:=AudioStreamPlayer.new()     # Quiet moments, and the tune for a job well done.
var station:=AudioStreamPlayer.new()
var layers:=AudioStreamSynchronized.new()
var gains=[0.,0.,0.,0.]
var mood=CALM
var hold=0.
var look=0.
var quiet=70.            # Seconds until the next quiet moment.
var duck=1.
var swell=0.             # How much of the quiet moment is heard.
var jingle=false         # The victory tune is playing.
var music_db=0.
var air=0.               # The time on the station's clock.
var song=-1
var tunes={}
var turns=0

func build():
 for i in LOOPS.size():
  var loop:AudioStreamOggVorbis=load("res://music/%s.ogg"%LOOPS[i])
  loop.loop=true
  layers.stream_count=i+1
  layers.set_sync_stream(i,loop)
  layers.set_sync_stream_volume(i,-80.)
 score.stream=layers
 for name in ["swell","dusk","win"]+SONGS: tunes[name]=load("res://music/%s.ogg"%name)
 for player in [score,extra,station]:
  player.volume_db=-80.
  add_child(player)
 air=randf()*200.

func reset():
 mood=CALM
 hold=0.
 swell=0.
 jingle=false
 extra.stop()

# ---- What is going on ----

func judge(g) -> int:
 var h=g.hostiles
 if g.state!="" or not g.sortie_complete: return CALM
 if g.trial.index>0: return FIGHT
 var level=CALM
 if h.raider()!=null: return WAR
 if h.skywatch.lock>.1 or not h.rounds.is_empty(): level=TENSE
 for site in h.sites.values():
  if not h.contested(site.rank,g): continue
  var gap:float=h.flat(g.player.position,site.center)-site.radius
  var yard=g.missions.yard_of(site.rank)
  if yard and g.missions.done(g,yard) or g.operations.over(g,site.rank): continue
  if site.alert and gap<70.:
   if yard or site.waves>0: return WAR
   for u in site.units: if u.hp>0 and (u.kind in HEAVY or u.spec.has("boss")) and h.flat(u.node.position,g.player.position)<75.: return WAR
   level=FIGHT
  elif gap<(26. if not yard else 42.): level=maxi(level,TENSE)
 return level

func warned(g) -> bool:
 return g.hostiles.incoming()>0 or g.hostiles.skywatch.lock>.25 or g.mayday.falling or g.mayday.left>0.

# ---- The station ----

func listening(g) -> bool: return g.preferences.on("cockpit") and g.state=="" and not g.walker.active and not g.mayday.falling

# What is on the air now: [song, or -1 while the host talks, seconds into it].
func programme() -> Array:
 var total=0.
 for name in SONGS: total+=tunes[name].get_length()+TALK
 var at=fmod(air,total)
 for i in SONGS.size():
  var long:float=tunes[SONGS[i]].get_length()
  if at<long: return [i,at]
  at-=long
  if at<TALK: return [-1,at]
  at-=TALK
 return [0,0.]

func tune_in(g,dt:float):
 air+=dt
 if not listening(g):
  if station.playing: station.volume_db-=dt*60.
  if station.volume_db<-50.: station.stop()
  song=-1
  return
 var on=programme()
 if on[0]!=song or (on[0]>=0 and not station.playing):
  if on[0]>=0:
   station.stream=tunes[SONGS[on[0]]]
   station.play(on[1])
  elif on[1]<1.:
   turns+=1
   g.radio.host(g,turns)
  song=on[0]
 station.volume_db=-12.5+music_db+linear_to_db(maxf(.001,duck*(.45 if jingle else 1.)))

func toggle(g):
 var now:bool=not g.preferences.on("cockpit")
 g.preferences.values.cockpit=1 if now else 0 # apply() would hitch in flight.
 g.preferences.save()
 if now: g.radio.host(g,0)

# ---- Each frame ----

func celebrate():
 extra.stream=tunes.win
 extra.volume_db=-9.+music_db
 extra.play()
 jingle=true
 hold=KEEP

func advance(g,dt:float):
 look-=dt
 if look<=0.:
  var passed=.25-look
  look=.25
  var want=judge(g)
  if want>=mood:
   mood=want
   hold=0.
  else:
   hold+=passed
   if hold>=KEEP or g.state!="":
    mood=want
    hold=0.
 if jingle and not extra.playing: jingle=false
 var want=1.
 if warned(g): want=.5
 elif g.radio.voice.playing: want=.68
 duck=move_toward(duck,want,dt*(3.5 if want<duck else .9))
 tune_in(g,dt)
 # The score steps back for the station and for a victory.
 var open=0. if listening(g) or jingle or g.state!="" else 1.
 var heard=false
 for i in LOOPS.size():
  var to:float=MIX[mood][i]*open
  gains[i]=move_toward(gains[i],to,dt/(RISE if to>gains[i] else (FALL if g.state=="" and not jingle else .8)))
  layers.set_sync_stream_volume(i,linear_to_db(maxf(.0001,gains[i])))
  if gains[i]>.001: heard=true
 if heard and not score.playing: score.play()
 elif not heard and score.playing: score.stop()
 score.volume_db=LEVEL+music_db+linear_to_db(duck)
 rest(g,dt)

# Now and then, in calm air, somebody plays a few notes.
func rest(g,dt:float):
 if jingle:
  extra.volume_db=-9.+music_db
  return
 var title:bool=g.state=="TIDEHAWK"
 var calm:bool=mood==CALM and not listening(g) and (g.state=="" or title)
 if calm and not extra.playing:
  quiet-=dt*(20. if title else 1.)
  if quiet<=0.:
   quiet=randf_range(110.,200.)
   extra.stream=tunes.swell if g.sky.day>.35 else tunes.dusk
   swell=1.
   extra.volume_db=-11.5+music_db
   extra.play()
 if not extra.playing: return
 swell=move_toward(swell,1. if calm else 0.,dt/(1.5 if not calm else .5))
 extra.volume_db=-11.5+music_db+linear_to_db(maxf(.0001,swell*duck))
 if swell<=0.: extra.stop()

# ---- The button ----

func button() -> Rect2: return Rect2(251.,115.,95.,74.)

func handle(g,e,tap:bool) -> bool:
 if g.walker.active: return false
 var pressed=(tap and button().has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_B) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_DPAD_RIGHT)
 if pressed: toggle(g)
 return pressed

func draw(g):
 if g.walker.active: return
 var on:bool=g.preferences.on("cockpit")
 var tone:Color=Color("ffbf4d") if on else Color("c3ced2")
 var box=button()
 g.hud.draw_rect(box,Color(.018,.055,.074,.77))
 if on: g.hud.draw_rect(box,Color(tone,.8),false,1.5)
 var c=box.position+Vector2(box.size.x*.5,26.)
 # A note, with waves while the station plays.
 g.hud.draw_circle(c+Vector2(-5.,7.),4.6,tone)
 g.hud.draw_line(c+Vector2(-1.,7.),c+Vector2(-1.,-10.),tone,2.4,true)
 g.hud.draw_line(c+Vector2(-1.,-10.),c+Vector2(7.,-5.),tone,3.,true)
 if on:
  for i in 2:
   var r=13.+i*6.
   g.hud.draw_arc(c,r,-.55,.55,10,Color(tone,.5+.4*sin(g.timer*5.-i)),2.,true)
   g.hud.draw_arc(c,r,PI-.55,PI+.55,10,Color(tone,.5+.4*sin(g.timer*5.-i)),2.,true)
 g.label(box.position+Vector2(box.size.x*.5,62.),"MUSIC  "+("ON" if on else "OFF"),14,tone,true)

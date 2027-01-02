extends Node3D
# The sound of the island: waves, wind in the leaves, birdsong by day, insects and frogs by night,
# and the calls of whatever lives close by. It all goes quiet for storms and for fights.
const Forest=preload("res://flora/island_forest.gd")
const BEDS={
 "surf":{"stream":preload("res://sounds/surf.wav"),"gain":-9.},
 "breeze":{"stream":preload("res://sounds/breeze.wav"),"gain":-17.},
 "chorus":{"stream":preload("res://sounds/chorus.wav"),"gain":-11.},
 "crickets":{"stream":preload("res://sounds/crickets.wav"),"gain":-17.},
 "frogs":{"stream":preload("res://sounds/frogs.wav"),"gain":-11.},
 "falls":{"stream":preload("res://sounds/falls.wav"),"gain":-7.}}
# Cries: the recordings to pick from, loudness and the distance at which it starts to fade.
const CRIES={
 "gull":[[preload("res://sounds/gull_a.wav"),preload("res://sounds/gull_b.wav")],-9.,11.],
 "parrot":[[preload("res://sounds/parrot_a.wav"),preload("res://sounds/parrot_b.wav")],-10.,10.],
 "egret":[[preload("res://sounds/egret.wav")],-9.,9.],
 "kite":[[preload("res://sounds/kite.wav")],-12.,14.],
 "goat":[[preload("res://sounds/goat.wav")],-7.,8.],
 "cow":[[preload("res://sounds/cow.wav")],-4.,11.],
 "deer":[[preload("res://sounds/deer.wav")],-7.,8.],
 "monkey":[[preload("res://sounds/monkey.wav")],-7.,10.],
 "jaguar":[[preload("res://sounds/jaguar.wav")],-3.,14.],
 "crocodile":[[preload("res://sounds/crocodile.wav")],-4.,11.],
 "dolphin":[[preload("res://sounds/dolphin.wav")],-5.,9.],
 "horn":[[preload("res://sounds/horn.wav")],-5.,11.],
 "glass":[[preload("res://sounds/glass_a.wav"),preload("res://sounds/glass_b.wav")],-7.,9.],
 "crunch":[[preload("res://sounds/crunch.wav")],-3.,11.],
 "skid":[[preload("res://sounds/skid.wav")],-8.,10.],
 "flare":[[preload("res://sounds/flare.wav")],-1.,20.],
 "hello":[[preload("res://sounds/hello.wav")],-9.,7.],
 "bell":[[preload("res://sounds/bell.wav")],3.,26.],
 "song":[[preload("res://sounds/song_a.wav"),preload("res://sounds/song_b.wav"),preload("res://sounds/song_c.wav"),preload("res://sounds/song_d.wav")],-13.,8.]}
const VOICES=8

var beds={}
var levels={}             # How loud each bed is, from 0 to 1.
var wanted={}
var voices:Array[AudioStreamPlayer3D]=[]
var next=0
var look=0.
var idle=2.
var sing=3.
var hush=0.               # Seconds of silence left after a shot or a blast.
var calm=1.               # 1 when animals dare to make a noise.
var played=[]             # The last few cries, for the tests.
var random=RandomNumberGenerator.new()

func build(_g):
 random.seed=417
 for key in BEDS:
  var player=AudioStreamPlayer.new()
  var stream:AudioStreamWAV=BEDS[key].stream
  stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
  stream.loop_end=int(stream.get_length()*stream.mix_rate)
  player.stream=stream
  player.volume_db=-80.
  add_child(player)
  beds[key]=player
  levels[key]=0.
  wanted[key]=0.
 for i in VOICES:
  var player=AudioStreamPlayer3D.new()
  player.max_distance=190.
  player.attenuation_filter_cutoff_hz=5200.
  player.attenuation_filter_db=-16.
  add_child(player)
  voices.append(player)

func startle(point:Vector3,reach:float):
 if point.distance_to(get_parent().cam.position)<reach*2.6: hush=maxf(hush,14.)

# The share of everything that gets past the noise of the helicopter or the engine.
static func heard(g) -> float:
 if g.flying(): return lerpf(1.,.34,clampf(g.impacts.spin,0.,1.))
 if g.rover.active: return lerpf(.8,.4,clampf(g.rover.velocity.length()/14.,0.,1.))
 return 1.

# How much of each bed belongs here at this hour and in this weather.
func judge(g,eye:Vector3) -> Dictionary:
 var ground:float=g.height(eye.x,eye.z)
 var above=maxf(0.,eye.y-maxf(0.,ground))
 var wet=0.
 var close=0.
 for k in 12:
  var way=Vector2.from_angle(TAU*k/12.)
  for reach in [14.,42.,88.]:
   if g.height(eye.x+way.x*reach,eye.z+way.y*reach)<.2:
    wet+=1./12.
    close+=(1.35-reach/80.)/12.
    break
 # Loudest at the water's edge. Far out at sea there is nothing to break on.
 var shore=clampf(close*1.9,0.,1.)*(1.-.72*smoothstep(.8,1.,wet))
 var p=Vector2(eye.x,eye.z)
 var region:int=g.forest.biome(p,ground,g.forest.patches.get_noise_2dv(p))
 var leaves:float={Forest.COAST:.5,Forest.DELTA:.75,Forest.FARM:.7,Forest.DRY:.55,Forest.RAINFOREST:1.,Forest.RIDGE:.3,Forest.TOWN:.25}[region]*(1.-wet*.8)
 var hour:float=g.sky.hour
 var day=smoothstep(5.,6.1,hour)*(1.-smoothstep(18.6,19.8,hour))
 var dawn=smoothstep(5.,5.9,hour)*(1.-smoothstep(8.5,10.5,hour))
 var dusk=smoothstep(16.6,17.8,hour)*(1.-smoothstep(18.9,19.8,hour))
 var night=1.-smoothstep(4.6,5.8,hour) if hour<12. else smoothstep(18.3,19.8,hour)
 var dry=1.-smoothstep(.12,.6,g.sky.rain)
 var low=exp(-above/46.)
 return {
  "surf":shore*(.45+.55*clampf(g.sky.sea/1.6,0.,1.))*exp(-above/75.),
  "falls":roar(g,eye),
  "breeze":clampf(.25+.5*(g.sky.wind-1.)+above*.006,.15,1.)*(.4+.6*leaves),
  "chorus":day*leaves*(.38+.62*maxf(dawn,dusk*.7))*dry*low,
  "crickets":night*(.35+.65*leaves)*(1.-wet*.7)*dry*low,
  "frogs":clampf(night+.35*smoothstep(.02,.3,g.sky.rain),0.,1.)*(1. if region==Forest.DELTA else .32 if region in [Forest.RAINFOREST,Forest.FARM] else 0.)*low}

# Falling water is heard from across the lake. The nearest fall counts, from its foot to its edge.
func roar(g,eye:Vector3) -> float:
 var loud=0.
 for fall in g.full_world.gorge.plunges:
  var foot:Vector3=fall[0]
  var gap=eye.distance_to(Vector3(foot.x,clampf(eye.y,0.,38.),foot.z))
  if gap<420.: loud=maxf(loud,fall[2]*lerpf(.7,1.,clampf(fall[1]/5.,0.,1.))*exp(-maxf(0.,gap-9.)/78.))
 return clampf(loud,0.,1.)

func play(g,kind:String,p:Vector3,tone:float=1.):
 if not CRIES.has(kind): return
 var cry:Array=CRIES[kind]
 var player=voices[next]
 next=(next+1)%VOICES
 player.stream=cry[0][random.randi()%cry[0].size()]
 player.unit_size=cry[2]
 player.pitch_scale=random.randf_range(.92,1.09)*tone
 player.volume_db=cry[1]+g.nature_db+linear_to_db(heard(g))
 player.position=p
 player.play()
 played.append(kind)
 if played.size()>12: played.pop_front()

# One of the animals close by says something now and then.
func chatter(g):
 var near=[]
 for f in g.wildlife.flocks: if f.kind!="bat" and not f.birds.is_empty(): near.append([f.kind,f.birds[0].p])
 for h in g.wildlife.herds: if not h.beasts.is_empty(): near.append([h.kind,h.beasts[0].p])
 near=near.filter(func(x): return x[1].distance_to(g.cam.position)<95. and (g.sky.hour>5.4 and g.sky.hour<19.6 or x[0]=="cow"))
 if near.is_empty(): return
 var pick=near[random.randi()%near.size()]
 play(g,pick[0],pick[1])

func advance(g,dt:float):
 var eye:Vector3=g.cam.position
 var still:bool=g.state!=""
 hush=maxf(0.,hush-dt)
 var quiet:bool=hush>0. or g.hostiles.engaged()
 calm=move_toward(calm,0. if quiet else 1.,dt*(1.6 if quiet else .12))
 look-=dt
 if look<=0.:
  look=.3
  wanted=judge(g,eye)
 var passing=heard(g)
 for key in beds:
  var share:float=0. if still else wanted[key]*(calm if key in ["chorus","crickets","frogs"] else 1.)
  levels[key]=move_toward(levels[key],share,dt*(.9 if share<levels[key] else .45))
  var player:AudioStreamPlayer=beds[key]
  if levels[key]>.004:
   player.volume_db=BEDS[key].gain+linear_to_db(levels[key]*passing)+g.nature_db
   if not player.playing: player.play(random.randf()*player.stream.get_length())
  elif player.playing: player.stop()
 for cry in g.wildlife.calls+g.townsfolk.calls:
  if not still and cry[1].distance_to(eye)<170.: play(g,cry[0],cry[1])
 g.wildlife.calls.clear()
 g.townsfolk.calls.clear()
 if still or calm<.8 or g.sky.rain>.5: return
 idle-=dt
 if idle<=0.:
  idle=random.randf_range(4.,10.)
  chatter(g)
 # A single songbird in the nearest trees, for anyone on the ground.
 sing-=dt
 if sing<=0.:
  sing=random.randf_range(3.,8.) if g.sky.hour<10. else random.randf_range(6.,15.)
  if wanted.get("chorus",0.)>.12:
   var a=random.randf()*TAU
   play(g,"song",eye+Vector3(cos(a)*random.randf_range(8.,24.),random.randf_range(1.,6.),sin(a)*random.randf_range(8.,24.)))

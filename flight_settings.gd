extends RefCounted

# Every option in one table. A row has either choices or a range. base is the default.
const Startup=preload("res://startup.gd")
const About=preload("res://about.gd")
const TABS=["GAMEPLAY","GRAPHICS","LIGHT","AUDIO","CONTROLS","DISPLAY"]
const OPTIONS=[
 [
  {"id":"difficulty","name":"Difficulty","choices":["STORY","STANDARD","TACTICAL"],"base":1,"notes":[
   "Hits and fire do half the damage, enemies aim worse and fuel lasts longer.",
   "The normal game.",
   "Hits and fire do half as much damage again, and enemies aim better."],"tail":"You can change this at any time."},
  {"id":"aim","name":"Aim assist","choices":["OFF","ON"],"base":1,"notes":[
   "You do all the aiming. Only a target close to the nose or the middle of the screen is locked.",
   "The helicopter turns to the nearest target as you fire. On foot and in vehicles, the gun helps you settle on a target."]},
  {"id":"autofire","name":"Auto-fire","choices":["OFF","ON"],"base":0,"notes":[
   "You fire the gun yourself.",
   "The gun fires by itself while a target is in your sights. You still launch the rockets."]},
  {"id":"camera","name":"Camera view","choices":["TACTICAL","CHASE","NOSE"],"base":0,"notes":[
   "From high above, with north always up.",
   "From behind the helicopter as it turns.",
   "From the front of the aircraft."],"tail":"The VIEW button changes this during play. Vehicles use the same setting."},
  {"id":"follow","name":"Camera follow","choices":["LOOSE","NORMAL","TIGHT"],"base":1,"notes":[
   "The camera swings round slowly behind you.",
   "The camera follows your turns with a short delay.",
   "The camera stays right behind you."],"tail":"This affects the chase view and the vehicles."},
  {"id":"day","name":"Time of day","choices":["CHANGES","ALWAYS DAY"],"base":0,"notes":[
   "A full day and night lasts 24 minutes.",
   "The clock stops before sunset, so it never gets dark. The weather still changes."]},
  {"id":"chatter","name":"Radio talk","choices":["MISSIONS ONLY","LESS","ALL"],"base":2,"notes":[
   "Only orders and warnings.",
   "Orders, warnings and now and then a remark.",
   "Everybody talks: your co-pilot, the enemy and the host of Radio Pelican."]}],
 [
  {"id":"quality","name":"Quality","choices":["LOW","MEDIUM","HIGH","ULTRA","CUSTOM"],"base":2,"notes":[
   "For older phones, or to save battery.",
   "A balance of looks and speed.",
   "The full look at 60 frames per second.",
   "The most detail. Only the newest phones hold 60 frames per second with it, and it uses the most battery.",
   "Your own mix of the options below."],"tail":"Choosing one sets every option below, and those on the LIGHT tab. The render scale follows your screen."},
  {"id":"scale","name":"Render scale","low":40,"high":100,"step":5,"unit":"%","base":100,"help":"Sharpness of the 3D world, against the sharpness of your screen. Lower is faster. On a very fine screen 50 to 75% already looks sharp. The display and menus stay sharp."},
  {"id":"fps","name":"Frame rate limit","choices":["30","60","90","120"],"base":1,"help":"The most frames drawn per second. 90 and 120 need a screen that supports them. 30 saves the most battery."},
  {"id":"smooth","name":"Smooth edges","choices":["OFF","FXAA","MSAA 2X","MSAA 4X"],"base":1,"help":"Softens jagged edges. FXAA is quick. MSAA is cleaner but slower."},
  {"id":"water","name":"Water reflections","choices":["OFF","LOW","HIGH"],"base":2,"help":"Mirrors the coast and sky in the water. Turning this off helps a lot on slower phones."},
  {"id":"grass","name":"Grass","choices":["LOW","MEDIUM","HIGH","ULTRA"],"base":2,"help":"How thick the grass and flowers grow around you."},
  {"id":"plants","name":"Trees and plants","choices":["LOW","MEDIUM","HIGH","ULTRA"],"base":2,"help":"How much detail trees and bushes keep, and how far away you can see them."},
  {"id":"relief","name":"Surface depth","choices":["OFF","LOW","HIGH"],"base":2,"help":"Road stones, bricks, tiles and rock close to you stand out, hide what is behind them and cast small shadows."},
  {"id":"faces","name":"Faces up close","choices":["OFF","LOW","HIGH"],"base":2,"help":"People close to you get finer heads, with real skin, eyes, lashes and hair. LOW does this for the nearest two, HIGH for four."},
  {"id":"effects","name":"Smoke and debris","choices":["LOW","MEDIUM","HIGH"],"base":2,"help":"How much smoke, fire, spray and flying debris is drawn at once."}],
 [
  {"id":"shadows","name":"Shadows","choices":["OFF","LOW","MEDIUM","HIGH","ULTRA"],"base":3,"help":"Shadows cast by the sun and the moon. Higher settings are sharper and reach further."},
  {"id":"corners","name":"Soft corner shade","choices":["OFF","LOW","HIGH"],"base":1,"help":"Darker corners, and soft shade where things touch the ground. Also called ambient occlusion."},
  {"id":"beams","name":"Sunbeams","choices":["OFF","LOW","HIGH"],"base":2,"help":"Rays of sun between trees, buildings and clouds. They are strongest at sunrise and sunset."},
  {"id":"haze","name":"Haze","choices":["OFF","ON"],"base":1,"help":"Mist that lies in the jungle and the marsh, and dust over dry land."},
  {"id":"bloom","name":"Bloom","choices":["OFF","ON"],"base":1,"help":"A soft glow around very bright lights and explosions."},
  {"id":"halos","name":"Lamp glow","choices":["OFF","ON"],"base":1,"help":"Light that hangs around lamps, headlights and fires, most of all at night."},
  {"id":"flare","name":"Lens flare","choices":["OFF","ON"],"base":1,"help":"A star and faint rings when you look toward the sun."},
  {"id":"focus","name":"Scope and focus","choices":["OFF","SCOPE","ON"],"base":2,"help":"On foot: glass that bends the view and catches the sun in the telescope, and soft edges when you aim."},
  {"id":"blur","name":"Motion blur","choices":["OFF","LOW","ON"],"base":1,"help":"The edges of the picture streak at high speed. Reduced motion turns this off."},
  {"id":"wide","name":"Wider view at speed","choices":["OFF","ON"],"base":1,"help":"The view opens up as you speed up. Reduced motion turns this off."}],
 [
  {"id":"master","name":"Master volume","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"All sound in the game."},
  {"id":"engines","name":"Engines","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"The rotor, and the engines of the vehicles and the boat."},
  {"id":"sounds","name":"Weapons and effects","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"Guns, rockets, explosions, impacts, footsteps and splashes."},
  {"id":"music","name":"Music","low":0,"high":100,"step":10,"unit":"%","base":80,"help":"The score that follows the danger, and the songs on the radio."},
  {"id":"cockpit","name":"Radio Pelican","choices":["OFF","ON"],"base":0,"notes":[
   "No songs on the move. The music follows the danger instead.",
   "Songs play while you fly, drive or sail."],"tail":"The MUSIC button changes this during play."},
  {"id":"voices","name":"Radio voices","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"How loud people on the radio speak. At 0% you still see the words."},
  {"id":"enemies","name":"Enemy radio","choices":["OFF","ON"],"base":1,"notes":[
   "You never hear the enemy talk.","You listen in on the enemy."]},
  {"id":"weather","name":"Weather","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"Rain and thunder."},
  {"id":"nature","name":"Nature and people","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"Waves, wind, birdsong, insects, animals and car horns."},
  {"id":"alarms","name":"Warnings","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"The missile siren and the lock-on beeps. The display also shows every warning."}],
 [
  {"id":"pace","name":"Flight speed","low":60,"high":150,"step":10,"unit":"%","base":100,"help":"Top speed of the helicopter, and how hard it speeds up and stops. 100% is 42 m/s. Lower is calmer."},
  {"id":"turn","name":"Turn speed","low":50,"high":150,"step":10,"unit":"%","base":100,"help":"How fast the helicopter turns when you push the right stick sideways."},
  {"id":"climb","name":"Climb speed","low":4,"high":16,"step":2,"unit":" m/s","base":8,"help":"How fast the helicopter climbs and descends."},
  {"id":"vertical","name":"Flight up and down","choices":["NORMAL","INVERTED"],"base":0,"notes":[
   "Push the right stick up to climb.","Push the right stick down to climb."]},
  {"id":"look","name":"Look speed","low":50,"high":150,"step":10,"unit":"%","base":100,"help":"How fast you look around on foot and in vehicles."},
  {"id":"look_vertical","name":"Look up and down","choices":["NORMAL","INVERTED"],"base":0,"notes":[
   "Push or drag up to look up.","Push or drag up to look down."]},
  {"id":"dead","name":"Stick dead zone","low":4,"high":32,"step":2,"unit":"%","base":16,"help":"How far a stick moves before it does anything. Raise this if the helicopter drifts on its own."},
  {"id":"stick","name":"Left touch stick","choices":["FIXED","FLOATING"],"base":0,"notes":[
   "The stick stays in the corner.","The stick appears wherever your left thumb lands."]},
  {"id":"buzz","name":"Vibration","choices":["OFF","LIGHT","FULL"],"base":2,"help":"Shakes the phone or the controller when you are hit, crash, land or fire."}],
 [
  {"id":"hud","name":"Display opacity","low":40,"high":100,"step":10,"unit":"%","base":100,"help":"How solid the gauges, radar and messages look during play."},
  {"id":"touch","name":"Touch button opacity","low":30,"high":100,"step":10,"unit":"%","base":100,"help":"How solid the on-screen sticks and buttons look."},
  {"id":"radar","name":"Radar","choices":["OFF","ON"],"base":1,"notes":[
   "A MAP button takes the place of the radar.","The round radar shows nearby targets and places."]},
  {"id":"words","name":"Radio text","choices":["OFF","SMALL","NORMAL","LARGE"],"base":2,"help":"The words of everybody on the radio, shown on the left of the screen."},
  {"id":"colors","name":"Marker colors","choices":["STANDARD","RED-GREEN","BLUE-YELLOW","BRIGHT"],"base":0,"notes":[
   "Red for enemies, green for freed sites and gold for goals.",
   "Easier to tell apart if red and green look alike to you.",
   "Easier to tell apart if blue and green, or yellow and pink, look alike to you.",
   "Strong colors for bright sunlight or a dim screen."]},
  {"id":"flash","name":"Damage flash","low":0,"high":100,"step":10,"unit":"%","base":100,"help":"How strongly the screen turns red when you are hit."},
  {"id":"calm","name":"Reduced motion","choices":["OFF","ON"],"base":0,"notes":[
   "The camera sways, bobs and pulls back, and the picture blurs with speed.",
   "No head bob, sway, speed zoom, motion blur, heat shimmer or lightning flashes."]}]]
# What each quality level sets. The render scale follows from the screen. See crisp().
const PRESETS=[
 {"fps":0,"smooth":0,"shadows":1,"water":0,"grass":0,"plants":0,"relief":0,"faces":0,"effects":0,"bloom":0,"corners":0,"beams":0,"haze":0,"halos":0,"flare":0,"blur":0,"focus":0},
 {"fps":1,"smooth":1,"shadows":2,"water":1,"grass":1,"plants":1,"relief":1,"faces":1,"effects":1,"bloom":1,"corners":0,"beams":1,"haze":1,"halos":1,"flare":1,"blur":0,"focus":1},
 {"fps":1,"smooth":1,"shadows":3,"water":2,"grass":2,"plants":2,"relief":2,"faces":2,"effects":2,"bloom":1,"corners":1,"beams":2,"haze":1,"halos":1,"flare":1,"blur":1,"focus":2},
 {"fps":1,"smooth":3,"shadows":4,"water":2,"grass":3,"plants":3,"relief":2,"faces":2,"effects":2,"bloom":1,"corners":2,"beams":2,"haze":1,"halos":1,"flare":1,"blur":2,"focus":2}]
# How many lines high the 3D picture is at most. A phone screen is so fine that more cannot be seen.
const LINES=[620.,820.,1080.,1224.]
const BASE=720.            # Lines of the canvas. Up to version 0.89 the whole game was drawn this high and then stretched.
# Shadow map size, reach in metres and filter.
const SHADOWS=[[1024,50.,0],[1024,50.,0],[2048,90.,1],[2048,150.,2],[4096,220.,3]]
const PALETTES=[
 {"RED":"ff6549","BLUE":"75f9ed","GOLD":"ffbc59","PIN":"eba3fb","HELD":"ff5440","FREED":"5fe0bd","HOME":"7fd0ff"},
 {"RED":"ff4a3a","BLUE":"a6d4ff","GOLD":"f9ec8f","PIN":"bd8fd2","HELD":"e8200f","FREED":"3f7bff","HOME":"f5f9fc"},
 {"RED":"ff5a50","BLUE":"7fe9dc","GOLD":"f9b935","PIN":"ee35b0","HELD":"ee1218","FREED":"1ca291","HOME":"e0eef4"},
 {"RED":"ff5a48","BLUE":"ffffff","GOLD":"ffe600","PIN":"ff7bff","HELD":"ff2d1e","FREED":"2dff9a","HOME":"cdf0ff"}]
# Names in settings files from before version 0.68.
const OLDER={"scale":["GRAPHICS","Render scale"],"bloom":["GRAPHICS","Bloom"],"master":["AUDIO","Master volume"],
 "engines":["AUDIO","Rotor volume"],"sounds":["AUDIO","Effects volume"],"turn":["CONTROLS","Turn speed"],"climb":["CONTROLS","Climb speed"],
 "vertical":["CONTROLS","Vertical axis"],"look":["CONTROLS","Turn speed"],"look_vertical":["CONTROLS","Vertical axis"],"dead":["CONTROLS","Stick dead zone"]}
const INK=Color("0b2229")
const TILE=Color("123641")
const SIDE=380.             # Width of the panel that explains a row.
var values=defaults()
var path="user://pilot.cfg"
var opened=false
var about=About.new()
var tab=0
var row=0
var sure=false              # RESET was pressed once.
var grab=-1                 # The finger on a slider.
var save_failed=false
var shaded=-1
var fresh=false             # No settings on file: the first start on this phone.
var advised={}              # The quality level and render scale that tuner.gd found for this phone.

static func defaults() -> Dictionary:
 var all={}
 for rows in OPTIONS:
  for option in rows: if option.id not in ["quality","camera"]: all[option.id]=option.base
 return all

static func find(id:String) -> Dictionary:
 for rows in OPTIONS: for option in rows: if option.id==id: return option
 return {}

static func limits(option:Dictionary) -> Vector2i:
 return Vector2i(0,option.choices.size()-1) if option.has("choices") else Vector2i(option.low,option.high)

# ---- Reading ----

func of(id:String) -> int: return values[id]

func on(id:String) -> bool: return values[id]>0

func share(id:String) -> float: return values[id]*.01

func calm() -> bool: return values.calm>0

# Enemy damage, enemy spread and fuel use, by difficulty.
func toll() -> float: return [.5,1.,1.5][values.difficulty]

func haze() -> float: return [1.6,1.,.75][values.difficulty]

func thirst() -> float: return [.6,1.,1.][values.difficulty]

func quality() -> int:
 for i in PRESETS.size():
  if PRESETS[i].keys().all(func(id): return id=="fps" or values[id]==PRESETS[i][id]): return i
 return PRESETS.size()

# The render scale in percent that gives a level its number of lines on a screen this high.
static func crisp(level:int,tall:float) -> int: return clampi(roundi(LINES[level]/maxf(tall,1.)*20.)*5,40,100)

static func lines(g) -> float:
 var screen:Vector2i=g.get_window().size
 return minf(screen.x,screen.y)

# A scale from before version 0.90 was a share of the canvas, not of the screen. This gives as many lines again.
static func carried(scale:int,tall:float) -> int: return fitting("scale",roundi(scale*BASE/maxf(tall,BASE)))

# Meshes and textures keep the detail that suits the size of the 3D picture, not that of the finer screen.
func detail(g):
 var view:Viewport=g.get_viewport()
 view.mesh_lod_threshold=maxf(1.,lines(g)/BASE)
 view.texture_mipmap_bias=-.75*log(share("scale"))/log(2.)

# What tuner.gd found out about this phone.
func accept(g,level:int,scale:int,smooth:bool):
 advised={"level":level,"scale":scale,"fps":1 if smooth or level>0 else 0}
 values.merge(PRESETS[level],true)
 values.scale=scale
 values.fps=advised.fps
 apply(g)
 save()

# The camera view belongs to the flight screen, which saves it too.
func reading(g,id:String) -> int:
 match id:
  "camera": return g.camera_mode
  "quality": return quality()
 return values[id]

# ---- Saving ----

func restore(g):
 var cfg=ConfigFile.new()
 values=defaults()
 advised={}
 fresh=not path.is_empty() and not FileAccess.file_exists(path)
 if not path.is_empty() and cfg.load(path)==OK:
  if cfg.has_section("phone"): advised={"level":clampi(int(cfg.get_value("phone","level",2)),0,3),"scale":fitting("scale",int(cfg.get_value("phone","scale",100))),"fps":clampi(int(cfg.get_value("phone","fps",1)),0,3)}
  var older=not cfg.has_section("options")
  for id in values:
   var from:Array=OLDER.get(id,["",""]) if older else ["options",id]
   if not cfg.has_section_key(from[0],from[1]): continue
   var value=cfg.get_value(from[0],from[1])
   if value is int: values[id]=fitting(id,value)
  complete(cfg,older)
  # Shadows used to be on or off.
  if older and cfg.get_value("GRAPHICS","Sun shadows",1) is int and cfg.get_value("GRAPHICS","Sun shadows",1)==0: values.shadows=0
  if not cfg.has_section_key("file","screen"):
   # The phone was measured with another picture size. Look again, unless the player chose something else since.
   fresh=not advised.is_empty() and quality()==advised.level and values.scale==advised.scale
   advised={}
   values.scale=carried(values.scale,lines(g))
 elif fresh: values.scale=crisp(2,lines(g))
 apply(g)

# Files from older versions lack the newer options. Keep the quality level they were set to.
func complete(cfg:ConfigFile,older:bool):
 var known=PRESETS[0].keys().filter(func(id): return cfg.has_section_key("options",id))
 if older or known.is_empty() or known.size()==PRESETS[0].size(): return
 var level=values.plants
 for i in PRESETS.size(): if known.all(func(id): return values[id]==PRESETS[i][id]): level=i
 for id in PRESETS[level]: if not id in known: values[id]=PRESETS[level][id]

# The closest value a row can show.
static func fitting(id:String,value:int) -> int:
 var option=find(id)
 var bounds=limits(option)
 if option.has("step"): value=option.low+roundi(float(value-option.low)/option.step)*option.step
 return clampi(value,bounds.x,bounds.y)

func save():
 if path.is_empty(): return
 var cfg=ConfigFile.new()
 for id in values: cfg.set_value("options",id,values[id])
 for id in advised: cfg.set_value("phone",id,advised[id])
 cfg.set_value("file","screen",true)    # The render scale is a share of the screen.
 save_failed=cfg.save(path)!=OK

func put(g,id:String,value:int):
 value=fitting(id,value)
 if value==reading(g,id): return
 match id:
  "camera":
   g.set_camera(value)
   return
  "quality":
   if value<PRESETS.size():
    values.merge(PRESETS[value],true)
    values.scale=crisp(value,lines(g))
  _: values[id]=value
 apply(g)
 if grab<0: save()

func adjust(g,direction:int,wrap=false):
 var option=OPTIONS[tab][row]
 var bounds=limits(option)
 if option.id=="quality": bounds.y=PRESETS.size()-1
 var now=reading(g,option.id)
 var next=now+direction*option.get("step",1)
 # From a custom mix, both ways lead back to a named level.
 if option.id=="quality" and now==PRESETS.size(): next=2 if direction<0 else 3
 if wrap: next=wrapi(next,bounds.x,bounds.y+1) if option.has("choices") else (bounds.x if next>bounds.y else next)
 put(g,option.id,clampi(next,bounds.x,bounds.y))

func reset_tab(g):
 # The quality level also sets the rows of the LIGHT tab.
 var picture:bool=OPTIONS[tab][0].id=="quality"
 if picture: values.merge(PRESETS[OPTIONS[tab][0].base],true)
 for option in OPTIONS[tab]: if values.has(option.id): values[option.id]=option.base
 # Back to what suits this phone, where that is known.
 if picture:
  values.scale=crisp(OPTIONS[tab][0].base,lines(g))
  if not advised.is_empty():
   values.merge(PRESETS[advised.level],true)
   values.scale=advised.scale
   values.fps=advised.fps
 if tab==0: g.set_camera(find("camera").base)
 apply(g)
 save()

static func decibels(volume:float) -> float: return linear_to_db(maxf(.0001,volume))

func apply(g):
 var view:Viewport=g.get_viewport()
 view.scaling_3d_scale=share("scale")
 detail(g)
 Engine.max_fps=[30,60,90,120][values.fps]
 view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if values.smooth==1 else Viewport.SCREEN_SPACE_AA_DISABLED
 view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][values.smooth]
 g.sun.shadow_enabled=values.shadows>0
 if shaded!=values.shadows:
  shaded=values.shadows
  var shade=SHADOWS[shaded]
  RenderingServer.directional_shadow_atlas_set_size(shade[0],true)
  RenderingServer.directional_soft_shadow_filter_set_quality(shade[2])
  g.radiance.reach=shade[1]
 g.radiance.refit(g)
 g.environment.glow_enabled=on("bloom")
 g.occlusion.visible=on("corners")
 g.occlusion.material_override.set_shader_parameter("taps",[6,7,12][values.corners])
 if g.radiance.beams!=values.beams: g.radiance.set_beams(values.beams)
 g.mist_material.set_shader_parameter("steps",[4,5,6][values.beams])
 g.radiance.hazy=on("haze")
 g.radiance.glows=on("halos")
 g.radiance.flares=on("flare")
 g.reflect()
 g.forest.set_level(values.plants)
 RenderingServer.global_shader_parameter_set("surface_depth",float(values.relief))
 g.closeup.level=values.faces
 g.meadow.thin([.34,.68,1.,1.][values.grass],[0.,.30,.46,.86][values.grass])
 g.weapons.most=[240,460,g.weapons.LIMIT][values.effects]
 g.weapons.lumps=[18,42,g.weapons.CHUNKS][values.effects]
 g.weapons.lights=[3,5,8][values.effects]
 AudioServer.set_bus_volume_db(0,decibels(share("master")))
 AudioServer.set_bus_mute(0,values.master==0)
 g.engine_db=-17.+decibels(share("engines"))
 g.engine.volume_db=g.engine_db
 g.weapons.effects_db=decibels(share("sounds"))
 g.weather_db=decibels(share("weather"))
 g.nature_db=decibels(share("nature"))
 g.alarm_db=decibels(share("alarms"))
 g.music.music_db=decibels(share("music"))
 g.radio.voice_db=decibels(share("voices"))
 g.radio.most=values.chatter
 g.radio.enemy=on("enemies")
 g.radio.size=values.words
 g.sky.steady=on("day")
 g.sky.soft=calm()
 var tones=PALETTES[values.colors]
 for name in ["RED","BLUE","GOLD","PIN"]: g.set(name,Color(tones[name]))
 for name in ["HELD","FREED","HOME"]: g.atlas.set(name,Color(tones[name]))
 g.atlas.repaint()

# ---- Layout ----

# Where the SETTINGS button sits on the pause screen.
func button(_g) -> Rect2: return Rect2(554.,44.,234.,60.)

func back(g) -> Rect2: return Rect2(g.hud.size.x-194.,12.,170.,52.)

func section(g,i:int) -> Rect2:
 var wide=(g.hud.size.x-48.)/TABS.size()
 return Rect2(24.+i*wide,78.,wide-6.,50.)

func line(g,i:int) -> Rect2:
 var pitch=minf(62.,(g.hud.size.y-142.-46.)/OPTIONS[tab].size())
 return Rect2(24.,142.+i*pitch,g.hud.size.x-48.-SIDE-14.,pitch-5.)

func panel(g) -> Rect2: return Rect2(g.hud.size.x-24.-SIDE,142.,SIDE,g.hud.size.y-142.-52.)

func reset_rect(g) -> Rect2:
 var box=panel(g)
 return Rect2(box.position.x+14.,box.end.y-64.,SIDE-28.,50.)

func test_rect(g) -> Rect2:
 var box=reset_rect(g)
 box.position.y-=60.
 return box

func tune_rect(g) -> Rect2:
 var box=reset_rect(g)
 box.position.y-=120.
 return box

# Where the choices or the slider of a row go.
func field(g,i:int) -> Rect2:
 var box=line(g,i)
 var from=minf(264.,box.size.x*.36)
 return Rect2(box.position.x+from,box.position.y+4.,box.size.x-from-6.,box.size.y-8.)

func choice(g,i:int,j:int) -> Rect2:
 var box=field(g,i)
 var wide=box.size.x/OPTIONS[tab][i].choices.size()
 return Rect2(box.position.x+j*wide,box.position.y,wide-4.,box.size.y)

func arrow(g,i:int,side:int) -> Rect2:
 var box=field(g,i)
 return Rect2(box.position.x if side<0 else box.end.x-64.,box.position.y,60.,box.size.y)

func track(g,i:int) -> Rect2:
 var box=field(g,i)
 return Rect2(box.position.x+80.,box.position.y,box.size.x-80.-158.,box.size.y)

func amount(option:Dictionary,value:int) -> String: return str(value)+option.unit

# ---- Input ----

func close(g):
 opened=false
 sure=false
 if grab>=0: save()
 grab=-1
 g.hud.queue_redraw()

func select_tab(i:int):
 tab=posmod(i,TABS.size())
 row=0
 sure=false

func slide(g,i:int,x:float):
 var option=OPTIONS[tab][i]
 var bar=track(g,i)
 put(g,option.id,roundi(lerpf(option.low,option.high,clampf((x-bar.position.x)/bar.size.x,0.,1.))))

func press_reset(g):
 if sure: reset_tab(g)
 sure=not sure

func testable(g) -> bool: return tab in [1,2] and g.state=="TIDEHAWK"

func last_tab() -> bool: return tab==TABS.size()-1

func handle(g,e,tap:bool):
 if about.opened:
  about.handle(g,e,tap)
  return
 if e is InputEventScreenDrag:
  if e.index==grab: slide(g,row,e.position.x)
  return
 if e is InputEventScreenTouch and not e.pressed:
  if e.index==grab:
   grab=-1
   save()
  return
 if tap:
  touched(g,e)
  return
 var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
 var joy=e.button_index if e is InputEventJoypadButton and e.pressed else -1
 if key==KEY_NONE and joy<0: return
 var count=OPTIONS[tab].size()
 var keep=key==KEY_BACKSPACE or joy==JOY_BUTTON_X
 if key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_BACK]: close(g)
 elif key==KEY_Q or joy==JOY_BUTTON_LEFT_SHOULDER: select_tab(tab-1)
 elif key in [KEY_E,KEY_TAB] or joy==JOY_BUTTON_RIGHT_SHOULDER: select_tab(tab+1)
 elif key==KEY_UP or joy==JOY_BUTTON_DPAD_UP: row=posmod(row-1,count)
 elif key==KEY_DOWN or joy==JOY_BUTTON_DPAD_DOWN: row=(row+1)%count
 elif key==KEY_LEFT or joy==JOY_BUTTON_DPAD_LEFT: adjust(g,-1)
 elif key==KEY_RIGHT or joy==JOY_BUTTON_DPAD_RIGHT: adjust(g,1)
 elif key==KEY_ENTER or joy==JOY_BUTTON_A: adjust(g,1,true)
 elif keep: press_reset(g)
 elif testable(g) and (key==KEY_T or joy==JOY_BUTTON_Y): test(g)
 elif testable(g) and (key==KEY_F or joy==JOY_BUTTON_START): tune(g)
 elif last_tab() and (key==KEY_P or joy==JOY_BUTTON_Y): about.open()
 if not keep: sure=false

func touched(g,e):
 var at:Vector2=e.position
 if reset_rect(g).has_point(at):
  press_reset(g)
  return
 sure=false
 if back(g).has_point(at):
  close(g)
  return
 if testable(g) and test_rect(g).has_point(at):
  test(g)
  return
 if testable(g) and tune_rect(g).has_point(at):
  tune(g)
  return
 if last_tab() and test_rect(g).has_point(at):
  about.open()
  return
 for i in TABS.size():
  if section(g,i).has_point(at):
   select_tab(i)
   return
 for i in OPTIONS[tab].size():
  if not line(g,i).has_point(at): continue
  row=i
  var option=OPTIONS[tab][i]
  if option.has("choices"):
   for j in option.choices.size():
    # CUSTOM only reports a mix. It cannot be chosen.
    if choice(g,i,j).grow(2.).has_point(at) and not (option.id=="quality" and j==PRESETS.size()): put(g,option.id,j)
   return
  for side in [-1,1]:
   if arrow(g,i,side).grow(6.).has_point(at):
    adjust(g,side)
    return
  if track(g,i).grow_individual(12.,4.,12.,4.).has_point(at):
   grab=e.index
   slide(g,i,at.x)
  return

func test(g):
 close(g)
 g.start_benchmark()

# The game starts again and finds the best settings while the loading picture is up.
func tune(g):
 close(g)
 g.start_tuning()

# ---- Display ----

func draw(g):
 if about.opened:
  about.draw(g)
  return
 var h=g.hud
 var a=g.atlas
 var size:Vector2=h.size
 h.draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.06,.08,.97 if g.state=="TIDEHAWK" else .70))
 h.draw_rect(Rect2(0.,0.,size.x,134.),INK)
 a.write(g,Vector2(26.,50.),"SETTINGS",30,Color.WHITE,false,a.bold)
 a.button(g,back(g),"BACK","B",TILE,Color.WHITE)
 for i in TABS.size():
  var box=section(g,i)
  h.draw_rect(box,Color("1d5564") if i==tab else TILE)
  if i==tab: h.draw_rect(Rect2(box.position.x,box.end.y-4.,box.size.x,4.),g.GOLD)
  a.write(g,box.get_center()+Vector2(0.,7.),TABS[i],18,Color.WHITE if i==tab else Color("b9c8cc"),true,a.bold)
 for i in OPTIONS[tab].size(): draw_line(g,i)
 draw_side(g)
 # Under the last tab: who made it, and that it is all invented.
 if last_tab():
  var under=line(g,OPTIONS[tab].size()-1)
  a.write(g,Vector2(under.position.x+18.,under.end.y+28.),Startup.STUDIO,13,Color("c9b48a"),false,a.bold)
  paragraph(g,Startup.FICTION,Vector2(under.position.x+18.,under.end.y+34.),under.size.x-36.,13,Color("93a6ac"))
 var hint="LB  RB  Tabs      D-pad  Choose and change      X  Reset tab" if g.pad>=0 else "Tap a choice, or drag a slider."
 a.write(g,Vector2(26.,size.y-18.),hint,15,Color("a9bbc0"))
 var note="Could not save your settings" if save_failed else "Changes save by themselves"
 a.write(g,Vector2(size.x-26.-a.width(note,15),size.y-18.),note,15,g.RED if save_failed else Color("a9bbc0"))

func draw_line(g,i:int):
 var h=g.hud
 var a=g.atlas
 var option=OPTIONS[tab][i]
 var box=line(g,i)
 var value=reading(g,option.id)
 h.draw_rect(box,Color("17414d") if i==row else Color(INK,.96))
 if i==row: h.draw_rect(Rect2(box.position,Vector2(4.,box.size.y)),g.GOLD)
 var middle=box.get_center().y
 a.write(g,Vector2(box.position.x+18.,middle+7.),option.name,19,Color.WHITE)
 if option.has("choices"):
  for j in option.choices.size():
   var cell=choice(g,i,j)
   var live=j==value
   h.draw_rect(cell,Color(g.GOLD,.96) if live else Color("0f2c35"))
   if not live: h.draw_rect(cell,Color(1.,1.,1.,.10),false,1.)
   var type=16
   while type>11 and a.width(option.choices[j],type,a.bold)>cell.size.x-10.: type-=1
   var faint=option.id=="quality" and j==PRESETS.size() and not live
   a.write(g,cell.get_center()+Vector2(0.,type*.36),option.choices[j],type,Color("10262d") if live else Color("7c9097" if faint else "d6e1e4"),true,a.bold)
  return
 for side in [-1,1]:
  var key=arrow(g,i,side)
  h.draw_rect(key,Color("1a4a57"))
  var at=key.get_center()
  h.draw_line(at-Vector2(9.,0.),at+Vector2(9.,0.),Color.WHITE,3.)
  if side>0: h.draw_line(at-Vector2(0.,9.),at+Vector2(0.,9.),Color.WHITE,3.)
 var bar=track(g,i)
 var part=float(value-option.low)/(option.high-option.low)
 var left=Vector2(bar.position.x,middle)
 h.draw_line(left,left+Vector2(bar.size.x,0.),Color("3c545c"),6.)
 h.draw_line(left,left+Vector2(bar.size.x*part,0.),g.GOLD,6.)
 h.draw_circle(left+Vector2(bar.size.x*part,0.),11.,Color.WHITE)
 a.write(g,Vector2(bar.end.x+52.,middle+7.),amount(option,value),19,Color.WHITE,true,a.bold)

# The panel explains the chosen row and what its current choice does.
func draw_side(g):
 var a=g.atlas
 var box=panel(g)
 var option=OPTIONS[tab][row]
 var value=reading(g,option.id)
 a.plate(g,box,Color(INK,.98),Color(g.BLUE,.35))
 var x=box.position.x+20.
 var y=box.position.y+40.
 a.write(g,Vector2(x,y),option.name,24,Color.WHITE,false,a.bold)
 var shown:String=option.choices[value] if option.has("choices") else amount(option,value)
 y+=34.
 a.write(g,Vector2(x,y),shown,18,g.GOLD,false,a.bold)
 y+=16.
 for text in [option.notes[value] if option.has("notes") else option.help,option.get("tail","")]:
  if text!="": y+=paragraph(g,text,Vector2(x,y),SIDE-40.)+12.
 if option.id=="colors":
  y+=34.
  for item in [["held","Enemy site","9"],["freed","Freed site",""],["home","Your base",""],["goal","Next goal",""],["pin","Waypoint",""]]:
   a.symbol(g,item[0],Vector2(x+18.,y),item[2],14.)
   a.write(g,Vector2(x+52.,y+6.),item[1],17)
   y+=42.
 if testable(g):
  a.button(g,tune_rect(g),"FIND BEST FOR THIS PHONE","START",TILE,g.GOLD,17)
  a.button(g,test_rect(g),"PERFORMANCE TEST","Y",TILE,g.BLUE,17)
 if last_tab(): a.button(g,test_rect(g),"PRIVACY AND CREDITS","Y",TILE,g.BLUE,17)
 a.button(g,reset_rect(g),"PRESS AGAIN TO RESET" if sure else "RESET THIS TAB","X",Color("5a2a22") if sure else TILE,Color.WHITE,17)

func paragraph(g,text:String,at:Vector2,wide:float,size=18,color=Color("d3dfe2")) -> float:
 var block=TextParagraph.new()
 block.add_string(text,ThemeDB.fallback_font,size)
 block.width=wide
 block.draw(g.hud.get_canvas_item(),at,color)
 return block.get_size().y

extends RefCounted

# Everything the hangar sells and what it does. world_zones.gd stores which
# levels are owned and fitted. Flight, weapons and garrisons read numbers here.
const SLOTS={"ammo":1,"extra":2,"armor":1,"defense":1,"paint":1,"craft":1,"crew":1}
const TABS=[["craft","AIRCRAFT"],["ammo","AMMO"],["extra","EXTRAS"],["armor","ARMOR"],["defense","DEFENSE"],["paint","PAINT"]]
# cost: credits for each level. blueprint: the first level also needs one.
# value: the number each level gives. The caller supplies the unfitted number.
const ITEMS={
 "ap":{"slot":"ammo","name":"Armor piercing","tag":"AP","cost":[500,1400,2800],"value":[.8,1.1,1.4],
  "about":"Best against tanks, bunkers, gun trucks, boats and flak guns.",
  "levels":["+80% damage to armor","+110% damage to armor","+140% damage to armor"],"tint":["cfe4ff","ffffff"]},
 "fire":{"slot":"ammo","name":"Incendiary","tag":"FIRE","cost":[500,1400,2800],"value":[.5,.75,1.],
  "about":"Best against troops, trucks, towers and fuel. They catch fire, and flames spread.",
  "levels":["+50% damage, burns for 2 s","+75% damage, burns for 3 s","+100% damage, burns for 4 s"],"tint":["ff4210","ffb35c"]},
 "emp":{"slot":"ammo","name":"EMP rounds","tag":"EMP","cost":[800,1600,3200],"value":[.8,1.1,1.4],
  "about":"Best against aircraft, radar, radio masts and missile launchers. Stalls any machine.",
  "levels":["+80% damage, stalls for 1.2 s","+110% damage, stalls for 1.8 s","+140% damage, stalls for 2.4 s"],"tint":["1c86ff","8fe4ff"]},
 "cooling":{"slot":"extra","name":"Fast cooling","cost":[600,1200,2400],"value":[.09,.075,.06],
  "about":"The cannon fires faster.",
  "levels":["10 rounds a second, up from 7.5","12 rounds a second","15 rounds a second"]},
 "high_ground":{"slot":"extra","name":"High Ground","cost":[0,1200,2400],"value":[1.,1.2,1.4],
  "about":"The cannon hits harder from 8 m above the target. Win Heron Run to unlock it.",
  "levels":["+100% damage from above","+120% damage from above","+140% damage from above"]},
 "splash":{"slot":"extra","name":"Splash extender","cost":[600,1200,2400],"value":[4.4,5.,5.6],
  "about":"Rockets damage everything in a wider circle.",
  "levels":["4.4 m blast, up from 3.6 m","5 m blast","5.6 m blast, and it hits harder"]},
 "racks":{"slot":"extra","name":"Rocket racks","cost":[600,1200,2400],"value":[10,12,14],
  "about":"Carry more rockets between refills.",
  "levels":["10 rockets, up from 8","12 rockets","14 rockets"]},
 "composite":{"slot":"armor","name":"Composite armor","cost":[1200,1800,3000],"blueprint":true,"value":[.25,.32,.4],
  "about":"Every hit does less damage to your hull.",
  "levels":["25% less damage","32% less damage","40% less damage"]},
 "reactive":{"slot":"armor","name":"Reactive armor","cost":[1500,2400,3600],"blueprint":true,"value":[2,3,4],
  "about":"Each plate stops one missile, shell or blast completely. Pads and camps rebuild them.",
  "levels":["2 plates","3 plates","4 plates"]},
 "flares":{"slot":"defense","name":"Flares","tag":"FLARES","cost":[1000,1800,3000],"blueprint":true,"value":[12.,9.,6.],
  "about":"Tap when a missile comes. It chases the flares, and the glare makes gunners shoot wide for 3 s.",
  "levels":["Ready again in 12 s","Ready again in 9 s","Ready again in 6 s"]},
 "smoke":{"slot":"defense","name":"Smoke screen","tag":"SMOKE","cost":[1000,1800,3000],"blueprint":true,"value":[5.,7.,9.],
  "about":"Drop a cloud and fight from inside it. Nobody can aim at you while you stay in. Ready again in 18 s.",
  "levels":["Hides you for 5 s","Hides you for 7 s","Hides you for 9 s"]},
 "jammer":{"slot":"defense","name":"Radar jammer","tag":"JAM","cost":[1500,2200,3600],"blueprint":true,"value":[5.,7.,9.],
  "about":"Stops anti-air guns, missile launchers, aircraft and radio calls within 60 m. Ready again in 20 s.",
  "levels":["Jams for 5 s","Jams for 7 s","Jams for 9 s"]},
 # Paint is earned by a feat or bought. value is its pattern in livery.gdshaderinc.
 "desert":{"slot":"paint","name":"Desert tan","cost":[400],"value":[2],"feat":[4,5,6,7],
  "about":"Free all four Western Agricultural sites to earn it, or buy it now.",
  "levels":["Get 15% closer to farmland guards unseen"]},
 "jungle":{"slot":"paint","name":"Jungle digital","cost":[400],"value":[1],"feat":[8,9,10],
  "about":"Free all three Central Wetlands sites to earn it, or buy it now.",
  "levels":["Get 15% closer in wetlands and highlands"]},
 "city":{"slot":"paint","name":"City gray","cost":[400],"value":[3],"feat":[14,15],
  "about":"Free Port Sovereign and Citadel Core to earn it, or buy it now.",
  "levels":["Get 15% closer in the city and port"]},
 "shark":{"slot":"paint","name":"Shark mouth","cost":[600],"value":[4],
  "about":"Finish Heron Run in under 14 seconds to earn it, or buy it now.",
  "levels":["Looks fierce. Hides nothing."]},
 "rescue":{"slot":"paint","name":"Rescue orange","cost":[600],"value":[6],"logs":15,
  "about":"Recover all 15 flight recorders to earn it, or buy it now.",
  "levels":["Easy to find. Hides nothing."]},
 "scout":{"slot":"craft","name":"Light scout","cost":[0],"value":[0],
  "about":"Your first helicopter. It is quick, turns fast and is hard to hit.",
  "levels":["Small, quick and simple"]},
 "heavy":{"slot":"craft","name":"Heavy gunship","cost":[4000],"value":[0],
  "about":"A tank in the air. It hits harder and carries 6 more rockets, but it is slower and a bigger target.",
  "levels":["Takes 40% less damage and hits harder"]},
 "stealth":{"slot":"craft","name":"Stealth helicopter","cost":[5000],"blueprint":true,"value":[0],
  "about":"Hard to spot, hard to aim at, and missiles follow it poorly. Its hidden bays hold 2 fewer rockets.",
  "levels":["Get 40% closer before guards see you"]},
 "transport":{"slot":"craft","name":"Transport helicopter","cost":[3000],"value":[0],
  "about":"Two door gunners cover the sides, and a bike or the scout 4x4 rides inside. It burns 30% less fuel and holds 2 fewer rockets.",
  "levels":["Takes a vehicle and two gunners along"]},
 "little":{"slot":"craft","name":"Little Bird","cost":[2500],"value":[0],
  "about":"Tiny, quick and hard to spot, but thin-skinned. Fly it with miniguns and rockets, or with four soldiers who shoot.",
  "levels":["Miniguns, or four soldiers aboard"]},
 # Seats soldiers on the benches of the Little Bird in place of its guns.
 "squad":{"slot":"crew","name":"Four soldiers","cost":[0],"value":[0],
  "about":"Two on each side shoot at enemies who have seen you. You keep a light gun.",
  "levels":["Four rifles in place of miniguns and rockets"]}
}
# How each helicopter flies. speed is in metres a second. hull multiplies
# damage taken, seen the range guards spot from, and lock the reach of radar
# weapons and how hard missiles turn. blur spoils aim. rating fills the hangar's bars.
# thirst scales fuel use, and pace the time between rounds. gunners cover both sides,
# a bay carries a small vehicle, and a bare one has no rockets.
const FRAMES={
 "scout":{"speed":42.,"thrust":1.,"turn":1.,"hull":1.,"gun":0.,"warhead":6,"rockets":0,"seen":1.,"lock":1.,"blur":0.,"size":1.4,"rating":[.9,.4,.45,.35]},
 "heavy":{"speed":33.,"thrust":.68,"turn":.75,"hull":.6,"gun":.35,"warhead":9,"rockets":6,"seen":1.,"lock":1.,"blur":0.,"size":1.8,"rating":[.6,.9,.95,.2]},
 "stealth":{"speed":42.,"thrust":1.25,"turn":1.2,"hull":.85,"gun":0.,"warhead":6,"rockets":-2,"seen":.6,"lock":.6,"blur":.075,"size":1.5,"rating":[1.,.55,.4,.95]},
 "transport":{"speed":37.,"thrust":.82,"turn":.85,"hull":.72,"gun":0.,"warhead":6,"rockets":-2,"seen":1.,"lock":1.,"blur":0.,"size":1.8,"thirst":.7,"gunners":true,"bay":true,"rating":[.75,.72,.65,.2]},
 "little":{"speed":45.,"thrust":1.18,"turn":1.3,"hull":1.3,"gun":-.25,"pace":.6,"warhead":5,"rockets":-1,"seen":.88,"lock":1.,"blur":0.,"size":1.25,"rating":[1.,.28,.6,.5]}
}
# The Little Bird with soldiers on its benches: a light gun and no rockets.
const SQUAD={"speed":43.,"thrust":1.08,"turn":1.2,"hull":1.2,"gun":-.35,"warhead":5,"rockets":0,"bare":true,"seen":.88,"lock":1.,"blur":0.,"size":1.25,"gunners":true,"rating":[.92,.33,.7,.5]}
const RATINGS=["Speed","Armor","Weapons","Stealth"]
# Land vehicles, taken out at any open service pad. top is the speed on a road
# and rough the speed off it. climb is the steepest bank, wade the deepest water.
# hull multiplies damage taken, land is the drop it shrugs off, ram its push.
# gun scales each round, pace is seconds between rounds and warm the heat of one.
# heard is how far off guards notice the engine, 24 m when not given. cover scales how
# far they can see it. seats is the room for passengers, and fits marks what goes in the
# transport helicopter. A negative sway leans into bends.
const VEHICLES={
 "badger":{"name":"Scout 4x4","cost":[0],"about":"Nimble, and climbs almost anything. A light gun sits on the roof.",
  "top":31.,"rough":24.,"power":11.5,"grip":15.,"turn":.60,"climb":1.05,"wade":.62,"travel":.24,"land":9.5,"hull":.78,"ram":1.,"sway":1.,
  "gun":1.,"pace":.105,"warm":.030,"reach":62.,"swing":7.,"fits":true,"tone":1.12,"rating":[.75,.45,.45,1.]},
 "drover":{"name":"Patrol wagon","cost":[2000],"about":"Tall and tough. It rams through barricades and gun trucks, but turns slowly.",
  "top":25.,"rough":18.,"power":7.6,"grip":12.5,"turn":.47,"climb":.80,"wade":.74,"travel":.20,"land":8.,"hull":.36,"ram":2.3,"sway":1.35,
  "gun":1.25,"pace":.10,"warm":.026,"reach":66.,"swing":4.2,"tone":.80,"rating":[.5,1.,.75,.6]},
 "mule":{"name":"Supply truck","cost":[1500],"about":"The fastest, with long springs made for jumps. A heavy gun stands in the bed.",
  "top":38.,"rough":31.,"power":13.,"grip":13.5,"turn":.53,"climb":.92,"wade":.90,"travel":.42,"land":17.,"hull":.72,"ram":1.3,"sway":1.15,
  "gun":1.9,"pace":.145,"warm":.040,"reach":74.,"swing":5.,"tone":.92,"rating":[1.,.5,.95,.85]},
 "petrel":{"name":"Patrol boat","cost":[1800],"about":"Quick over open sea and up rivers, with twin guns at the bow. It starts from pads near water.","water":true,
  "top":24.,"rough":24.,"power":8.5,"grip":9.,"turn":1.15,"climb":0.,"wade":0.,"travel":.1,"land":6.,"hull":.60,"ram":1.15,"sway":1.,
  "gun":1.6,"pace":.105,"warm":.034,"reach":70.,"swing":6.,"tone":1.34,"rating":[.6,.65,.85,.9],"bars":["Speed","Armor","Gun","Turning"]},
 "moth":{"name":"Quiet dirt bike","cost":[1500],"about":"Electric and almost silent, so guards only hear it from close by. It climbs anything, but has no gun and no armor.",
  "top":33.,"rough":30.,"power":13.5,"grip":14.5,"turn":.46,"climb":1.25,"wade":.50,"travel":.30,"land":15.,"hull":1.35,"ram":.35,"sway":-5.,
  "heard":7.,"cover":.62,"seats":0,"fits":true,"tone":1.,"rating":[.9,.1,1.,1.],"bars":["Speed","Armor","Silence","Off-road"]},
 "tern":{"name":"Jet ski","cost":[1200],"about":"The fastest thing on the water, and the smallest target. It drops floating mines that sink patrol boats.","water":true,
  "top":32.,"rough":32.,"power":13.,"grip":10.,"turn":1.55,"carve":1.45,"climb":0.,"wade":0.,"travel":.1,"land":7.5,"hull":1.25,"ram":.4,"sway":1.7,
  "mines":3,"cover":.72,"seats":0,"tone":1.72,"rating":[1.,.15,.6,1.],"bars":["Speed","Armor","Mines","Turning"]}
}
const DRIVES=["Speed","Armor","Gun","Off-road"]
const HIDES={"desert":[4,5,6,7],"jungle":[8,9,10,11,12,13],"city":[14,15]}
const SPOTTED=.85           # Sight range against matching camouflage.
const SHARK_MS=14000
const RECHARGE={"smoke":18.,"jammer":20.}
# Each kind of target is weak to one kind of round.
const WEAK={
 "ap":["checkpoint","flak","technical","boat","bunker","tank","juggernaut","siege","frigate","deckgun","ciws","runner","vent","crusher"],
 "fire":["rifleman","skirmisher","rocketeer","gunner","incendiary","comms","medic","elite","berserker","spotter",
  "tower","depot","truck","tanker","hangar","officer","chief","pickup","carrier","conveyor"],
 "emp":["mast","radar","transformer","sam","scout","seaplane","gunship","jet","warden","generator"]
}
const COMMANDERS=["juggernaut","frigate","warden","chief"]
const BURN=[2.,3.,4.]
const STALL=[1.2,1.8,2.4]
const CHARGE=[.25,.34,.5]   # EMP charge per hit. A full charge stalls the target.
const ROCKETS=8
const BLAST=3.6
const HEIGHT=8.             # High Ground works from this far above the target.

static func in_slot(slot:String) -> Array:
 return ITEMS.keys().filter(func(id): return ITEMS[id].slot==slot)

# A hangar part or a land vehicle.
static func info(id:String) -> Dictionary: return ITEMS[id] if ITEMS.has(id) else VEHICLES[id]

static func price(id:String,level:int) -> int: return info(id).cost[level-1]

static func top(id:String) -> int: return info(id).cost.size()

static func spent(modules:Dictionary) -> int:
 var total=0
 for id in modules:
  for level in range(1,modules[id]+1): total+=price(id,level)
 return total

static func blueprints(modules:Dictionary) -> int:
 var total=0
 for id in modules: total+=int(info(id).has("blueprint"))
 return total

# The number a fitted module gives, or the plain one without it.
static func value(z,id:String,plain):
 var level:int=z.power(id)
 return ITEMS[id].value[level-1] if level>0 else plain

static func ammo(z) -> String: return z.loadout.ammo[0] if not z.loadout.ammo.is_empty() else ""

static func defense(z) -> String: return z.loadout.defense[0] if not z.loadout.defense.is_empty() else ""

static func flying(z) -> String: return z.loadout.craft[0] if not z.loadout.craft.is_empty() else "scout"

# The Little Bird with its benches full.
static func manned(z) -> bool: return flying(z)=="little" and not z.loadout.crew.is_empty()

static func frame(z) -> Dictionary: return SQUAD if manned(z) else FRAMES[flying(z)]

static func paint(z) -> String: return z.loadout.paint[0] if not z.loadout.paint.is_empty() else ""

# How much of its usual range a garrison can spot the aircraft from.
static func stealth(z,rank:int) -> float: return frame(z).seen*(SPOTTED if rank in HIDES.get(paint(z),[]) else 1.)

# Everything given for a feat, without payment. Both scouts are always yours, and so are the soldiers.
static func gifts(best_ms:int,freed:Dictionary,logs=0) -> Array:
 var list=["scout","badger","squad"]
 if best_ms>0: list.append("high_ground")
 if best_ms>0 and best_ms<SHARK_MS: list.append("shark")
 for id in ITEMS:
  if ITEMS[id].has("feat") and freed.has_all(ITEMS[id].feat): list.append(id)
  if ITEMS[id].has("logs") and logs>=ITEMS[id].logs: list.append(id)
 return list

static func plates(z) -> int: return value(z,"reactive",0)

static func plating(z) -> float: return (1.-value(z,"composite",0.))*frame(z).hull

static func rockets(z) -> int: return 0 if frame(z).has("bare") else value(z,"racks",ROCKETS)+frame(z).rockets

static func blast(z) -> float: return value(z,"splash",BLAST)

static func blast_damage(z) -> int: return [4,5,5,6][z.power("splash")]

# Bonuses add rather than multiply, so no pairing runs away. Commanders shrug
# off half of every bonus.
static func cannon(z,kind:String,above:bool) -> float:
 var bonus=value(z,"high_ground",0.) if above else 0.
 var id=ammo(z)
 if id!="" and kind in WEAK[id]: bonus+=value(z,id,0.)
 return 1.+frame(z).gun+bonus*(.5 if kind in COMMANDERS else 1.)

# The rounds that suit most of a garrison's targets, by their strength.
static func best_rounds(posts:Array,kinds:Dictionary) -> String:
 var sums={}
 for post in posts:
  for id in WEAK:
   if post[0] in WEAK[id]: sums[id]=sums.get(id,0)+kinds[post[0]].hp
 var best="ap"
 for id in sums: if sums[id]>sums.get(best,0): best=id
 return best

# Saved levels, or null when the data is not one this game could write.
static func read_modules(data,given:Array):
 if not data is Dictionary: return null
 var modules={}
 for id in data:
  var level=data[id]
  if not (ITEMS.has(id) or VEHICLES.has(id)) or not (level is float or level is int) or level!=floor(level) or level<1 or level>top(id): return null
  if id=="high_ground" and id not in given: return null
  modules[id]=int(level)
 return modules

static func empty() -> Dictionary:
 var fitted={}
 for slot in SLOTS: fitted[slot]=[]
 return fitted

static func read_loadout(data,modules:Dictionary,given:Array):
 if not data is Dictionary: return null
 var fitted=empty()
 for slot in data:
  if not SLOTS.has(slot) or not data[slot] is Array or data[slot].size()>SLOTS[slot]: return null
  for id in data[slot]:
   if not id is String or not ITEMS.has(id) or ITEMS[id].slot!=slot or id in fitted[slot]: return null
   if not modules.has(id) and id not in given: return null
   fitted[slot].append(id)
 return fitted

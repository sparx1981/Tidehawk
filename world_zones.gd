extends RefCounted

const Strongholds=preload("res://strongholds.gd")
const Armory=preload("res://armory.gd")
const Sidework=preload("res://sidework.gd")
const Story=Sidework.Story

const TERRITORIES = ["HQ Island", "Starter Island", "Western Agricultural",
 "Central Wetlands", "Eastern Highlands", "Urban Stronghold"]
const NAMES = ["Tidehawk Atoll", "Beacon Cay", "Saltmarsh Point", "Breaker Ridge",
 "Cane Valley", "Red Barn Flats", "Limestone Bluff", "Dustbowl Strip",
 "Heron Delta", "Silt Basin", "Sunken Lock", "Mistfall Gorge", "Ironclad Pass",
 "Cloudspire Peak", "Port Sovereign", "Citadel Core"]
const TERRITORY_BY_RANK = [0,1,1,1,2,2,2,2,3,3,3,4,4,4,5,5]
const POSITIONS = [Vector3(0,0,22), Vector3(-21,0,-11), Vector3(19,0,-26), Vector3(28,0,10),
 Vector3(-59,0,-29), Vector3(-110,0,19), Vector3(-165,0,-25), Vector3(-216,0,24),
 Vector3(-78,0,-96), Vector3(-127,0,-151), Vector3(-205,0,-116),
 Vector3(-1580,0,-1450), Vector3(460,0,-2830), Vector3(2150,0,-4010),
 Vector3(3700,0,-2420), Vector3(4320,0,-3070)]
const STARTER_COUNT = 3
const FIRST_SURVEY = STARTER_COUNT+1
const WESTERN_COUNT = 4
const FIRST_WETLAND = FIRST_SURVEY+WESTERN_COUNT
const FIRST_HIGHLAND = 11
const MISTFALL = FIRST_HIGHLAND
const IRONCLAD = MISTFALL+1
const CLOUDSPIRE = IRONCLAD+1
const CLOUDSPIRE_RELAY_COUNT = 3
const CLOUDSPIRE_ONLINE = CLOUDSPIRE_RELAY_COUNT+1
const FIRST_URBAN = 14
const PORT_SOVEREIGN = FIRST_URBAN
const PORT_LEG_COUNT = 3
const CITADEL = PORT_SOVEREIGN+1
const CITADEL_ROOF_COUNT = 3
const CITADEL_COMPLETE = CITADEL_ROOF_COUNT+1
const SURVEY_COUNT = 12
const FOOTPRINT=Rect2(-5500.,-7000.,11000.,8000.)
const DUSTBOWL = FIRST_WETLAND-1
const DUSTBOWL_RECORDER = "dustbowl-strip/flight-recorder"
const GRID_SIZE = Vector2i(631,561)
const GRID_ORIGIN = Vector2i(490,375)

const EMPLACEMENTS = [
 ["beacon-cay/west","beacon-cay/east"],
 ["saltmarsh-point/west","saltmarsh-point/east"],
 ["breaker-ridge/west","breaker-ridge/east"]
]

var destroyed := {}
# Mainland sites cleared of their garrison, by rank.
var liberated := {}
# Landing points outside frontier garrisons, by rank. hostiles.gd places them.
var camps := {}
const CAMP = 100 # Service pad numbers from here up are camps.
# Landing pads at checkpoints and the airfield, by mission number: id, name and point. operations.gd places them.
var posts := {}
const POST = 150 # Service pad numbers from here up are these. They open once the mission is done.
var tracked := ""          # The mission on the display, by ID.
var discovered := [true]
var surveyed := 0
var mistfall_rescued := false
var ironclad_supplied := false
var cloudspire_links := 0
var port_legs := 0
var citadel_stops := 0
var survey_delivered := false
var waypoint:Variant=null
var outlook=[]             # Hour of the day and kind of weather.
var collected_black_boxes := {}
# Convoys stopped and smuggler crates taken, by ID. Each pays once.
var jobs := {}
# Recorders and smuggler crates marked on the map but not collected yet.
var spotted := {}

func _init():
 discovered.resize(POSITIONS.size())
 for rank in range(1,POSITIONS.size()): discovered[rank]=false

func scan(point:Vector3) -> bool:
 var changed=false
 for rank in range(1,POSITIONS.size()):
  var offset:Vector3=point-POSITIONS[rank]
  if not discovered[rank] and Vector2(offset.x,offset.z).length()<=(34. if rank>=FIRST_HIGHLAND else 16.):
   discovered[rank]=true
   changed=true
 return changed

const SAVE_VERSION = 12
const CACHE_IDS = ["cane-store","barn-yard","marsh-depot"]
const CACHE_NAMES = ["Cane Valley", "Red Barn Flats", "Marsh depot"]
const CACHE_POINTS = [Vector2(-69,-39),Vector2(-114.6,5.4),Vector2(-198.8,-84)]
var found_caches := {}
var collected_caches := {}
# Purchased levels are permanent. The loadout lists what is fitted in each slot.
var modules := {}
var loadout := Armory.empty()
var run_best_ms := 0

# The flight recorder in each zone, from rank 1.
static func recorders() -> Array:
 var list=[]
 for rank in range(1,NAMES.size()): list.append(Sidework.recorder(NAMES[rank]))
 return list

func logs() -> int:
 return recorders().filter(func(id): return collected_black_boxes.has(id)).size()

# Permanent achievements are the ledger. Reloading, repeat visits and retries
# therefore never award a second payout, including on a legacy checkpoint.
static func earned(rescued:int,guns:Dictionary,boxes:Dictionary,caches:Dictionary,contracts:Array,freed:Dictionary={},side:Dictionary={}) -> int:
 var total=1500*rescued+350*caches.size()
 for pair in EMPLACEMENTS:
  for id in pair:
   if guns.has(id): total+=250
 for id in guns: total+=Strongholds.price(id)
 for rank in freed: total+=Strongholds.ZONES[rank].reward
 for id in recorders(): if boxes.has(id): total+=Sidework.RECORDER_PAY
 for id in side: total+=Sidework.pay(id)
 return total+600*contracts.count(true)

# The level owned. Feats give the first level of High Ground and some paint.
func grade(id:String) -> int:
 return maxi(modules.get(id,0),int(id in Armory.gifts(run_best_ms,liberated,logs())))

func fitted(id:String) -> bool: return id in loadout[Armory.ITEMS[id].slot] or id==Armory.flying(self)

func power(id:String) -> int: return grade(id) if fitted(id) else 0

# Fill the slot. A full slot gives up what was fitted first, which is returned.
func fit(id:String) -> String:
 var slot:Array=loadout[Armory.ITEMS[id].slot]
 if id in slot: return ""
 slot.append(id)
 return slot.pop_front() if slot.size()>Armory.SLOTS[Armory.ITEMS[id].slot] else ""

func unfit(id:String): loadout[Armory.ITEMS[id].slot].erase(id)

func credits(rescued:int) -> int:
 var contracts=[mistfall_rescued,ironclad_supplied,cloudspire_links==CLOUDSPIRE_ONLINE,
  port_legs==PORT_LEG_COUNT,citadel_stops==CITADEL_COMPLETE,survey_delivered]
 return earned(rescued,destroyed,collected_black_boxes,collected_caches,contracts,liberated,jobs)-Armory.spent(modules)

func blueprints() -> int:
 return collected_caches.size()+trophies(liberated)+Story.prints(jobs)-Armory.blueprints(modules)

# Each commander's garrison yields one blueprint when it falls.
static func trophies(freed:Dictionary) -> int:
 var total=0
 for rank in freed: total+=int(Strongholds.ZONES[rank].has("boss"))
 return total

static func read_ids(value,allowed:Array):
 if not value is Array: return null
 var ids={}
 for id in value:
  if not id is String or id not in allowed or ids.has(id): return null
  ids[id]=true
 return ids


# Sites are saved as ranks. A cleared site also counts every target it held.
static func read_ranks(value):
 if not value is Array: return null
 var ranks={}
 for rank in value:
  if not (rank is float or rank is int) or rank!=floor(rank): return null
  if not Strongholds.ZONES.has(int(rank)) or ranks.has(int(rank)): return null
  ranks[int(rank)]=true
 return ranks

# Older saves held one cannon perk. Both now fit, so nothing owned is left out.
static func legacy_gear(data:Dictionary,mods:Dictionary,run_won:bool,version:int):
 if version>=8:
  var perk=data.get("cannon_perk")
  if perk not in ["","cooling","high_ground"]: return null
  if (perk=="cooling" and not mods.has("cooling")) or (perk=="high_ground" and not run_won): return null
 var gear=Armory.empty()
 if mods.has("cooling"): gear.extra.append("cooling")
 if run_won: gear.extra.append("high_ground")
 if mods.has("composite"): gear.armor.append("composite")
 return gear

static func waypoint_in_world(point:Vector2) -> bool:
 return point.is_finite() and point.x>=FOOTPRINT.position.x and point.x<=FOOTPRINT.end.x and point.y>=FOOTPRINT.position.y and point.y<=FOOTPRINT.end.y

static func decode_waypoint(value:Variant) -> Variant:
 if not value is Array or value.size()!=2: return null
 for coordinate in value:
  if not (coordinate is float or coordinate is int): return null
 var point=Vector2(float(value[0]),float(value[1]))
 return point if waypoint_in_world(point) else null

func read_checkpoint(path:String) -> Dictionary:
 if path.is_empty() or not FileAccess.file_exists(path): return {}
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary: return {}
 var version=data.get("version")
 if version!=1 and version!=2 and version!=3 and version!=4 and version!=5 and version!=6 and version!=7 and version!=8 and version!=9 and version!=10 and version!=11 and version!=SAVE_VERSION: return {}
 var rescued=data.get("rescued")
 var completed=data.get("completed")
 var known=data.get("discovered")
 if not (rescued is float or rescued is int) or rescued<0 or rescued>STARTER_COUNT or rescued!=floor(rescued): return {}
 if not completed is bool or (completed and rescued!=STARTER_COUNT): return {}
 var legacy=version<3
 var saved_site_count=POSITIONS.size()
 if version<6: saved_site_count=FIRST_HIGHLAND
 if version<5: saved_site_count=FIRST_WETLAND
 if legacy: saved_site_count=FIRST_SURVEY
 if not known is Array or known.size()!=saved_site_count: return {}
 for flag in known:
  if not flag is bool: return {}
 var logged=data.get("surveyed",0) if not legacy else 0
 if not (logged is float or logged is int) or logged<0 or logged>saved_site_count-FIRST_SURVEY or logged!=floor(logged): return {}
 if logged>0 and not completed: return {}
 var gorge_complete=data.get("mistfall_rescued",false)
 if not gorge_complete is bool or (gorge_complete and not completed): return {}
 var cargo_complete=data.get("ironclad_supplied",false)
 if not cargo_complete is bool or (cargo_complete and not completed): return {}
 var network=data.get("cloudspire_links",0)
 if not (network is float or network is int) or network<0 or network>CLOUDSPIRE_ONLINE or network!=floor(network): return {}
 if network>0 and not completed: return {}
 var harbor=data.get("port_legs",0)
 if not (harbor is float or harbor is int) or harbor<0 or harbor>PORT_LEG_COUNT or harbor!=floor(harbor): return {}
 if harbor>0 and not completed: return {}
 var district=data.get("citadel_stops",0)
 if not (district is float or district is int) or district<0 or district>CITADEL_COMPLETE or district!=floor(district): return {}
 if district>0 and not completed: return {}
 var delivery=data.get("survey_delivered",false)
 if not delivery is bool or (delivery and (not completed or logged!=SURVEY_COUNT)): return {}
 var saved_destroyed=data.get("destroyed",[])
 if not saved_destroyed is Array: return {}
 var saved_boxes=data.get("collected_black_boxes",[])
 if not saved_boxes is Array: return {}
 var restored_boxes={}
 for id in saved_boxes:
  if not id is String: return {}
  restored_boxes[id]=true
 var heard=0
 for id in recorders(): heard+=int(restored_boxes.has(id))
 if heard>0 and not completed: return {}
 var done={}
 var marked={}
 if version>=11:
  done=read_ids(data.get("jobs"),Sidework.jobs()+Sidework.base_marks()+Sidework.targets()+Story.ids())
  marked=read_ids(data.get("spotted"),recorders()+Sidework.jobs()+Sidework.bases()+Sidework.targets()+Story.ids())
  if done==null or marked==null or (not done.is_empty() and not completed): return {}
  # Nobody stays hidden on a job that was never done.
  for id in Sidework.bases(): if done.has(id+Sidework.HIDDEN) and not done.has(id): return {}
  # Commanders only show themselves after enough work in their region.
  for o in Story.OPS:
   if done.has(o.id) and not Story.open(o,done): return {}
   if done.has(o.id+Story.CLEAN) and not done.has(o.id): return {}
 var restored_destroyed={}
 for id in saved_destroyed:
  if not id is String: return {}
  # Only known IDs affect the current world. Future IDs can be read safely.
  restored_destroyed[id]=true
 for site in range(int(rescued)):
  for id in EMPLACEMENTS[site]: restored_destroyed[id]=true
 var freed={}
 if version>=9:
  freed=read_ranks(data.get("liberated"))
  if freed==null or (not freed.is_empty() and not completed): return {}
 for rank in freed:
  for id in Strongholds.targets(rank): restored_destroyed[id]=true
 if completed:
  for rank in Strongholds.ZONES:
   if restored_destroyed.has_all(Strongholds.targets(rank)): freed[rank]=true
 var found={}
 var collected={}
 var mods={}
 var gear=Armory.empty()
 var best=0
 if version>=8:
  best=data.get("run_best_ms")
  if not (best is float or best is int) or best!=floor(best) or best<0 or best>18000: return {}
 if version>=7:
  found=read_ids(data.get("found_caches"),CACHE_IDS)
  collected=read_ids(data.get("collected_caches"),CACHE_IDS)
  if version>=10:
   mods=Armory.read_modules(data.get("modules"),Armory.gifts(best,freed,heard))
   gear=Armory.read_loadout(data.get("loadout"),mods,Armory.gifts(best,freed,heard)) if mods!=null else null
  else:
   mods=read_ids(data.get("installed"),["cooling","composite"])
   if mods!=null:
    for id in mods: mods[id]=1
    gear=legacy_gear(data,mods,best>0,version)
  if found==null or collected==null or mods==null or gear==null: return {}
  if not found.has_all(collected.keys()) or Armory.blueprints(mods)>collected.size()+trophies(freed)+Story.prints(done): return {}
  var contracts=[gorge_complete,cargo_complete,network==CLOUDSPIRE_ONLINE,
   harbor==PORT_LEG_COUNT,district==CITADEL_COMPLETE,delivery]
  if Armory.spent(mods)>earned(int(rescued),restored_destroyed,restored_boxes,collected,contracts,freed,done): return {}
 run_best_ms=int(best)
 found_caches=found
 collected_caches=collected
 modules=mods
 loadout=gear
 collected_black_boxes=restored_boxes
 jobs=done
 spotted=marked
 var follow=data.get("tracked","")
 tracked=follow if follow is String and completed and not Story.find(follow).is_empty() and not done.has(follow) else ""
 destroyed=restored_destroyed
 liberated=freed
 surveyed=int(logged)
 mistfall_rescued=gorge_complete
 ironclad_supplied=cargo_complete
 cloudspire_links=int(network)
 port_legs=int(harbor)
 citadel_stops=int(district)
 survey_delivered=delivery
 waypoint=decode_waypoint(data.get("waypoint"))
 if version<7 and waypoint==Vector2(-110,14): waypoint=Vector2(-110,19)
 discovered=known.duplicate()
 for rank in range(saved_site_count,POSITIONS.size()): discovered.append(false)
 if restored_boxes.has(DUSTBOWL_RECORDER): discovered[DUSTBOWL]=true
 for offset in surveyed: discovered[FIRST_SURVEY+offset]=true
 for rank in freed: discovered[rank]=true
 discovered[0]=true
 for rank in range(1,int(rescued)+1): discovered[rank]=true
 # The hour and weather carry over. A damaged entry starts a fair morning.
 outlook=[]
 var sky=data.get("sky")
 if version>=12 and sky is Array and sky.size()==2 and sky[0] is float and is_finite(sky[0]) and sky[1] is String: outlook=[fposmod(sky[0],24.),sky[1]]
 return {"rescued":int(rescued),"completed":completed}

func write_checkpoint(path:String,rescued:int,completed:bool) -> Error:
 if path.is_empty(): return OK
 var temporary=path+".tmp"
 var file=FileAccess.open(temporary,FileAccess.WRITE)
 if file==null: return FileAccess.get_open_error()
 file.store_string(JSON.stringify({"version":SAVE_VERSION,"rescued":rescued,
  "found_caches":found_caches.keys(),"collected_caches":collected_caches.keys(),
  "run_best_ms":run_best_ms,"modules":modules,"loadout":loadout,"credits":credits(rescued),"blueprints":blueprints(),
  "completed":completed,"surveyed":surveyed,"discovered":discovered,"destroyed":destroyed.keys(),
  "liberated":liberated.keys(),"jobs":jobs.keys(),"spotted":spotted.keys(),"tracked":tracked,
  "collected_black_boxes":collected_black_boxes.keys(),"mistfall_rescued":mistfall_rescued,
  "ironclad_supplied":ironclad_supplied,"cloudspire_links":cloudspire_links,"port_legs":port_legs,
  "citadel_stops":citadel_stops,"survey_delivered":survey_delivered,"sky":outlook if outlook.size()==2 else null,
  "waypoint":[waypoint.x,waypoint.y] if waypoint is Vector2 else null}))
 file.flush()
 var error=file.get_error()
 file.close()
 if error!=OK: return error
 return DirAccess.rename_absolute(temporary,path)

func service_pad_at(point:Vector3,rescued:int) -> int:
 for rank in range(0,rescued+1):
  var delta:Vector3=point-POSITIONS[rank]
  if Vector2(delta.x,delta.z).length()<3.35: return rank
 for rank in range(FIRST_SURVEY,POSITIONS.size()):
  if not pad_unlocked(rank,rescued): continue
  var delta:Vector3=point-POSITIONS[rank]
  if Vector2(delta.x,delta.z).length()<(7.5 if rank>=FIRST_HIGHLAND else 3.35): return rank
 if rescued>=STARTER_COUNT:
  for rank in camps:
   var delta:Vector3=point-camps[rank]
   if Vector2(delta.x,delta.z).length()<3.35: return CAMP+rank
  for i in posts:
   var delta:Vector3=point-posts[i].p
   if jobs.has(posts[i].id) and Vector2(delta.x,delta.z).length()<3.6: return POST+i
 return -1

# Every place that may have a service pad, apart from the camps.
func decks() -> Array: return range(POSITIONS.size())+posts.keys().map(func(i): return POST+i)

func pad_point(id:int) -> Vector3: return posts[id-POST].p if id>=POST else camps[id-CAMP] if id>=CAMP else POSITIONS[id]

func pad_name(id:int) -> String: return posts[id-POST].name if id>=POST else "the camp at "+NAMES[id-CAMP] if id>=CAMP else NAMES[id]

func pad_unlocked(rank:int,rescued:int) -> bool:
 if rank>=POST: return rescued>=STARTER_COUNT and jobs.has(posts[rank-POST].id)
 if rank<FIRST_SURVEY: return rank>=0 and rank<=rescued
 # A garrison holds its pad until every target there is destroyed.
 if Strongholds.ZONES.has(rank): return liberated.has(rank)
 return rank>=FIRST_HIGHLAND and rank<FIRST_SURVEY+surveyed

func contested(rank:int) -> bool: return Strongholds.ZONES.has(rank) and not liberated.has(rank)

# Section 12 of the world design: return to the nearest open pad after a loss.
func nearest_pad(point:Vector3,rescued:int) -> int:
 var best=0
 var span=INF
 var open=range(POSITIONS.size()).filter(func(rank): return pad_unlocked(rank,rescued))
 if rescued>=STARTER_COUNT:
  for rank in camps: open.append(CAMP+rank)
  for i in posts: if jobs.has(posts[i].id): open.append(POST+i)
 for id in open:
  var p=pad_point(id)
  var d=Vector2(point.x-p.x,point.z-p.z).length()
  if d<span:
   span=d
   best=id
 return best

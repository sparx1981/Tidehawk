extends RefCounted
# The campaign: four regions, each run by a commander, and the general above them.
# Missions in a region can be done in any order. Enough of them draw its commander out.
# operations.gd runs all of this. Places were picked for level, open ground.
const NEED=4               # Points that draw a commander out.
const CLEAN="/clean"       # Added to a mission's id when nothing got away.
const CLEAN_PAY=300
const KINDS={
 "hunt":{"title":"Forest hunt","pay":1100,"short":"HUNT"},
 "fire":{"title":"Wildfire rescue","pay":1200,"short":"RESCUE"},
 "depot":{"title":"Enemy depot","pay":1300,"short":"DEPOT"},
 "post":{"title":"Checkpoint","pay":250,"short":"CHECKPOINT"},
 "officer":{"title":"Catch an officer","pay":700,"short":"OFFICER"},
 "crops":{"title":"Burn the harvest","pay":1100,"short":"CROPS"},
 "village":{"title":"Defend a village","pay":1200,"short":"DEFEND"},
 "ambush":{"title":"Roadside ambush","pay":1000,"short":"AMBUSH"},
 "boat":{"title":"Drug boat","pay":1000,"short":"BOAT"},
 "embassy":{"title":"Embassy under attack","pay":1500,"short":"EMBASSY"},
 "airport":{"title":"Secure the airfield","pay":1500,"short":"AIRFIELD"},
 "dam":{"title":"Capture the dam","pay":1600,"short":"DAM"},
 "silo":{"title":"Missile silo","pay":1700,"short":"SILO"},
 "temple":{"title":"Lost temple","pay":1400,"short":"TEMPLE"},
 "mine":{"title":"Gold mine","pay":1500,"short":"MINE"},
 "hotel":{"title":"Hotel rescue","pay":1400,"short":"RESCUE"},
 "rig":{"title":"Take the oil platform","pay":1800,"short":"PLATFORM"},
 "prison":{"title":"Prison break","pay":1700,"short":"PRISON"},
 "ship":{"title":"Take the cargo ship","pay":1900,"short":"SHIP"},
 "heist":{"title":"Steal and escape","pay":1800,"short":"HEIST"},
 "hideout":{"title":"Hidden hideout","pay":400,"short":"HIDEOUT"},
 "boss":{"title":"Commander","pay":2500,"short":"COMMANDER"}
}
const REGIONS=[
 {"name":"The Farmlands","boss":"op/varga","at":[1450,-1750]},
 {"name":"The Wetlands","boss":"op/renk","at":[-2350,-2150]},
 {"name":"The Highlands","boss":"op/krow","at":[-650,-5000]},
 {"name":"The Stronghold","boss":"op/architect","at":[3550,-3500]}
]
# person counts the leaders of cast/people.res. voice is their channel on the radio.
const LEADERS={
 "op/varga":{"name":"Major Ilse Varga","title":"the Harvester","person":0,"voice":"varga","tone":"e0a24a",
  "about":"She runs the farms. What grows there is not food."},
 "op/renk":{"name":"Captain Odo Renk","title":"the Ferryman","person":1,"voice":"renk","tone":"5fb7d8",
  "about":"Nothing leaves the coast without his ship beside it."},
 "op/krow":{"name":"Colonel Sabine Krow","title":"the Falconer","person":2,"voice":"krow","tone":"a9b7ff",
  "about":"She owns the sky over the mountains, and says so often."},
 "op/architect":{"name":"The Architect","title":"builder of the wall","person":3,"voice":"architect","tone":"d98cff",
  "about":"Nobody knows the name. Everybody knows the cameras."},
 "op/moreno":{"name":"General Moreno","title":"ruler of the island","person":4,"voice":"moreno","tone":"ff6a55",
  "about":"He likes medals, statues and giving orders. Mostly statues."}
}
const OPS=[
 # ---- The Farmlands ----
 {"id":"op/duskleaf-fields","kind":"crops","region":0,"name":"Duskleaf Fields","at":[816,-1008],"level":5},
 {"id":"op/mill-hamlet","kind":"village","region":0,"name":"Mill Hamlet","at":[560,-880],"level":5},
 {"id":"op/coast-bend","kind":"ambush","region":0,"name":"Coast Bend","road":[3,1006],"level":6},
 {"id":"op/orchard-lane","kind":"officer","region":0,"name":"Orchard Lane","at":[1980,-1122],"level":6},
 {"id":"op/post-mill","kind":"post","region":0,"name":"Mill Road checkpoint","road":[18,460],"pad":[1118,-898],"level":5},
 {"id":"op/post-ridge","kind":"post","region":0,"name":"Ridge checkpoint","road":[3,1948],"pad":[2582,-2066],"level":7},
 {"id":"op/dry-gully","kind":"hideout","region":0,"name":"Dry Gully","at":[1376,-1952],"off":[90,60],"level":6},
 {"id":"op/red-slipper","kind":"heist","region":0,"name":"The Red Slipper","at":[2942,-1089],"turn":.4547,"ride":"slipper","to":[-136,76,.02,1.],"level":7},
 {"id":"op/coral-bay","kind":"hotel","region":0,"name":"Coral Bay Hotel","at":[3259.5,-1264.6],"turn":.9617,"level":7},
 {"id":"op/varga","kind":"boss","region":0,"name":"Varga's Farm","at":[1672,-1438],"level":9},
 # ---- The Wetlands ----
 {"id":"op/green-silence","kind":"hunt","region":1,"name":"Green Silence","at":[-2570,-2374],"level":7},
 {"id":"op/night-runner","kind":"boat","region":1,"name":"Night Runner","at":[-1700,-150],"level":7},
 {"id":"op/palm-crossing","kind":"village","region":1,"name":"Palm Crossing","at":[-2428,-2018],"level":8},
 {"id":"op/reed-house","kind":"officer","region":1,"name":"Reed House","at":[-1220,-910],"level":7},
 {"id":"op/post-delta","kind":"post","region":1,"name":"Delta checkpoint","road":[0,862],"pad":[-891,-1057],"level":7},
 {"id":"op/post-creeper","kind":"post","region":1,"name":"Creeper checkpoint","road":[22,484],"pad":[-2145,-3053],"level":8},
 {"id":"op/mistfall-dam","kind":"dam","region":1,"name":"Mistfall Dam","at":[-1276.4,-1816.5],"level":9},
 {"id":"op/hollow-tree","kind":"hideout","region":1,"name":"Hollow Tree","at":[-2902,-1626],"off":[-70,80],"level":8},
 {"id":"op/sun-temple","kind":"temple","region":1,"name":"Temple of the Sun","at":[-3510,-2870],"turn":0.,"level":8},
 {"id":"op/renk","kind":"boss","region":1,"name":"The Ferryman's Ship","at":[-3500,-900],"level":10},
 # ---- The Highlands ----
 {"id":"op/ring-of-fire","kind":"fire","region":2,"name":"Ring of Fire","at":[-1980,-5138],"level":8},
 {"id":"op/dustwing","kind":"airport","region":2,"name":"Dustwing Airfield","at":[-1686,-5602],"level":10},
 {"id":"op/north-depot","kind":"depot","region":2,"name":"North Depot","at":[1556,-5480],"level":10},
 {"id":"op/timber-halt","kind":"officer","region":2,"name":"Timber Halt","at":[-1414,-4010],"level":9},
 {"id":"op/post-canyon","kind":"post","region":2,"name":"Canyon checkpoint","road":[9,190],"pad":[-1809,-4544],"level":9},
 {"id":"op/post-north","kind":"post","region":2,"name":"North Road checkpoint","road":[10,436],"pad":[-381,-5506],"level":10},
 {"id":"op/grey-shelf","kind":"hideout","region":2,"name":"Grey Shelf","at":[368,-4728],"off":[80,-70],"level":9},
 {"id":"op/long-night","kind":"silo","region":2,"name":"Long Night Silo","at":[-3100,-5138],"turn":0.,"level":11},
 {"id":"op/deep-vein","kind":"mine","region":2,"name":"Deep Vein Mine","at":[-856,-3225],"level":9},
 {"id":"op/iron-mule","kind":"heist","region":2,"name":"The Iron Mule","at":[-2701,-3957],"ride":"strongbox","to":[-320,-3979],"level":10},
 {"id":"op/gull-rock","kind":"prison","region":2,"name":"Gull Rock Prison","at":[-4600,-6200],"turn":0.,"level":11},
 {"id":"op/krow","kind":"boss","region":2,"name":"Falcon Ridge","at":[928,-4672],"level":12},
 # ---- The Stronghold ----
 {"id":"op/embassy","kind":"embassy","region":3,"name":"The Embassy","at":[3350,-3034],"level":11},
 {"id":"op/quiet-canopy","kind":"hunt","region":3,"name":"Quiet Canopy","at":[3392,-4638],"level":11},
 {"id":"op/iron-store","kind":"depot","region":3,"name":"Iron Store","at":[3166,-2684],"level":12},
 {"id":"op/garden-gate","kind":"officer","region":3,"name":"Garden Gate","at":[3760,-3370],"level":11},
 {"id":"op/post-lookout","kind":"post","region":3,"name":"Lookout checkpoint","road":[13,232],"pad":[3597,-3954],"level":11},
 {"id":"op/post-capital","kind":"post","region":3,"name":"Capital checkpoint","road":[3,3256],"pad":[4084,-2746],"level":12},
 {"id":"op/black-fern","kind":"hideout","region":3,"name":"Black Fern","at":[3744,-4252],"off":[60,-90],"level":11},
 {"id":"op/black-tide","kind":"rig","region":3,"name":"Black Tide Platform","at":[4600,200],"turn":0.,"level":12},
 {"id":"op/iron-gull","kind":"ship","region":3,"name":"The Iron Gull","at":[4600,-6200],"turn":0.,"level":13},
 {"id":"op/architect","kind":"boss","region":3,"name":"The Blueprint House","at":[4408,-2636],"level":14},
 # ---- And then him ----
 {"id":"op/moreno","kind":"boss","region":-1,"name":"Moreno's Palace","at":[-4056,-3572],"level":15}
]
const LAST="op/moreno"
# Places that stay ours, with a pad.
const OURS=["post","airport","dam","rig"]

static func ids() -> Array:
 var list=OPS.map(func(o): return o.id)
 for o in OPS: if o.kind=="airport": list.append(o.id+CLEAN)
 return list

static func find(id:String) -> Dictionary:
 for o in OPS: if o.id==id: return o
 return {}

static func pay(id:String) -> int:
 if id.ends_with(CLEAN): return CLEAN_PAY
 var o=find(id)
 return 0 if o.is_empty() else (5000 if id==LAST else KINDS[o.kind].pay)

# A caught officer talks, so that counts for two.
static func worth(o:Dictionary) -> int: return 0 if o.kind=="boss" else (2 if o.kind=="officer" else 1)

static func points(region:int,jobs:Dictionary) -> int:
 var sum=0
 for o in OPS: if o.region==region and jobs.has(o.id): sum+=worth(o)
 return sum

static func open(o:Dictionary,jobs:Dictionary) -> bool:
 if o.kind!="boss": return true
 if o.id==LAST: return beaten(jobs)>=REGIONS.size()
 return points(o.region,jobs)>=NEED

# Commanders in custody.
static func beaten(jobs:Dictionary) -> int: return REGIONS.filter(func(r): return jobs.has(r.boss)).size()

# Each commander gives up one blueprint, and the general three.
static func prints(jobs:Dictionary) -> int: return beaten(jobs)+(3 if jobs.has(LAST) else 0)

extends RefCounted

# Side jobs for the whole island: what each one is, where it is and what it pays.
# raids.gd runs the convoys and guards. salvage.gd runs the pickups.
const Story=preload("res://story.gd")
const CONVOY_PAY=300
const RECORDER_PAY=400
const DROP_PAY=350

# level sets how tough the crew is, on the same scale as a site's rank.
# home sends replacements until it is freed. legs are [road, from, to] shares of
# a road in roads.courses. loop is a closed course on open water.
const CONVOYS=[
 {"id":"convoy/farm-run","name":"Farm supply run","level":6,"home":7,"ends":"the farm road and the mainland",
  "legs":[[-3,.70,1.],[0,0.,.26]],"units":["technical","truck","tanker","truck","technical"]},
 {"id":"convoy/mistfall-fuel","name":"Mistfall fuel run","level":9,"home":11,"ends":"Mistfall Gorge and Ironclad Pass",
  "legs":[[0,.47,.96]],"units":["technical","tanker","tanker","truck","technical"]},
 {"id":"convoy/pass-column","name":"Pass ammunition column","level":11,"home":12,"ends":"Ironclad Pass and Cloudspire Peak",
  "legs":[[1,.07,.93]],"units":["technical","truck","truck","truck","technical","scout"]},
 {"id":"convoy/coast-highway","name":"Coast highway convoy","level":12,"home":14,"ends":"Ironclad Pass and Port Sovereign",
  "legs":[[3,.05,.70]],"units":["technical","truck","tanker","technical","truck","technical"]},
 {"id":"convoy/western-haul","name":"Western haul","level":10,"home":11,"ends":"the western towns",
  "legs":[[5,.05,1.],[6,0.,1.],[7,0.,.95]],"units":["technical","truck","tanker","truck","technical"]},
 {"id":"convoy/northern-column","name":"Northern armored column","level":13,"home":13,"ends":"the northern towns",
  "legs":[[9,.05,1.],[10,0.,1.],[11,0.,.95]],"units":["technical","tank","truck","tanker","truck","technical","scout"]},
 {"id":"patrol/kestrel","name":"Kestrel Sound patrol","level":4,"home":8,"ends":"the three cays",
  "loop":[[-30,-76],[0,-82],[34,-78],[66,-62],[88,-36],[94,-6],[88,24],[72,52],[58,62],[50,56],[58,44],[72,18],[76,-6],[70,-30],[54,-50],[28,-62],[0,-64],[-26,-64]],"units":["boat","boat"]},
 {"id":"patrol/farm-coast","name":"Farm coast patrol","level":6,"home":7,"ends":"the southern farm coast",
  "loop":[[-96,91],[-121,86],[-143,87],[-167,89],[-190,91],[-208,95],[-217,100],[-217,105],[-207,109],[-190,113],[-169,114],[-145,112],[-124,108],[-107,102],[-97,96]],"units":["boat","boat"]},
 {"id":"patrol/south-shore","name":"South shore patrol","level":8,"home":11,"ends":"the southern shore of the mainland",
  "loop":[[-534,-230],[-568,-245],[-638,-257],[-728,-265],[-924,-270],[-1105,-268],[-1166,-260],[-1189,-248],[-1166,-233],[-1105,-219],[-924,-204],[-728,-200],[-638,-202],[-568,-209],[-534,-222]],"units":["boat","boat"]},
 {"id":"patrol/harbor","name":"Sovereign bay patrol","level":13,"home":14,"ends":"the bay south of Port Sovereign",
  "loop":[[3897,-2260],[4000,-2320],[4112,-2362],[4225,-2382],[4327,-2371],[4395,-2326],[4413,-2253],[4380,-2168],[4306,-2092],[4207,-2030],[4095,-1979],[3981,-1939],[3872,-1914],[3780,-1918],[3723,-1960],[3713,-2034],[3751,-2120],[3823,-2202]],"units":["boat","boat","boat"]}
]

# Crates left for smugglers. road is [road, share along it]. Each has guards.
const DROPS=[
 {"id":"drop/eastern-reef","name":"Eastern reef","level":5,"sea":true,"at":[168,-76],"units":["boat","boat"]},
 {"id":"drop/western-cove","name":"Western cove","level":9,"sea":true,"at":[-3240,-940],"units":["boat","boat"]},
 {"id":"drop/mill-road","name":"Mill road","level":9,"road":[18,.52],"units":["checkpoint","technical","skirmisher","skirmisher","rifleman"]},
 {"id":"drop/timber-road","name":"Timber road","level":11,"road":[23,.46],"units":["checkpoint","technical","gunner","rifleman","rocketeer"]},
 {"id":"drop/lookout-road","name":"Lookout road","level":13,"road":[13,.50],"units":["checkpoint","technical","elite","elite","rocketeer"]}
]

# Small walled bases, and the job inside each one. missions.gd runs them.
# at is the middle, in world metres. feeds is the site that goes dark with the power. cars stand in the yard.
const BASE_PAY=600
const HIDDEN_PAY=300       # On top, when nobody saw the pilot.
const BASES=[
 {"id":"job/reed-yard","name":"Reed yard","work":"power","level":5,"at":[-196,-264],"feeds":8},
 {"id":"job/kapok-yard","name":"Kapok yard","work":"prisoners","level":7,"at":[-89,-744]},
 {"id":"job/milestone-yard","name":"Milestone yard","work":"plans","level":8,"at":[-429,-686]},
 {"id":"job/fogline-yard","name":"Fogline yard","work":"power","level":9,"at":[-1580,-1315],"feeds":11},
 {"id":"job/creeper-yard","name":"Creeper yard","work":"prisoners","level":10,"at":[-1971,-2737]},
 {"id":"job/quarry-yard","name":"Quarry yard","work":"plans","level":11,"at":[325,-3028]},
 {"id":"job/summit-yard","name":"Summit yard","work":"power","level":12,"at":[2348,-3776],"feeds":13},
 {"id":"job/dockside-yard","name":"Dockside yard","work":"prisoners","level":13,"at":[3973,-2588]},
 {"id":"job/signal-yard","name":"Signal yard","work":"plans","level":14,"at":[4185,-3070]}
]
# Places to put out of work from the air, and the site that goes dark with each.
const WORKS_PAY=500
const WORKS=[{"id":"works/mistfall-dam","name":"Mistfall dam","level":10,"feeds":12}]

# The enemy's posters. Every one that falls takes some of the nerve out of the garrisons of its region.
# rank names the region. road is [road, share along it, side]. The last hangs on the cathedral.
const BOARD_PAY=100
const BOARDS=[
 {"id":"board/cane-road","name":"Cane road","rank":4,"road":[62,.10,1],"poster":0},
 {"id":"board/river-road","name":"River road","rank":6,"road":[62,.62,-1],"poster":3},
 {"id":"board/strip-road","name":"Airstrip road","rank":7,"road":[62,.90,1],"poster":1},
 {"id":"board/delta-road","name":"Delta road","rank":8,"road":[63,.60,1],"poster":2},
 {"id":"board/lock-road","name":"Lock road","rank":10,"road":[64,.44,-1],"poster":0},
 {"id":"board/basin-road","name":"Basin road","rank":9,"road":[0,.03,1],"poster":3},
 {"id":"board/gorge-road","name":"Gorge road","rank":11,"road":[0,.34,1],"poster":2},
 {"id":"board/pass-road","name":"Pass road","rank":12,"road":[0,.93,-1],"poster":0},
 {"id":"board/summit-road","name":"Summit road","rank":13,"road":[1,.68,1],"poster":1},
 {"id":"board/harbor-road","name":"Harbor road","rank":14,"road":[3,.80,1],"poster":3},
 {"id":"board/capital-road","name":"Capital road","rank":15,"road":[3,.97,-1],"poster":2},
 {"id":"board/cathedral","name":"Cathedral","rank":15,"poster":4}
]
const HIDDEN="/hidden"     # Added to a job's id when it was done unseen.

# One wreck in every zone, by rank. Dustbowl's stands at the airstrip and
# belongs to flight.gd. at is the offset from the pad. turn is the heading.
const RECORDERS={
 1:{"at":[0,6],"wreck":"wreck_scout","turn":.7,"log":"Kestrel Two to Atoll. Boats with no lights, heading for the cays. Going lower to look."},
 2:{"at":[-6,-1],"wreck":"wreck_scout","turn":2.1,"log":"They put a gun on the marsh. I repeat, there is a gun on the..."},
 3:{"at":[-5,2],"wreck":"wreck_plane","turn":-.5,"log":"Mail flight nine. Engine is out. Aiming for the ridge. Tell my crew to look for orange."},
 4:{"at":[-22,-31],"wreck":"wreck_plane","turn":1.2,"log":"Crop duster four. Those are not farm trucks in the cane. They are counting fuel drums."},
 5:{"at":[29,0],"wreck":"wreck_scout","turn":-1.1,"log":"Red Barn is a storehouse now. Tankers leave at dusk and take the north road."},
 6:{"at":[7,-40],"wreck":"wreck_plane","turn":.3,"log":"Survey flight. Flak on the bluff has us. The river side is clear. Come in from the river."},
 7:{"log":"Strip control, hold all traffic. That seaplane is not one of ours."},
 8:{"at":[3,-38],"wreck":"wreck_scout","turn":2.6,"log":"Patrol boats hide under the mangroves until noon. Wait for the wakes, then strike."},
 9:{"at":[29,8],"wreck":"wreck_plane","turn":-2.2,"log":"Basin pump house is a radio post. Cut the mast first or the whole delta wakes up."},
 10:{"at":[-22,-13],"wreck":"wreck_scout","turn":1.6,"log":"Lock gate is down. They sank it on purpose so that no boat can follow them north."},
 11:{"at":[58,-58],"wreck":"wreck_scout","turn":-.8,"log":"Ranger flight. Fog to the deck and something big is circling above it. Not weather."},
 12:{"at":[111,30],"wreck":"wreck_cargo","turn":.4,"log":"Cargo six. Heavy tank in the pass. Dropping the load and turning back. Too low, too low."},
 13:{"at":[-29,79],"wreck":"wreck_cargo","turn":2.9,"log":"Relay crew aboard. Peak station is lost. Their aircraft are painted black. We never saw it."},
 14:{"at":[-65,127],"wreck":"wreck_cargo","turn":-1.7,"log":"Harbor pilot is safe with us. The warship has four guns. Take the guns and the hull is open."},
 15:{"at":[117,0],"wreck":"wreck_scout","turn":1.,"log":"Press flight one. Everyone in the city can hear us. Keep the channel open. Keep it open."}
}

static func slug(name:String) -> String: return name.to_lower().replace(" ","-")

static func recorder(name:String) -> String: return slug(name)+"/flight-recorder"

static func jobs() -> Array:
 var list=[]
 for job in CONVOYS+DROPS: list.append(job.id)
 return list

# Works and posters, in one list.
static func targets() -> Array: return (WORKS+BOARDS).map(func(job): return job.id)

static func bases() -> Array: return BASES.map(func(job): return job.id)

# What the save may hold for the walled bases: each job, and whether it was done unseen.
static func base_marks() -> Array:
 var list=bases()
 for id in bases(): list.append(id+HIDDEN)
 return list

static func pay(id:String) -> int:
 if id.begins_with("op/"): return Story.pay(id)
 if id.begins_with("job/"): return HIDDEN_PAY if id.ends_with(HIDDEN) else BASE_PAY
 if id.begins_with("works/"): return WORKS_PAY
 if id.begins_with("board/"): return BOARD_PAY
 return DROP_PAY if id.begins_with("drop/") else CONVOY_PAY

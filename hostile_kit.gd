extends RefCounted
const Forge=preload("res://forge.gd")
const Foundry=preload("res://foundry.gd")

# Hostile models are welded into one vertex-coloured mesh per moving part.
# A gun truck costs two draws. Every copy shares the mesh and one material.
const RUST="96412d"
const DARK="2c2a28"
const SAND="8f7e5c"
const OLIVE="5a5940"
const STEEL="565a58"
const CONCRETE="85837a"
const TIMBER="6f5438"
const GLASS="18323d"
const LAMP="ff4a22"
const SKIN="b98a63"
const PARTS=["rifleman","skirmisher","rocketeer","gunner","incendiary","comms","medic",
 "technical","technical_gun","truck","tanker","flak","flak_gun","checkpoint","tower","mast","depot",
 "boat","boat_gun","scout","seaplane","hangar","elite","berserker","spotter","tank","tank_gun","sam","sam_gun",
 "bunker","radar","radar_gun","gunship","juggernaut","juggernaut_gun",
 "frigate","deckgun","deckgun_gun","ciws","ciws_gun","jet","warden","camp","missile","crate","pad",
 "wreck_scout","wreck_plane","wreck_cargo","recorder","stash","raft","transformer"]
const Mason=preload("res://walls/mason.gd")
var meshes={}
var paint:ShaderMaterial
var charred:StandardMaterial3D

func _init():
 paint=Mason.coats()[1]
 flesh=ShaderMaterial.new()
 flesh.shader=preload("res://people.gdshader")
 flesh.set_shader_parameter("wear",preload("res://wear.png"))
 steel=ShaderMaterial.new()
 steel.shader=preload("res://machine.gdshader")
 steel.set_shader_parameter("wear",preload("res://wear.png"))
 steel.set_shader_parameter("age",preload("res://walls/age.webp"))
 charred=StandardMaterial3D.new()
 charred.albedo_color=Color("1f1c1a")
 charred.roughness=.96

func mesh(key:String) -> ArrayMesh:
 if not meshes.has(key): meshes[key]=shape(key).commit()
 return meshes[key]

func shape(key:String) -> RefCounted:
 # Buildings know which scan covers each part. Figures and wheels use that place for how they move.
 var f=Forge.new() if coat(key)!=paint else Trim.new()
 if look(key): Figures.build(f,look(key))
 else: call("make_"+key,f)
 return f

static func catalogue() -> Dictionary:
 var kit=new()
 return {"name":"kit","keys":PARTS+PARKED+FRIENDS.keys(),"shape":func(key): return kit.shape(key),
  "sources":["res://forge.gd","res://people.gd","res://motor_pool.gd","res://stores.gd","res://forts.gd","res://raiders.gd","res://walls/trim.gd","res://hostile_kit.gd"]}

# Has every model ready now, not during a fight.
func weld():
 var group=catalogue()
 meshes.merge(Foundry.supply(group.name,group.sources,group.keys,group.shape),true)

# A phone shows no more than this, and a busy base has thirty of them.
const LESS=.22

func piece(parent:Node3D,key:String,p=Vector3.ZERO) -> MeshInstance3D:
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=coat(key)
 node.visibility_range_end=420.
 node.lod_bias=LESS
 parent.add_child(node)
 node.position=p
 if not look(key): settle(node,made*7)
 made+=1
 return node

# Gives a thing a past: how worn it is, and which part of the sheet of age it shows.
# What moves about needs one. Everything else takes it from where it stands.
var made=0
static func settle(node:MeshInstance3D,seed:int,least=.15,most=.85):
 var a=fposmod(sin(seed*12.9898)*43758.5453,1.)
 node.set_instance_shader_parameter("history",Vector4(lerpf(least,most,a*a),fposmod(seed*.3719,1.),fposmod(seed*.6173,1.),0.))

# Infantry. Each role changes the silhouette seen from above, not only the paint.
const PEOPLE={
 "rifleman":{"top":"6a5a45","legs":"594d3c","vest":"5c4a33","hat":"helmet","cap":RUST,"face":"balaclava","scarf":"a14c33","hold":"rifle"},
 "skirmisher":{"top":"9a8862","legs":"7d6c4c","vest":"4c4331","hat":"hood","cap":"7c6544","face":"goggles","scarf":"c2a875","hold":"short","bulk":.94,"pads":false},
 "rocketeer":{"top":"585640","legs":"4b4a38","vest":"6b4a30","hat":"helmet","cap":RUST,"face":"beard","hold":"launcher","pack":"rucksack","bulk":1.05},
 "gunner":{"top":"45433f","legs":"3b3a36","vest":"55524a","gear":"6a655a","hat":"helmet","cap":"33322f","face":"balaclava","hold":"mg","pack":"belts","bulk":1.24},
 "incendiary":{"top":"7a4328","legs":"5f3825","vest":"3a342c","hat":"helmet","cap":"c8832f","face":"gasmask","hold":"flamer","pack":"tanks","bulk":1.08},
 "comms":{"top":"5f6a52","legs":"525a45","vest":"454b38","hat":"cap","cap":"c9b784","face":"plain","hold":"radio","pack":"radio"},
 "medic":{"top":"9a9b8a","legs":"7f806f","vest":"d8d6c6","gear":"b9b6a2","hat":"helmet","cap":"e6e4d6","cross":true,"face":"plain","hold":"kit","pack":"medic"},
 "elite":{"top":"2a2e31","legs":"24282a","vest":"1b1e20","gear":"33393c","gloves":"17191a","boots":"161718","hat":"helmet","cap":"1b1e20","mount":true,"face":"visor","hold":"carbine","pack":"light","bulk":1.12},
 "berserker":{"top":"84301f","legs":"2e2a27","vest":"3a2c22","hat":"hair","cap":"1c1613","face":"beard","bare":true,"gloves":"2b2320","hold":"shotgun","pack":"axe","bulk":1.14,"scarf":"1f1c1a"},
 "spotter":{"top":"66703f","legs":"565f38","vest":"454c2c","hat":"cap","cap":"4f5630","face":"plain","hold":"glasses","pack":"rucksack","bulk":1.02},
 "warder":{"top":"5d4f42","legs":"51463a","vest":"463b33","hat":"helmet","cap":RUST,"face":"balaclava","hold":"rifle"}
}
# The pilot's own side wears green. They drive, fire the mounted guns and help in camps.
const FRIENDS={
 "driver":{"top":"54603f","legs":"4a5538","vest":"d8612c","gear":"b9502a","hat":"helmet","cap":"3a4530","face":"goggles","hold":"wheel"},
 "mate":{"top":"54603f","legs":"4a5538","vest":"454f31","hat":"helmet","cap":"3a4530","face":"goggles","hold":"grips","bust":true},
 "castaway":{"top":"ea7933","legs":"d86a2a","hat":"hair","cap":"3b2a1c","face":"plain","gloves":"","pads":false,"hold":"wave"},
 "stray":{"top":"ea7933","legs":"d86a2a","hat":"cap","cap":"c75a20","face":"plain","gloves":"","pads":false,"hold":"none","skin":"7d5537"},
 "ranger":{"top":"ea7933","legs":"4a5538","vest":"5d6640","hat":"cap","cap":"3b4e47","face":"plain","gloves":"","hold":"none"}
}
const Figures=preload("res://people.gd")
const Motors=preload("res://motor_pool.gd")
const Stores=preload("res://stores.gd")
const Forts=preload("res://forts.gd")
const Raiders=preload("res://raiders.gd")
const Trim=preload("res://walls/trim.gd")
const ROLLING=["pickup","farmtruck","bluetruck","freight","technical","truck","tanker","tank","juggernaut"]
const PARKED=["pickup","farmtruck","bluetruck","freight","cache","bale"]
const TURRETS=["tank_gun","juggernaut_gun"]
var steel:ShaderMaterial
var flesh:ShaderMaterial

static func look(key:String) -> Dictionary: return PEOPLE.get(key,FRIENDS.get(key,{}))

# Figures bend, everything else is stiff.
func coat(key:String) -> ShaderMaterial: return flesh if look(key) else steel if key in ROLLING or key in TURRETS else paint

func make_pickup(f:Forge): Motors.pickup(f,"a9b08a","")
func make_farmtruck(f:Forge): Motors.pickup(f,"8f3b2c","farm")
func make_bluetruck(f:Forge): Motors.pickup(f,"44687d","")
func make_freight(f:Forge): Motors.freight(f)
func make_technical(f:Forge): Motors.pickup(f,"8a7650","gun")
func make_technical_gun(f:Forge): Motors.heavy_gun(f)
func make_truck(f:Forge): Motors.army_truck(f)
func make_tanker(f:Forge): Motors.tank_truck(f)
func make_tank(f:Forge): Motors.tank(f,"5a5940",false)
func make_tank_gun(f:Forge): Motors.turret(f,"5a5940",false)
func make_juggernaut(f:Forge): Motors.tank(f,"47463c",true)
func make_juggernaut_gun(f:Forge): Motors.turret(f,"47463c",true)

func make_flak(f:Forge):
 Forts.flak(f)

func make_flak_gun(f:Forge):
 Forts.flak_gun(f)

func make_sam(f:Forge):
 Forts.sam(f)

func make_sam_gun(f:Forge):
 Forts.sam_gun(f)

func make_checkpoint(f:Forge):
 Forts.checkpoint(f)

func make_tower(f:Forge):
 Forts.tower(f)
 # A guard, who does not bend like the others.
 var first=f.joints.size()
 f.frame.origin=Vector3(0.,3.81,.16)
 Figures.build(f,PEOPLE.warder)
 f.frame.origin=Vector3.ZERO
 for i in range(first,f.joints.size()): f.joints[i]=Vector2.ZERO

func make_mast(f:Forge):
 Forts.mast(f)

func make_depot(f:Forge):
 Forts.depot(f)

func make_transformer(f:Forge): Forts.transformer(f)

func make_missile(f:Forge): Stores.missile(f)

func make_crate(f:Forge): Stores.supply(f)
func make_cache(f:Forge): Stores.cache(f)
func make_bale(f:Forge): Stores.bale(f)

# Forward pad for a liberated farm or marsh site. The survey beacon stays lit
# in the middle as the approach light.
func make_pad(f:Forge):
 Forts.pad(f)

func make_boat(f:Forge): Raiders.boat(f)

func make_boat_gun(f:Forge):
 make_technical_gun(f)

# Aircraft are centred on the rotor or wing. hostiles.gd adds the spinning disks.
func make_scout(f:Forge): Raiders.scout(f)

func make_seaplane(f:Forge): Raiders.seaplane(f)

func make_hangar(f:Forge):
 Forts.hangar(f)

# Concrete gun house. The slit faces negative Z, so its back is blind.
func make_bunker(f:Forge):
 Forts.bunker(f)

func make_radar(f:Forge):
 Forts.radar(f)

func make_radar_gun(f:Forge):
 Forts.radar_gun(f)

func make_gunship(f:Forge): Raiders.gunship(f)

# A friendly landing point outside a frontier perimeter.
func make_camp(f:Forge):
 Forts.camp(f)

# The deck lies 1.7 m above the waterline. Guns mount on it as separate units.
func make_frigate(f:Forge): Raiders.frigate(f)

func make_deckgun(f:Forge): Raiders.deckgun(f)

func make_deckgun_gun(f:Forge): Raiders.deckgun_gun(f)

func make_ciws(f:Forge): Raiders.ciws(f)

func make_ciws_gun(f:Forge): Raiders.ciws_gun(f)

func make_jet(f:Forge): Raiders.jet(f)

func make_warden(f:Forge): Raiders.warden(f)

# Crash sites. Each wreck lies nose toward -z, broken where it struck.
func make_wreck_scout(f:Forge): Raiders.wreck_scout(f)

func make_wreck_plane(f:Forge): Raiders.wreck_plane(f)

func make_wreck_cargo(f:Forge): Raiders.wreck_cargo(f)

func make_recorder(f:Forge): Stores.recorder(f)

# A smuggler's load: crates under a net, with a marker lamp on a pole.
func make_stash(f:Forge): Stores.stash(f)

func make_raft(f:Forge): Stores.raft(f)

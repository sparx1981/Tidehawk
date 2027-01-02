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
const PARTS=["technical","technical_gun","truck","tanker","flak","flak_gun","checkpoint","tower","mast","depot",
 "boat","boat_gun","seaplane","hangar","tank","tank_gun","sam","sam_gun",
 "bunker","radar","radar_gun","juggernaut","juggernaut_gun",
 "frigate","deckgun","deckgun_gun","ciws","ciws_gun","jet","camp","missile","crate","pad",
 "wreck_scout","wreck_plane","wreck_cargo","recorder","stash","raft","transformer",
 "vent","generator","crusher","conveyor","slipper"]
const Mason=preload("res://walls/mason.gd")
var meshes={}
var paint:ShaderMaterial
var charred:ShaderMaterial
var glass:ShaderMaterial

func _init():
 paint=Mason.coats()[1]
 steel=ShaderMaterial.new()
 steel.shader=preload("res://machine.gdshader")
 steel.set_shader_parameter("wear",preload("res://wear.png"))
 steel.set_shader_parameter("tyre_print",preload("res://materials/tyre.png"))
 steel.set_shader_parameter("age",preload("res://walls/age.webp"))
 glass=ShaderMaterial.new()
 glass.shader=preload("res://pane.gdshader")
 glass.set_shader_parameter("wear",preload("res://wear.png"))
 charred=ShaderMaterial.new()
 charred.shader=preload("res://charred.gdshader")

func mesh(key:String) -> ArrayMesh:
 if not meshes.has(key): meshes[key]=shape(key).commit()
 return glaze(meshes[key],base(key))

# A model with windows brings its own two materials, so nothing may be laid over it.
func glaze(mesh:ArrayMesh,cover:Material) -> ArrayMesh:
 if mesh.get_surface_count()==2 and mesh.surface_get_material(1)==null:
  mesh.surface_set_material(0,cover)
  mesh.surface_set_material(1,glass)
 return mesh

# Puts a cover over whatever model a node holds, and glass in its windows.
func cover(node:MeshInstance3D,with:Material):
 var glazed=node.mesh and node.mesh.get_surface_count()==2
 if glazed: glaze(node.mesh,with)
 node.material_override=null if glazed else with

func shape(key:String) -> RefCounted:
 # Buildings know which scan covers each part. Wheels use that place for how they turn.
 var f=Forge.new() if base(key)!=paint else Trim.new()
 if key in Cabins.CREW: Cabins.crew(f,key)
 else: call("make_"+key,f)
 return f

static func catalogue() -> Dictionary:
 var kit=new()
 return {"name":"kit","keys":PARTS+PARKED+Cabins.CREW,"shape":func(key): return kit.shape(key),
  "sources":["res://forge.gd","res://cabins.gd","res://motor_pool.gd","res://stores.gd","res://forts.gd","res://raiders.gd","res://works.gd","res://walls/trim.gd","res://hostile_kit.gd"]}

# Has every model ready now, not during a fight.
func weld():
 var group=catalogue()
 meshes.merge(Foundry.supply(group.name,group.sources,group.keys,group.shape),true)

# A phone shows no more than this, and a busy base has thirty of them.
const LESS=.22

func piece(parent:Node3D,key:String,p=Vector3.ZERO) -> MeshInstance3D:
 if Cast.has(key):
  var person=Cast.person(parent,key)
  person.position=p
  return person
 if key=="carrier": return preload("res://camps.gd").piece(parent,key,p)
 var node=MeshInstance3D.new()
 node.mesh=mesh(key)
 node.material_override=coat(key)
 node.visibility_range_end=420.
 node.lod_bias=LESS
 parent.add_child(node)
 node.position=p
 settle(node,made*7)
 if key in GLAZED: seat(node,key,"trooper" if key in ROLLING or key=="boat" else "pilot")
 made+=1
 return node

# Gives a thing a past: how worn it is, and which part of the sheet of age it shows.
# What moves about needs one. Everything else takes it from where it stands.
var made=0
static func settle(node:MeshInstance3D,seed:int,least=.15,most=.85):
 var a=fposmod(sin(seed*12.9898)*43758.5453,1.)
 node.set_instance_shader_parameter("history",Vector4(lerpf(least,most,a*a),fposmod(seed*.3719,1.),fposmod(seed*.6173,1.),0.))

const Cast=preload("res://cast.gd")
const Motors=preload("res://motor_pool.gd")
const Stores=preload("res://stores.gd")
const Forts=preload("res://forts.gd")
const Raiders=preload("res://raiders.gd")
const Works=preload("res://works.gd")
const Trim=preload("res://walls/trim.gd")
const ROLLING=["strongbox","pickup","farmtruck","bluetruck","freight","technical","truck","tanker","tank","juggernaut"]
const Cabins=preload("res://cabins.gd")
const PARKED=["strongbox","pickup","farmtruck","bluetruck","freight","cache","bale"]
const TURRETS=["tank_gun","juggernaut_gun"]
var steel:ShaderMaterial

const GLAZED=["strongbox","pickup","farmtruck","bluetruck","freight","technical","truck","tanker","boat","seaplane","jet"]
# What to lay over a model: nothing if it has windows.
func coat(key:String) -> ShaderMaterial: return null if key in GLAZED else base(key)

func base(key:String) -> ShaderMaterial: return steel if key in ROLLING or key in TURRETS else paint

# Whoever was at the wheel has gone.
static func unseat(node:Node):
 for person in node.find_children("helm*","MeshInstance3D",true,false): person.queue_free()

# Puts somebody at the wheel. They are too small to see from far off.
func seat(node:Node3D,key:String,who:String) -> MeshInstance3D:
 var at:Array=Cabins.seat_of(key)
 if at.is_empty(): return null
 var person=MeshInstance3D.new()
 person.mesh=mesh(who)
 person.material_override=paint
 person.name="helm"
 person.visibility_range_end=110.
 person.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.add_child(person)
 person.transform=Transform3D(Basis.from_scale(Vector3.ONE*at[1]),at[0])
 return person

func make_pickup(f:Forge): Motors.pickup(f,"a9b08a","")
func make_farmtruck(f:Forge): Motors.pickup(f,"8f3b2c","farm")
func make_bluetruck(f:Forge): Motors.pickup(f,"44687d","")
func make_freight(f:Forge): Motors.freight(f)
func make_technical(f:Forge): Motors.pickup(f,"8a7650","gun")
func make_technical_gun(f:Forge): Motors.heavy_gun(f)
func make_truck(f:Forge): Motors.army_truck(f)
func make_strongbox(f:Forge): Motors.strongbox(f)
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

func make_mast(f:Forge):
 Forts.mast(f)

func make_depot(f:Forge):
 Forts.depot(f)

func make_transformer(f:Forge): Forts.transformer(f)
func make_vent(f:Forge): Works.vent(f)
func make_generator(f:Forge): Works.generator(f)
func make_crusher(f:Forge): Works.crusher(f)
func make_conveyor(f:Forge): Works.conveyor(f)

func make_missile(f:Forge): Stores.missile(f)

func make_crate(f:Forge): Stores.supply(f)
func make_cache(f:Forge): Stores.cache(f)
func make_bale(f:Forge): Stores.bale(f)

# Forward pad for a liberated farm or marsh site. The survey beacon stays lit
# in the middle as the approach light.
func make_pad(f:Forge):
 Forts.pad(f)

func make_boat(f:Forge): Raiders.boat(f)
func make_slipper(f:Forge): Raiders.slipper(f)

func make_boat_gun(f:Forge):
 make_technical_gun(f)

# Aircraft are centred on the rotor or wing. hostiles.gd adds the spinning disks.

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


# Crash sites. Each wreck lies nose toward -z, broken where it struck.
func make_wreck_scout(f:Forge): Raiders.wreck_scout(f)

func make_wreck_plane(f:Forge): Raiders.wreck_plane(f)

func make_wreck_cargo(f:Forge): Raiders.wreck_cargo(f)

func make_recorder(f:Forge): Stores.recorder(f)

# A smuggler's load: crates under a net, with a marker lamp on a pole.
func make_stash(f:Forge): Stores.stash(f)

func make_raft(f:Forge): Stores.raft(f)

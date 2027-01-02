extends RefCounted

# The helicopters: their models, paint, crew and moving parts. armory.gd holds how
# the player's ones fly, and hostiles.gd how the enemy's do. tools/aero makes the shapes and pictures in craft/ and
# writes places.gd with the seats, guns and hubs. A model loads when first shown.
const Armory=preload("res://armory.gd")
const Cast=preload("res://cast.gd")
const Places=preload("res://craft/places.gd")
const SKIN=preload("res://craft.gdshader")
const GLASS=preload("res://cockpit_glass.gdshader")
const MAIN=24.              # Rotor speeds, in radians a second.
const FAN=32.
const SLOW=.36              # Below this share of full speed you can count the blades.
const DOOR=1.35             # How far the weapon bays swing open.
const TUCK=.62              # How far the stealth helicopter draws its wheels in,
const LIFTED=3.2            # once it is this high.

class Body:
 var root:Node3D
 var coat:ShaderMaterial    # Everything but the glass.
 var rotor:Node3D
 var tail:Node3D
 var blades:Array[Node3D]=[] # Whole blades, for a slow rotor.
 var discs:Array[Node3D]=[]  # The blur of a fast one.
 var doors:Array[Node3D]=[]
 var gunners:Array[Node3D]=[] # Each turns with a gun, whose barrels are its first child.
 var squad:Array[Node3D]=[]  # Soldiers on the side benches, who aim for themselves.
 var legs:Node3D             # Wheels that fold away.
 var riders:Array[Node3D]=[]  # Passengers on the bench, shown when they are aboard.
 var setups={"arms":[],"bench":[]} # Parts that belong to one way of fitting it out.
 var finish=0               # Pattern without paint. 0 is the paint of the factory.
 var gun=Vector3.ZERO
 var light=Vector3.ZERO     # The gun it has left with soldiers aboard.
 var pod=Vector3.ZERO
 var nose=Vector3.ZERO
 var span=8.                 # Width of the main rotor.

var bodies={}
var flown=""
var coat=""
var bay=0.
var tucked=0.

func current() -> Body: return bodies[flown]

static func vec(a:Array) -> Vector3: return Vector3(a[0],a[1],a[2])

func display(g,id:String,paint:String,manned=false):
 if not bodies.has(id): bodies[id]=build(g,id)
 if id!=flown:
  if flown!="": bodies[flown].root.hide()
  flown=id
  coat="-"
  bay=0.
 var b:Body=bodies[id]
 b.root.show()
 g.rotor=b.rotor
 g.tail=b.tail
 g.weapons.gun=b.light if manned else b.gun
 for part in b.setups.arms: part.visible=not manned
 for part in b.setups.bench: part.visible=manned
 g.weapons.pod=b.pod
 if paint==coat: return
 coat=paint
 b.coat.set_shader_parameter("livery",Armory.ITEMS[paint].value[0] if paint!="" else b.finish)

# Rotors turn, and the stealth helicopter opens its bays to fire.
func animate(g,dt:float):
 var b=current()
 var spin:float=g.impacts.spin
 b.rotor.rotation.y+=dt*MAIN*spin
 b.tail.rotation.x+=dt*FAN*spin
 for n in b.blades: n.visible=spin<SLOW
 for n in b.discs: n.visible=spin>=SLOW
 if not b.riders.is_empty():
  var full:int=g.missions.carried() if g.missions else 0
  for i in b.riders.size(): b.riders[i].visible=i<full
 if b.legs:
  var high:float=g.craft.position.y-g.atmosphere.ground_at(Vector2(g.craft.position.x,g.craft.position.z))
  tucked=move_toward(tucked,1. if high>LIFTED and not g.impacts.landed else 0.,dt*.8)
  b.legs.position.y=TUCK*smoothstep(0.,1.,tucked)
  b.legs.visible=tucked<1.
 if b.doors.is_empty(): return
 var want=1. if g.reload_time>.12 or g.rocket_buffer>0. else 0.
 bay=move_toward(bay,want,dt*(9. if want>0. else 2.6))
 for i in 2: b.doors[i].rotation.z=[-1.,1.][i]*DOOR*smoothstep(0.,1.,bay)

# ---- Models ----

# The shape of a helicopter. Those that share a coat share its two materials.
static var coats={}
static func shape(g,id:String,shared="") -> Dictionary:
 var place:Dictionary=Places.ALL[id]
 var root:Node3D=load("res://craft/%s.glb"%id).instantiate()
 var pair:Array=coats[shared] if coats.has(shared) else paints(g,id,place)
 if shared!="": coats[shared]=pair
 var skin:ShaderMaterial=pair[0]
 for n in root.find_children("*","MeshInstance3D",true,false):
  n.material_override=pair[1] if n.name.begins_with("glass") else skin
  if n.name.begins_with("glass"): n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Whole blades turn with their hub.
 for both in [["rotor","blades"],["tail","vanes"]]:
  var part=root.get_node_or_null(both[1])
  if part==null: continue
  part.owner=null
  root.remove_child(part)
  root.get_node(both[0]).add_child(part)
  part.position=Vector3.ZERO
 return {"root":root,"skin":skin,"place":place}

static func paints(g,id:String,place:Dictionary) -> Array:
 var skin:ShaderMaterial=g.shader(SKIN)
 for k in [["tones","color"],["relief","normal"],["surface","surface"]]: skin.set_shader_parameter(k[0],load("res://craft/%s_%s.webp"%[id,k[1]]))
 for k in ["first","second","belly"]: skin.set_shader_parameter(k,Color(place[k]))
 skin.set_shader_parameter("pattern",vec(place.pattern))
 if place.has("mouth"): skin.set_shader_parameter("mouth",Vector4(place.mouth[0],place.mouth[1],place.mouth[2],place.mouth[3]))
 var pane:ShaderMaterial=g.shader(GLASS)
 var t:Array=place.tint
 pane.set_shader_parameter("tint",Color(t[0],t[1],t[2],t[3]))
 return [skin,pane]

# The blur of both rotors.
static func blur(g,rotor:Node3D,tail:Node3D,place:Dictionary) -> Array[Node3D]:
 var d:Array=place.discs
 var made:Array[Node3D]=[]
 made.append(g.add_rotor_disk(rotor,d[0][0],MAIN,d[0][2],false,int(d[0][1]),2.*d[0][3]/d[0][0]))
 made.append(g.add_rotor_disk(tail,d[1][0],FAN,d[1][2],true,int(d[1][1]),2.*d[1][3]/d[1][0]))
 for disc in made: disc.set_meta("blur",true)
 return made

# Burnt out and falling: no glass, nobody in it, and blades that no longer turn.
static func burn(root:Node3D,coat:Material):
 for n in root.find_children("*","MeshInstance3D",true,false):
  if n.has_meta("card") or n.has_meta("blur") or n.name.begins_with("glass"): n.hide()
  else: n.material_override=coat
 for key in ["rotor/blades","tail/vanes"]: if root.has_node(key): root.get_node(key).show()

static func crew(root:Node3D,place:Dictionary,first=0):
 for i in place.crew.size():
  var who=Cast.person(root,place.crew[i][0],first+i)
  Cast.perform(who,"pilot",.37*i)
  who.position=vec(place.crew[i][1])

# An enemy's helicopter, always in flight. elite adds the armor, weapons and dark paint of a commander.
static func foe(g,parent:Node3D,id:String,elite=false) -> Node3D:
 var made=shape(g,id,id+("-elite" if elite else ""))
 var root:Node3D=made.root
 parent.add_child(root)
 if elite: for pair in [["first","2c2b2a"],["second","421d17"],["belly","23272a"]]: made.skin.set_shader_parameter(pair[0],Color(pair[1]))
 blur(g,root.get_node("rotor"),root.get_node("tail"),made.place)
 root.get_node("rotor/blades").hide()
 if root.has_node("tail/vanes"): root.get_node("tail/vanes").hide()
 if root.has_node("elite"): root.get_node("elite").visible=elite
 crew(root,made.place,parent.get_index())
 for n in root.find_children("*","GeometryInstance3D",true,false):
  n.visibility_range_end=420.
  if not n.has_meta("card"): n.lod_bias=.45 # Nobody studies the rivets of something that shoots back.
 return root

func build(g,id:String) -> Body:
 var made=shape(g,id)
 var place:Dictionary=made.place
 var b=Body.new()
 b.root=made.root
 b.coat=made.skin
 g.craft.add_child(b.root)
 b.finish=place.get("finish",0)
 b.gun=vec(place.gun)
 b.pod=vec(place.pod)
 b.nose=vec(place.nose)
 b.span=place.discs[0][0]
 b.rotor=b.root.get_node("rotor")
 b.tail=b.root.get_node("tail")
 b.discs=blur(g,b.rotor,b.tail,place)
 b.blades.append(b.rotor.get_node("blades"))
 if b.tail.has_node("vanes"): b.blades.append(b.tail.get_node("vanes"))
 for side in ["l","r"]:
  var door=b.root.get_node_or_null("door_"+side)
  if door: b.doors.append(door)
 b.legs=b.root.get_node_or_null("legs")
 crew(b.root,place)
 for key in b.setups: if b.root.has_node(key): b.setups[key].append(b.root.get_node(key))
 if place.has("light"): b.light=vec(place.light)
 var seats:Array=place.get("riders",[])
 for i in seats.size():
  var who=Cast.person(b.root,seats[i][0],i)
  who.position=vec(seats[i][1])
  who.rotation.y=deg_to_rad(seats[i][2])
  if seats[i][0]=="soldier":
   Cast.perform(who,"bench_ready")
   b.squad.append(who)
   b.setups.bench.append(who)
  else:
   Cast.perform(who,"bench")
   who.hide()
   b.riders.append(who)
 for m in place.get("mates",[]): mate(b,vec(m[0]))
 for key in ["mount","mg"]: if b.root.has_node(key): b.root.get_node(key).free() # Each gunner has a copy.
 return b

# One gunner kneels behind a gun on a post. The node turns, and its first child tips.
func mate(b:Body,at:Vector3):
 var node=Node3D.new()
 b.root.add_child(node)
 node.position=at
 node.rotation.y=-signf(at.x)*PI*.5
 for key in ["mg","mount"]:
  var part:Node3D=b.root.get_node(key).duplicate()
  node.add_child(part)
  part.position=Vector3.ZERO
  part.show()
 Cast.post(Cast.person(node,"mate",b.gunners.size()),"kneel",Vector3(0.,.03,.25))
 b.gunners.append(node)

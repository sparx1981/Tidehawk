extends SceneTree

# The helicopters: shapes, glass, crews and moving parts, the two ways to fly the Little Bird, and the enemy's.
# Run: godot --headless --fixed-fps 60 -s tools/aero/check.gd
const STEP=1./60.
const FIELD=Vector3(234.,0.,-3147.)
const Airframe=preload("res://airframe.gd")
const Cast=preload("res://cast.gd")
var g
var z
var h
var A

func _initialize(): call_deferred("run")

func fly(id:String,crew=false):
 if id!="scout": z.modules[id]=1
 z.loadout.craft=[id] if id!="scout" else []
 z.loadout.crew=["squad"] if crew else []
 g.airframe.display(g,id,"",crew)

func weight(root:Node) -> int:
 var total=0
 for n in root.find_children("*","MeshInstance3D",true,false):
  if n.has_meta("card") or n.has_meta("blur"): continue
  for i in n.mesh.get_surface_count(): total+=n.mesh.surface_get_array_index_len(i)/3
 return total

func models():
 var heavy=[]
 for id in A.FRAMES:
  fly(id)
  var b=g.airframe.current()
  var place:Dictionary=Airframe.Places.ALL[id]
  var total=weight(b.root)
  heavy.append(total)
  assert(total>20000 and total<60000,"%s %d"%[id,total])
  # Somebody sits behind glass that lets light through and casts no shadow.
  var people=b.root.get_children().filter(func(n): return n.has_meta("card") and n.visible)
  assert(people.size()>=2,id)
  var panes=b.root.find_children("glass*","MeshInstance3D",true,false)
  assert(panes.size()>0 and panes.all(func(n): return n.cast_shadow==0 and n.material_override.get_shader_parameter("tint").a<.6),id)
  assert(b.coat.get_shader_parameter("tones")!=null and b.coat.get_shader_parameter("relief")!=null,id)
  # Weapons, skids and rotor are where a helicopter has them.
  assert(b.gun.y<0. and b.pod.x>.8 and b.rotor.position.y>1. and b.tail.position.z>3.,id)
  var low=g.impacts.gear(g)
  assert(low>.8 and low<1.7,"%s stands %.2f"%[id,low])
  # You can count the blades of a slow rotor. A fast one is a blur.
  for spin in [0.,1.]:
   g.impacts.spin=spin
   g.airframe.animate(g,STEP)
   assert(b.blades.size()>0 and b.blades.all(func(n): return n.visible==(spin<.5)) and b.discs.all(func(n): return n.visible==(spin>.5)),id)
  assert(is_equal_approx(b.span,place.discs[0][0]))
 # Wheels fold away in the air and come back down.
 fly("stealth")
 var legs=g.airframe.current().legs
 g.craft.position=Vector3(FIELD.x,g.height(FIELD.x,FIELD.z)+20.,FIELD.z)
 for i in 120: g.airframe.animate(g,STEP)
 assert(not legs.visible)
 g.craft.position.y-=18.5
 for i in 120: g.airframe.animate(g,STEP)
 assert(legs.visible and legs.position.y==0.)
 print("PASS five helicopters of ",heavy," triangles, with crews behind clear glass")

func setups():
 fly("little")
 var b=g.airframe.current()
 var shown=func(list): return list.all(func(n): return n.visible)
 assert(b.squad.size()==4 and b.setups.arms.size()==1 and b.setups.bench.size()==5)
 assert(shown.call(b.setups.arms) and not b.setups.bench.any(func(n): return n.visible))
 assert(A.rockets(z)==7 and g.weapons.gun.x>.5 and not A.manned(z) and not g.gunners.manned(g))
 # Two guns take turns.
 var first:Vector3=g.craft.to_local(g.weapons.barrel(g.craft,false))
 g.weapons.launch(g.craft,g.craft.position+Vector3(0.,-5.,-40.),null,false)
 assert(g.craft.to_local(g.weapons.barrel(g.craft,false)).x*first.x<0.)
 for shot in g.weapons.missiles: shot.body.queue_free()
 g.weapons.missiles.clear()
 fly("little",true)
 assert(not b.setups.arms.any(func(n): return n.visible) and shown.call(b.setups.bench))
 assert(A.rockets(z)==0 and absf(g.weapons.gun.x)<.01 and g.gunners.manned(g))
 # Two sit on each side, facing out.
 for who in b.squad: assert((-who.basis.z).dot(Vector3(signf(who.position.x),0.,0.))>.9)
 # No rocket button, and no rocket.
 g.fingers.clear()
 g.capture_touch(3,g.weapon_center(g.TouchRole.ROCKET))
 assert(not g.fingers.values().any(func(f): return f.role==g.TouchRole.ROCKET))
 g.fingers.clear()
 # Two slots of any other helicopter stay empty of them.
 fly("heavy",true)
 assert(not A.manned(z) and not g.gunners.manned(g) and A.rockets(z)==14)
 print("PASS Little Bird: guns and rockets, or four soldiers and a light gun")

# One rifleman on this side, and the seconds the soldiers need.
func shooting():
 fly("little",true)
 g.craft.rotation=Vector3.ZERO
 g.impacts.reset()
 g.state=""
 g.forest.stream(g,FIELD,100000)
 g.craft.position=Vector3(FIELD.x,g.height(FIELD.x,FIELD.z)+9.,FIELD.z)
 g.player=g.craft
 var guns=g.gunners
 var times=[]
 for side in [1.,-1.]:
  for alert in [false,true]:
   for rank in h.layouts: z.liberated[rank]=true
   h.reset()
   z.liberated.erase(5)
   z.destroyed.clear()
   h.reset()
   g.player.position=z.POSITIONS[5]+Vector3.UP*8.
   h.advance(g,.001)
   g.craft.position=Vector3(FIELD.x,g.height(FIELD.x,FIELD.z)+9.,FIELD.z)
   var foe=null
   for u in h.sites[5].units:
    if foe==null and u.kind=="rifleman": foe=u
    else:
     u.hp=0
     u.node.hide()
   var p=FIELD+Vector3(side*16.,0.,0.)
   foe.node.position=Vector3(p.x,g.height(p.x,p.z),p.z)
   for item in g.forest.trees_near(Vector2(FIELD.x+side*8.,FIELD.z),15.): g.forest.drop(g,item,Vector3.RIGHT)
   h.sites[5].alert=alert
   guns.reset()
   guns.look=0.
   var t=0.
   while foe.hp>0 and t<8.:
    guns.advance(g,STEP)
    t+=STEP
    if alert and t<.05: for i in 4: assert((guns.aims[i]==foe)==(signf(g.airframe.current().squad[i].position.x)==side))
   assert((foe.hp<=0)==alert and (not alert or (t>.3 and t<5.)),"%s %s %s"%[side,alert,t])
   if alert: times.append(snappedf(t,.1))
   # A muzzle stays beside the helicopter, on its own side.
   for who in g.airframe.current().squad:
    var tip:Vector3=g.craft.to_local(guns.muzzle(who,Vector2(.5,-.2)))
    assert(tip.x*signf(who.position.x)>1. and tip.length()<3.,str(tip))
 print("PASS soldiers on the benches stay quiet until seen, then down a rifleman in ",times," s")

func tap(p:Vector2):
 var e=InputEventScreenTouch.new()
 e.pressed=true
 e.position=p
 g.hangar.handle(g,e,true)

func hangar():
 var shop=g.hangar
 for rank in h.layouts: z.liberated.erase(rank)
 h.reset()
 z.modules={}
 z.loadout=A.empty()
 for rank in [5,6,7,9]: z.liberated[rank]=true
 g.state="PAUSED"
 g.craft.position=g.HOME+Vector3.UP*5.
 g.speed=Vector3.ZERO
 shop.opened=true
 shop.tab=0
 shop.show_item("little")
 g.update_view(STEP)
 assert(g.airframe.flown=="little" and not shop.squad(g) and z.grade("little")==0)
 # Look at the soldiers first. It costs nothing and changes nothing.
 tap(shop.chip(g,1).get_center())
 g.update_view(STEP)
 assert(shop.squad(g) and z.loadout.crew.is_empty() and g.airframe.current().squad[0].visible)
 var purse=z.credits(g.stage)
 for i in 2: tap(shop.buy_rect(g).get_center())
 assert(A.flying(z)=="little" and A.manned(z) and z.credits(g.stage)==purse-2500)
 assert(A.frame(z)==A.SQUAD and g.rockets==0)
 # Back to the guns, and free of charge.
 tap(shop.chip(g,0).get_center())
 assert(not A.manned(z) and A.frame(z)==A.FRAMES.little and g.rockets==7 and z.credits(g.stage)==purse-2500)
 var pad=InputEventJoypadButton.new()
 pad.button_index=JOY_BUTTON_Y
 pad.pressed=true
 shop.handle(g,pad,false)
 assert(A.manned(z))
 # Away from base nothing changes.
 g.craft.position+=Vector3(400.,30.,0.)
 tap(shop.chip(g,0).get_center())
 assert(A.manned(z))
 # Saved and read back.
 var file="user://aero-%d.json"%Time.get_ticks_usec()
 assert(z.write_checkpoint(file,3,true)==OK)
 var reader=g.WorldZones.new()
 assert(not reader.read_checkpoint(file).is_empty() and A.manned(reader) and A.rockets(reader)==0)
 var data=JSON.parse_string(FileAccess.get_file_as_string(file))
 data.loadout.erase("crew") # From before the Little Bird.
 var f=FileAccess.open(file,FileAccess.WRITE)
 f.store_string(JSON.stringify(data))
 f.close()
 assert(not reader.read_checkpoint(file).is_empty() and not A.manned(reader) and A.flying(reader)=="little")
 DirAccess.remove_absolute(file)
 # Chips stay clear of the card and inside the picture.
 for i in 2: assert(shop.window(g).encloses(shop.chip(g,i)) and not shop.card(g).intersects(shop.chip(g,i)))
 shop.opened=false
 print("PASS hangar: look at both setups, buy one, change for free at base, and keep it")

func foes():
 var barrels=[]
 for id in ["wasp","hind"]:
  for elite in [false,true]:
   if elite and id=="wasp": continue
   var post=Node3D.new()
   g.add_child(post)
   var root=Airframe.foe(g,post,id,elite)
   assert(weight(root)<72000 and not root.get_node("rotor/blades").visible)
   if id=="hind": assert(root.get_node("elite").visible==elite)
   assert(root.get_children().filter(func(n): return n.has_meta("card")).size()==2)
   # Shots and rockets leave from somewhere close to a barrel or a pod.
   for kind in ["scout","gunship","warden"]:
    var spec:Dictionary=h.KINDS[kind]
    if spec.copter!=id or elite!=(kind=="warden"): continue
    for at in [spec.muzzle,spec.racks,spec.racks*Vector3(-1.,1.,1.)] if spec.has("racks") else [spec.muzzle]:
     var near=INF
     for n in root.find_children("*","MeshInstance3D",true,false):
      if n.has_meta("card") or n.has_meta("blur") or not n.is_visible_in_tree(): continue
      var to:Transform3D=root.global_transform.affine_inverse()*n.global_transform
      for q in n.mesh.get_surface_count(): for v in n.mesh.surface_get_arrays(q)[Mesh.ARRAY_VERTEX]: near=minf(near,(to*v).distance_to(at))
     assert(near<.6,"%s fires %.2f m from its barrel"%[kind,near])
     barrels.append("%s %.2f"%[kind,near])
   Airframe.burn(root,h.kit.charred)
   assert(root.get_node("rotor/blades").visible and not root.get_node("glass").visible and root.get_node("body").material_override==h.kit.charred)
   for n in root.find_children("*","MeshInstance3D",true,false): if n.has_meta("card") or n.has_meta("blur"): assert(not n.visible)
   post.free()
 # Both of a kind share their materials, so many cost little.
 var pair=[]
 for i in 2:
  var post=Node3D.new()
  g.add_child(post)
  pair.append(Airframe.foe(g,post,"wasp"))
 assert(pair[0].get_node("body").material_override==pair[1].get_node("body").material_override)
 for root in pair: root.get_parent().free()
 for kind in ["scout","gunship","warden"]: assert(h.KINDS[kind].has("copter") and not h.kit.has_method("make_"+kind))
 print("PASS enemy scout, gunship and commander: crews, shared paint, burnt wrecks, and metres from shot to barrel ",barrels)

func run():
 seed(4)
 g=load("res://main.tscn").instantiate()
 g.checkpoint_path=""
 g.camera_settings_path=""
 g.preferences.path=""
 root.add_child(g)
 await process_frame
 g.set_process(false)
 g.set_physics_process(false)
 z=g.world_zones
 h=g.hostiles
 A=z.Armory
 g.state=""
 g.stage=3
 g.sortie_complete=true
 z.surveyed=12
 for rank in z.POSITIONS.size(): z.discovered[rank]=true
 models()
 setups()
 shooting()
 foes()
 hangar()
 g.queue_free()
 await process_frame
 print("ALL PASS")
 quit()

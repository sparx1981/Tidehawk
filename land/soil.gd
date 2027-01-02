extends RefCounted

# Grass, soil and rock of each landscape, for land.gdshader.
const Ecology=preload("res://flora/ecology.gd")
enum { SAND, LAWN, MEADOW, STRAW, RED, LITTER, MUD, DUST, NEEDLES, STONE, CLIFF }
# Texture of the grass and the soil, and the size of each in metres.
const LAYERS=[[MEADOW,SAND,9.,4.7],[LAWN,MUD,4.2,4.6],[LAWN,RED,4.4,4.2],[STRAW,DUST,4.4,7.6],[LAWN,LITTER,4.2,3.2],[MEADOW,NEEDLES,10.,4.4],[LAWN,DUST,3.6,7.]]
# Color of the soil, and how much of the ground it takes.
const SOILS=[["d2bb8b",.34],["54442f",.46],["97583c",.16],["bd8f57",.34],["574029",.52],["75604a",.30],["a3937a",.16]]
const ROCKS=[["b9a887",STONE],["62604f",STONE],["98654a",CLIFF],["c98a54",CLIFF],["5f6150",STONE],["9a8f80",CLIFF],["a1988a",STONE]]
# Crowns of a forest seen from far away.
const CROWNS=["5e7a3a","35502b","56702e","77773a","2c4c20","47562f","4f6f30"]

const LIGHT=.66             # The sun is strong, so the ground is painted darker than it should look.

# ---- Fields. fields.gdshaderinc holds the same numbers. ----
const PLOUGH=.34907
const FIELD=Vector2(118.,74.)
const ROW=1.85
static var plan:Image
static var plan_texture:ImageTexture

# Red: 0 pasture, .4 bare furrows, 1 a crop. Green: how full the rows are. Blue: how ripe.
static func fields() -> Image:
 if plan!=null: return plan
 var rng=RandomNumberGenerator.new()
 rng.seed=611
 plan=Image.create(64,64,false,Image.FORMAT_RGB8)
 for z in 64:
  for x in 64:
   var roll=rng.randf()
   var full=rng.randf_range(.7,1.)
   var ripe=rng.randf()
   var kind=0. if roll<.36 else (.4 if roll<.56 else 1.)
   plan.set_pixel(x,z,Color(kind,full,ripe*ripe))
 return plan

# The field at a point: x is the kind, y the distance to its edge, z the distance from the middle of a row, w how ripe it is.
static func field_at(p:Vector2) -> Vector4:
 var q=p.rotated(-PLOUGH)
 var cell=(q/FIELD).floor()
 var inside=q-cell*FIELD
 var c=fields().get_pixel(posmod(int(cell.x),64),posmod(int(cell.y),64))
 var rim=minf(minf(inside.x,FIELD.x-inside.x),minf(inside.y,FIELD.y-inside.y))
 return Vector4(c.r,rim,absf(fposmod(inside.y+ROW*.5,ROW)-ROW*.5),c.b)

# The way from a point to the middle of its row.
static func to_row(p:Vector2) -> Vector2:
 var q=p.rotated(-PLOUGH)
 var inside=q.y-floorf(q.y/FIELD.y)*FIELD.y
 return Vector2(0.,roundf(inside/ROW)*ROW-inside).rotated(PLOUGH)

static func tone(hex:String) -> Vector3:
 var c=Color(hex).srgb_to_linear()
 return Vector3(c.r,c.g,c.b)*LIGHT

static func material(shader:Shader,world) -> ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=shader
 m.set_shader_parameter("soil_color",preload("res://land/soil_color.webp"))
 m.set_shader_parameter("soil_bump",preload("res://land/soil_bump.webp"))
 m.set_shader_parameter("pebbles",preload("res://materials/road/skins.webp"))
 m.set_shader_parameter("pebble_bump",preload("res://materials/road/bumps.webp"))
 m.set_shader_parameter("regions_a",preload("res://land/regions_a.png"))
 m.set_shader_parameter("regions_b",preload("res://land/regions_b.png"))
 m.set_shader_parameter("region_origin",world.ORIGIN)
 m.set_shader_parameter("region_cell",world.CELL)
 if plan_texture==null: plan_texture=ImageTexture.create_from_image(fields())
 m.set_shader_parameter("field_plan",plan_texture)
 var layers=[]
 var fresh=[]
 var faded=[]
 var soils=[]
 var rocks=[]
 var crowns=[]
 for r in 7:
  var l=LAYERS[r]
  layers.append(Vector4(l[0],l[1],l[2],l[3]))
  fresh.append(tone(Ecology.FRESH[r]))
  faded.append(tone(Ecology.FADED[r]))
  var s=tone(SOILS[r][0])
  soils.append(Vector4(s.x,s.y,s.z,SOILS[r][1]))
  var k=tone(ROCKS[r][0])
  rocks.append(Vector4(k.x,k.y,k.z,ROCKS[r][1]))
  crowns.append(tone(CROWNS[r]))
 m.set_shader_parameter("layers",layers)
 m.set_shader_parameter("turf_fresh",fresh)
 m.set_shader_parameter("turf_faded",faded)
 m.set_shader_parameter("soils",soils)
 m.set_shader_parameter("rocks",rocks)
 m.set_shader_parameter("crowns",crowns)
 return m

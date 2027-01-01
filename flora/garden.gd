extends RefCounted

# Every plant of the island. tools/flora/nursery.py shapes them and tools/flora/press.gd packs them.
enum { GNARLED, COCONUT, PINE, SAVANNA, JACARANDA, KAPOK, LEANING, ROYAL,
 LAUREL, THICKET, SCRUB, PACHIRA, FERN, CALATHEA, ANTHURIUM, PERIWINKLE, TUFT,
 SLAB, BLOCK, DOME, SHELF, LUMP }
const NAMES=["gnarled","coconut","pine","savanna","jacaranda","kapok","leaning","royal",
 "laurel","thicket","scrub","pachira","fern","calathea","anthurium","periwinkle","tuft",
 "slab","block","dome","shelf","lump"]
const TREES=8               # Plants below this number are trees.
const ROCKS=SLAB            # From here on, boulders.
const SPANS=[9.,10.5,17.,9.,14.,23.,7.5,16.5, 2.2,2.9,1.7,2.6,.95,.85,.9,.55,1., 1.1,2.2,1.6,.9,1.]
# Radius of the trunk where people and vehicles meet it.
const TRUNKS=[.52,.20,.25,.16,.62,.78,.40,.30]
# How far the crown reaches, for the shade on the ground.
const CROWNS=[4.6,3.6,2.9,3.4,8.2,10.,4.2,3.4]
const BARK=["gnarled","coconut","pine","savanna","jacaranda","savanna","gnarled","royal","laurel","thicket"]
# The scan of the pine bark is very dark.
const BARK_GAIN=[1.15,1.15,2.3,1.25,1.15,1.,1.3,1.1,1.2,1.2]
const TIERS=3
# Share of the leaf cards in each tier of a mesh. See leafy.gdshaderinc.
const SHARES=[1.,.55,.28]
# How much the remaining cards grow as others fold away. Palms and ferns keep their shape.
const SWELL=[.46,0.,.46,.46,.46,.46,.46,0., .24,.24,.12,.12,.10,.10,.10,.15,0., 0.,0.,0.,0.,0.]
# Half the side of a far picture, and the height of its middle. Printed by portrait.gd.
const FRAMES=[Vector2(6.39,4.50), Vector2(8.66,6.80), Vector2(9.23,8.69), Vector2(6.81,4.55), Vector2(10.67,6.99), Vector2(14.60,11.55), Vector2(8.33,3.80), Vector2(10.52,9.47)]

static func mesh(s:int,tier:int) -> ArrayMesh: return load("res://flora/plants/%s_%d.res"%[NAMES[s],tier])

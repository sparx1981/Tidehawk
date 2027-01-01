extends RefCounted

# What grows in each landscape, and how it is dyed. tools/flora/plant.gd uses this to plant
# the trees once and for all. island_forest.gd adds bushes, ferns and grass around the player.
const Garden=preload("res://flora/garden.gd")
enum { COAST, DELTA, FARM, DRY, RAINFOREST, RIDGE, TOWN }
const NAMES=["Palm coast","Mangrove delta","Red farmland","Golden savanna","Rainforest","Pine highlands","City gardens"]

# Tall trees: one place in each 12 m square. Species and chance.
const GIANTS=[null,null,[Garden.JACARANDA,.045],[Garden.JACARANDA,.085],[Garden.KAPOK,.60],null,[Garden.JACARANDA,.13]]
# Ordinary trees: one place in each 6 m square. Chance, then species in their odds.
const TREES=[
 [.40,[Garden.COCONUT,Garden.COCONUT,Garden.COCONUT,Garden.COCONUT,Garden.COCONUT,Garden.COCONUT,Garden.GNARLED,Garden.LEANING]],
 [.80,[Garden.GNARLED,Garden.GNARLED,Garden.GNARLED,Garden.GNARLED,Garden.LEANING,Garden.LEANING,Garden.SAVANNA]],
 [.040,[Garden.SAVANNA,Garden.SAVANNA,Garden.SAVANNA,Garden.COCONUT,Garden.ROYAL]],
 [.20,[Garden.LEANING,Garden.LEANING,Garden.LEANING,Garden.SAVANNA,Garden.SAVANNA]],
 [.78,[Garden.SAVANNA,Garden.SAVANNA,Garden.GNARLED,Garden.LEANING,Garden.SAVANNA,Garden.COCONUT]],
 [.70,[Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.LEANING]],
 [.045,[Garden.ROYAL,Garden.ROYAL,Garden.COCONUT,Garden.SAVANNA]]]
# Smallest and largest size of a tree.
const SIZES=[[.78,1.22],[.62,1.02],[.70,1.10],[.62,1.08],[.80,1.45],[.62,1.18],[.80,1.10]]
# How much trees gather in groves: 0 spreads them evenly, 1 leaves wide clearings.
const CLUMPS=[.55,.25,.85,.90,.18,.62,.5]
# Boulders: one place in each 16 m square.
const STONES=[.05,0.,.015,.20,.07,.34,0.]

# Bushes and ferns: chance in each 3.2 m square. Each patch of 40 m holds three of the kinds.
const BUSHES=[
 [.24,[Garden.LAUREL,Garden.THICKET,Garden.SCRUB,Garden.FERN,Garden.LAUREL]],
 [.50,[Garden.PACHIRA,Garden.ANTHURIUM,Garden.FERN,Garden.LAUREL,Garden.PACHIRA]],
 [.055,[Garden.LAUREL,Garden.PERIWINKLE,Garden.SCRUB]],
 [.17,[Garden.THICKET,Garden.SCRUB,Garden.SCRUB,Garden.LAUREL]],
 [.74,[Garden.FERN,Garden.PACHIRA,Garden.CALATHEA,Garden.ANTHURIUM,Garden.FERN,Garden.PACHIRA]],
 [.20,[Garden.LAUREL,Garden.SCRUB,Garden.FERN,Garden.THICKET]],
 [.08,[Garden.PERIWINKLE,Garden.PERIWINKLE,Garden.LAUREL]]]
# Tall grass for the middle distance: chance in each 2.5 m square.
const TUFTS=[.42,.55,.72,.86,.20,.52,.16]
const TUFT_SIZE=[.85,1.05,1.0,1.25,.8,.72,.55]

# Colors of grass: fresh and dry. The ground and meadow.gd use the same.
const FRESH=["8c9c50","3c6b3c","7f9a36","b29a48","3d6a2c","77805a","5f9634"]
const FADED=["ccbd80","74803c","c3a64e","dcb962","5d7f33","a89e72","8aaa48"]
# Dye for leaves, lower and upper end.
const LEAVES=[["d2dcaa","fff2c8"],["a2b48c","ccd2a0"],["d8dc9e","fff0bc"],["e0cd84","ffe2a0"],["a6c48c","dcecb0"],["bcc8b4","e8e2c0"],["d0e0a8","f6f2c4"]]

static func leaf_tint(region:int,light:float,warm:float) -> Color:
 var c:Color=Color(LEAVES[region][0]).srgb_to_linear().lerp(Color(LEAVES[region][1]).srgb_to_linear(),warm)
 return c*lerpf(.82,1.42,light)

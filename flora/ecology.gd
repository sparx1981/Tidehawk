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

# ---- Variety inside a landscape ----

# Woods change their character every few hundred metres. For each landscape: up to which value of a slow
# noise, chance of a tree in a 6 m square, its kinds, chance of a giant, share of bushes.
const STANDS={
 RAINFOREST:[
  [-.34,.50,[Garden.COCONUT,Garden.COCONUT,Garden.COCONUT,Garden.ROYAL,Garden.LEANING],.10,1.0],                   # Palm groves
  [-.02,.78,[Garden.SAVANNA,Garden.SAVANNA,Garden.GNARLED,Garden.LEANING,Garden.SAVANNA,Garden.COCONUT],.60,1.],    # Mixed forest
  [.24,.92,[Garden.GNARLED,Garden.GNARLED,Garden.LEANING,Garden.GNARLED,Garden.SAVANNA],.16,1.25],                 # Low tangle
  [9.,.34,[Garden.SAVANNA,Garden.LEANING,Garden.GNARLED],.95,.55]],                                                # Hall of giants
 RIDGE:[
  [-.30,.34,[Garden.PINE,Garden.PINE,Garden.LEANING,Garden.LEANING,Garden.SAVANNA],0.,1.3],                        # Open wood on old cuttings
  [.26,.70,[Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.PINE,Garden.LEANING],0.,1.],
  [9.,.90,[Garden.PINE],0.,.5]],                                                                                   # Dark plantation
 DRY:[
  [-.36,.10,[Garden.COCONUT,Garden.COCONUT,Garden.ROYAL,Garden.SAVANNA],.03,1.],                                   # Palms round dry wells
  [.30,.20,[Garden.LEANING,Garden.LEANING,Garden.LEANING,Garden.SAVANNA,Garden.SAVANNA],.085,1.],
  [9.,.40,[Garden.LEANING,Garden.LEANING,Garden.GNARLED,Garden.SAVANNA],.03,1.6]]}                                 # Thorn thicket

static func stand(region:int,drift:float) -> Array:
 if not STANDS.has(region): return [9.,TREES[region][0],TREES[region][1],GIANTS[region][1] if GIANTS[region]!=null else 0.,1.]
 for s in STANDS[region]: if drift<s[0]: return s
 return STANDS[region][-1]

# Natural clearings: one in a square of 190 m at most. Chance for each landscape.
const GLADES=[.25,.30,0.,0.,.62,.55,0.]
const GLADE=190.

# 1 in the middle of a clearing, 0 in the trees.
static func glade(p:Vector2,region:int) -> float:
 if GLADES[region]<=0.: return 0.
 var cell=(p/GLADE).floor()
 var seed_of=hash(Vector2i(cell))
 if (seed_of&1023)/1023.>GLADES[region]: return 0.
 var middle=(cell+Vector2(.24+.52*((seed_of>>10)&255)/255.,.24+.52*((seed_of>>18)&255)/255.))*GLADE
 var d=p-middle
 var long=d.length()
 if long>44.: return 0.
 var a=d.angle()
 var phase=float((seed_of>>4)&63)*.1
 var reach=(13.+17.*((seed_of>>6)&127)/127.)*(1.+.24*sin(a*3.+phase)+.15*sin(a*5.-phase*1.7))
 return 1.-smoothstep(.82,1.12,long/reach)

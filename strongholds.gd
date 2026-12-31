extends RefCounted

# Hostile garrisons by site rank. This file holds data and no scene state, so
# the save ledger can price a destroyed target without loading the flight.
#
# Post: [kind, x, z, options]. Offsets are metres from the site centre, with
# +x east and +z south. hostiles.gd moves each post to the nearest clear, level
# ground. Options:
#  road  patrol the road through the site. 0 is the longer side, 1 the shorter.
#  at    starting fraction along that patrol.
# IDs come from the site slug, kind and order. Append new posts of one kind
# after the old ones, or a saved wreck will move to a different post.
const ZONES={
 4:{"slug":"cane-valley","radius":27.,"reward":1500,"posts":[
  ["checkpoint",-9,8],["flak",-14,-6],["flak",9,3],["mast",-6,-17],
  ["technical",0,0,{"road":0,"at":.35}],["truck",0,0,{"road":0,"at":.75}],
  ["rifleman",-7,11],["rifleman",-12,-3],["rifleman",7,6],["skirmisher",-4,6],["skirmisher",4,9],
  ["comms",-8,-15]]},
 5:{"slug":"red-barn-flats","radius":29.,"reward":1600,"posts":[
  ["checkpoint",13,2],["flak",-14,-13],["flak",12,-14],["depot",-13,10],["tower",9,11],
  ["technical",0,0,{"road":0,"at":.4}],["tanker",0,0,{"road":0,"at":.8}],["technical",0,0,{"road":1,"at":.6}],
  ["rifleman",11,-1],["rifleman",-11,8],["gunner",-12,-10],["rocketeer",10,-11],["skirmisher",5,8],
  ["comms",8,13]]},
 6:{"slug":"limestone-bluff","radius":28.,"reward":1700,"posts":[
  ["flak",9,-14],["flak",-12,-14],["flak",15,8],["mast",13,-7],["tower",-15,6],
  ["technical",0,0,{"road":0,"at":.5}],["truck",0,0,{"road":1,"at":.7}],
  ["rocketeer",6,-12],["rocketeer",13,5],["gunner",-10,9],["rifleman",-12,-11],["rifleman",-4,8],
  ["medic",8,9],["comms",10,-9]]},
 7:{"slug":"dustbowl-strip","radius":29.,"reward":1800,"posts":[
  ["flak",10,-12],["flak",13,10],["flak",-14,9],["depot",-10,-13],["depot",10,2],["checkpoint",-13,-3],["mast",-6,15],
  ["technical",0,0,{"road":0,"at":.3}],["technical",0,0,{"road":1,"at":.5}],["tanker",0,0,{"road":0,"at":.75}],
  ["gunner",8,-9],["gunner",-11,11],["rocketeer",11,7],["rocketeer",-8,-10],["rifleman",9,5],["skirmisher",-3,9],
  ["incendiary",7,-2],["medic",-9,8],["comms",-4,13]]}
}

# Credits follow section 11 of the world design. Infantry and reinforcements
# pay nothing, so a retry cannot farm them.
const BOUNTY={"checkpoint":150,"tower":150,"technical":150,"flak":250,"mast":250,"depot":250,
 "truck":300,"tanker":300}
static var prices={}

static func ids(rank:int) -> Array:
 var seen={}
 var result=[]
 for post in ZONES[rank].posts:
  var kind:String=post[0]
  seen[kind]=int(seen.get(kind,0))+1
  result.append("%s/%s-%d"%[ZONES[rank].slug,kind,seen[kind]])
 return result

static func price(id:String) -> int:
 if prices.is_empty():
  for rank in ZONES:
   var names=ids(rank)
   for i in names.size(): prices[names[i]]=int(BOUNTY.get(ZONES[rank].posts[i][0],0))
 return prices.get(id,0)

static func targets(rank:int) -> Array:
 var result=[]
 var names=ids(rank)
 for i in names.size():
  if BOUNTY.has(ZONES[rank].posts[i][0]): result.append(names[i])
 return result

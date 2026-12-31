extends RefCounted

# Hostile garrisons by site rank. This file holds data and no scene state, so
# the save ledger can price a destroyed target without loading the flight.
#
# Post: [kind, x, z, options]. Offsets are metres from the site centre, with
# +x east and +z south. hostiles.gd moves each post to the nearest clear, level
# ground. Options:
#  road  patrol the road through the site. 0 is the longer side, 1 the shorter.
#  at    starting fraction along that patrol.
#  river west and east limits of a patrol along the tidal channel.
#  water  a patrol through open water, as offsets from the centre.
#  perch  stand this far above the ground at the exact offset, on a building.
#  roof   stand on the building under the exact offset.
#  street patrol one of the numbered streets in citadel_streets.gd.
#  ring   sail an ellipse: centre x and z, both radii, and its turn in radians.
#  mount  ride on another post at the seat offset, such as a gun on a ship.
# heart moves the middle of the perimeter away from the pad.
# camp is a friendly landing point outside a frontier site. boss marks a site
# whose commander carries a blueprint.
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
  ["incendiary",7,-2],["medic",-9,8],["comms",-4,13]]},
 8:{"slug":"heron-delta","radius":34.,"reward":2000,"posts":[
  ["checkpoint",-14,13],["flak",-15,-7],["flak",12,8],["mast",15,-5],["tower",3,14],
  ["boat",0,0,{"river":[-34,-1],"at":.2}],["boat",0,0,{"river":[9,29],"at":.6}],
  ["technical",0,0,{"road":0,"at":.4}],["truck",0,0,{"road":0,"at":.8}],["scout",-6,-18],
  ["rocketeer",10,-9],["rocketeer",-12,10],["gunner",13,4],["gunner",-12,-5],["rifleman",-9,5],["rifleman",7,11],
  ["skirmisher",-5,10],["skirmisher",5,8],["medic",9,3],["comms",13,-9]]},
 9:{"slug":"silt-basin","radius":34.,"reward":2100,"posts":[
  ["hangar",4,-14],["flak",15,-9],["flak",-15,14],["flak",9,15],["mast",18,4],["depot",0,20],["tower",-4,12],
  ["boat",0,0,{"water":[[-14,0],[-14,-10],[-22,-13],[-34,-13]],"at":.3}],
  ["boat",0,0,{"water":[[-20,3],[-28,3],[-38,-1],[-42,-7]],"at":.6}],
  ["technical",0,0,{"road":0,"at":.4}],["truck",0,0,{"road":0,"at":.8}],
  ["rocketeer",12,-12],["rocketeer",-12,11],["gunner",11,12],["incendiary",6,5],["rifleman",13,-5],["rifleman",-7,15],
  ["skirmisher",8,8],["skirmisher",-6,9],["medic",6,12],["comms",15,7]]},
 10:{"slug":"sunken-lock","radius":35.,"reward":2200,"posts":[
  ["hangar",-19,-6],["flak",-12,8],["flak",10,9],["flak",11,-21],["mast",-21,6],["depot",-13,18],["checkpoint",-8,14],["tower",13,1],
  ["boat",0,0,{"river":[-12,14],"at":.3}],["boat",0,0,{"river":[29,46],"at":.5}],
  ["technical",0,0,{"road":0,"at":.3}],["technical",0,0,{"road":1,"at":.5}],["truck",0,0,{"road":0,"at":.75}],["scout",0,-26],
  ["rocketeer",8,-20],["rocketeer",-15,5],["gunner",-9,10],["incendiary",9,5],["rifleman",-16,-3],
  ["rifleman",-11,15],["skirmisher",6,8],["skirmisher",-7,-6],["medic",-10,5],["comms",-18,9]]},
 11:{"slug":"mistfall-gorge","radius":42.,"reward":2400,"camp":[70,66],"posts":[
  ["bunker",15,-17],["bunker",-24,18],["sam",26,-7],["radar",-7,23],["flak",-11,-26],["flak",12,27],["mast",-29,2],["tower",31,3],
  ["tank",0,0,{"road":0,"at":.35}],["technical",0,0,{"road":1,"at":.4}],["truck",0,0,{"road":0,"at":.8}],["gunship",2,-26],
  ["spotter",-17,-8,{"perch":9.5}],["elite",13,-11],["elite",-20,13],["elite",20,6],["rocketeer",22,-13],["rocketeer",-12,20],
  ["gunner",-9,-20],["berserker",9,17],["berserker",-15,9],["medic",5,-17],["comms",-25,7]]},
 12:{"slug":"ironclad-pass","radius":44.,"reward":2500,"camp":[-12,94],"boss":true,"posts":[
  ["bunker",25,-3],["bunker",-24,19],["sam",-6,-22],["sam",25,14],["radar",31,-17],["flak",-32,4],["flak",12,33],["mast",-28,-30],["depot",-12,-34],
  ["juggernaut",0,0,{"road":0,"at":.45}],["tank",0,0,{"road":1,"at":.4}],["technical",0,0,{"road":3,"at":.5}],["gunship",20,-28],
  ["spotter",13,-14,{"perch":5.3}],["spotter",-13,-14,{"perch":5.3}],["elite",19,-1],["elite",-20,15],["elite",6,-25],
  ["rocketeer",22,10],["gunner",13,8],["berserker",-14,8],["berserker",16,20],["medic",20,18],["comms",28,-12]]},
 13:{"slug":"cloudspire-peak","radius":44.,"reward":2600,"camp":[-78,42],"posts":[
  ["radar",-15,-23],["radar",28,8],["sam",-24,-8],["sam",18,25],["bunker",-12,14],["bunker",29,-10],["flak",0,-20],["flak",-28,-24],["mast",13,13],["depot",31,-26],
  ["tank",0,0,{"road":0,"at":.45}],["tank",0,0,{"road":1,"at":.5}],["technical",0,0,{"road":1,"at":.85}],["gunship",-20,-26],["gunship",24,20],
  ["spotter",17,-14,{"perch":7.8}],["elite",-19,-4],["elite",8,-27],["elite",22,3],
  ["rocketeer",-20,-19],["rocketeer",24,-18],["gunner",25,-5],["gunner",-10,-14],["berserker",9,9],["berserker",-14,3],["medic",16,8],["comms",10,16]]},
 14:{"slug":"port-sovereign","radius":86.,"reward":2800,"heart":[48,48],"camp":[-74,-46],"boss":true,"posts":[
  ["bunker",-14,18],["sam",20,30],["radar",70,16],["flak",36,18],["flak",56,40],["mast",10,26],["depot",44,34],["hangar",24,48],
  ["tank",0,0,{"road":0,"at":.5}],["siege",0,0,{"road":1,"at":.4}],["boat",0,0,{"water":[[84,82],[103,73],[122,69]],"at":.5}],["gunship",62,56],
  ["deckgun",0,0,{"mount":"frigate-1","seat":[0.,1.78,-8.2]}],["deckgun",0,0,{"mount":"frigate-1","seat":[0.,1.78,6.4]}],
  ["ciws",0,0,{"mount":"frigate-1","seat":[-1.5,4.0,.55]}],["ciws",0,0,{"mount":"frigate-1","seat":[1.5,4.0,.55]}],
  ["frigate",0,0,{"ring":[93,104,24,11,-.61],"at":.5}],
  ["spotter",40,58,{"perch":15.76}],["rocketeer",16,3,{"perch":5.24}],["rocketeer",44,-13,{"perch":5.24}],["incendiary",30,3,{"perch":5.24}],["gunner",58,3,{"perch":5.24}],
  ["elite",-10,14],["elite",31,22],["elite",50,30],["rocketeer",64,26],["berserker",14,20],["medic",40,24],["comms",12,31]]},
 15:{"slug":"citadel-core","radius":84.,"reward":3000,"camp":[-104,106],"boss":true,"posts":[
  ["flak",-43,-21,{"roof":true}],["flak",42,1,{"roof":true}],["flak",23,40,{"roof":true}],["flak",23,-61,{"roof":true}],
  ["sam",-43,1,{"roof":true}],["sam",42,40,{"roof":true}],["radar",42,-61,{"roof":true}],["radar",-79,40,{"roof":true}],["mast",79,-21,{"roof":true}],
  ["bunker",-10,-25],["bunker",-12,37],["hangar",11,50],
  ["siege",0,0,{"street":1,"at":.3}],["siege",0,0,{"street":2,"at":.7}],["tank",0,0,{"street":4,"at":.6}],["tank",0,0,{"street":5,"at":.35}],
  ["technical",0,0,{"street":6,"at":.5}],["truck",0,0,{"street":7,"at":.5}],["warden",8,-46],
  ["spotter",-79,-21,{"roof":true}],["spotter",79,1,{"roof":true}],["rocketeer",47,5,{"roof":true}],["rocketeer",-39,-24,{"roof":true}],["rocketeer",27,-64,{"roof":true}],
  ["incendiary",19,37,{"roof":true}],["incendiary",-47,5,{"roof":true}],["gunner",46,43,{"roof":true}],["gunner",-75,43,{"roof":true}],
  ["elite",-22,-10],["elite",24,9],["elite",-20,12],["elite",10,-27],["berserker",21,-9],["berserker",-14,31],["medic",12,30],["comms",46,-64,{"roof":true}]]}
}

# Credits follow section 11 of the world design. Infantry and reinforcements
# pay nothing, so a retry cannot farm them.
const BOUNTY={"checkpoint":150,"tower":150,"technical":150,"flak":250,"mast":250,"depot":250,
 "hangar":250,"bunker":250,"sam":250,"radar":250,"truck":300,"tanker":300,"boat":300,"scout":300,
 "tank":350,"gunship":400,"juggernaut":800,"siege":450,"deckgun":200,"ciws":200,"frigate":1200,"warden":1000}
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
